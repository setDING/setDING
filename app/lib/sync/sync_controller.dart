import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/band_providers.dart';
import '../data/database.dart';
import '../data/account_cleanup.dart' show removePersonalData;
import '../data/other_band_sets_providers.dart' show forgetOtherBandSets;
import '../data/substitute_bands.dart' show forgetSubstituteBands;
import '../data/outbox.dart'
    show hasPendingChanges, outboxOf, watchPendingChanges;
import '../data/storage_providers.dart';
import '../platform/web_client.dart';
import '../settings/settings.dart';
import '../data/attachment_storage.dart';
import 'attachment_fetcher.dart';
import 'auth_providers.dart';
import 'engine/attachment_sync.dart' show preloadedAttachments;
import 'sync_backend.dart' show BackendErrorKind, RegistrationMode;
import 'sync_engine.dart';

/// Whether syncs start automatically; widget tests turn it off and sync
/// explicitly.
final autoSyncProvider = Provider<bool>((ref) => true);

final syncEngineProvider = Provider<SyncEngine>(
  (ref) => SyncEngine(
    ref.watch(databaseProvider),
    ref.watch(syncBackendProvider),
    ref.watch(bandServiceProvider),
    copies: ref.watch(bandCopyProvider),
    storage: ref.watch(attachmentStorageProvider),
    preloadAttachments: !ref.watch(webClientProvider),
    settings: ref.watch(userSettingsStoreProvider),
    gate: ref.watch(syncGateProvider),
  ),
);

/// Loads attachment files when they are opened (web client, ADR-0018).
final attachmentFetcherProvider = Provider<AttachmentFetcher>(
  (ref) => AttachmentFetcher(
    ref.watch(databaseProvider),
    ref.watch(syncBackendProvider),
    ref.watch(attachmentStorageProvider),
  ),
);

/// The file of an attachment for viewing: the stored file, or on the web
/// client the file downloaded on demand. Null if it is not available (native
/// apps: not downloaded yet, ADR-0009).
final attachmentFileProvider = FutureProvider.autoDispose
    .family<StoredFile?, String>((ref, attachmentId) async {
      if (!ref.watch(webClientProvider)) return null;
      return ref.watch(attachmentFetcherProvider).fetch(attachmentId);
    });

/// On the web client, loads the image attachments of [attachments] that are
/// on the server but not in memory yet (ADR-0018), so that `{image}` draws
/// them once they arrived (#1227): the caller is built again then. Does
/// nothing in the apps, which download every attachment (ADR-0009).
void watchWebImages(WidgetRef ref, List<AttachmentEntry> attachments) {
  if (!ref.watch(webClientProvider)) return;
  final storage = ref.watch(attachmentStorageProvider);
  for (final a in attachments) {
    if (!isImageFile(a.fileName) || a.remoteFile == null) continue;
    if (storage.file(a.fileName).existsSync()) continue;
    ref.watch(attachmentFileProvider(a.id));
  }
}

/// State of the sync for the UI.
@immutable
class SyncStatus {
  const SyncStatus({
    this.running = false,
    this.lastSync,
    this.lastReport,
    this.afterLive = false,
    this.inLive = false,
  });

  final bool running;

  /// End of the last completed run.
  final DateTime? lastSync;
  final SyncReport? lastReport;

  /// [lastReport] is the run that caught up after live mode: its changes
  /// came in during the performance and are summed up once (#691).
  final bool afterLive;

  /// [lastReport] is a run the musician started in live mode (ADR-0089),
  /// which tells the result itself: the screens below say nothing.
  final bool inLive;

  SyncStatus copyWith({
    bool? running,
    DateTime? lastSync,
    SyncReport? lastReport,
  }) => SyncStatus(
    running: running ?? this.running,
    lastSync: lastSync ?? this.lastSync,
    lastReport: lastReport ?? this.lastReport,
    afterLive: afterLive,
    inLive: inLive,
  );
}

