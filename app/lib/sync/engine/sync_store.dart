import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../data/database.dart';

/// What happened to an outbox entry in a push.
enum PushResult { done, skipped, conflict }

/// Shared state of the sync (ADR-0004): pull cursors, the outbox and
/// lookups for batches of pulled records.
class SyncStore {
  SyncStore(this.db);

  final AppDatabase db;

  /// The account of the running sync (ADR-0078), set when it starts.
  String userId = '';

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

  /// Removes a pushed outbox entry, unless the record changed again while
  /// it was pushed (a newer version stays for the next push).
  Future<void> done(OutboxEntry entry) =>
      (db.delete(db.syncOutbox)..where(
            (o) =>
                o.collection.equals(entry.collection) &
                o.recordId.equals(entry.recordId) &
                o.userId.equals(entry.userId) &
                o.version.equals(entry.version),
          ))
          .go();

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
