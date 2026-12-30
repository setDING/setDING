import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/sync/pocketbase_backend.dart';
import 'package:setding/sync/session_store.dart';
import 'package:setding/sync/session_store_io.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_controller.dart';

import 'test_app.dart';

const _server = 'https://pb.example.test';

/// An unsigned JWT that expires at [exp] (seconds since epoch).
String _token({int exp = 4102444800, String id = 'ann'}) {
  String part(Map<String, Object> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.'
      '${part({'exp': exp, 'type': 'auth', 'id': id})}.sig';
}

Map<String, Object> _record(String id, {String? name}) => {
  'id': id,
  'collectionId': '_pb_users_auth_',
  'collectionName': 'users',
  'email': '$id@example.test',
  'name': name ?? '${id[0].toUpperCase()}${id.substring(1)}',
};

http.Response _json(int status, Object body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// A stored session of [id] as the backend writes it.
String _stored(String id, {String server = _server, int? exp}) => jsonEncode({
  'server': server,
  'auth': jsonEncode({
    'token': exp == null ? _token(id: id) : _token(id: id, exp: exp),
    'model': _record(id),
  }),
});

/// The user ID in the token of [request].
String? _bearer(http.Request request) {
  final token = request.headers['Authorization'];
  if (token == null || token.isEmpty) return null;
  final payload = base64Url.decode(base64Url.normalize(token.split('.')[1]));
  return (jsonDecode(utf8.decode(payload)) as Map)['id'] as String?;
}

/// Several accounts on one device (ADR-0078, #1590).
void main() {
  late List<http.Request> requests;

  /// A server that knows the passwords `pw-<id>` and refreshes every
  /// session, unless [handler] answers.
  PocketBaseBackend backend(
    SessionStore store, [
    Future<http.Response?> Function(http.Request)? handler,
  ]) {
    requests = [];
    return PocketBaseBackend(
      serverUrl: _server,
      store: store,
      httpClientFactory: () => MockClient((r) async {
        requests.add(r);
        if (await handler?.call(r) case final response?) return response;
        if (r.url.path.endsWith('/auth-with-password')) {
          final body = jsonDecode(r.body) as Map;
          final id = (body['identity'] as String).split('@').first;
          if (body['password'] != 'pw-$id') {
            return _json(400, {'status': 400, 'message': 'Failed'});
          }
          return _json(200, {'token': _token(id: id), 'record': _record(id)});
        }
        if (r.url.path.endsWith('/auth-refresh')) {
          final id = _bearer(r)!;
          return _json(200, {
            'token': _token(id: id),
            'record': _record(id, name: '$id refreshed'),
          });
        }
        return _json(200, {'code': 200});
      }),
    );
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  List<String> ids(List<AuthUser> users) => [for (final u in users) u.id];

  test('signing in while signed in remembers the account signed in so far; '
      'a wrong password changes nothing', () async {
    final store = MemorySessionStore(_stored('ann'));
    final b = backend(store);
    final changes = <String?>[];
    b.userChanges.listen((u) => changes.add(u?.id));

    await expectLater(
      b.signIn(email: 'bob@example.test', password: 'wrong'),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.invalidCredentials,
        ),
      ),
    );
    expect(b.currentUser?.id, 'ann');
    expect(b.rememberedAccounts, isEmpty);

    await b.signIn(email: 'bob@example.test', password: 'pw-bob');
    await settle();
    expect(b.currentUser?.id, 'bob');
    expect(ids(b.rememberedAccounts), ['ann']);
    expect(changes, ['bob']);
    expect(store.current, contains('bob@example.test'));
    expect(store.remembered.keys, ['ann']);
    expect(sessionServer(store.remembered['ann']), _server);

    // Again as the same person: not twice on the device.
    await b.signIn(email: 'bob@example.test', password: 'pw-bob');
    expect(ids(b.rememberedAccounts), ['ann']);
  });

  test('switches to a remembered account without a request', () async {
    final store = MemorySessionStore(_stored('ann'), {'bob': _stored('bob')});
    final b = backend(
      store,
      (r) async => throw const SocketException('offline'),
    );
    final changes = <String?>[];
    b.userChanges.listen((u) => changes.add(u?.id));

    await b.switchAccount('bob');
    await settle();
    expect(requests, isEmpty);
    expect(b.currentUser?.id, 'bob');
    expect(ids(b.rememberedAccounts), ['ann']);
    expect(changes, ['bob']);
    expect(store.current, contains('bob@example.test'));
    expect(store.remembered.keys, ['ann']);

    await b.switchAccount('bob');
    expect(b.currentUser?.id, 'bob', reason: 'already signed in');
    await expectLater(
      b.switchAccount('cat'),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.signedOut,
        ),
      ),
    );
    expect(b.currentUser?.id, 'bob');
  });

  test('a restart keeps the signed-in and the remembered accounts', () async {
    final store = MemorySessionStore(_stored('ann'));
    final first = backend(store);
    await first.signIn(email: 'bob@example.test', password: 'pw-bob');
    await settle();

    final again = backend(MemorySessionStore(store.current, store.remembered));
    expect(again.currentUser?.id, 'bob');
    expect(ids(again.rememberedAccounts), ['ann']);
  });

  test('removing the signed-in account signs in the next remembered one, by '
      'name; the last one signs out', () async {
    final store = MemorySessionStore(_stored('cat'), {
      'bob': _stored('bob'),
      'ann': _stored('ann'),
    });
    final b = backend(store);

    await b.signOut();
    await settle();
    expect(b.currentUser?.id, 'ann');
    expect(ids(b.rememberedAccounts), ['bob']);
    expect(store.remembered.keys, ['bob']);

    await b.forgetAccount('bob');
    expect(b.rememberedAccounts, isEmpty);

    await b.signOut();
    await settle();
    expect(b.currentUser, isNull);
    expect(store.current, isNull);
    expect(store.remembered, isEmpty);
  });

  test('signing out of everything forgets the remembered accounts', () async {
    final store = MemorySessionStore(_stored('ann'), {'bob': _stored('bob')});
    final b = backend(store);
    await b.signOutAll();
    await settle();
    expect(b.currentUser, isNull);
    expect(b.rememberedAccounts, isEmpty);
    expect(store.current, isNull);
    expect(store.remembered, isEmpty);
  });

  test('a remembered session of another server is no account here', () async {
    final store = MemorySessionStore(_stored('ann'), {
      'bob': _stored('bob', server: 'https://other.test'),
    });
    final b = backend(store);
    expect(b.rememberedAccounts, isEmpty);
    await expectLater(b.switchAccount('bob'), throwsA(isA<BackendException>()));
    await b.refreshSession();
    expect(store.remembered.keys, ['bob'], reason: 'left alone');
  });

  group('refreshing the sessions at start', () {
    test('refreshes every remembered session with its own token', () async {
      final store = MemorySessionStore(_stored('ann'), {
        'bob': _stored('bob'),
        'cat': _stored('cat'),
      });
      final b = backend(store);
      await b.refreshSession();
      expect(
        [
          for (final r in requests)
            if (r.url.path.endsWith('/auth-refresh')) _bearer(r),
        ],
        ['ann', 'bob', 'cat'],
      );
      expect(b.currentUser?.name, 'ann refreshed');
      expect(
        [for (final a in b.rememberedAccounts) a.name],
        ['bob refreshed', 'cat refreshed'],
      );
    });

    test('forgets a session the server rejects, keeps the others', () async {
      final store = MemorySessionStore(_stored('ann'), {
        'bob': _stored('bob'),
        'cat': _stored('cat'),
      });
      final b = backend(
        store,
        (r) async => _bearer(r) == 'bob'
            ? _json(401, {'status': 401, 'message': 'invalid token'})
            : null,
      );
      final changes = <String?>[];
      b.userChanges.listen((u) => changes.add(u?.id));
      await b.refreshSession();
      await settle();
      expect(b.currentUser?.id, 'ann');
      expect(ids(b.rememberedAccounts), ['cat']);
      expect(store.remembered.keys, ['cat']);
      expect(changes.last, 'ann', reason: 'the list changed');
    });

    test('forgets an expired session once the server is reachable', () async {
      final store = MemorySessionStore(_stored('ann'), {
        'bob': _stored('bob', exp: 1),
      });
      final b = backend(store);
      await b.refreshSession();
      expect(b.rememberedAccounts, isEmpty);
      expect(requests.last.url.path, '/api/health');
    });

    test('keeps every session while offline, also expired ones', () async {
      final store = MemorySessionStore(_stored('ann'), {
        'bob': _stored('bob'),
        'cat': _stored('cat', exp: 1),
      });
      final b = backend(
        store,
        (r) async => throw const SocketException('offline'),
      );
      await b.refreshSession();
      expect(b.currentUser?.id, 'ann');
      expect(ids(b.rememberedAccounts), ['bob', 'cat']);
    });

    test('a rejected signed-in session signs out and keeps the remembered '
        'accounts for a switch', () async {
      final store = MemorySessionStore(_stored('ann'), {'bob': _stored('bob')});
      final b = backend(
        store,
        (r) async => _bearer(r) == 'ann'
            ? _json(401, {'status': 401, 'message': 'invalid token'})
            : null,
      );
      await b.refreshSession();
      expect(b.currentUser, isNull);
      expect(ids(b.rememberedAccounts), ['bob']);
      await b.switchAccount('bob');
      expect(b.currentUser?.id, 'bob');
      expect(b.rememberedAccounts, isEmpty);
    });
  });

  // Regression tests for #1810: the answers of the refresh at start came
  // after the person had switched or removed an account.
  group('an answer to the refresh that comes late', () {
    /// Runs [meanwhile] while the refresh of [id] waits for its answer;
    /// [refused] answers it with 401.
    Future<PocketBaseBackend> refreshWhile(
      SessionStore store,
      String id,
      Future<void> Function(PocketBaseBackend b) meanwhile, {
      bool refused = false,
    }) async {
      late final PocketBaseBackend b;
      var waiting = true;
      b = backend(store, (r) async {
        if (!waiting || _bearer(r) != id) return null;
        waiting = false;
        await meanwhile(b);
        return refused
            ? _json(401, {'status': 401, 'message': 'invalid token'})
            : null;
      });
      await b.refreshSession();
      await settle();
      expect(waiting, isFalse);
      return b;
    }

    for (final refused in [false, true]) {
      test('keeps the account switched to (refused: $refused)', () async {
        final store = MemorySessionStore(_stored('ann'), {
          'bob': _stored('bob'),
        });
        final b = await refreshWhile(
          store,
          'ann',
          (b) => b.switchAccount('bob'),
          refused: refused,
        );
        expect(b.currentUser?.id, 'bob');
        expect(store.current, contains('bob@example.test'));
        expect(ids(b.rememberedAccounts), ['ann']);
      });
    }

    test('does not bring a removed account back', () async {
      final store = MemorySessionStore(_stored('ann'), {'bob': _stored('bob')});
      final b = await refreshWhile(store, 'bob', (b) => b.forgetAccount('bob'));
      expect(b.currentUser?.id, 'ann');
      expect(b.rememberedAccounts, isEmpty);
      expect(store.remembered, isEmpty);
    });

    test('does not sign in again after signing out', () async {
      final store = MemorySessionStore(_stored('ann'));
      final b = await refreshWhile(store, 'ann', (b) => b.signOut());
      expect(b.currentUser, isNull);
      expect(store.current, isNull);
    });
  });

  test('the file store of test instances keeps the remembered sessions next '
      'to the session', () async {
    final dir = Directory.systemTemp.createTempSync('setding_sessions');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/session.json');
    final store = FileSessionStore(file);
    await store.load();
    expect(store.remembered, isEmpty);
    await store.write('active');
    await store.remember('bob', 'b');
    await store.remember('cat', 'c');
    await store.forget('bob');
    await store.forget('nobody');

    final again = FileSessionStore(file);
    await again.load();
    expect(again.current, 'active');
    expect(again.remembered, {'cat': 'c'});
  });

  group('sign-in state', () {
    const ann = AuthUser(id: 'ann', email: 'ann@x.test', name: 'Ann');

    test('a switch pushes the pending changes of the account signed in so '
        'far, records changes for the new one and lists the other', () async {
      final app = await TestApp.create(user: ann);
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(() async {
        container.dispose();
        await app.db.close();
        app.dir.deleteSync(recursive: true);
      });
      app.backend.accounts['bob@x.test'] = 'pw';
      app.backend.addOrganization('o1', 'Org', admin: ann);
      container.read(authProvider);
      final accounts = container.listen(rememberedAccountsProvider, (_, _) {});
      await pumpEventQueue(times: 20);
      expect(accounts.read(), isEmpty);

      await app.backend.signIn(email: 'bob@x.test', password: 'pw');
      await pumpEventQueue(times: 20);
      expect(container.read(authProvider)?.id, 'u-bob@x.test');
      expect(ids(accounts.read()), ['ann']);
      expect(app.db.outboxUser, 'u-bob@x.test');

      await container.read(authProvider.notifier).switchAccount('ann');
      await pumpEventQueue(times: 20);
      expect(container.read(authProvider)?.id, 'ann');
      expect(ids(accounts.read()), ['u-bob@x.test']);
      expect(app.db.outboxUser, 'ann');

      final org = SongRepository(app.db, app.storage, libraryId: 'o1');
      final song = await org.createSong(source: '{title: By Ann}');
      await container
          .read(syncControllerProvider.notifier)
          .switchAccount('u-bob@x.test');
      await pumpEventQueue(times: 20);
      expect(container.read(authProvider)?.id, 'u-bob@x.test');
      expect(
        app.backend.songs.keys,
        contains(song),
        reason: 'pushed as Ann before the switch',
      );

      await container.read(authProvider.notifier).forgetAccount('ann');
      await pumpEventQueue(times: 20);
      expect(accounts.read(), isEmpty);
      expect(container.read(authProvider)?.id, 'u-bob@x.test');
    });
  });
}
