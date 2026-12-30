import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../data/database.dart';
import '../../data/outbox.dart';
import '../backend_errors.dart';

/// What happened to an outbox entry in a push.
enum PushResult { done, skipped, conflict }

/// The run ends here because live mode was opened (#2025, ADR-0007): what
/// is left is synced after it. Not an error.
class SyncStopped implements Exception {
  const SyncStopped();
}

/// Shared state of the sync (ADR-0004): pull cursors, the outbox and
/// lookups for batches of pulled records.
class SyncStore {
  SyncStore(this.db);

  final AppDatabase db;

  /// The account of the running sync (ADR-0078), set when it starts.
  String userId = '';

  /// Live mode is open: the run stops at the next [checkStop].
  bool paused = false;

  /// False while the changes the server refused are undone: a run must not
  /// stop in between, as a record the server does not send back is only
  /// removed by the run that undid it.
  bool mayStop = true;

  /// Ends the run while live mode is open. Called between the steps of a
  /// run and between reading records from the server and storing them, so
  /// nothing changes on stage; the cursors stay, so the records are read
  /// again by the next run.
  void checkStop() {
    if (paused && mayStop) throw const SyncStopped();
  }

  /// Highest server revision pulled for [scope] (organization, band or
  /// user) and [collection]; 0 before the first pull.
  Future<int> cursor(String scope, String collection) async {
    final row =
        await (db.select(db.syncCursors)..where(
              (c) => c.scope.equals(scope) & c.collection.equals(collection),
            ))
            .getSingleOrNull();
    return row?.revision ?? 0;
  }

  /// Whether records of [scope] were pulled before in any of
  /// [collections], i.e. this is not the first sync of the library or band.
  Future<bool> pulledBefore(String scope, List<String> collections) async {
    for (final c in collections) {
      if (await cursor(scope, c) > 0) return true;
    }
    return false;
  }

  Future<void> setCursor(String scope, String collection, int revision) => db
      .into(db.syncCursors)
      .insertOnConflictUpdate(
        SyncCursorsCompanion.insert(
          scope: scope,
          collection: collection,
          revision: Value(revision),
        ),
      );

  /// The cursor that holds the lowest revision of the records of
  /// [collection] that were pulled and left out because their song was not
  /// on this device ([skipped]).
  static String skippedCursor(String collection) => '$collection#skipped';

  /// A record of [scope] and [collection] with [revision] was pulled before
  /// its song (#2030): another device saved the song and the record while
  /// this one pulled. The cursor moves on, so the records are not pulled
  /// with every sync; [retrySkipped] sets it back once a song arrives.
  Future<void> skipped(String scope, String collection, int revision) async {
    final mark = skippedCursor(collection);
    final known = await cursor(scope, mark);
    if (known == 0 || revision < known) await setCursor(scope, mark, revision);
  }

  /// The collections of records that belong to a song and are left out
  /// without it.
  static const _ofSongs = [
    SyncCollection.attachments,
    SyncCollection.arrangements,
    SyncCollection.overlays,
    SyncCollection.annotations,
  ];

  /// Songs were removed from this device with what belongs to them: if one
  /// comes back, its records are older than the cursors, so everything is
  /// pulled again then ([retrySkipped]).
  Future<void> skippedAll() => db.customStatement(
    'INSERT OR REPLACE INTO sync_cursors (scope, collection, revision) '
    "SELECT scope, collection || '#skipped', 1 FROM sync_cursors "
    'WHERE collection IN (${_ofSongs.map((c) => "'$c'").join(', ')}) '
    "OR collection LIKE '${SyncCollection.personalAttachments}:%' "
    "AND collection NOT LIKE '%#skipped'",
  );

  /// A song was stored that was not on this device: the records left out
  /// for a missing song ([skipped]) are pulled again, from the first one
  /// left out.
  Future<void> retrySkipped() async {
    await db.customStatement(
      'UPDATE sync_cursors SET revision = min(revision, (SELECT m.revision - 1 '
      'FROM sync_cursors m WHERE m.scope = sync_cursors.scope '
      "AND m.collection = sync_cursors.collection || '#skipped')) "
      'WHERE EXISTS (SELECT 1 FROM sync_cursors m '
      'WHERE m.scope = sync_cursors.scope '
      "AND m.collection = sync_cursors.collection || '#skipped')",
    );
    await db.customStatement(
      "DELETE FROM sync_cursors WHERE collection LIKE '%#skipped'",
    );
  }