/// Starts syncs (ADR-0004) according to the [SyncMode] setting: once after
/// signing in and at start (unless manual); in automatic mode also a few
/// seconds after local changes, on realtime events from the server and
/// every few minutes. Paused while live mode is open, so nothing changes on
/// stage (ADR-0007): a running sync stops after its current step, and what
/// it left out or was requested meanwhile runs afterwards. Only a sync the
/// musician starts there runs ([syncInLive], ADR-0089).
class SyncController extends Notifier<SyncStatus> {
  static const localDelay = Duration(seconds: 3);
  static const remoteDelay = Duration(seconds: 1);
  static const interval = Duration(minutes: 5);

  Timer? _debounce;
  int _paused = 0;
  bool _requested = false;

  /// The next run catches up on the syncs requested during live mode.
  bool _catchingUp = false;

  /// The engine of the last run, to stop it when live mode opens (#2025).
  SyncEngine? _engine;

  /// What the runs that live mode stopped did: told with the run after it,
  /// not on stage. [_lastStopped] is the last of them, as callers that
  /// waited for the same run get the same report.
  SyncReport? _held;
  SyncReport? _lastStopped;

  /// The report [_held] was added to, and the result.
  (SyncReport, SyncReport)? _completed;

  /// Whether the scheduled (or deferred) sync must load the bands first.
  bool _refreshBands = false;

  /// Realtime events that change who sees which band; other events (songs,
  /// sets, attachments, adjustments) sync without loading the bands.
  static const bandCollections = {
    'organizations',
    'org_memberships',
    'bands',
    'memberships',
  };
  final _auto = <void Function()>[];

  @override
  SyncStatus build() {
    final userId = ref.watch(authProvider.select((u) => u?.id));
    ref.onDispose(() {
      _stopAutomatic();
      _debounce?.cancel();
    });
    _userId = userId;
    // The last sync of this person on this device survives a restart, for
    // the stale sync warning (#744).
    final stored = userId == null
        ? null
        : ref.read(sharedPreferencesProvider).getString(_lastSyncKey(userId));
    final initial = SyncStatus(
      lastSync: stored == null ? null : DateTime.tryParse(stored),
    );
    if (userId == null || !ref.watch(autoSyncProvider)) return initial;
    // Read, not watched: changing the mode must not rebuild (and reset)
    // the controller.
    final mode = ref.read(settingsProvider).syncMode;
    ref.listen(
      settingsProvider.select((s) => s.syncMode),
      (_, next) => _applyMode(next),
    );
    _applyMode(mode);
    // At start and after signing in.
    if (mode != SyncMode.manual) unawaited(Future.microtask(syncNow));
    return initial;
  }

  String? _userId;

  static String _lastSyncKey(String userId) => 'lastSync.$userId';

  void _applyMode(SyncMode mode) {
    _stopAutomatic();
    if (mode != SyncMode.automatic) return;
    final db = ref.read(databaseProvider);
    // New or changed entries only: entries the sync itself removes after
    // pushing must not start the next sync.
    final outbox = db
        .tableUpdates(
          TableUpdateQuery.onTable(
            db.syncOutbox,
            limitUpdateKind: UpdateKind.insert,
          ),
        )
        // Local changes do not change the bands.
        .listen((_) => _schedule(localDelay, refreshBands: false));
    final remote = ref
        .read(syncBackendProvider)
        .watchChanges()
        .listen(
          (collection) => _schedule(
            remoteDelay,
            refreshBands: bandCollections.contains(collection),
          ),
          onError: (Object _) {},
        );
    final periodic = Timer.periodic(interval, (_) => syncNow());
    _auto.addAll([outbox.cancel, remote.cancel, periodic.cancel]);
  }

  void _stopAutomatic() {
    for (final cancel in _auto) {
      cancel();
    }
    _auto.clear();
  }

  void _schedule(Duration delay, {bool refreshBands = true}) {
    _refreshBands |= refreshBands;
    _debounce?.cancel();
    _debounce = Timer(delay, () => syncNow(refreshBands: _refreshBands));
  }

