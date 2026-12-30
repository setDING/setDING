import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../data/set_dates.dart';
import '../../data/band_view.dart';
import '../../data/database.dart';
import '../../data/outbox.dart';
import '../../util/log.dart';
import '../sync_backend.dart';
import 'change_recorder.dart';
import 'refused_changes.dart';
import 'sync_store.dart';

const _log = Log('sync');
const _uuid = Uuid();

/// Sync of sets (ADR-0004, ADR-0015): delta pull per band, a set with its
/// items as one record. A change is sent with the revision it is based on;
/// the server refuses one based on an older version, which is then undone in
/// favour of the newer set (#2029).
class SetSync {
  SetSync(
    this.db,
    this.backend,
    this.store, {
    this.changes,
    RefusedChanges? undone,
  }) : undone = undone ?? RefusedChanges(store);

  final AppDatabase db;
  final SyncBackend backend;
  final SyncStore store;

  /// Records changes of other people (ADR-0045).
  final ChangeRecorder? changes;

  /// Changes of sets the server refused for good (#1260).
  final RefusedChanges undone;

  /// Changes by others than [logChangesFor] (the signed-in user) are
  /// recorded in the change log (ADR-0045); null records nothing, e.g. on
  /// the first sync of the library or band.
  Future<int> pull(BandView band, {String? logChangesFor}) async =>
      (await _pull(band.id, logChangesFor: logChangesFor)).length;

  /// [pull]; returns the IDs of the sets the server sent. Sets in [quiet]
  /// are never recorded as changes.
  Future<Set<String>> _pull(
    String bandId, {
    String? logChangesFor,
    Set<String> quiet = const {},
  }) async {
    final since = await store.cursor(bandId, SyncCollection.setlists);
    final remote = await backend.pullSets(bandId, since);
    store.checkStop();
    if (remote.isEmpty) return const {};
    await db.transaction(() async {
      final ids = [for (final s in remote) s.id];
      final locals = await SyncStore.byId(
        ids,
        (chunk) =>
            (db.select(db.setlists)..where((s) => s.id.isIn(chunk))).get(),
        (s) => s.id,
      );
      final pending = <String, List<OutboxEntry>>{};
      for (final entry in await store.entries(SyncCollection.setlists, ids)) {
        pending.putIfAbsent(entry.recordId, () => []).add(entry);
      }
      final songs = await store.existingSongs([
        for (final s in remote)
          for (final item in s.items) ?item.songId,
      ]);
      for (final set in remote) {
        await _applySet(
          set,
          local: locals[set.id],
          pending: pending[set.id] ?? const [],
          songExists: songs.contains,
          log:
              !quiet.contains(set.id) &&
              ChangeRecorder.records(set.updatedBy, logChangesFor),
        );
      }
      if (remote.isNotEmpty) {
        await store.setCursor(
          bandId,
          SyncCollection.setlists,
          remote.last.revision,
        );
      }
    });
    return {for (final s in remote) s.id};
  }

  /// Pulls the server's version of the sets whose change the server refused
  /// in this run (#1260), so that they are undone at once; a set the server
  /// does not send back (not visible to the person, or never created) is
  /// removed from this device with its items. Undone sets are not recorded
  /// as changes of others (ADR-0045).
  Future<int> pullUndone({String? logChangesFor}) => undone.pullAgain(
    SyncCollection.setlists,
    RefusedRecord.set,
    pull: (band, quiet) =>
        _pull(band, logChangesFor: logChangesFor, quiet: quiet),
    remove: (ids) => db.transaction(() async {
      await (db.delete(db.setItems)..where((i) => i.setId.isIn(ids))).go();
      await (db.delete(db.setlists)..where((s) => s.id.isIn(ids))).go();
      await (db.delete(db.syncOutbox)..where(
            (o) =>
                o.collection.equals(SyncCollection.setlists) &
                o.recordId.isIn(ids),
          ))
          .go();
      _log.info('Removed ${ids.length} sets the server no longer shows');
    }),
  );

  /// Stores [remote] as the server state, e.g. a set the user plays as a
  /// substitute (ADR-0061), which is never changed on this device.
  Future<void> apply(
    RemoteSet remote, {
    required SetlistEntry? local,
    required bool Function(String songId) songExists,
  }) => _applySet(
    remote,
    local: local,
    pending: const [],
    songExists: songExists,
  );