  /// Rows for [ids], loaded in chunks (SQLite limits the variables of a
  /// statement), by ID.
  static Future<Map<String, T>> byId<T>(
    List<String> ids,
    Future<List<T>> Function(List<String> chunk) load,
    String Function(T) id,
  ) async {
    const chunkSize = 500;
    final result = <String, T>{};
    for (var i = 0; i < ids.length; i += chunkSize) {
      final chunk = ids.sublist(i, math.min(i + chunkSize, ids.length));
      for (final row in await load(chunk)) {
        result[id(row)] = row;
      }
    }
    return result;
  }

  /// Which of [ids] have a pending local change in [collection].
  Future<Set<String>> dirty(String collection, List<String> ids) async =>
      (await byId(
        ids,
        (chunk) =>
            (db.select(db.syncOutbox)..where(
                  (o) =>
                      o.collection.equals(collection) & o.recordId.isIn(chunk),
                ))
                .get(),
        (o) => o.recordId,
      )).keys.toSet();

  /// The pending changes of the records [ids] of [collection], of every
  /// account.
  Future<List<OutboxEntry>> entries(String collection, List<String> ids) async {
    final result = <OutboxEntry>[];
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, math.min(i + 500, ids.length));
      result.addAll(
        await (db.select(db.syncOutbox)..where(
              (o) => o.collection.equals(collection) & o.recordId.isIn(chunk),
            ))
            .get(),
      );
    }
    return result;
  }

  /// Keeps what is about to be sent of [entry] ([SyncOutbox.sent]).
  Future<void> sending(OutboxEntry entry, String fingerprint) =>
      (db.update(db.syncOutbox)..where(
            (o) =>
                o.collection.equals(entry.collection) &
                o.recordId.equals(entry.recordId) &
                o.userId.equals(entry.userId),
          ))
          .write(SyncOutboxCompanion(sent: Value(fingerprint)));

  /// Which of [ids] are songs on this device (also deleted ones).
  Future<Set<String>> existingSongs(List<String> ids) async => (await byId(
    ids.toSet().toList(),
    (chunk) =>
        (db.selectOnly(db.songs)
              ..addColumns([db.songs.id])
              ..where(db.songs.id.isIn(chunk)))
            .map((r) => r.read(db.songs.id)!)
            .get(),
    (id) => id,
  )).keys.toSet();

  /// Whether the song [songId] is on this device and not deleted.
  Future<bool> songLive(String songId) async =>
      (await (db.select(
        db.songs,
      )..where((s) => s.id.equals(songId))).getSingleOrNull())?.deleted ==
      false;

  Expression<bool> _same(SyncOutbox o, OutboxEntry entry) =>
      o.collection.equals(entry.collection) &
      o.recordId.equals(entry.recordId) &
      o.userId.equals(entry.userId);

  /// Removes a pushed outbox entry, unless the record changed again while
  /// it was pushed (a newer version stays for the next push).
  Future<void> done(OutboxEntry entry) async {
    final removed = await (db.delete(
      db.syncOutbox,
    )..where((o) => _same(o, entry) & o.version.equals(entry.version))).go();
    if (removed == 0 && entry.failures > 0) {
      await (db.update(db.syncOutbox)..where((o) => _same(o, entry))).write(
        const SyncOutboxCompanion(failures: Value(0), lastError: Value(null)),
      );
    }
  }

  /// The server failed on the record of [entry] with [e], which may go away:
  /// counted, so the person sees a change that is stuck (#2060).
  Future<void> failed(OutboxEntry entry, BackendException e) async {
    await (db.update(db.syncOutbox)..where((o) => _same(o, entry))).write(
      SyncOutboxCompanion.custom(
        failures: db.syncOutbox.failures + const Constant(1),
        lastError: Constant(e.kind.name),
      ),
    );
  }

  /// Called before [entry] is sent: a change the person discarded (#2060) is
  /// not sent but handled as if the server had refused it for good, which
  /// brings the server's version back.
  void checkDiscarded(OutboxEntry entry) {
    if (entry.discard) {
      throw const BackendException(
        BackendErrorKind.server,
        'discarded by the person',
        400,
      );
    }
  }

  /// After [entry] was pushed: removes the entries other accounts have for
  /// the same record. A record is pushed as a whole, so their changes went
  /// along (ADR-0078). Entries of this account and without an account stay;
  /// they may be newer than the push.
  Future<void> sent(OutboxEntry entry) =>
      (db.delete(db.syncOutbox)..where(
            (o) =>
                o.collection.equals(entry.collection) &
                o.recordId.equals(entry.recordId) &
                o.userId.isNotIn([userId, entry.userId, '']),
          ))
          .go();
}
