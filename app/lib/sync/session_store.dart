import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../util/log.dart';

const _log = Log('session');

/// The server a stored session belongs to (`{"server": …, "auth": …}`, written
/// by the PocketBase backend), or null if there is none or it cannot be read.
String? sessionServer(String? stored) {
  if (stored == null || stored.isEmpty) return null;
  try {
    if (jsonDecode(stored) case {'server': final String server}
        when server.isNotEmpty) {
      return server;
    }
  } on FormatException {
    // An unreadable session belongs to no server.
  }
  return null;
}

/// Persists the session (auth token and user record) between app starts.
///
/// [load] is called once at startup; afterwards [current] holds the stored
/// value synchronously, so the backend can restore the session without
/// waiting (offline start, ADR-0001).
///
/// A device can remember the sessions of further accounts (ADR-0078):
/// [current] is the active one, [remembered] holds the others by user ID,
/// each an entry of its own. A store that keeps one session only (the web
/// client, ADR-0018) leaves [remembered] empty and ignores [remember].
abstract class SessionStore {
  /// The session of the active account.
  String? get current;

  /// The sessions of the other remembered accounts, by user ID; loaded by
  /// [load].
  Map<String, String> get remembered;

  Future<void> load();

  /// Stores the session of the active account.
  Future<void> write(String value);

  /// Deletes the session of the active account.
  Future<void> delete();

  /// Stores the session of the account [userId] next to the active one.
  Future<void> remember(String userId, String value);

  /// Deletes the remembered session of [userId].
  Future<void> forget(String userId);
}

/// Session in the platform's secure storage (Keychain, Android Keystore,
/// Windows Credential Manager / DPAPI, libsecret on Linux).
class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
    : _storage = storage ?? defaultStorage;

  /// The platform's secure storage. On macOS the file-based login keychain
  /// instead of the data protection keychain (ADR-0072): the latter needs a
  /// keychain access group entitlement, which an app signed without an Apple
  /// developer team (ad hoc) cannot carry, so every read and write would fail.
  static const defaultStorage = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  static const _key = 'setding.session';

  /// The user IDs of the remembered accounts, a JSON list; the session of
  /// each is the entry [_keyOf].
  static const _indexKey = 'setding.sessions';

  static String _keyOf(String userId) => '$_key.$userId';

  final FlutterSecureStorage _storage;
  String? _current;
  var _remembered = <String, String>{};

  @override
  String? get current => _current;

  @override
  Map<String, String> get remembered => Map.unmodifiable(_remembered);

  @override
  Future<void> load() async {
    try {
      _current = await _storage.read(key: _key);
      final remembered = <String, String>{};
      final index = await _storage.read(key: _indexKey);
      if (index != null && index.isNotEmpty) {
        for (final id in (jsonDecode(index) as List).cast<String>()) {
          final value = await _storage.read(key: _keyOf(id));
          if (value != null && value.isNotEmpty) remembered[id] = value;
        }
      }
      _remembered = remembered;
    } catch (e) {
      // No keyring available (e.g. a Linux desktop without Secret Service):
      // the app starts signed out instead of failing.
      _log.warning('Could not read the stored session', e);
      _current = null;
      _remembered = {};
    }
  }

  @override
  Future<void> remember(String userId, String value) async {
    _remembered[userId] = value;
    try {
      await _storage.write(key: _keyOf(userId), value: value);
      await _writeIndex();
    } catch (e) {
      _log.warning('Could not store the session', e);
    }
  }

  @override
  Future<void> forget(String userId) async {
    if (_remembered.remove(userId) == null) return;
    try {
      await _writeIndex();
      await _storage.delete(key: _keyOf(userId));
    } catch (e) {
      _log.warning('Could not delete the stored session', e);
    }
  }

  Future<void> _writeIndex() => _storage.write(
    key: _indexKey,
    value: jsonEncode(_remembered.keys.toList()),
  );

  @override
  Future<void> write(String value) async {
    _current = value;
    try {
      await _storage.write(key: _key, value: value);
    } catch (e) {
      _log.warning('Could not store the session', e);
    }
  }

  @override
  Future<void> delete() async {
    _current = null;
    try {
      await _storage.delete(key: _key);
    } catch (e) {
      _log.warning('Could not delete the stored session', e);
    }
  }
}

/// Session kept in memory only (tests).
class MemorySessionStore implements SessionStore {
  MemorySessionStore([this._current, Map<String, String>? remembered])
    : _remembered = {...?remembered};

  String? _current;
  final Map<String, String> _remembered;

  @override
  String? get current => _current;

  @override
  Map<String, String> get remembered => Map.unmodifiable(_remembered);

  @override
  Future<void> remember(String userId, String value) async =>
      _remembered[userId] = value;

  @override
  Future<void> forget(String userId) async => _remembered.remove(userId);

  @override
  Future<void> load() async {}

  @override
  Future<void> write(String value) async => _current = value;

  @override
  Future<void> delete() async => _current = null;
}
