import 'dart:convert';

import 'package:chordpro/chordpro.dart' show Subdivision;
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../data/database.dart';
import '../../data/outbox.dart';
import '../../data/song_repository.dart';
import '../../util/log.dart';
import '../sync_backend.dart';
import 'refused_changes.dart';
import 'sync_store.dart';

const _log = Log('sync');
const _uuid = Uuid();

/// Sync of personal adjustments with the account (ADR-0020): delta pull per
/// user, one server record per user and song. The fields of one adjustment are
/// merged: a device sends which ones changed on it, and the server keeps its
/// values of the others; for the same field the last one sent wins (#2028).
class OverlaySync {
  OverlaySync(this.db, this.backend, this.store, {RefusedChanges? undone})
    : undone = undone ?? RefusedChanges(store);

  final AppDatabase db;
  final SyncBackend backend;
  final SyncStore store;

  /// Changes of adjustments the server refused for good (#1260).
  final RefusedChanges undone;

  /// Server record ID of the adjustments of [userId] for [songId]: the same
  /// on every device, so two devices never create two records.
  static String overlayServerId(String userId, String songId) =>
      _uuid.v5(Namespace.url.value, 'setding:overlay:$userId:$songId');

  /// The fields of layer 3 as stored on the server.
  static Map<String, dynamic> overlayData(SongOverlay o) => {
    'transpose': o.transpose,
    'capo_fret': o.capoFret,
    'font_scale': o.fontScale,
    'notes': o.notes,
    'chord_view': o.chordView?.name,
    // For older app versions, which only know Nashville numbers.
    'nashville': o.chordView?.isDegrees,
    'live_view': o.liveView,
    'hide_annotations': o.hideAnnotations,
    // Null follows the setting of the device (#1493); older app versions
    // read it as all chords and choruses not stacked.
    'verse_chords': o.verseChords?.name,
    'stacked_choruses': o.stackedChoruses,
    // The values older app versions write for every song (all chords,
    // choruses not stacked) are a choice only with these marks.
    if (o.verseChords == VerseChords.all) 'verse_chords_chosen': true,
    if (o.stackedChoruses == false) 'stacked_choruses_chosen': true,
    'click_grouping': o.clickGrouping,
    'click_subdivision': o.clickSubdivision?.name,
    // Null follows the personal setting (#1666).
    'click_accent': o.clickAccent,
    // Null follows the setting of the device and the song (#1501).
    'diagrams': o.diagrams,
    // Null cuts off the white margin of PDFs, the default (#1578).
    'crop_pdf': o.cropPdf,
    // Null follows the personal setting (ADR-0082).
    'note_space': o.noteSpace?.name,
    // A key for each note, so those of two devices are merged (ADR-0091).
    ...?o.partNotes?.toData(),
  };

  /// How verses show their chords in the server overlay's [data]:
  /// `verse_chords` (#521), before it `first_verse_chords_only` (#518);
  /// null follows the setting of the device (#1493). Older app versions
  /// write all chords for every song, so that counts as a choice only with
  /// `verse_chords_chosen`; values of newer clients count as no choice.
  static VerseChords? verseChordsOf(Map<String, dynamic> data) {
    final name = data['verse_chords'];
    final mode = name is String
        ? VerseChords.values.asNameMap()[name]
        : data['first_verse_chords_only'] == true
        ? VerseChords.first
        : null;
    if (mode == VerseChords.all && data['verse_chords_chosen'] != true) {
      return null;
    }
    return mode;
  }

  /// Whether choruses are stacked in the server overlay's [data] (#953);
  /// null follows the setting of the device (#1493). Older app versions
  /// write false for every song, so that counts as a choice only with
  /// `stacked_choruses_chosen`.
  static bool? stackedChorusesOf(Map<String, dynamic> data) =>
      data['stacked_choruses'] == true
      ? true
      : data['stacked_choruses'] == false &&
            data['stacked_choruses_chosen'] == true
      ? false
      : null;

  Future<int> pull(String userId) async => (await _pull(userId)).length;