  /// Switches to the remembered account [userId] (ADR-0078). The pending
  /// changes of the account signed in so far are pushed first if the
  /// server is reachable; otherwise they wait until that account is signed
  /// in again. The sync of the new account starts by itself, unless the
  /// sync mode is manual.
  Future<void> switchAccount(String userId) async {
    final current = _userId;
    final auth = ref.read(authProvider.notifier);
    // A sync that fails (offline) reports it and throws nothing.
    if (current != null &&
        current != userId &&
        await hasPendingChanges(ref.read(databaseProvider), current)) {
      await syncNow(refreshBands: false);
    }
    await auth.switchAccount(userId);
  }

  /// Whether the account [userId] has changes that are not sent yet.
  Future<bool> hasPending(String userId) =>
      hasPendingChanges(ref.read(databaseProvider), userId);

  /// Removes the account [userId] from this device (ADR-0078): the
  /// signed-in one (the next remembered account becomes the signed-in one)
  /// or a remembered one. Songs and sets stay on the device.
  ///
  /// With [sendFirst] its pending changes are pushed before; if that fails
  /// (offline, refused), nothing is removed and the result says why. With
  /// [deletePersonalData] the person's adjustments, annotations and
  /// personal settings are deleted from this device too.
  Future<AccountRemoval> removeAccount(
    String userId, {
    bool sendFirst = false,
    bool deletePersonalData = false,
  }) async {
    final db = ref.read(databaseProvider);
    final auth = ref.read(authProvider.notifier);
    final settings = ref.read(userSettingsStoreProvider);
    final backend = ref.read(syncBackendProvider);
    final engine = ref.read(syncEngineProvider);
    final active = _userId;
    if (sendFirst && await hasPendingChanges(db, userId)) {
      // Only the signed-in account can push.
      if (active != userId) await auth.switchAccount(userId);
      final report = await engine.sync(refreshBands: false);
      final sent = report.error == null && !await hasPendingChanges(db, userId);
      if (!sent) {
        if (active != null && active != userId) {
          await auth.switchAccount(active);
        }
        return AccountRemoval.notSent(report.error);
      }
    }
    if (backend.currentUser?.id == userId) {
      await auth.signOut();
    } else {
      await auth.forgetAccount(userId);
    }
    // Back to the account that was signed in, if it was another one.
    if (active != null &&
        active != userId &&
        backend.currentUser?.id != active) {
      await auth.switchAccount(active);
    }
    await forgetSubstituteBands(db, userId);
    await forgetOtherBandSets(db, userId);
    if (deletePersonalData) {
      await removePersonalData(
        db,
        userId,
        storage: ref.read(attachmentStorageProvider),
      );
      await settings.reload();
    }
    return const AccountRemoval.removed();
  }

  /// Runs a sync now (or after live mode); returns null when deferred.
  /// [refreshBands] false skips loading the bands (see [SyncEngine.sync]).
  Future<SyncReport?> syncNow({bool refreshBands = true}) async {
    if (_paused > 0) {
      _requested = true;
      _refreshBands |= refreshBands;
      return null;
    }
    _requested = false;
    final afterLive = _catchingUp;
    _catchingUp = false;
    return _run(refreshBands: refreshBands, afterLive: afterLive);
  }

  Future<SyncReport?>? _byHand;

  /// Runs one sync although live mode is open, because the musician asked
  /// for it (ADR-0089); everything automatic stays paused. [onStored] is
  /// called once the texts, sets and arrangements are stored, before files
  /// are downloaded. A call while one runs gets that one.
  Future<SyncReport?> syncInLive({void Function()? onStored}) =>
      _byHand ??= _syncInLive(onStored).whenComplete(() => _byHand = null);

  Future<SyncReport?> _syncInLive(void Function()? onStored) async {
    final requested = _requested;
    _requested = false;
    final engine = ref.read(syncEngineProvider)
      ..paused = false
      ..onRecordsStored = onStored;
    try {
      final report = await _run(refreshBands: true, inLive: true);
      // What waited for the end of live mode still does.
      if (report?.error != null) _requested |= requested;
      return report;
    } finally {
      engine
        ..onRecordsStored = null
        ..paused = _paused > 0;
    }
  }

