import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/account_cleanup.dart';
import '../data/attachment_storage.dart' show defaultMaxFileBytes;
import '../data/song_repository.dart' show adoptLocalOverlays;
import '../data/band_providers.dart'
    show bandServiceProvider, selectedBandIdProvider, selectedLibraryIdProvider;
import '../data/storage_providers.dart'
    show attachmentStorageProvider, databaseProvider;
import '../platform/web_client.dart' show webClientProvider;
import '../settings/settings.dart';
import 'pocketbase_backend.dart';
import 'session_store.dart';
import 'sync_controller.dart' show SyncController, autoSyncProvider;
import 'sync_gate.dart';
import 'sync_backend.dart';
import '../util/log.dart';

const _log = Log('auth');

/// Where the session is stored; overridden in main() and in tests.
final sessionStoreProvider = Provider<SessionStore>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// The version of this app sent to the server (ADR-0029), e.g. `0.7.0`;
/// overridden in main() from the platform's package info. Null sends no
/// version (tests).
final clientVersionProvider = Provider<String?>((ref) => null);

/// The backend for the configured server. Changing the server URL creates a
/// new backend; a session belongs to one server.
final syncBackendProvider = Provider<SyncBackend>((ref) {
  final backend = PocketBaseBackend(
    serverUrl: ref.watch(serverUrlProvider),
    store: ref.watch(sessionStoreProvider),
    clientVersion: ref.watch(clientVersionProvider),
  );
  ref.onDispose(backend.dispose);
  return backend;
});

/// One sync run or one change of the signed-in account at a time (#1779),
/// per backend: shared by the sync engine and [AuthNotifier].
final syncGateProvider = Provider<SyncGate>((ref) {
  ref.watch(syncBackendProvider);
  return SyncGate();
});

/// Registration settings of the configured server (ADR-0024);
/// [ServerConfig.unknown] if it cannot be asked (offline, older server),
/// which the app does not treat as open (issue #829). The sync controller
/// asks again after the next successful sync.
final serverConfigProvider = FutureProvider<ServerConfig>((ref) async {
  final backend = ref.watch(syncBackendProvider);
  final serverUrl = ref.watch(serverUrlProvider);
  try {
    final config = await backend.fetchServerConfig();
    if (config.maxAttachmentBytes case final bytes? when ref.mounted) {
      await ref
          .read(sharedPreferencesProvider)
          .setInt(_maxFileBytesKey(serverUrl), bytes);
    }
    return config;
  } on BackendException catch (e) {
    _log.info('Server settings not available: $e');
    return ServerConfig.unknown;
  }
});

String _maxFileBytesKey(String serverUrl) => 'maxFileBytes.$serverUrl';

/// The maximum size of a PDF or image attachment (ADR-0070): the value the
/// configured server said last, also offline; [defaultMaxFileBytes] until it
/// was asked.
final maxFileBytesProvider = Provider<int>((ref) {
  ref.watch(serverConfigProvider);
  return ref
          .watch(sharedPreferencesProvider)
          .getInt(_maxFileBytesKey(ref.watch(serverUrlProvider))) ??
      defaultMaxFileBytes;
});

/// The signed-in user, or null. Refreshes a stored session once when the
/// backend is created (ignored while offline) and loads the user's bands
/// after signing in or starting signed in.
class AuthNotifier extends Notifier<AuthUser?> {
  @override
  AuthUser? build() {
    final backend = ref.watch(syncBackendProvider);
    final db = ref.watch(databaseProvider);
    // Local changes are recorded for the signed-in account (ADR-0078).
    db.outboxUser = backend.currentUser?.id ?? '';
    final subscription = backend.userChanges.listen((user) {
      db.outboxUser = user?.id ?? '';
      // Signing in, or another account of this device became the
      // signed-in one (ADR-0078).
      final signedIn = user != null && state?.id != user.id;
      final signedOut = state != null && user == null;
      state = user;
      if (signedOut) unawaited(_clearWebData());
      if (signedIn) unawaited(_adoptOverlays(user.id));
      if (signedIn) unawaited(_ensureSettings(user.id));
      if (signedIn && !_syncRefreshesBands) unawaited(_refreshBands());
    });
    ref.onDispose(subscription.cancel);
    unawaited(
      Future.microtask(() async {
        // Data of an earlier session whose tab was closed (web only).
        if (backend.currentUser == null) await _clearWebData();
        if (backend.currentUser case final user?) {
          await _adoptOverlays(user.id);
          await _ensureSettings(user.id);
        }
        await backend.refreshSession();
        if (backend.currentUser != null && !_syncRefreshesBands) {
          await _refreshBands();
        }
      }),
    );
    return backend.currentUser;
  }