  Future<void> _applySet(
    RemoteSet remote, {
    required SetlistEntry? local,
    required List<OutboxEntry> pending,
    required bool Function(String songId) songExists,
    bool log = false,
  }) async {
    if (local != null && remote.revision <= local.revision) return;
    if (local != null && pending.isNotEmpty) {
      final fingerprint = _fingerprint(remote);
      // Sent by this device, or the same change was made on both sides.
      final own =
          pending.any((e) => e.sent == fingerprint) ||
          _fingerprint(await _toRemote(local)) == fingerprint;
      if (!own && local.revision > 0) {
        // Someone else changed the set. A change of a person is still
        // pushed; the server takes it if the others only froze plays
        // (#2136), else it is refused and told ([push]). What the app froze
        // by itself gives way here and is frozen again after the pull
        // (#2029).
        if (!pending.every((e) => e.automatic)) return;
        for (final entry in pending) {
          await store.done(entry);
        }
      } else {
        // This device's version reached the server, but the answer got
        // lost (#1245, #2029): what changed here since is pushed on top of
        // it, as a change also when the set was new.
        await (db.update(db.setlists)..where((s) => s.id.equals(remote.id)))
            .write(SetlistsCompanion(revision: Value(remote.revision)));
        return;
      }
    }
    if (log && changes != null) {
      final before = local == null
          ? const <SetItemEntry>[]
          : await (db.select(
              db.setItems,
            )..where((i) => i.setId.equals(remote.id))).get();
      await changes!.set(local, before, remote, songExists: songExists);
    }
    final dates = remote.gigDate == null
        ? (gigDate: null, extraDates: const <DateTime>[])
        : splitGigDates([
            remote.gigDate!.toLocal(),
            for (final d in remote.extraDates) d.toLocal(),
          ]);
    await db
        .into(db.setlists)
        .insertOnConflictUpdate(
          SetlistsCompanion.insert(
            id: remote.id,
            bandId: remote.bandId,
            name: remote.name,
            // Sorted again: an older app may have moved the first date
            // after the further ones (ADR-0088 §2).
            gigDate: Value(dates.gigDate),
            extraDates: Value(dates.extraDates),
            venue: Value(remote.venue),
            origin: Value(remote.origin),
            revision: Value(remote.revision),
            updatedAt: DateTime.now(),
            deleted: Value(remote.deleted),
            deletedAt: Value(remote.deletedAt),
            purged: Value(remote.purged),
            updatedBy: Value(remote.updatedBy),
            lineup: Value(remote.lineupCustom ? remote.lineup : const []),
            lineupContacts: Value(
              remote.lineupCustom ? remote.lineupContacts : const [],
            ),
            lineupCustom: Value(remote.lineupCustom),
          ),
        );
    await (db.delete(
      db.setItems,
    )..where((i) => i.setId.equals(remote.id))).go();
    // The items are written by people of the band through the API, so an ID
    // may be that of an item in another set, also of another band. It must
    // not take that item away: this one gets a new ID.
    final taken = (await SyncStore.byId(
      [for (final i in remote.items) i.id],
      (chunk) => (db.select(db.setItems)..where((i) => i.id.isIn(chunk))).get(),
      (i) => i.id,
    )).keys.toSet();
    // A deleted set keeps its items for the trash (ADR-0043).
    for (final (position, item) in remote.items.indexed) {
      var songId = item.songId;
      String? missingSongId;
      if (songId != null && !songExists(songId)) {
        // Not (yet) on this device: shown as "song missing" and filled in
        // once the song arrives ([resolveMissingSongs], #1267).
        missingSongId = songId;
        songId = null;
      }
      await db
          .into(db.setItems)
          .insert(
            SetItemsCompanion.insert(
              id: item.id.isNotEmpty && taken.add(item.id)
                  ? item.id
                  : _uuid.v4(),
              setId: remote.id,
              songId: Value(songId),
              missingSongId: Value(missingSongId),
              position: position,
              transpose: Value(item.transpose),
              sequence: Value(item.sequence),
              note: Value(item.note),
              type: item.type,
              icon: Value(item.icon),
              details: Value(item.details),
              played: Value(item.played),
              extra: Value(item.extraJson),
            ),
          );
    }
  }

