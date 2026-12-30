import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/outbox.dart';
import '../data/storage_providers.dart';
import '../settings/settings.dart';
import 'auth_providers.dart';
import 'backend_errors.dart';

/// What a stuck change belongs to, as the person knows it.
enum StuckRecord {
  song,
  set,
  attachment,
  adjustment,
  annotations,
  arrangement,
  report,
  contact,
  settings;

  /// Whether a record the server never got stays on this device when its
  /// change is discarded; the others are removed.
  bool get keptWhenNew => switch (this) {
    song || attachment || report || settings => true,
    _ => false,
  };
}

/// A change the server failed on [stuckAfterFailures] times or more in a row
/// (#2060). [name] is what the person knows the record by (the song's title
/// for what belongs to a song), empty when there is none; [isNew] says that
/// the server never got the record.
typedef StuckChange = ({
  OutboxEntry entry,
  StuckRecord kind,
  String name,
  bool isNew,
  BackendErrorKind error,
});

/// The stuck changes of an account, and what the person can do with them.
class StuckChanges {
  StuckChanges(this.db, this.settings);

  final AppDatabase db;
  final UserSettingsStore settings;

  /// The stuck changes [userId] would send, by kind and name.
  Stream<List<StuckChange>> watch(String userId) =>
      (db.select(db.syncOutbox)..where(
            (o) =>
                outboxOf(o, userId) &
                o.failures.isBiggerOrEqualValue(stuckAfterFailures) &
                o.discard.equals(false),
          ))
          .watch()
          .asyncMap((entries) async {
            final changes = [for (final e in entries) await _describe(e)];
            return changes..sort((a, b) {
              final kind = a.kind.index.compareTo(b.kind.index);
              return kind != 0 ? kind : a.name.compareTo(b.name);
            });
          });

  Future<StuckChange> _describe(OutboxEntry e) async {
    final id = e.recordId;
    final (kind, sql, key) = switch (e.collection) {
      SyncCollection.setlists => (
        StuckRecord.set,
        'SELECT name, revision FROM setlists WHERE id = ?',
        id,
      ),
      SyncCollection.attachments => (
        StuckRecord.attachment,
        'SELECT name, revision FROM attachments WHERE id = ?',
        id,
      ),
      SyncCollection.contacts => (
        StuckRecord.contact,
        "SELECT trim(first_name || ' ' || last_name) AS name, revision "
            'FROM contacts WHERE id = ?',
        id,
      ),
      SyncCollection.songReports => (
        StuckRecord.report,
        'SELECT s.title AS name, r.revision FROM song_reports r '
            'JOIN songs s ON s.id = r.song_id WHERE r.id = ?',
        id,
      ),
      SyncCollection.overlays => (
        StuckRecord.adjustment,
        'SELECT s.title AS name, o.revision FROM personal_overlays o '
            'JOIN songs s ON s.id = o.song_id '
            "WHERE o.owner_id || ':' || o.song_id = ?",
        id,
      ),
      SyncCollection.arrangements => (
        StuckRecord.arrangement,
        'SELECT s.title AS name, a.revision FROM band_arrangements a '
            'JOIN songs s ON s.id = a.song_id '
            "WHERE a.band_id || ':' || a.song_id = ?",
        id,
      ),
      SyncCollection.annotations => (
        StuckRecord.annotations,
        // Whether the server has some is not known: 1.
        'SELECT title AS name, 1 AS revision FROM songs WHERE id = ?',
        parseAnnotationRecordId(id).$2,
      ),
      SyncCollection.userSettings => (
        StuckRecord.settings,
        "SELECT '' AS name, ${settings.get(id)?.revision ?? 0} AS revision "
            'WHERE ? IS NOT NULL',
        id,
      ),
      SyncCollection.songLinks => (
        StuckRecord.song,
        'SELECT title AS name, revision FROM songs WHERE id = ?',
        parseSongLinkRecordId(id).$1,
      ),
      // The song itself and its review status.
      _ => (
        StuckRecord.song,
        'SELECT title AS name, revision FROM songs WHERE id = ?',
        id,
      ),
    };
    final row = await db
        .customSelect(sql, variables: [Variable.withString(key)])
        .getSingleOrNull();
    return (
      entry: e,
      kind: kind,
      name: row?.read<String>('name') ?? '',
      isNew: row?.read<int>('revision') == 0,
      error:
          BackendErrorKind.values.asNameMap()[e.lastError] ??
          BackendErrorKind.server,
    );
  }

  /// Sends the change again with the next sync, before the other stuck
  /// ones. When that fails too, it is stuck again at once.
  Future<void> sendAgain(OutboxEntry entry) => _write(
    entry,
    const SyncOutboxCompanion(failures: Value(stuckAfterFailures - 1)),
  );

  /// Undoes the change with the next sync, which brings the server's
  /// version back.
  Future<void> discard(OutboxEntry entry) =>
      _write(entry, const SyncOutboxCompanion(discard: Value(true)));

  Future<void> _write(OutboxEntry entry, SyncOutboxCompanion values) =>
      (db.update(db.syncOutbox)..where(
            (o) =>
                o.collection.equals(entry.collection) &
                o.recordId.equals(entry.recordId) &
                o.userId.equals(entry.userId),
          ))
          .write(values);
}

final stuckChangesProvider = Provider<StuckChanges>(
  (ref) => StuckChanges(
    ref.watch(databaseProvider),
    ref.watch(userSettingsStoreProvider),
  ),
);

/// The stuck changes of the signed-in account.
final stuckChangeListProvider = StreamProvider<List<StuckChange>>((ref) {
  final userId = ref.watch(authProvider.select((u) => u?.id));
  if (userId == null) return Stream.value(const []);
  return ref.watch(stuckChangesProvider).watch(userId);
});
