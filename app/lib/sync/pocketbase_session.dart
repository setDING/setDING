/// The session part of [PocketBaseBackend]: the PocketBase client, the
/// account (ADR-0062) and how requests are sent (rate limits, errors).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' show min;

import 'package:flutter/foundation.dart' show protected, visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';

import '../data/attachment_storage.dart' show maxAttachmentBytes;
import '../platform/http_client.dart';
import '../util/log.dart';
import 'pocketbase_backend.dart';
import 'pocketbase_errors.dart';
import 'session_store.dart';
import 'sync_backend.dart';

const _log = Log('backend');

/// The PocketBase client with the signed-in account and the request
/// helpers the rest of [PocketBaseBackend] builds on.
abstract class PocketBaseSession implements SyncBackend {
  PocketBaseSession({
    required this.serverUrl,
    required SessionStore store,
    http.Client Function()? httpClientFactory,
    this.rateLimitBackoff = PocketBaseBackend.defaultRateLimitBackoff,
    this.clientVersion,
  }) : _store = store,
       clientFactory = _versioned(
         httpClientFactory ?? createHttpClient,
         clientVersion,
       ) {
    pb = _newClient(
      AsyncAuthStore(
        save: (data) => _store.write(_stored(data)),
        clear: _store.delete,
      ),
    );
    // Only now, not as the store's initial data: the SDK clears an expired
    // session when it creates the client, also while offline (#2052).
    if (_session(store.current) case (final token, final record)) {
      pb.authStore.save(token, record);
    }
    _subscription = pb.authStore.onChange.listen(
      (_) => _changes.add(currentUser),
    );
  }

  static const _users = 'users';

  /// One wait per retry after HTTP 429; empty: no retries.
  final List<Duration> rateLimitBackoff;

  /// The app version sent with every request (ADR-0029), so the server can
  /// refuse outdated clients; null sends none (the server assumes 0.0.0).
  final String? clientVersion;

  static http.Client Function() _versioned(
    http.Client Function() factory,
    String? version,
  ) => version == null ? factory : () => _VersionClient(factory(), version);

  @override
  final String serverUrl;

  final SessionStore _store;

  /// Creates the HTTP clients of the requests (with the app version).
  @protected
  final http.Client Function() clientFactory;

  /// The PocketBase client with the stored session.
  @protected
  late final PocketBase pb;

  late final StreamSubscription<AuthStoreEvent> _subscription;
  final _changes = StreamController<AuthUser?>.broadcast();

  /// A client that leaves the session alone: the SDK would drop an expired
  /// token before every request, also while offline, and refresh the token by
  /// itself before it expires; [refreshSession] decides instead
  /// (offline-first, ADR-0001, ADR-0016).
  PocketBase _newClient([AuthStore? authStore]) =>
      PocketBase(
          serverUrl,
          authStore: authStore,
          httpClientFactory: clientFactory,
        )
        ..autoClearAuthStore(false)
        ..autoAuthRefresh(false);

  /// The stored auth data, if it belongs to [serverUrl].
  static String? _sessionFor(String? stored, String serverUrl) {
    if (stored == null || stored.isEmpty) return null;
    try {
      final data = jsonDecode(stored) as Map<String, dynamic>;
      if (data['server'] != serverUrl) return null;
      return data['auth'] as String?;
    } on FormatException {
      return null;
    }
  }

  /// The stored form of the SDK's auth [data]: with the server it belongs
  /// to.
  String _stored(String data) =>
      jsonEncode({'server': serverUrl, 'auth': data});

  /// The SDK's auth data of [token] and [record], as its `AsyncAuthStore`
  /// encodes them.
  static String _authData(String token, RecordModel? record) =>
      jsonEncode({'token': token, 'model': record});

  /// Token and user record of a stored session of this server, or null.
  (String, RecordModel)? _session(String? stored) {
    final data = _sessionFor(stored, serverUrl);
    if (data == null || data.isEmpty) return null;
    try {
      final decoded = jsonDecode(data);
      if (decoded
          case {
            'token': final String token,
            'model': final Map<String, dynamic> model,
          }
          when token.isNotEmpty) {
        return (token, RecordModel.fromJson(model));
      }
    } on FormatException {
      // An unreadable session is no session.
    }
    return null;
  }