  /// Fills in the song of the "song missing" items whose song is on this
  /// device now (#1267): a set pulled before its song, e.g. while the
  /// song's create was still on its way to the server, shows the song once
  /// it arrives, as the server's item does. Returns the number of items.
  Future<int> resolveMissingSongs() async {
    final n = await db.customUpdate(
      'UPDATE set_items SET song_id = missing_song_id, missing_song_id = NULL '
      'WHERE missing_song_id IS NOT NULL '
      'AND missing_song_id IN (SELECT id FROM songs)',
      updates: {db.setItems},
      updateKind: UpdateKind.update,
    );
    if (n > 0) _log.info('Filled in the songs of $n set items');
    return n;
  }

  /// What a person sees of [set], to recognize a version this device sent:
  /// without the fields the server fills in or orders itself.
  static String _fingerprint(RemoteSet set) => jsonEncode([
    set.name,
    set.gigDate?.millisecondsSinceEpoch,
    if (set.gigDate != null)
      [for (final d in set.extraDates) d.millisecondsSinceEpoch],
    set.venue ?? '',
    [for (final i in set.items) i.toJson()],
    set.deleted,
    set.lineupCustom,
    if (set.lineupCustom) ...[
      [...set.lineup]..sort(),
      [...set.lineupContacts]..sort(),
    ],
  ]);

  /// The set as this device has it, with its items.
  Future<RemoteSet> _toRemote(SetlistEntry set) async {
    final items =
        await (db.select(db.setItems)
              ..where((i) => i.setId.equals(set.id))
              ..orderBy([(i) => OrderingTerm.asc(i.position)]))
            .get();
    return RemoteSet(
      id: set.id,
      bandId: set.bandId,
      name: set.name,
      gigDate: set.gigDate,
      extraDates: set.extraDates,
      venue: set.venue,
      origin: set.origin,
      items: [for (final i in items) RemoteSetItem.fromEntry(i)],
      revision: set.revision,
      deleted: set.deleted,
      deletedAt: set.deletedAt,
      purged: set.purged,
      lineup: set.lineupCustom ? set.lineup : const [],
      lineupContacts: set.lineupCustom ? set.lineupContacts : const [],
      lineupCustom: set.lineupCustom,
    );
  }

  Future<PushResult> push(OutboxEntry entry) async {
    final set = await (db.select(
      db.setlists,
    )..where((s) => s.id.equals(entry.recordId))).getSingleOrNull();
    if (set == null || set.bandId == localBandId) {
      await store.done(entry);
      return PushResult.skipped;
    }
    final create = set.revision == 0;
    if (create && set.deleted) {
      await store.done(entry);
      return PushResult.skipped;
    }
    final remote = await _toRemote(set);
    await store.sending(entry, _fingerprint(remote));
    try {
      store.checkDiscarded(entry);
      RemoteSet stored;
      try {
        stored = await backend.pushSet(remote, create: create);
      } on BackendException catch (e) {
        // Created on another device meanwhile (same record ID); an error
        // that may go away is sent again as it is (#1268).
        if (!create || !e.retryCreateAsUpdate) rethrow;
        stored = await backend.pushSet(remote, create: false);
      }
      await db.transaction(() async {
        await (db.update(db.setlists)..where((s) => s.id.equals(set.id))).write(
          SetlistsCompanion(
            revision: Value(stored.revision),
            updatedBy: Value(stored.updatedBy),
            // The server counts a deletion it learns of late from then on
            // (ADR-0043).
            deletedAt: set.deleted
                ? Value.absentIfNull(stored.deletedAt)
                : const Value.absent(),
          ),
        );
        await store.done(entry);
      });
      return PushResult.done;
    } on BackendException catch (e) {
      final outdated = e.kind == BackendErrorKind.conflict;
      if (outdated || e.refused) {
        // No (longer) permission, or a validation error: sending it again
        // gets the same answer, so the change is undone (#1260); the same
        // for a change of a set someone else changed meanwhile (#2029).
        _log.warning('Set ${set.id} refused by the server, undone', e);
        await undone.undo(
          entry,
          tell: !(outdated && entry.automatic),
          (
            kind: outdated ? RefusedRecord.outdatedSet : RefusedRecord.set,
            id: set.id,
            name: set.name,
            songTitle: null,
          ),
          collection: SyncCollection.setlists,
          scope: set.bandId,
          revision: set.revision,
          setRevision: (before) =>
              (db.update(db.setlists)..where((s) => s.id.equals(set.id))).write(
                SetlistsCompanion(revision: Value(before)),
              ),
        );
        return PushResult.skipped;
      }
      rethrow;
    }
  }
}