  /// [pull]; returns the IDs of the songs whose adjustments the server
  /// sent.
  Future<Set<String>> _pull(String userId) async {
    final since = await store.cursor(userId, SyncCollection.overlays);
    final remote = await backend.pullOverlays(since);
    store.checkStop();
    // Another person's adjustments: the account changed while the request
    // ran (#1779); this account's are pulled at its next sync.
    if (remote.isEmpty || remote.any((o) => o.userId != userId)) {
      return const {};
    }
    await db.transaction(() async {
      final songIds = [for (final o in remote) o.songId];
      final locals = await SyncStore.byId(
        songIds,
        (chunk) => (db.select(
          db.personalOverlays,
        )..where((o) => o.ownerId.equals(userId) & o.songId.isIn(chunk))).get(),
        (o) => o.songId,
      );
      final dirty = await store.dirty(SyncCollection.overlays, [
        for (final id in songIds) overlayRecordId(userId, id),
      ]);
      final songs = await store.existingSongs(songIds);
      for (final o in remote) {
        final local = locals[o.songId];
        if (local != null && o.revision <= local.revision) continue;
        if (dirty.contains(overlayRecordId(userId, o.songId))) {
          // Not while its song is deleted here: the change is dropped then
          // and sent again as new once the song is back (#1267).
          if (local != null && !o.deleted && await store.songLive(o.songId)) {
            // What changed here stays and is pushed on top of the server's
            // version, also of an adjustment that is new here but on the
            // server already (another device of the person, or a create
            // whose answer got lost, #1267).
            await _merge(local, o, since: _synced(local));
          }
          continue;
        }
        if (o.deleted) {
          await (db.delete(db.personalOverlays)..where(
                (x) => x.ownerId.equals(userId) & x.songId.equals(o.songId),
              ))
              .go();
          continue;
        }
        if (!songs.contains(o.songId)) {
          // The song is not here (yet): pulled again when one arrives.
          await store.skipped(userId, SyncCollection.overlays, o.revision);
          continue;
        }
        await _write(o);
      }
      await store.setCursor(
        userId,
        SyncCollection.overlays,
        remote.last.revision,
      );
    });
    return {for (final o in remote) o.songId};
  }

  /// Stores [o] on this device; [synced] is what the server has, unless it
  /// is [o] itself.
  Future<void> _write(RemoteOverlay o, {Map<String, dynamic>? synced}) => db
      .into(db.personalOverlays)
      .insertOnConflictUpdate(
        _read(o)
            .copyWith(
              syncedData: Value(jsonEncode(synced ?? _fields(_read(o)))),
            )
            .toCompanion(false)
            .copyWith(capo: const Value.absent()),
      );

  /// [o] as this device reads it: a value it does not know counts as none.
  static SongOverlay _read(RemoteOverlay o) {
    final d = o.data;
    return SongRepository.defaultOverlay(o.songId, ownerId: o.userId).copyWith(
      transpose: (d['transpose'] as num?)?.toInt() ?? 0,
      capoFret: Value((d['capo_fret'] as num?)?.toInt()),
      fontScale: (d['font_scale'] as num?)?.toDouble() ?? 1.0,
      notes: Value(d['notes'] as String?),
      chordView: Value(chordViewOf(d['chord_view'], d['nashville'])),
      liveView: Value(d['live_view'] as String?),
      hideAnnotations: d['hide_annotations'] == true,
      verseChords: Value(verseChordsOf(d)),
      stackedChoruses: Value(stackedChorusesOf(d)),
      // Anything but a boolean counts as no choice.
      diagrams: Value(switch (d['diagrams']) {
        final bool on => on,
        _ => null,
      }),
      cropPdf: Value(switch (d['crop_pdf']) {
        final bool on => on,
        _ => null,
      }),
      midi: Value(o.midi),
      midiPrograms: Value(o.midiPrograms),
      clickGrouping: Value(d['click_grouping'] as String?),
      // Values of newer clients count as the personal setting.
      clickSubdivision: Value(
        Subdivision.values.asNameMap()[d['click_subdivision']],
      ),
      clickAccent: Value(switch (d['click_accent']) {
        final bool on => on,
        _ => null,
      }),
      // Values of newer clients count as the personal setting.
      noteSpace: Value(NoteSpace.values.asNameMap()[d['note_space']]),
      partNotes: Value(PartNotes.fromData(d)),
      revision: o.revision,
    );
  }

  /// All fields of an adjustment by the names the server knows them by:
  /// those of [overlayData], and the keyboard programs. Compared as this
  /// device reads them ([_read]), so a value it does not know, or an older
  /// app wrote differently, is no change made here.
  static Map<String, dynamic> _fields(SongOverlay o) => {
    ...overlayData(o),
    'midi': o.midi?.toJson(),
    'midi_programs': o.midiPrograms?.toJson(),
  };

  /// The fields of [local] the server is known to have; those of an
  /// adjustment without any for a new one; null when not known (before
  /// schema 67).
  static Map<String, dynamic>? _synced(SongOverlay local) =>
      switch (local.syncedData) {
        final json? => jsonDecode(json) as Map<String, dynamic>,
        null when local.revision == 0 => _fields(
          SongRepository.defaultOverlay(local.songId, ownerId: local.ownerId),
        ),
        null => null,
      };

  /// The fields of [local] that differ from [since]; all of them when that
  /// is not known.
  static Set<String> _changed(SongOverlay local, Map<String, dynamic>? since) {
    final now = _fields(local);
    return {
      for (final key in {
        ...now.keys,
        ...?since?.keys,
        // Left out when they do not apply ([overlayData]).
        'verse_chords_chosen',
        'stacked_choruses_chosen',
      })
        if (since == null || !_same(now[key], since[key])) key,
    };
  }

  static bool _same(Object? a, Object? b) =>
      a == b || (a is! num && b is! num && jsonEncode(a) == jsonEncode(b));