  Future<SyncReport?> _run({
    required bool refreshBands,
    bool afterLive = false,
    bool inLive = false,
  }) async {
    final bands = refreshBands || _refreshBands;
    _refreshBands = false;
    state = state.copyWith(running: true);
    final engine = ref.read(syncEngineProvider);
    _engine = engine;
    SyncReport report;
    try {
      report = await engine.sync(refreshBands: bands);
    } catch (_) {
      // Not a refusal of the server but a bug: do not look busy for ever.
      if (ref.mounted) state = state.copyWith(running: false);
      rethrow;
    }
    if (!ref.mounted) return report;
    if (report.stopped) {
      _holdStopped(report, refreshBands: bands);
      return report;
    }
    report = _withHeld(report);
    if (report.error == BackendErrorKind.updateRequired) {
      // Nothing works with this server until the app is updated
      // (ADR-0029): no automatic retries until the next start; the server
      // config tells the UI which version is needed.
      _stopAutomatic();
      _debounce?.cancel();
      ref.invalidate(serverConfigProvider);
    }
    if (report.error == null &&
        ref.read(serverConfigProvider).value?.registration ==
            RegistrationMode.unknown) {
      // The server is reachable again: read the registration mode that could
      // not be read before (issue #829).
      ref.invalidate(serverConfigProvider);
    }
    final lastSync = report.error == null
        ? ref.read(syncClockProvider)()
        : state.lastSync;
    final userId = _userId;
    if (report.error == null && userId != null) {
      unawaited(
        ref
            .read(sharedPreferencesProvider)
            .setString(_lastSyncKey(userId), lastSync!.toIso8601String()),
      );
    }
    state = SyncStatus(
      lastSync: lastSync,
      lastReport: report,
      afterLive: afterLive,
      // Left meanwhile: the screens tell it as usual.
      inLive: inLive && _paused > 0,
    );
    return report;
  }

  /// Live mode opened while the run of [report] was under way: the rest
  /// runs once live mode is closed.
  void _holdStopped(SyncReport report, {required bool refreshBands}) {
    if (!identical(report, _lastStopped)) {
      _lastStopped = report;
      final held = _held;
      _held = held == null ? report : report.after(held);
    }
    state = state.copyWith(running: false);
    _requested = true;
    _refreshBands |= refreshBands;
    // Closed again before the run had stopped.
    if (_paused == 0) _catchUp();
  }

  /// [report] with what the runs did that live mode stopped before it.
  SyncReport _withHeld(SyncReport report) {
    if (_completed case (final from, final result)
        when identical(from, report)) {
      return result;
    }
    final held = _held;
    if (held == null) return report;
    _held = null;
    final result = report.after(held);
    _completed = (report, result);
    return result;
  }

  void _catchUp() {
    _catchingUp = true;
    _schedule(remoteDelay, refreshBands: _refreshBands);
  }

  /// Live mode opened: nothing changes on stage. A running sync stops after
  /// its current step.
  void pause() {
    _paused++;
    _engine?.paused = true;
  }

  /// Live mode closed: catch up on requested syncs.
  void resume() {
    if (_paused > 0) _paused--;
    if (_paused > 0) return;
    _engine?.paused = false;
    if (_requested) _catchUp();
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncStatus>(
  SyncController.new,
);

/// What [SyncController.removeAccount] did.
class AccountRemoval {
  const AccountRemoval.removed() : removed = true, error = null;

  /// The changes of the account could not be sent, so it stays.
  const AccountRemoval.notSent(this.error) : removed = false;

  final bool removed;

  /// Why sending failed; null when the server refused single changes.
  final BackendErrorKind? error;
}

/// Whether the account [userId] of this device has changes that are not on
/// the server yet (ADR-0078).
final accountPendingProvider = StreamProvider.autoDispose.family<bool, String>(
  (ref, userId) => watchPendingChanges(ref.watch(databaseProvider), userId),
);

/// The names of the bands the account [userId] sees on this device, as the
/// second line of the account list (ADR-0078).
final accountBandNamesProvider = StreamProvider.autoDispose
    .family<List<String>, String>(
      (ref, userId) => ref
          .watch(bandServiceProvider)
          .watchBands(userId)
          .map(
            (bands) => [
              for (final b in bands)
                if (!b.isLocal) b.name,
            ],
          ),
    );

/// Number of local changes of the signed-in account not yet on the server;
/// those of other accounts on a shared device wait for their sync
/// (ADR-0078).
final pendingChangesProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  final userId = ref.watch(authProvider.select((u) => u?.id)) ?? '';
  final count = db.syncOutbox.recordId.count();
  return (db.selectOnly(db.syncOutbox)
        ..addColumns([count])
        ..where(outboxOf(db.syncOutbox, userId)))
      .watchSingle()
      .map((r) => r.read(count) ?? 0);
});

