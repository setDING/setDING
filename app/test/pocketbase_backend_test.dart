import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:setding/sync/pocketbase_backend.dart';
import 'package:setding/sync/session_store.dart';
import 'package:setding/sync/sync_backend.dart';

const _server = 'https://pb.example.test';

/// An unsigned JWT that expires at [exp] (seconds since epoch).
String _token({int exp = 4102444800, String? collection}) {
  String part(Map<String, Object> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.${part({'exp': exp, 'type': 'auth', 'collectionId': ?collection})}.sig';
}

Map<String, Object> _record({String name = 'Ann'}) => {
  'id': 'user1',
  'collectionId': '_pb_users_auth_',
  'collectionName': 'users',
  'email': 'ann@example.test',
  'name': name,
};

http.Response _json(int status, Object body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// A stored session for [_server] as the backend writes it.
String _storedSession({String server = _server, String? token}) => jsonEncode({
  'server': server,
  'auth': jsonEncode({'token': token ?? _token(), 'model': _record()}),
});

void main() {
  late List<http.Request> requests;

  PocketBaseBackend backend(
    SessionStore store,
    Future<http.Response> Function(http.Request) handler, {
    List<Duration> rateLimitBackoff = const [Duration.zero, Duration.zero],
    String? clientVersion,
  }) {
    requests = [];
    return PocketBaseBackend(
      serverUrl: _server,
      store: store,
      rateLimitBackoff: rateLimitBackoff,
      clientVersion: clientVersion,
      httpClientFactory: () => MockClient((r) {
        requests.add(r);
        return handler(r);
      }),
    );
  }

  test('signs in and stores the session for this server', () async {
    final store = MemorySessionStore();
    final b = backend(
      store,
      (r) async => _json(200, {'token': _token(), 'record': _record()}),
    );
    final changes = <AuthUser?>[];
    b.userChanges.listen(changes.add);

    final user = await b.signIn(email: ' ann@example.test ', password: 'pw');
    expect(user.id, 'user1');
    expect(user.displayName, 'Ann');
    expect(b.currentUser, user);
    expect(
      requests.single.url.path,
      '/api/collections/users/auth-with-password',
    );
    expect(
      (jsonDecode(requests.single.body) as Map)['identity'],
      'ann@example.test',
    );

    await Future<void>.delayed(Duration.zero);
    expect(changes, [user]);
    final stored = jsonDecode(store.current!) as Map<String, dynamic>;
    expect(stored['server'], _server);
    expect(stored['auth'], contains('user1'));
  });

  test('restores a stored session without network access', () async {
    final b = backend(
      MemorySessionStore(_storedSession()),
      (r) async => throw const SocketException('offline'),
    );
    expect(b.currentUser?.email, 'ann@example.test');
    await b.refreshSession();
    expect(b.currentUser, isNotNull);
  });

  test('keeps an expired session while offline', () async {
    final b = backend(
      MemorySessionStore(_storedSession(token: _token(exp: 1))),
      (r) async => throw const SocketException('offline'),
    );
    expect(b.currentUser, isNotNull);
    await b.refreshSession();
    expect(b.currentUser, isNotNull);
  });

  // Regression test for #2052: SDK 0.27 clears an expired session when its
  // client is created.
  test('an expired session stays stored when the app starts', () async {
    final session = _storedSession(token: _token(exp: 1));
    final store = MemorySessionStore(session);
    final b = backend(
      store,
      (r) async => throw const SocketException('offline'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(b.currentUser?.id, 'user1');
    expect(store.current, isNotNull);
    expect(jsonDecode(store.current!), jsonDecode(session));
  });

  // Regression test for #2052: SDK 0.27 refreshes a session by itself shortly
  // before it expires; only refreshSession decides about the session.
  test('sends no refresh of its own before the session expires', () async {
    final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 5;
    final token = _token(exp: exp, collection: '_pb_users_auth_');
    final b = backend(
      MemorySessionStore(_storedSession(token: token)),
      (r) async => _json(200, {'token': token, 'record': _record()}),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(requests, isEmpty);
    await b.refreshSession();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(requests, hasLength(1));
  });

  // Regression test for #2052: PocketBase 0.44 answers a password change with
  // tokenKeyChanged, on which SDK 0.27 clears the session; the web client
  // deletes its data when that happens (ADR-0018).
  test('changing the password never signs out on the way', () async {
    final store = MemorySessionStore(_storedSession());
    final fresh = _token(exp: 4102444801);
    final b = backend(
      store,
      (r) async => r.method == 'PATCH'
          ? _json(200, {..._record(), 'tokenKeyChanged': true})
          : _json(200, {'token': fresh, 'record': _record()}),
    );
    final changes = <AuthUser?>[];
    b.userChanges.listen(changes.add);
    await b.changePassword(oldPassword: 'old', newPassword: 'new-password');
    await Future<void>.delayed(Duration.zero);
    expect(requests.map((r) => r.method), ['PATCH', 'POST']);
    expect(requests.first.headers['Authorization'], _token());
    expect(changes, isNotEmpty);
    expect(changes, everyElement(isNotNull));
    expect(b.currentUser?.id, 'user1');
    expect(store.current, contains(fresh));
  });

  test('signs out an expired session once the server is reachable', () async {
    final store = MemorySessionStore(_storedSession(token: _token(exp: 1)));
    final b = backend(store, (r) async => _json(200, {'code': 200}));
    await b.refreshSession();
    expect(requests.single.url.path, '/api/health');
    expect(b.currentUser, isNull);
    await Future<void>.delayed(Duration.zero);
    expect(store.current, isNull);
  });

  group('minimum client version (ADR-0029)', () {
    test('sends the app version with every request', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(200, {'token': _token(), 'record': _record()}),
        clientVersion: '0.7.0',
      );
      await b.signIn(email: 'ann@example.test', password: 'pw');
      expect(requests, isNotEmpty);
      for (final r in requests) {
        expect(r.headers['X-Setding-Version'], '0.7.0');
      }
    });

    test('sends no version header without a version', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(200, {'token': _token(), 'record': _record()}),
      );
      await b.signIn(email: 'ann@example.test', password: 'pw');
      expect(requests.single.headers.containsKey('X-Setding-Version'), false);
    });

    test('HTTP 426 means the app must be updated', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(426, {
          'status': 426,
          'message': 'Please update setDING.',
          'data': {'minClientVersion': '1.0.0'},
        }),
      );
      await expectLater(
        b.signIn(email: 'ann@example.test', password: 'pw'),
        throwsA(
          isA<BackendException>().having(
            (e) => e.kind,
            'kind',
            BackendErrorKind.updateRequired,
          ),
        ),
      );
    });

    test('keeps the session when the refresh is refused with 426', () async {
      final store = MemorySessionStore(_storedSession());
      final b = backend(store, (r) async => _json(426, {'status': 426}));
      await b.refreshSession();
      expect(b.currentUser, isNotNull);
      expect(store.current, isNotNull);
    });

    test('reads the minimum version from the server config', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(200, {
          'registration': 'invite_only',
          'emailVerification': 'off',
          'minClientVersion': '1.2.0',
          'latestClientVersion': '1.4.0',
        }),
      );
      final config = await b.fetchServerConfig();
      expect(config.minClientVersion, '1.2.0');
      expect(config.latestClientVersion, '1.4.0');
      expect(config.inviteOnly, isTrue);
    });

    test('reads the operator contact (ADR-0079)', () async {
      Future<ServerConfig> config(Map<String, Object?> json) => backend(
        MemorySessionStore(),
        (r) async => _json(200, json),
      ).fetchServerConfig();

      final closed = await config({
        'registration': 'invite_only',
        'operatorContact': ' orgs@example.test ',
      });
      expect(closed.operatorContact, 'orgs@example.test');
      expect(closed.canRequestOrganization, isTrue);
      expect(closed.sendsOrganizationRequests, isFalse);

      // Stage 2: the server takes the request itself.
      final server = await config({
        'registration': 'invite_only',
        'operatorContact': 'orgs@example.test',
        'organizationRequests': true,
      });
      expect(server.sendsOrganizationRequests, isTrue);
      // Never without somebody to ask, and only a real true.
      for (final json in [
        {'registration': 'invite_only', 'organizationRequests': true},
        {
          'registration': 'open',
          'operatorContact': 'orgs@example.test',
          'organizationRequests': true,
        },
        {
          'registration': 'invite_only',
          'operatorContact': 'orgs@example.test',
          'organizationRequests': 'yes',
        },
      ]) {
        expect((await config(json)).sendsOrganizationRequests, isFalse);
      }

      // An older server, or none set.
      final none = await config({'registration': 'invite_only'});
      expect(none.operatorContact, isNull);
      expect(none.canRequestOrganization, isFalse);
      for (final value in ['', '  ', 7]) {
        final odd = await config({
          'registration': 'invite_only',
          'operatorContact': value,
        });
        expect(odd.operatorContact, isNull);
      }

      // Never on an open server or with an unknown mode.
      for (final mode in ['open', 'other']) {
        final other = await config({
          'registration': mode,
          'operatorContact': 'orgs@example.test',
        });
        expect(other.canRequestOrganization, isFalse);
      }
    });

    test('reads the maximum size of an attachment (#2218)', () async {
      const mb = 1024 * 1024;
      for (final (json, bytes) in [
        ({'maxAttachmentBytes': 7 * mb}, 7 * mb),
        // Never more than the app reads of a file.
        ({'maxAttachmentBytes': 50 * mb}, 20 * mb),
        // A server from before the setting takes 1 MB.
        (<String, Object?>{}, mb),
        ({'maxAttachmentBytes': 'lots'}, mb),
        ({'maxAttachmentBytes': 0}, mb),
      ]) {
        final b = backend(MemorySessionStore(), (r) async => _json(200, json));
        final config = await b.fetchServerConfig();
        expect(config.maxAttachmentBytes, bytes, reason: '$json');
      }
    });

    test('an older server reports no minimum', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(200, {'registration': 'open'}),
      );
      final config = await b.fetchServerConfig();
      expect(config.minClientVersion, isNull);
      expect(config.latestClientVersion, isNull);
      expect(config.openRegistration, isTrue);
    });

    test('an unrecognised registration mode is unknown, not open', () async {
      final b = backend(MemorySessionStore(), (r) async => _json(200, {}));
      final config = await b.fetchServerConfig();
      expect(config.registration, RegistrationMode.unknown);
      expect(config.openRegistration, isFalse);
      expect(config.inviteOnly, isFalse);
    });
  });

  test('ignores a session stored for another server', () async {
    final b = backend(
      MemorySessionStore(_storedSession(server: 'https://other.test')),
      (r) async => _json(500, {}),
    );
    expect(b.currentUser, isNull);
  });

  test('ignores a corrupt stored session', () async {
    final b = backend(
      MemorySessionStore('not json'),
      (r) async => _json(500, {}),
    );
    expect(b.currentUser, isNull);
  });

  test('refreshes the session when online', () async {
    final store = MemorySessionStore(_storedSession());
    final b = backend(
      store,
      (r) async =>
          _json(200, {'token': _token(), 'record': _record(name: 'Ann B.')}),
    );
    await b.refreshSession();
    expect(requests.single.url.path, '/api/collections/users/auth-refresh');
    expect(b.currentUser?.name, 'Ann B.');
    expect(store.current, contains('Ann B.'));
  });

  // ADR-0070: the storage of an organization, for those who may upload PDFs.
  test('reads the storage of an organization; 404 is none', () async {
    final store = MemorySessionStore(_storedSession());
    var status = 200;
    final b = backend(
      store,
      (r) async => status == 200
          ? _json(200, {
              'used_bytes': 3000,
              'limit_bytes': 26214400,
              'live_bytes': 1000,
              'trash_bytes': 2000,
            })
          : _json(404, {'message': 'not found', 'status': 404}),
    );
    final s = await b.fetchOrgStorage('o1');
    expect(requests.single.url.path, '/api/setding/organizations/o1/storage');
    expect(
      s,
      const OrgStorage(
        usedBytes: 3000,
        limitBytes: 26214400,
        liveBytes: 1000,
        trashBytes: 2000,
      ),
    );
    status = 404;
    expect(await b.fetchOrgStorage('o1'), isNull);
  });

  // ADR-0070: a single deleted attachment purged from the trash.
  test('a purged attachment sends purged; others do not', () async {
    final store = MemorySessionStore(_storedSession());
    final b = backend(
      store,
      (r) async => _json(200, {
        'id': 'a1',
        'collectionId': 'c',
        'collectionName': 'attachments',
        'organization': 'o1',
        'song': 's1',
        'name': 'Horns',
        'file': '',
        'revision': 9,
        'deleted': true,
        'purged': true,
      }),
    );
    RemoteAttachment attachment({required bool purged}) => RemoteAttachment(
      id: 'a1',
      organizationId: 'o1',
      songId: 's1',
      name: 'Horns',
      deleted: true,
      deletedAt: DateTime.utc(2026, 11, 28),
      purged: purged,
    );
    await b.pushAttachment(attachment(purged: true), create: false);
    expect(jsonDecode(requests.last.body), containsPair('purged', true));
    await b.pushAttachment(attachment(purged: false), create: false);
    expect(jsonDecode(requests.last.body), isNot(contains('purged')));
  });

  // An image was uploaded as `<id>.pdf`, so other devices took it for a PDF
  // and `{image}` did not find it (#1227).
  test('a new file is uploaded under its name and media type', () async {
    final b = backend(
      MemorySessionStore(_storedSession()),
      (r) async => _json(200, {
        'id': 'a1',
        'collectionId': 'c',
        'collectionName': 'attachments',
        'organization': 'o1',
        'song': 's1',
        'name': 'logo.svg',
        'file': 'a1_x7k.svg',
        'revision': 1,
      }),
    );
    final stored = await b.pushAttachment(
      const RemoteAttachment(
        id: 'a1',
        organizationId: 'o1',
        songId: 's1',
        name: 'logo.svg',
        file: 'a1.svg',
      ),
      create: true,
      bytes: utf8.encode('<svg/>'),
    );
    expect(stored.file, 'a1_x7k.svg');
    final body = latin1.decode(requests.last.bodyBytes);
    expect(body, contains('filename="a1.svg"'));
    expect(body, contains('content-type: image/svg+xml'));

    // Without a local name (older callers): a PDF, as before.
    await b.pushAttachment(
      const RemoteAttachment(
        id: 'a2',
        organizationId: 'o1',
        songId: 's1',
        name: 'Score',
      ),
      create: true,
      bytes: utf8.encode('%PDF-1.4'),
    );
    final pdf = latin1.decode(requests.last.bodyBytes);
    expect(pdf, contains('filename="a2.pdf"'));
    expect(pdf, contains('content-type: application/pdf'));
  });

  test('clears a session the server rejects', () async {
    final store = MemorySessionStore(_storedSession());
    final b = backend(
      store,
      (r) async => _json(401, {
        'status': 401,
        'message': 'invalid',
        'data': <String, dynamic>{},
      }),
    );
    await b.refreshSession();
    expect(b.currentUser, isNull);
    await Future<void>.delayed(Duration.zero);
    expect(store.current, isNull);
  });

  test('does not call the server to refresh without a session', () async {
    final b = backend(MemorySessionStore(), (r) async => _json(500, {}));
    await b.refreshSession();
    expect(requests, isEmpty);
  });

  test('signs out and deletes the stored session', () async {
    final store = MemorySessionStore(_storedSession());
    final b = backend(store, (r) async => _json(500, {}));
    await b.signOut();
    expect(b.currentUser, isNull);
    await Future<void>.delayed(Duration.zero);
    expect(store.current, isNull);
  });

  group('errors', () {
    Future<BackendErrorKind> kindOf(Future<Object?> Function() call) async {
      try {
        await call();
      } on BackendException catch (e) {
        return e.kind;
      }
      fail('no BackendException');
    }

    test('wrong credentials', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(400, {
          'status': 400,
          'message': 'Failed to authenticate.',
          'data': <String, dynamic>{},
        }),
      );
      expect(
        await kindOf(() => b.signIn(email: 'a@b.test', password: 'x')),
        BackendErrorKind.invalidCredentials,
      );
      expect(b.currentUser, isNull);
    });

    test('no connection', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => throw const SocketException('offline'),
      );
      expect(
        await kindOf(() => b.signIn(email: 'a@b.test', password: 'x')),
        BackendErrorKind.network,
      );
    });

    Future<BackendErrorKind> signUpFails(Map<String, Object> data) {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(400, {
          'status': 400,
          'message': 'Failed to create record.',
          'data': data,
        }),
      );
      return kindOf(
        () => b.signUp(
          email: 'a@b.test',
          password: 'password',
          name: const PersonName(
            firstName: 'A',
            lastName: 'Test',
            nickname: 'A',
          ),
        ),
      );
    }

    test('email taken', () async {
      expect(
        await signUpFails({
          'email': {'code': 'validation_not_unique', 'message': 'taken'},
        }),
        BackendErrorKind.emailTaken,
      );
    });

    test('invalid email', () async {
      expect(
        await signUpFails({
          'email': {'code': 'validation_is_email', 'message': 'invalid'},
        }),
        BackendErrorKind.invalidEmail,
      );
    });

    test('weak password', () async {
      expect(
        await signUpFails({
          'password': {
            'code': 'validation_min_text_constraint',
            'message': 'x',
          },
        }),
        BackendErrorKind.weakPassword,
      );
    });

    test('other server errors', () async {
      expect(await signUpFails({}), BackendErrorKind.server);
    });

    // Regression test for #1335: Zscaler blocked a "newly registered
    // domain" with its own 403 page, and the app said "Not allowed, or the
    // band no longer exists."
    test(
      'a 4xx page of a proxy is a foreign response, not a refusal',
      () async {
        for (final status in [400, 401, 403, 404]) {
          final b = backend(
            MemorySessionStore(),
            (r) async => http.Response(
              '<html><body>Access denied by your organization</body></html>',
              status,
              headers: {'content-type': 'text/html'},
            ),
          );
          try {
            await b.signIn(email: 'a@b.test', password: 'x');
            fail('no BackendException');
          } on BackendException catch (e) {
            expect(e.kind, BackendErrorKind.foreignResponse, reason: '$status');
            expect(e.statusCode, status);
            // Sync keeps the change and sends it again later (#1225).
            expect(e.refused, isFalse, reason: '$status');
          }
        }
      },
    );

    test('a refusal of PocketBase itself stays one', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(403, {
          'status': 403,
          'message': 'The request is not allowed.',
          'data': <String, dynamic>{},
        }),
      );
      expect(
        await kindOf(() => b.signIn(email: 'a@b.test', password: 'x')),
        BackendErrorKind.notAllowed,
      );
    });
  });

  test('signs up with first and last name and signs in', () async {
    final b = backend(MemorySessionStore(), (r) async {
      if (r.url.path.endsWith('/records')) return _json(200, _record());
      return _json(200, {'token': _token(), 'record': _record()});
    });
    final user = await b.signUp(
      email: 'ann@example.test',
      password: 'password',
      name: const PersonName(firstName: ' Ann ', lastName: ' Muster '),
    );
    expect(user.name, 'Ann');
    final body = jsonDecode(requests.first.body) as Map<String, dynamic>;
    // The server derives `name` (ADR-0062).
    expect(body.containsKey('name'), isFalse);
    expect(body['first_name'], 'Ann');
    expect(body['last_name'], 'Muster');
    expect(body['nickname'], '');
    expect(body['passwordConfirm'], 'password');
    expect(requests.last.url.path, '/api/collections/users/auth-with-password');
  });

  test('downloads share one file token and stream to the target', () async {
    final store = MemorySessionStore(_storedSession());
    final b = backend(store, (r) async {
      if (r.url.path == '/api/files/token') return _json(200, {'token': 'ft'});
      if (r.url.path == '/api/files/attachments/a1/one.pdf') {
        return http.Response.bytes([1, 2, 3], 200);
      }
      return _json(404, {'message': 'not found'});
    });
    RemoteAttachment attachment(String id, String file) => RemoteAttachment(
      id: id,
      organizationId: 'o1',
      songId: 's1',
      name: id,
      file: file,
    );

    final downloads = b.openDownloads();
    final one = StreamController<List<int>>();
    final received = one.stream.expand((chunk) => chunk).toList();
    await downloads.download(attachment('a1', 'one.pdf'), one.sink);
    await one.close();
    expect(await received, [1, 2, 3]);
    await expectLater(
      downloads.download(
        attachment('a2', 'two.pdf'),
        StreamController<List<int>>().sink,
      ),
      throwsA(
        isA<BackendException>().having(
          (e) => e.kind,
          'kind',
          BackendErrorKind.notAllowed,
        ),
      ),
    );
    downloads.close();
    expect(
      requests.where((r) => r.url.path == '/api/files/token'),
      hasLength(1),
    );
    expect(
      requests.where((r) => r.url.path.startsWith('/api/files/attachments')),
      everyElement(
        predicate<http.Request>((r) => r.url.queryParameters['token'] == 'ft'),
      ),
    );
  });

  group('requests for an organization (ADR-0079)', () {
    const route = '/api/setding/organization-requests';
    const pending = {
      'request': {
        'id': 'r1',
        'name': 'Music School',
        'note': 'Three bands',
        'requestedAt': '2027-03-14 09:00:00.000Z',
      },
    };

    test('an account asks as itself', () async {
      final b = backend(
        MemorySessionStore(_storedSession()),
        (r) async => _json(200, pending),
      );
      final request = await b.requestOrganization(
        name: 'Music School',
        note: 'Three bands',
        locale: 'de',
        requesterName: 'Ignored',
        email: 'ignored@example.test',
      );
      expect(request!.id, 'r1');
      expect(request.name, 'Music School');
      expect(request.note, 'Three bands');
      expect(request.requestedAt, DateTime.utc(2027, 3, 14, 9));
      final sent = requests.single;
      expect(sent.method, 'POST');
      expect(sent.url.path, route);
      expect(sent.headers['authorization'], isNotEmpty);
      expect(jsonDecode(sent.body), {
        'name': 'Music School',
        'note': 'Three bands',
        'locale': 'de',
      });
    });

    test('a person without an account gives name and address', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => http.Response('', 204),
      );
      final request = await b.requestOrganization(
        name: 'Choir',
        locale: 'en',
        requesterName: 'Cleo Graf',
        email: 'cleo@example.test',
      );
      expect(request, isNull);
      expect(requests.single.headers.containsKey('authorization'), isFalse);
      expect(jsonDecode(requests.single.body), {
        'name': 'Choir',
        'note': '',
        'locale': 'en',
        'requesterName': 'Cleo Graf',
        'email': 'cleo@example.test',
      });
    });

    for (final (status, code, kind) in [
      (409, 'pending_exists', BackendErrorKind.orgRequestPending),
      (409, 'requests_full', BackendErrorKind.orgRequestsFull),
      (503, 'mail_failed', BackendErrorKind.orgRequestNotSent),
    ]) {
      test('the refusal $code is its own error', () async {
        http.Response refuse() => _json(status, {
          'status': status,
          'message': 'Refused.',
          'data': {
            'name': {'code': code, 'message': 'Refused.'},
          },
        });
        for (final store in [
          MemorySessionStore(_storedSession()),
          MemorySessionStore(),
        ]) {
          final b = backend(store, (r) async => refuse());
          await expectLater(
            b.requestOrganization(name: 'X', locale: 'en'),
            throwsA(
              isA<BackendException>().having((e) => e.kind, 'kind', kind),
            ),
          );
        }
      });
    }

    test('a server that takes no requests refuses', () async {
      final b = backend(
        MemorySessionStore(),
        (r) async => _json(404, {
          'status': 404,
          'message': 'This server takes no requests for organizations.',
          'data': <String, dynamic>{},
        }),
      );
      await expectLater(
        b.requestOrganization(name: 'X', locale: 'en'),
        throwsA(
          isA<BackendException>().having(
            (e) => e.kind,
            'kind',
            BackendErrorKind.notAllowed,
          ),
        ),
      );
    });

    test('reads and withdraws the own open request', () async {
      final b = backend(
        MemorySessionStore(_storedSession()),
        (r) async =>
            r.method == 'DELETE' ? http.Response('', 204) : _json(200, pending),
      );
      expect((await b.fetchOrganizationRequest())!.name, 'Music School');
      expect(requests.single.method, 'GET');
      expect(requests.single.url.path, '$route/mine');
      await b.withdrawOrganizationRequest();
      expect(requests.last.method, 'DELETE');
      expect(requests.last.url.path, '$route/mine');

      final none = backend(
        MemorySessionStore(_storedSession()),
        (r) async => _json(200, {'request': null}),
      );
      expect(await none.fetchOrganizationRequest(), isNull);
    });

    test('only a signed-in account has a request of its own', () async {
      final b = backend(MemorySessionStore(), (r) async => _json(200, pending));
      for (final call in [
        b.fetchOrganizationRequest,
        b.withdrawOrganizationRequest,
      ]) {
        await expectLater(
          call(),
          throwsA(
            isA<BackendException>().having(
              (e) => e.kind,
              'kind',
              BackendErrorKind.signedOut,
            ),
          ),
        );
      }
      expect(requests, isEmpty);
    });
  });

  group('rate limits (HTTP 429)', () {
    http.Response tooMany() => _json(429, {
      'status': 429,
      'message': 'Too Many Requests.',
      'data': <String, dynamic>{},
    });
    const song = RemoteSong(
      id: 's1',
      organizationId: 'o1',
      title: 'T',
      chordpro: '',
      revision: 0,
    );
    Map<String, Object> songRecord() => {
      'id': 's1',
      'collectionId': 'songs',
      'collectionName': 'songs',
      'organization': 'o1',
      'title': 'T',
      'chordpro': '',
      'revision': 7,
      'deleted': false,
    };

    test('signed-in requests are retried after a wait', () async {
      var rejected = 0;
      final b = backend(MemorySessionStore(_storedSession()), (r) async {
        if (rejected < 2) {
          rejected++;
          return tooMany();
        }
        return _json(200, songRecord());
      });
      final pushed = await b.pushSong(song, create: true);
      expect(pushed.revision, 7);
      expect(requests, hasLength(3));
      expect(requests.map((r) => r.method), everyElement('POST'));
    });

    test('pulls are retried as well', () async {
      var rejected = false;
      final b = backend(MemorySessionStore(_storedSession()), (r) async {
        if (!rejected) {
          rejected = true;
          return tooMany();
        }
        return _json(200, {
          'page': 1,
          'perPage': 500,
          'totalItems': 1,
          'totalPages': 1,
          'items': [songRecord()],
        });
      });
      final songs = await b.pullSongs('o1', 0);
      expect(songs.single.id, 's1');
      expect(requests, hasLength(2));
    });

    test('a request still rejected after the last wait fails', () async {
      final b = backend(
        MemorySessionStore(_storedSession()),
        (r) async => tooMany(),
      );
      await expectLater(
        b.pushSong(song, create: true),
        throwsA(
          isA<BackendException>()
              .having((e) => e.kind, 'kind', BackendErrorKind.rateLimited)
              .having((e) => e.refused, 'refused', isFalse),
        ),
      );
      // The first attempt and one retry per wait.
      expect(requests, hasLength(3));
    });

    test('waits as long as configured between the attempts', () async {
      final times = <DateTime>[];
      final b = backend(MemorySessionStore(_storedSession()), (r) async {
        times.add(DateTime.now());
        return times.length < 2 ? tooMany() : _json(200, songRecord());
      }, rateLimitBackoff: const [Duration(milliseconds: 200)]);
      await b.pushSong(song, create: true);
      expect(
        times[1].difference(times[0]),
        greaterThanOrEqualTo(const Duration(milliseconds: 200)),
      );
    });

    test('the default waits outlast the default limits', () {
      final total = PocketBaseBackend.defaultRateLimitBackoff.fold(
        Duration.zero,
        (a, b) => a + b,
      );
      // PocketBase's longest default window is 10 s (`/api/`).
      expect(total, greaterThan(const Duration(seconds: 10)));
    });

    test('signing in is not retried and says the attempts were too many '
        '(#1324)', () async {
      final b = backend(MemorySessionStore(), (r) async => tooMany());
      await expectLater(
        b.signIn(email: 'a@b.test', password: 'x'),
        throwsA(
          isA<BackendException>().having(
            (e) => e.kind,
            'kind',
            BackendErrorKind.rateLimited,
          ),
        ),
      );
      expect(requests, hasLength(1));
    });

    test('attachment downloads are retried', () async {
      var rejected = false;
      final b = backend(MemorySessionStore(_storedSession()), (r) async {
        if (r.url.path == '/api/files/token') {
          return _json(200, {'token': 'ft'});
        }
        if (!rejected) {
          rejected = true;
          return tooMany();
        }
        return http.Response.bytes([4, 5], 200);
      });
      final downloads = b.openDownloads();
      final target = StreamController<List<int>>();
      final received = target.stream.expand((chunk) => chunk).toList();
      await downloads.download(
        const RemoteAttachment(
          id: 'a1',
          organizationId: 'o1',
          songId: 's1',
          name: 'a1',
          file: 'one.pdf',
        ),
        target.sink,
      );
      await target.close();
      downloads.close();
      expect(await received, [4, 5]);
      expect(
        requests.where((r) => r.url.path.startsWith('/api/files/attachments')),
        hasLength(2),
      );
    });
  });

  group('errors of signed-in requests', () {
    Matcher kind(BackendErrorKind k) =>
        throwsA(isA<BackendException>().having((e) => e.kind, 'kind', k));
    const song = RemoteSong(
      id: 's1',
      organizationId: 'o1',
      title: 'T',
      chordpro: '',
      revision: 3,
    );

    test('signed out: no request', () async {
      final b = backend(MemorySessionStore(), (r) async => _json(200, {}));
      await expectLater(
        b.pushSong(song, create: false),
        kind(BackendErrorKind.signedOut),
      );
      await expectLater(b.pullSets('b1', 0), kind(BackendErrorKind.signedOut));
      expect(requests, isEmpty);
    });

    test('a changed song is a conflict, other errors are mapped', () async {
      var status = 409;
      final b = backend(
        MemorySessionStore(_storedSession()),
        (r) async =>
            _json(status, {'message': 'x', 'data': <String, dynamic>{}}),
      );
      await expectLater(
        b.pushSong(song, create: false),
        kind(BackendErrorKind.conflict),
      );
      status = 403;
      await expectLater(
        b.pushSong(song, create: false),
        kind(BackendErrorKind.notAllowed),
      );
      await expectLater(b.pullSets('b1', 0), kind(BackendErrorKind.notAllowed));
    });

    test('a revoked invitation is reported as such', () async {
      final b = backend(
        MemorySessionStore(_storedSession()),
        (r) async => _json(410, {
          'message': 'gone',
          'data': {
            'token': {'code': 'revoked', 'message': 'revoked'},
          },
        }),
      );
      await expectLater(
        b.redeemInvite('A' * 32),
        kind(BackendErrorKind.inviteRevoked),
      );
    });
  });

  // A refused request is not sent again by itself; a server error or a rate
  // limit may go away (#1225).
  group('refused requests (#1225)', () {
    const attachment = RemoteAttachment(
      id: 'a1',
      organizationId: 'o1',
      songId: 's1',
      name: 'Score',
      sizeBytes: 3,
    );
    Future<BackendException> pushFails(int status, Object body) async {
      final b = backend(
        MemorySessionStore(_storedSession()),
        (r) async => _json(status, body),
        rateLimitBackoff: const [],
      );
      try {
        await b.pushAttachment(attachment, create: true, bytes: [1, 2, 3]);
      } on BackendException catch (e) {
        return e;
      }
      fail('no error');
    }

    test('a validation error is refused, with the code of its field', () async {
      final e = await pushFails(400, {
        'status': 400,
        'message': 'Failed to create record.',
        'data': {
          'file': {
            'code': 'validation_file_size_limit',
            'message': 'Too large.',
          },
        },
      });
      expect(e.kind, BackendErrorKind.server);
      expect(e.statusCode, 400);
      expect(e.refused, isTrue);
      expect(e.fieldCode('file'), 'validation_file_size_limit');
      expect(e.fieldCode('name'), isNull);
    });

    test('no permission is refused', () async {
      final e = await pushFails(403, {'status': 403, 'message': 'Forbidden'});
      expect(e.kind, BackendErrorKind.notAllowed);
      expect(e.refused, isTrue);
    });

    test('a server error and a rate limit are not refused', () async {
      for (final status in [500, 503, 429]) {
        final e = await pushFails(status, {'status': status, 'message': 'x'});
        expect(
          e.kind,
          status == 429
              ? BackendErrorKind.rateLimited
              : BackendErrorKind.server,
          reason: '$status',
        );
        expect(e.refused, isFalse, reason: '$status');
      }
    });

    test('an update needed and no network are not refused', () async {
      expect(
        (await pushFails(426, {'status': 426, 'message': 'x'})).refused,
        isFalse,
      );
      expect(const BackendException(BackendErrorKind.network).refused, isFalse);
      expect(
        const BackendException(BackendErrorKind.signedOut).refused,
        isFalse,
      );
    });
  });

  // Regression test for #2031: the pull paged by offset, so a record saved
  // between two pages moved to the end and the next one was never read.
  test('a pull of several pages misses no record when one is saved '
      'meanwhile', () async {
    // Contacts by ID with their revision, as the server lists them.
    final revisions = {
      for (var i = 1; i <= 1200; i++) 'c${i.toString().padLeft(4, '0')}': i,
    };
    var saved = false;
    final b = backend(MemorySessionStore(_storedSession()), (r) async {
      final q = r.url.queryParameters;
      final since = int.parse(
        RegExp(r'revision > (\d+)').firstMatch(q['filter']!)!.group(1)!,
      );
      final perPage = int.parse(q['perPage']!);
      final page = int.parse(q['page'] ?? '1');
      final rows = [
        for (final e in revisions.entries)
          if (e.value > since) e,
      ]..sort((a, b) => a.value.compareTo(b.value));
      final items = rows.skip((page - 1) * perPage).take(perPage).toList();
      // Another device saves the first contact after the first page.
      if (!saved) {
        saved = true;
        revisions['c0001'] = 5000;
      }
      return _json(200, {
        'page': page,
        'perPage': perPage,
        'totalItems': q['skipTotal'] == '1' ? -1 : rows.length,
        'totalPages': q['skipTotal'] == '1'
            ? -1
            : (rows.length / perPage).ceil(),
        'items': [
          for (final e in items)
            {
              'id': e.key,
              'collectionId': 'contacts',
              'collectionName': 'contacts',
              'organization': 'o1',
              'first_name': e.key,
              'revision': e.value,
            },
        ],
      });
    });

    final pulled = await b.pullContacts('o1', 0);
    expect({for (final c in pulled) c.id}, revisions.keys.toSet());
    // Oldest first, each record once, in its newest version.
    expect(pulled, hasLength(1200));
    expect(pulled.last.id, 'c0001');
    expect(pulled.last.revision, 5000);
    final order = [for (final c in pulled) c.revision];
    expect(order, [...order]..sort());
    expect(requests.length, greaterThan(1));
  });
}