  @override
  AuthUser? get currentUser {
    final record = pb.authStore.record;
    if (pb.authStore.token.isEmpty || record == null) return null;
    return _user(record);
  }

  static AuthUser _user(RecordModel record) {
    String? known(String field) =>
        record.data.containsKey(field) ? record.getStringValue(field) : null;
    return AuthUser(
      id: record.id,
      email: record.getStringValue('email'),
      name: record.getStringValue('name'),
      // Older servers have no such fields (ADR-0062).
      firstName: known('first_name'),
      lastName: known('last_name'),
      nickname: record.getStringValue('nickname'),
    );
  }

  @override
  Stream<AuthUser?> get userChanges => _changes.stream;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final previous = currentUser;
    try {
      if (previous == null) {
        await pb.collection(_users).authWithPassword(email.trim(), password);
      } else {
        // A further account (ADR-0078): signed in on a client of its own,
        // so a wrong password leaves the signed-in account as it is, and
        // that account stays remembered.
        final fresh = await _newClient()
            .collection(_users)
            .authWithPassword(email.trim(), password);
        if (fresh.record.id != previous.id) await _park();
        pb.authStore.save(fresh.token, fresh.record);
      }
    } on ClientException catch (e) {
      throw backendExceptionFrom(e, credentials: true);
    }
    // Signed in with the password: no longer only remembered.
    await _store.forget(currentUser!.id);
    return currentUser!;
  }

  /// Keeps the session of the signed-in account as a remembered one.
  Future<void> _park() async {
    final user = currentUser;
    if (user == null) return;
    await _store.remember(
      user.id,
      _stored(_authData(pb.authStore.token, pb.authStore.record)),
    );
  }

  @override
  List<AuthUser> get rememberedAccounts {
    final active = currentUser?.id;
    final accounts = [
      for (final entry in _store.remembered.entries)
        if (entry.key != active)
          if (_session(entry.value) case (_, final record)) _user(record),
    ];
    return accounts..sort(
      (a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    );
  }

  @override
  Future<void> switchAccount(String userId) async {
    if (userId == currentUser?.id) return;
    final session = _session(_store.remembered[userId]);
    if (session == null) {
      throw const BackendException(BackendErrorKind.signedOut);
    }
    await _park();
    await _store.forget(userId);
    pb.authStore.save(session.$1, session.$2);
  }

  @override
  Future<void> forgetAccount(String userId) async {
    await _store.forget(userId);
    _changes.add(currentUser);
  }

  @override
  Future<void> signOutAll() async {
    for (final id in _store.remembered.keys.toList()) {
      await _store.forget(id);
    }
    pb.authStore.clear();
  }

  /// Refreshes the sessions of the remembered accounts (ADR-0078), so an
  /// account that is used rarely does not expire while the device is used.
  /// A session the server rejects is forgotten; network errors change
  /// nothing.
  Future<void> _refreshRemembered() async {
    var forgotten = false;
    for (final entry in _store.remembered.entries.toList()) {
      final session = _session(entry.value);
      // A session of another server: not of this backend.
      if (session == null) continue;
      final client = _clientOf(session.$1, session.$2);
      // Not when the account was removed or became the signed-in one while
      // the request ran (#1810).
      bool unchanged() => _store.remembered[entry.key] == entry.value;
      try {
        if (client.authStore.isValid) {
          await client.collection(_users).authRefresh();
          if (!unchanged()) continue;
          await _store.remember(
            entry.key,
            _stored(_authData(client.authStore.token, client.authStore.record)),
          );
        } else {
          await client.health.check();
          if (!unchanged()) continue;
          await _store.forget(entry.key);
          forgotten = true;
        }
      } on ClientException catch (e) {
        if (e.statusCode == 401 || e.statusCode == 403 || e.statusCode == 404) {
          if (!unchanged()) continue;
          await _store.forget(entry.key);
          forgotten = true;
        } else {
          _log.warning(
            'Refresh of a remembered session failed: ${e.statusCode} '
            '${e.response}',
          );
        }
      }
    }
    if (forgotten) _changes.add(currentUser);
  }

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required PersonName name,
    String? invite,
  }) async {
    try {
      await pb
          .collection(_users)
          .create(
            body: {
              'email': email.trim(),
              'password': password,
              'passwordConfirm': password,
              ..._names(name),
              'invite': ?invite,
            },
          );
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
    return signIn(email: email, password: password);
  }

  /// The name fields of the `users` collection (ADR-0062).
  static Map<String, String> _names(PersonName name) => {
    'first_name': name.firstName.trim(),
    'last_name': name.lastName.trim(),
    'nickname': name.nickname.trim(),
  };

  @override
  Future<void> requestPasswordReset(String email) async {
    try {
      await pb.collection(_users).requestPasswordReset(email.trim());
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
  }

  @override
  Future<void> requestVerification(String email) async {
    try {
      await pb.collection(_users).requestVerification(email.trim());
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
  }

  @override
  Future<ServerConfig> fetchServerConfig() async {
    final data = await sendPublic('/api/setding/config');
    return ServerConfig(
      registration: switch (data['registration']) {
        'open' => RegistrationMode.open,
        'invite_only' => RegistrationMode.inviteOnly,
        _ => RegistrationMode.unknown,
      },
      emailVerification: data['emailVerification'] == 'required',
      minClientVersion: data['minClientVersion'] as String?,
      latestClientVersion: data['latestClientVersion'] as String?,
      serverVersion: data['serverVersion'] as String?,
      linkBase: data['linkBase'] as String?,
      organizationRequests: data['organizationRequests'] == true,
      maxAttachmentBytes: switch (data['maxAttachmentBytes']) {
        // Never more than the app reads of a file.
        final num bytes when bytes > 0 => min(
          bytes.toInt(),
          maxAttachmentBytes,
        ),
        // A server from before the setting (#2218) takes 1 MB.
        _ => 1024 * 1024,
      },
      operatorContact: switch (data['operatorContact']) {
        final String address when address.trim().isNotEmpty => address.trim(),
        _ => null,
      },
    );
  }

  @override
  Future<void> refreshSession() async {
    await _refreshActive();
    await _refreshRemembered();
  }

  /// Refreshes the session of the signed-in account on a client of its own:
  /// the SDK would store a late answer as the session, also when another
  /// account became the signed-in one meanwhile (#1810).
  Future<void> _refreshActive() async {
    final token = pb.authStore.token;
    final record = pb.authStore.record;
    if (token.isEmpty || record == null) return;
    bool unchanged() => pb.authStore.token == token;
    final client = _clientOf(token, record);
    try {
      if (client.authStore.isValid) {
        final fresh = await client.collection(_users).authRefresh();
        if (unchanged()) pb.authStore.save(fresh.token, fresh.record);
      } else {
        // An expired token cannot be refreshed. Only sign out once the
        // server is reachable; offline, the session stays.
        await client.health.check();
        if (unchanged()) pb.authStore.clear();
      }
    } on ClientException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403 || e.statusCode == 404) {
        // Token invalidated or account gone: the user has to sign in again.
        if (unchanged()) pb.authStore.clear();
      } else {
        _log.warning('Session refresh failed: ${e.statusCode} ${e.response}');
      }
    }
  }

  /// A client with the session [token] of [record], apart from [pb].
  PocketBase _clientOf(String token, RecordModel record) =>
      _newClient()..authStore.save(token, record);

  @override
  Future<void> signOut() async {
    final next = rememberedAccounts.firstOrNull;
    final session = next == null ? null : _session(_store.remembered[next.id]);
    if (next == null || session == null) {
      pb.authStore.clear();
      return;
    }
    await _store.forget(next.id);
    pb.authStore.save(session.$1, session.$2);
  }

  @override
  Future<AuthUser> changeName(PersonName name) async {
    final user = currentUser;
    if (user == null) throw const BackendException(BackendErrorKind.signedOut);
    // The SDK updates the stored session with the returned record, which
    // emits the new name through [userChanges].
    await callSignedIn(
      () => pb.collection(_users).update(user.id, body: _names(name)),
    );
    return currentUser!;
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = currentUser;
    if (user == null) throw const BackendException(BackendErrorKind.signedOut);
    try {
      // On a client of its own: the server answers that the tokens are
      // invalid now, on which the SDK clears the session of its client.
      await _clientOf(pb.authStore.token, pb.authStore.record!)
          .collection(_users)
          .update(
            user.id,
            body: {
              'oldPassword': oldPassword,
              'password': newPassword,
              'passwordConfirm': newPassword,
            },
          );
      // The new password invalidated the token of this session too, and
      // the server refuses every request that carries it (401), signing in
      // included. Sign in on a client without the old token and take over
      // its session: clearing the session first would sign out on the way
      // (the web client deletes its data then, ADR-0018).
      final fresh = await _newClient()
          .collection(_users)
          .authWithPassword(user.email, newPassword);
      pb.authStore.save(fresh.token, fresh.record);
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
  }

  @override
  Future<void> deleteAccount(String password) async {
    final user = currentUser;
    if (user == null) throw const BackendException(BackendErrorKind.signedOut);
    try {
      // The SDK clears the session after deleting the own record.
      await pb.collection(_users).delete(user.id, body: {'password': password});
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
  }

  /// A server route for the signed-in user; maps errors as for invites.
  @protected
  Future<Map<String, dynamic>> send(
    String path, {
    String method = 'GET',
    Map<String, dynamic> body = const {},
  }) => signedIn(() async {
    final result = await pb.send<dynamic>(path, method: method, body: body);
    return (result as Map).cast<String, dynamic>();
  }, map: (e) => backendExceptionFrom(e, invite: true));

  /// A server route that also answers without an account (ADR-0024); sends
  /// the session if there is one.
  @protected
  Future<Map<String, dynamic>> sendPublic(String path) async {
    try {
      final result = await pb.send<dynamic>(path);
      return (result as Map).cast<String, dynamic>();
    } on ClientException catch (e) {
      throw backendExceptionFrom(e, invite: true);
    }
  }

  /// Runs [request] for the signed-in user; maps its [ClientException]s
  /// with [map] (default: [backendExceptionFrom]).
  @protected
  Future<T> signedIn<T>(
    Future<T> Function() request, {
    BackendException Function(ClientException e)? map,
  }) async {
    if (currentUser == null) {
      throw const BackendException(BackendErrorKind.signedOut);
    }
    try {
      return await retrying(request);
    } on ClientException catch (e) {
      throw (map ?? backendExceptionFrom)(e);
    }
  }

  /// Runs [request] and runs it again after the waits of [rateLimitBackoff]
  /// while the server rejects it with HTTP 429. Not used for signing in and
  /// invitations: their limits protect against guessing.
  @protected
  Future<T> retrying<T>(Future<T> Function() request) async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await request();
      } on ClientException catch (e) {
        if (e.statusCode != 429 || attempt >= rateLimitBackoff.length) {
          rethrow;
        }
        final wait = rateLimitBackoff[attempt];
        _log.info(
          'Rate limited (HTTP 429), retrying in ${wait.inMilliseconds} ms',
        );
        await Future<void>.delayed(wait);
      }
    }
  }

  /// [signedIn] for requests whose result is not needed.
  @protected
  Future<void> callSignedIn(Future<Object?> Function() request) =>
      signedIn(request);

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    unawaited(_changes.close());
  }

  /// Records read per request of a pull.
  @visibleForTesting
  static const pullPageSize = 500;

  /// The records of [collection] in [scope] (by [scopeField]) changed after
  /// revision [since], oldest first.
  ///
  /// Read in pages by revision, each after the last one read (#2031): a
  /// page by offset shifts when a record already read is saved meanwhile,
  /// as it moves to the end, and the first record of the next page would
  /// never be read. A record saved meanwhile comes again at the end; its
  /// older version is left out.
  @protected
  Future<List<RecordModel>> recordsSince(
    String collection,
    String scopeField,
    String scope,
    int since,
  ) async {
    return signedIn(() async {
      final records = <String, RecordModel>{};
      var after = since;
      while (true) {
        final page = await pb
            .collection(collection)
            .getList(
              perPage: pullPageSize,
              skipTotal: true,
              filter: pb.filter(
                '$scopeField = {:scope} && revision > {:since}',
                {'scope': scope, 'since': after},
              ),
              sort: 'revision',
            );
        for (final r in page.items) {
          // Moved to its place by its newest revision.
          records.remove(r.id);
          records[r.id] = r;
        }
        if (page.items.length < pullPageSize) break;
        final last = page.items.last.getIntValue('revision');
        // Never the same page again, whatever the server answers.
        if (last <= after) break;
        after = last;
      }
      return records.values.toList();
    });
  }
}

/// Adds the app version to every request (ADR-0029).
class _VersionClient extends http.BaseClient {
  _VersionClient(this._inner, this._version);

  final http.Client _inner;
  final String _version;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers[PocketBaseBackend.versionHeader] = _version;
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