  /// Stores the server's version [remote] with what changed on this device
  /// [since] the fields it had in common with the server.
  Future<void> _merge(
    SongOverlay local,
    RemoteOverlay remote, {
    required Map<String, dynamic>? since,
  }) {
    final changed = _changed(local, since);
    final now = _fields(local);
    final server = _fields(_read(remote));
    return _write(
      RemoteOverlay(
        id: remote.id,
        userId: remote.userId,
        songId: remote.songId,
        data: {
          for (final key in {...server.keys, ...now.keys})
            key: changed.contains(key) ? now[key] : server[key],
        },
        midi: changed.contains('midi') ? local.midi : remote.midi,
        midiPrograms: changed.contains('midi_programs')
            ? local.midiPrograms
            : remote.midiPrograms,
        revision: remote.revision,
      ),
      synced: server,
    );
  }

  /// Pulls the server's version of the adjustments of [userId] whose change
  /// the server refused in this run (#1260), so that they are undone at
  /// once; an adjustment the server does not send back is removed from
  /// this device. The shared song is never touched (ADR-0006).
  Future<int> pullUndone(String userId) => undone.pullAgain(
    SyncCollection.overlays,
    RefusedRecord.adjustment,
    pull: (user, _) => _pull(user),
    remove: (songIds) => (db.delete(
      db.personalOverlays,
    )..where((o) => o.ownerId.equals(userId) & o.songId.isIn(songIds))).go(),
  );

  Future<PushResult> push(OutboxEntry entry, String userId) async {
    final (owner, songId) = parseOverlayRecordId(entry.recordId);
    // Another person's change on a shared device: pushed when they sync.
    if (owner != userId) return PushResult.skipped;
    final row =
        await (db.select(db.personalOverlays).join([
              innerJoin(
                db.songs,
                db.songs.id.equalsExp(db.personalOverlays.songId),
              ),
            ])..where(
              db.personalOverlays.ownerId.equals(owner) &
                  db.personalOverlays.songId.equals(songId),
            ))
            .getSingleOrNull();
    if (row == null || row.readTable(db.songs).libraryId == localBandId) {
      await store.done(entry);
      return PushResult.skipped;
    }
    final overlay = row.readTable(db.personalOverlays);
    final song = row.readTable(db.songs);
    if (song.deleted) {
      // A deletion of this device still to push may not reach the server
      // (a conflict the person resolves with the server's version): the
      // change waits for it (#1245). Otherwise the server deletes the
      // adjustment with the song. A deletion the server refused in this
      // run is undone after the push: the change waits for the next sync
      // as well (#1267).
      if ((await store.dirty(SyncCollection.songs, [songId])).isNotEmpty ||
          undone.ids(RefusedRecord.song).contains(songId)) {
        return PushResult.skipped;
      }
      // Sent again as new once the song is back (#1267): the server's
      // adjustment is deleted with the song, and the revision it had would
      // keep this one back for good (#1781).
      await db.transaction(() async {
        await (db.update(db.personalOverlays)
              ..where((o) => o.ownerId.equals(owner) & o.songId.equals(songId)))
            .write(const PersonalOverlaysCompanion(revision: Value(0)));
        await store.done(entry);
      });
      return PushResult.skipped;
    }
    if (song.revision == 0) return PushResult.skipped; // the song comes first
    final remote = RemoteOverlay(
      id: overlayServerId(owner, songId),
      userId: owner,
      songId: songId,
      data: overlayData(overlay),
      midi: overlay.midi,
      midiPrograms: overlay.midiPrograms,
      changedKeys: _changed(overlay, _synced(overlay)),
    );
    try {
      store.checkDiscarded(entry);
      final create = overlay.revision == 0;
      RemoteOverlay stored;
      try {
        stored = await backend.pushOverlay(remote, create: create);
      } on BackendException catch (e) {
        // Created by another device of the same person (same record ID);
        // an error that may go away is sent again as it is (#1268).
        if (!create || !e.retryCreateAsUpdate) rethrow;
        stored = await backend.pushOverlay(remote, create: false);
      }
      await db.transaction(() async {
        // With what another device had changed; a change made here while
        // this one was sent stays.
        final now =
            await (db.select(db.personalOverlays)..where(
                  (o) => o.ownerId.equals(owner) & o.songId.equals(songId),
                ))
                .getSingleOrNull();
        if (now != null) await _merge(now, stored, since: _fields(overlay));
        await store.done(entry);
      });
      return PushResult.done;
    } on BackendException catch (e) {
      if (e.refused) {
        // No (longer) permission, or a validation error: sending it again
        // gets the same answer, so the change is undone (#1260).
        _log.warning('Overlay ${entry.recordId} refused, undone', e);
        await undone.undo(
          entry,
          (
            kind: RefusedRecord.adjustment,
            id: songId,
            name: song.title,
            songTitle: song.title,
          ),
          collection: SyncCollection.overlays,
          scope: owner,
          revision: overlay.revision,
          setRevision: (before) =>
              (db.update(db.personalOverlays)..where(
                    (o) => o.ownerId.equals(owner) & o.songId.equals(songId),
                  ))
                  .write(PersonalOverlaysCompanion(revision: Value(before))),
        );
        return PushResult.skipped;
      }
      rethrow;
    }
  }
}