/// The last successful sync is older than this: the sets on this device may
/// not be up to date (ADR-0001, #744).
const syncStaleAfter = Duration(hours: 24);

/// Why the data on this device may not be up to date, for the warning
/// above the sets (#744).
@immutable
class SyncStaleness {
  const SyncStaleness({
    required this.lastSync,
    required this.stale,
    required this.unsent,
  });

  /// The last successful sync; null if there was none on this device.
  final DateTime? lastSync;

  /// The last successful sync is missing or older than [syncStaleAfter].
  final bool stale;

  /// Local changes not on the server because the last sync failed.
  final int unsent;
}

/// The stale sync warning, or null when the data is up to date (or nothing
/// is synced: signed out, or the web client, ADR-0018). [syncClockProvider]
/// gives the time.
final syncStalenessProvider = Provider<SyncStaleness?>((ref) {
  if (ref.watch(webClientProvider)) return null;
  if (ref.watch(authProvider) == null) return null;
  final status = ref.watch(syncControllerProvider);
  if (status.running) return null;
  final pending = ref.watch(pendingChangesProvider).value ?? 0;
  final last = status.lastSync;
  final stale =
      last == null ||
      ref.watch(syncClockProvider)().difference(last) > syncStaleAfter;
  final unsent = status.lastReport?.error != null ? pending : 0;
  if (!stale && unsent == 0) return null;
  return SyncStaleness(lastSync: last, stale: stale, unsent: unsent);
});

/// The current time for the time of a sync and for [syncStalenessProvider];
/// tests override it.
final syncClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Synced attachment files that are not downloaded yet (ADR-0009).
final missingFilesProvider = StreamProvider<int>((ref) async* {
  // The web client loads files when opened (ADR-0018): none are "missing".
  if (ref.watch(webClientProvider)) {
    yield 0;
    return;
  }
  final db = ref.watch(databaseProvider);
  final storage = ref.watch(attachmentStorageProvider);
  Future<int> count() async {
    // What the sync downloads, no more (#1573); personal PDFs of the
    // signed-in account only (ADR-0083).
    final user = db.outboxUser;
    final rows = await preloadedAttachments(
      db,
      userId: user.isEmpty ? null : user,
    );
    // Synchronous checks: a few local files, and no async I/O per row.
    return rows.where((a) => !storage.file(a.$1.fileName).existsSync()).length;
  }

  yield await count();
  // Songs too: one moved to the trash or restored changes what is loaded.
  await for (final _ in db.tableUpdates(
    TableUpdateQuery.onAllTables([db.attachments, db.songs]),
  )) {
    yield await count();
  }
});

/// Songs changed here and on the server (ADR-0004).
final conflictsProvider = StreamProvider<List<SongConflict>>(
  (ref) => ref
      .watch(databaseProvider)
      .select(ref.watch(databaseProvider).songConflicts)
      .watch(),
);

/// How many songs have a conflict right now; [conflictsProvider] may still
/// show the state before a sync that has just ended.
Future<int> openConflicts(AppDatabase db) =>
    db.songConflicts.count().getSingle();

/// The conflict of one song, or null.
final songConflictProvider = StreamProvider.autoDispose
    .family<SongConflict?, String>((ref, songId) {
      final db = ref.watch(databaseProvider);
      return (db.select(
        db.songConflicts,
      )..where((c) => c.songId.equals(songId))).watchSingleOrNull();
    });