  /// The sync that starts at start and after signing in (unless manual,
  /// see [SyncController]) refreshes the bands itself; refreshing them here
  /// too would load them twice.
  ///
  /// The sync mode is a device setting, read from the stored device
  /// settings: [settingsProvider] depends on the signed-in user.
  bool get _syncRefreshesBands =>
      ref.read(autoSyncProvider) &&
      AppSettings.fromJson(
            AppSettings.readPrefs(ref.read(sharedPreferencesProvider), const [
              'syncMode',
            ]),
          ).syncMode !=
          SyncMode.manual;

  static const _adoptedKey = 'overlaysAdopted';

  /// The first user signed in on this device after the upgrade to schema 8
  /// takes over the existing personal adjustments (ADR-0020), once.
  Future<void> _adoptOverlays(String userId) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_adoptedKey) ?? false) return;
    await prefs.setBool(_adoptedKey, true);
    final count = await adoptLocalOverlays(ref.read(databaseProvider), userId);
    if (count > 0) _log.info('Took over $count personal adjustments');
  }

  /// Personal settings of [userId] on this device (ADR-0027): at the first
  /// sign-in a copy of the signed-out settings, until the sync brings the
  /// person's settings from the server.
  Future<void> _ensureSettings(String userId) =>
      ref.read(userSettingsStoreProvider).ensure(userId);

  /// The web client keeps local data only while signed in (ADR-0018): it
  /// may run on a shared computer, and browsers may evict storage anyway.
  Future<void> _clearWebData() async {
    if (!ref.read(webClientProvider)) return;
    try {
      await ref.read(databaseProvider).clearAll();
      await ref.read(userSettingsStoreProvider).reload();
      await ref.read(attachmentStorageProvider).deleteAll();
      await ref.read(selectedBandIdProvider.notifier).reset();
      await ref.read(selectedLibraryIdProvider.notifier).reset();
    } catch (e) {
      _log.error('Could not delete the local data', e);
    }
  }

  Future<void> _refreshBands() async {
    try {
      await ref.read(bandServiceProvider).refresh();
    } catch (e) {
      // Offline or server error: the cached bands stay available.
      _log.warning('Could not refresh bands', e);
    }
  }

  /// Runs [change], which changes the signed-in account, after the running
  /// sync and before the next one: a sync run belongs to one account, but
  /// the session is shared (#1779). Every change of the account goes
  /// through here.
  Future<T> changeAccount<T>(Future<T> Function(SyncBackend backend) change) {
    final backend = ref.read(syncBackendProvider);
    return ref.read(syncGateProvider).run(() => change(backend));
  }

  /// Signs in with a password; a further account on this device keeps the
  /// one signed in so far remembered (ADR-0078).
  Future<AuthUser> signIn({required String email, required String password}) =>
      changeAccount((b) => b.signIn(email: email, password: password));

  /// Creates an account and signs it in (ADR-0024).
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required PersonName name,
    String? invite,
  }) => changeAccount(
    (b) =>
        b.signUp(email: email, password: password, name: name, invite: invite),
  );

  /// Removes the signed-in account from this device; the next remembered
  /// account becomes the signed-in one (ADR-0078).
  Future<void> signOut() => changeAccount((b) => b.signOut());

  /// Signs out and forgets every remembered account (ADR-0078): before the
  /// server changes.
  Future<void> signOutAll() => changeAccount((b) => b.signOutAll());

  /// Makes the remembered account [userId] the signed-in one (ADR-0078),
  /// without a password and also offline. The UI switches through
  /// [SyncController.switchAccount], which pushes the pending changes of
  /// the account signed in so far first.
  Future<void> switchAccount(String userId) =>
      changeAccount((b) => b.switchAccount(userId));

  /// Removes the remembered account [userId] from this device (ADR-0078).
  Future<void> forgetAccount(String userId) =>
      ref.read(syncBackendProvider).forgetAccount(userId);

  /// Deletes the account for good (ADR-0052), which signs out, and removes
  /// its data from this device. Throws [BackendException] if the server
  /// refuses (wrong password, only admin of an organization, offline).
  Future<void> deleteAccount(String password) async {
    final userId = state?.id;
    await changeAccount((b) => b.deleteAccount(password));
    if (userId == null) return;
    try {
      await removeAccountData(
        ref.read(databaseProvider),
        userId,
        storage: ref.read(attachmentStorageProvider),
      );
      await ref.read(userSettingsStoreProvider).reload();
      await ref.read(selectedBandIdProvider.notifier).reset();
      await ref.read(selectedLibraryIdProvider.notifier).reset();
    } catch (e) {
      _log.error('Could not delete the data of the deleted account', e);
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthUser?>(
  AuthNotifier.new,
);

/// The other accounts this device remembers (ADR-0078), by name; never the
/// signed-in one. Always empty in the web client.
final rememberedAccountsProvider = Provider<List<AuthUser>>((ref) {
  final backend = ref.watch(syncBackendProvider);
  final subscription = backend.userChanges.listen((_) => ref.invalidateSelf());
  ref.onDispose(subscription.cancel);
  return backend.rememberedAccounts;
});
