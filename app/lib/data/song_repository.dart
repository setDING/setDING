import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'attachment_storage.dart';
import 'database.dart';
import 'deletions.dart';
import 'outbox.dart';
import 'song_list_entry.dart';
import 'song_meta.dart';
import 'text.dart';

export 'song_attachments.dart';
export 'song_list_entry.dart';
export 'song_meta.dart';

const _uuid = Uuid();

/// Owner of personal adjustments of songs in [libraryId] for [userId]
/// (ADR-0020).
String overlayOwnerFor(String libraryId, String? userId) =>
    libraryId == localBandId || userId == null ? localOwnerId : userId;

/// The song [id] on this device, in any library and deleted ones too: a
/// link opens it whichever library it is in (ADR-0065 §3).
Stream<SongEntry?> watchAnySong(AppDatabase db, String id) =>
    (db.select(db.songs)..where((s) => s.id.equals(id))).watchSingleOrNull();

/// Gives [userId] the adjustments of the local owner for songs of
/// organizations, once per device after the upgrade to schema 8 (ADR-0020);
/// returns how many were taken over. Adjustments of the local library stay
/// with the local owner.
Future<int> adoptLocalOverlays(AppDatabase db, String userId) =>
    db.customUpdate(
      'UPDATE OR IGNORE personal_overlays SET owner_id = ? '
      'WHERE owner_id = ? AND song_id IN '
      '(SELECT id FROM songs WHERE library_id != ?)',
      variables: [
        Variable.withString(userId),
        Variable.withString(localOwnerId),
        Variable.withString(localBandId),
      ],
      updates: {db.personalOverlays},
      updateKind: UpdateKind.update,
    );

/// Access to songs, attachments and personal overlays of one song library:
/// an organization's library (ADR-0017), or the local library by default.
/// Lists and new songs use [libraryId]; operations on a single song use the
/// song's own library.
class SongRepository {
  SongRepository(
    this.db,
    this.storage, {
    this.libraryId = localBandId,
    this.userId,
    this.maxFileBytes = defaultMaxFileBytesOf,
  });

  final AppDatabase db;
  final AttachmentStorage storage;

  /// The maximum size of a PDF or image attachment now (ADR-0070).
  final int Function() maxFileBytes;

  /// Library whose songs are listed and to which new songs belong.
  final String libraryId;

  /// The signed-in user, or null.
  final String? userId;

  /// Whose personal adjustments of songs in [libraryId] are shown and
  /// changed (ADR-0020): the signed-in user for songs of an organization,
  /// the local owner for the local library (and without an account).
  String get overlayOwner => overlayOwnerFor(libraryId, userId);

  /// Library of the song [songId]; [libraryId] if it is unknown.
  Future<String> _libraryOf(String songId) async =>
      await (db.selectOnly(db.songs)
            ..addColumns([db.songs.libraryId])
            ..where(db.songs.id.equals(songId)))
          .map((r) => r.read(db.songs.libraryId)!)
          .getSingleOrNull() ??
      libraryId;

  /// Creator and last editor of a change in [library] (ADR-0023): the
  /// signed-in user for an organization's songs, as the server will record
  /// it; nobody for the local library.
  String? _editorIn(String library) => library == localBandId ? null : userId;

  /// Owner of the personal adjustments of [songId], by the song's library.
  Future<String> _overlayOwnerOf(String songId) async =>
      overlayOwnerFor(await _libraryOf(songId), userId);

  /// Songs sorted by `{sorttitle}` (or title); optionally filtered by a
  /// search [query] and [tags] (songs with any of them; all songs when
  /// empty).
  Stream<List<SongEntry>> watchSongs({
    String query = '',
    Set<String> tags = const {},
  }) =>
      (db.select(db.songs)
            ..where((_) => _filter(query, tags, titleOnly: false))
            ..orderBy([(_) => _order]))
          .watch();

  /// Like [watchSongs], with only what a list shows (without the ChordPro
  /// text, which can be long); with [titleOnly] the [query] searches only
  /// the titles and subtitles (#1930, #2202).
  Stream<List<SongListEntry>> watchSongList({
    String query = '',
    Set<String> tags = const {},
    SongSort sort = SongSort.title,
    bool titleOnly = false,
  }) {
    final s = db.songs;
    final hasChords = s.chordproSource.trim().length.isBiggerThanValue(0);
    final q = db.selectOnly(s)
      ..addColumns([
        s.id,
        s.title,
        s.artist,
        s.subtitle,
        s.songKey,
        s.tempo,
        s.sequence,
        s.tags,
        s.sortTitle,
        s.sortArtist,
        hasChords,
        s.chordproProblems,
        s.chordproConversions,
        s.createdBy,
        s.updatedBy,
        s.language,
        s.detectedLanguage,
        s.workId,
        s.versionLabel,
        s.reviewState,
      ])
      ..where(_filter(query, tags, titleOnly: titleOnly))
      // Title, artist and key are sorted in Dart (sortedFor).
      ..orderBy(switch (sort) {
        SongSort.recent => [OrderingTerm.desc(s.updatedAt), _order],
        _ => [_order],
      });
    return q.watch().map(
      (rows) => <SongListEntry>[
        for (final r in rows)
          SongListEntry(
            id: r.read(s.id)!,
            title: r.read(s.title)!,
            artist: r.read(s.artist),
            subtitle: r.read(s.subtitle),
            songKey: r.read(s.songKey),
            tempo: r.read(s.tempo),
            sequence: r.read(s.sequence),
            tags: r.read(s.tags),
            sortTitle: r.read(s.sortTitle),
            sortArtist: r.read(s.sortArtist),
            hasChords: r.read(hasChords) ?? true,
            problems: r.read(s.chordproProblems) ?? 0,
            conversions: r.read(s.chordproConversions) ?? 0,
            createdBy: r.read(s.createdBy),
            updatedBy: r.read(s.updatedBy),
            language: r.read(s.language) ?? r.read(s.detectedLanguage),
            languageByHand: r.read(s.language) != null,
            workId: r.read(s.workId),
            versionLabel: r.read(s.versionLabel),
            reviewState: r.read(s.reviewState),
          ),
      ].sortedFor(sort),
    );
  }

  OrderingTerm get _order => OrderingTerm.asc(
    coalesce([db.songs.sortTitle, db.songs.title]).collate(Collate.noCase),
  );

  Expression<bool> _filter(
    String query,
    Set<String> tags, {
    required bool titleOnly,
  }) {
    final s = db.songs;
    var filter = s.deleted.equals(false) & s.libraryId.equals(libraryId);
    if (tags.isNotEmpty) {
      // Songs with any of the tags (#816).
      filter =
          filter &
          Expression.or([
            for (final t in tags)
              s.tags.lower().like('%\n${t.toLowerCase()}\n%'),
          ]);
    }
    if (query.trim().isNotEmpty) {
      final match = songSearchMatch(query, titleOnly: titleOnly);
      // Full-text index (search.drift): words starting with the search
      // terms in title, subtitle, artist or lyrics, without chords (only
      // in title and subtitle with titleOnly).
      filter =
          filter &
          (match == null
              ? const Constant(false)
              : CustomExpression<bool>(
                  'songs.rowid IN (SELECT rowid FROM songs_fts '
                  "WHERE songs_fts MATCH '${match.replaceAll("'", "''")}')",
                ));
    }
    return filter;
  }

  /// The hits of a search [query] (see [songSearchMatch]) by song, marked
  /// by the full-text index itself, so that they follow the same rules as
  /// the search (word starts, accents ignored; only titles and
  /// subtitles with [titleOnly], #1930).
  Stream<Map<String, SearchHit>> watchSearchHits(
    String query, {
    bool titleOnly = false,
  }) {
    final match = songSearchMatch(query, titleOnly: titleOnly);
    if (match == null) return Stream.value(const {});
    const marks = "'$hitStart', '$hitEnd'";
    return db
        .customSelect(
          'SELECT s.id AS id, highlight(songs_fts, 0, $marks) AS title, '
          'highlight(songs_fts, 1, $marks) AS artist, '
          "snippet(songs_fts, 2, $marks, '…', 10) AS lyrics, "
          'highlight(songs_fts, 4, $marks) AS subtitle '
          'FROM songs_fts JOIN songs s ON s.rowid = songs_fts.rowid '
          'WHERE songs_fts MATCH ? AND s.library_id = ? AND s.deleted = 0',
          variables: [
            Variable.withString(match),
            Variable.withString(libraryId),
          ],
          readsFrom: {db.songs},
        )
        .watch()
        .map(
          (rows) => {
            for (final r in rows)
              r.read<String>('id'): (
                title: r.read<String>('title'),
                subtitle: r.readNullable<String>('subtitle'),
                artist: r.readNullable<String>('artist'),
                lyrics: switch (r.readNullable<String>('lyrics')) {
                  final l? when l.contains(hitStart) => l.replaceAll(
                    RegExp(r'\s*\n\s*'),
                    ' / ',
                  ),
                  _ => null,
                },
              ),
          },
        );
  }

  Stream<SongEntry?> watchSong(String id) =>
      (db.select(db.songs)
            ..where((s) => s.id.equals(id) & s.deleted.equals(false)))
          .watchSingleOrNull();

  /// The songs [ids] in that order, from any library and deleted ones too;
  /// ids not on this device are left out.
  Future<List<SongEntry>> songsByIds(List<String> ids) async {
    final byId = {
      for (final s in await (db.select(
        db.songs,
      )..where((s) => s.id.isIn(ids))).get())
        s.id: s,
    };
    return [for (final id in ids) ?byId[id]];
  }

  /// How many songs of [libraryId] are not in the trash.
  Future<int> countSongs() => _songCount().getSingle();

  /// [countSongs], again whenever it changes.
  Stream<int> watchSongCount() => _songCount().watchSingle();

  Selectable<int> _songCount() {
    final count = db.songs.id.count();
    return (db.selectOnly(db.songs)
          ..addColumns([count])
          ..where(
            db.songs.libraryId.equals(libraryId) &
                db.songs.deleted.equals(false),
          ))
        .map((r) => r.read(count) ?? 0);
  }

  Future<SongEntry?> getSong(String id) => (db.select(
    db.songs,
  )..where((s) => s.id.equals(id) & s.deleted.equals(false))).getSingleOrNull();

  /// Creates a song. Title and artist from the source take precedence;
  /// [title]/[artist] are used for songs without ChordPro text (PDF only).
  /// [id]: kept when the local library is restored (ADR-0054); default a
  /// new one.
  Future<String> createSong({
    String source = '',
    String? title,
    String? artist,
    String? id,
  }) async {
    final meta = SongMeta.fromSource(source);
    final newId = id ?? _uuid.v4();
    final now = DateTime.now();
    await _write(() async {
      await db
          .into(db.songs)
          .insert(
            SongsCompanion.insert(
              id: newId,
              libraryId: libraryId,
              chordproSource: Value(source),
              title: meta.title ?? blankToNull(title) ?? '',
              artist: Value(meta.artist ?? blankToNull(artist)),
              songKey: Value(meta.key),
              sequence: Value(meta.sequence),
              tempo: Value(meta.tempo),
              sortTitle: Value(meta.sortTitle),
              sortArtist: Value(meta.sortArtist),
              tags: Value(meta.tagsColumn),
              subtitle: Value(meta.subtitle),
              searchText: Value(meta.searchText),
              chordproProblems: Value(meta.problems),
              chordproConversions: Value(meta.conversions),
              detectedLanguage: Value(meta.language),
              updatedAt: now,
              createdAt: Value(now),
              createdBy: Value(_editorIn(libraryId)),
              updatedBy: Value(_editorIn(libraryId)),
            ),
          );
      await markDirty(db, SyncCollection.songs, newId, scope: libraryId);
    });
    return newId;
  }

  /// Saves a new ChordPro source and refreshes the extracted metadata.
  Future<void> updateSource(String id, String source) async {
    final meta = SongMeta.fromSource(source);
    await _write(() async {
      final existing = await getSong(id);
      if (existing == null) return;
      await (db.update(db.songs)..where((s) => s.id.equals(id))).write(
        SongsCompanion(
          chordproSource: Value(source),
          title: Value(meta.title ?? existing.title),
          artist: Value(meta.artist ?? existing.artist),
          songKey: Value(meta.key),
          sequence: Value(meta.sequence),
          tempo: Value(meta.tempo),
          sortTitle: Value(meta.sortTitle),
          sortArtist: Value(meta.sortArtist),
          tags: Value(meta.tagsColumn),
          subtitle: Value(meta.subtitle),
          searchText: Value(meta.searchText),
          chordproProblems: Value(meta.problems),
          chordproConversions: Value(meta.conversions),
          detectedLanguage: Value(meta.language),
          updatedAt: Value(DateTime.now()),
          updatedBy: Value(_editorIn(existing.libraryId)),
        ),
      );
      await markDirty(db, SyncCollection.songs, id, scope: existing.libraryId);
    });
  }

  /// All tags used in the library, sorted.
  Stream<List<String>> watchTags() =>
      watchTagCounts().map((counts) => counts.keys.toList());

  /// The tags used in the library, sorted, each with the number of songs
  /// that have it (#1552).
  Stream<Map<String, int>> watchTagCounts() =>
      (db.selectOnly(db.songs)
            ..addColumns([db.songs.tags])
            ..where(
              db.songs.deleted.equals(false) &
                  db.songs.libraryId.equals(libraryId) &
                  db.songs.tags.isNotNull(),
            ))
          .watch()
          .map((rows) {
            // Tags are matched case-insensitively; show one spelling per
            // tag (the first in sort order, e.g. "Rock" before "rock").
            final byKey = <String, String>{};
            final counts = <String, int>{};
            for (final r in rows) {
              final keys = <String>{};
              for (final t in (r.read(db.songs.tags) ?? '').split('\n')) {
                if (t.isEmpty) continue;
                final key = t.toLowerCase();
                final known = byKey[key];
                if (known == null || t.compareTo(known) < 0) byKey[key] = t;
                // A tag written twice in a song counts once.
                if (keys.add(key)) counts[key] = (counts[key] ?? 0) + 1;
              }
            }
            final keys = byKey.keys.toList()..sort();
            return {for (final k in keys) byKey[k]!: counts[k]!};
          });

  /// The ids of the library's songs with [tag], matched without case.
  Future<List<String>> songIdsWithTag(String tag) async {
    final s = db.songs;
    final rows =
        await (db.selectOnly(s)
              ..addColumns([s.id])
              ..where(
                s.deleted.equals(false) &
                    s.libraryId.equals(libraryId) &
                    s.tags.lower().like('%\n${tag.toLowerCase()}\n%'),
              ))
            .get();
    return [for (final r in rows) r.read(s.id)!];
  }

  /// Rewrites the sources of [songIds] with [change], e.g.
  /// `cp.mapSourceTags` to rename a tag (#1552); songs whose source stays
  /// the same are not written. Returns how many songs changed.
  Future<int> changeTags(
    Iterable<String> songIds,
    String Function(String source) change,
  ) async {
    var changed = 0;
    for (final id in songIds) {
      final song = await getSong(id);
      if (song == null) continue;
      final source = change(song.chordproSource);
      if (source == song.chordproSource) continue;
      await updateSource(id, source);
      changed++;
    }
    return changed;
  }

  /// The languages of the songs of [libraryId] (ADR-0053): set by hand or
  /// detected, and the empty string when a song has neither (#843).
  Stream<Set<String>> watchLanguages() {
    final s = db.songs;
    final language = coalesce([
      s.language,
      s.detectedLanguage,
      const Constant(''),
    ]);
    return (db.selectOnly(s, distinct: true)
          ..addColumns([language])
          ..where(s.deleted.equals(false) & s.libraryId.equals(libraryId)))
        .watch()
        .map((rows) => {for (final r in rows) r.read(language)!});
  }

  /// How many songs of [libraryId] that are not in the trash share each
  /// group of versions (ADR-0053, ADR-0077), and whether they are in more
  /// than one language (set by hand or detected; unknown counts as one).
  Stream<Map<String, WorkVersions>> watchWorkCounts() {
    final s = db.songs;
    final count = s.id.count();
    const languages = CustomExpression<int>(
      "COUNT(DISTINCT COALESCE(language, detected_language, ''))",
    );
    return (db.selectOnly(s)
          ..addColumns([s.workId, count, languages])
          ..where(
            s.deleted.equals(false) &
                s.libraryId.equals(libraryId) &
                s.workId.isNotNull(),
          )
          ..groupBy([s.workId]))
        .watch()
        .map(
          (rows) => {
            for (final r in rows)
              r.read(s.workId)!: (
                count: r.read(count)!,
                languages: r.read(languages)! > 1,
              ),
          },
        );
  }

  /// The language of [id] detected from its lyrics (ADR-0053), or null.
  Future<String?> detectedLanguage(String id) =>
      (db.selectOnly(db.songs)
            ..addColumns([db.songs.detectedLanguage])
            ..where(db.songs.id.equals(id)))
          .map((r) => r.read(db.songs.detectedLanguage))
          .getSingleOrNull();

  /// Recomputes the stored metadata of all songs from their ChordPro
  /// source (used after a database upgrade).
  Future<void> refreshAllMetadata() async {
    final all = [
      for (final song in await db.select(db.songs).get())
        if (song.chordproSource.trim().isNotEmpty) song,
    ];
    final metas = await songMetas([for (final s in all) s.chordproSource]);
    await db.transaction(() async {
      for (final (i, song) in all.indexed) {
        final meta = metas[i];
        await (db.update(db.songs)..where((s) => s.id.equals(song.id))).write(
          SongsCompanion(
            sortTitle: Value(meta.sortTitle),
            sortArtist: Value(meta.sortArtist),
            tags: Value(meta.tagsColumn),
            subtitle: Value(meta.subtitle),
            searchText: Value(meta.searchText),
            sequence: Value(meta.sequence),
            chordproProblems: Value(meta.problems),
            chordproConversions: Value(meta.conversions),
            detectedLanguage: Value(meta.language),
          ),
        );
      }
    });
  }

  /// Updates title and artist of a song without ChordPro metadata.
  Future<void> updateTitleArtist(String id, String title, String? artist) =>
      _write(() async {
        final existing = await getSong(id);
        if (existing == null) return;
        await (db.update(db.songs)..where((s) => s.id.equals(id))).write(
          SongsCompanion(
            title: Value(title.trim()),
            artist: Value(blankToNull(artist)),
            updatedAt: Value(DateTime.now()),
            updatedBy: Value(_editorIn(existing.libraryId)),
          ),
        );
        await markDirty(
          db,
          SyncCollection.songs,
          id,
          scope: existing.libraryId,
        );
      });

  // Language versions (ADR-0053) ---------------------------------------------

  /// Links [a] and [b] as language versions of one work (ADR-0053): both get
  /// the same group ID, a new one if neither has one. Linking two groups
  /// moves the smaller one (on a tie the one of [b]) into the other. Both
  /// songs must be in the same library.
  ///
  /// Only songs [mayEdit] allows are moved (the server refuses the others,
  /// ADR-0023): if the preferred way would move another, the other group
  /// moves instead. Returns false, changing nothing, when neither way works.
  Future<bool> linkLanguageVersions(
    String a,
    String b, {
    bool Function(SongEntry song)? mayEdit,
  }) => _write(() async {
    if (a == b) return true;
    final songA = await getSong(a);
    final songB = await getSong(b);
    if (songA == null || songB == null) return false;
    if (songA.libraryId != songB.libraryId) {
      throw ArgumentError('Language versions belong to one library');
    }
    final library = songA.libraryId;
    final workA = songA.workId;
    final workB = songB.workId;
    if (workA != null && workA == workB) return true;
    Future<List<SongEntry>> group(SongEntry song) async =>
        song.workId == null ? [song] : await _workSongs(library, song.workId!);
    final groupA = await group(songA);
    final groupB = await group(songB);
    bool movable(List<SongEntry> songs) =>
        mayEdit == null || songs.every(mayEdit);
    // (target group ID, songs moved into it), in order of preference.
    final ways = <(String, List<SongEntry>)>[
      if (workA == null && workB == null)
        (_uuid.v4(), [songA, songB])
      else if (workA == null)
        (workB!, groupA)
      else if (workB == null)
        (workA, groupB)
      else if (groupB.length > groupA.length)
        (workB, groupA)
      else
        (workA, groupB),
      // The other way round.
      if (workB != null) (workB, groupA),
      if (workA != null) (workA, groupB),
    ];
    for (final (target, moved) in ways) {
      if (!movable(moved)) continue;
      for (final song in moved) {
        if (song.workId == target) continue;
        await _setLink(song.id, library, SongLinkField.workId, target);
      }
      return true;
    }
    return false;
  });

  /// Changes the language versions of [id] at once (ADR-0053, #851): takes
  /// the songs of [remove] out of its group, then links the songs of [add]
  /// to it as [linkLanguageVersions] does, with [mayEdit].
  ///
  /// Returns the songs of [add] that could not be linked and the group ID
  /// every touched song had before, for [setWorkId] to undo the change.
  Future<({List<String> notLinked, Map<String, String?> before})>
  updateLanguageVersions(
    String id, {
    Iterable<String> add = const [],
    Iterable<String> remove = const [],
    bool Function(SongEntry song)? mayEdit,
  }) async {
    final before = <String, String?>{};
    Future<void> remember(String songId) async {
      final song = await getSong(songId);
      if (song == null) return;
      final group = song.workId == null
          ? [song]
          : await _workSongs(song.libraryId, song.workId!);
      for (final s in group) {
        before.putIfAbsent(s.id, () => s.workId);
      }
    }

    for (final s in [id, ...add, ...remove]) {
      await remember(s);
    }
    for (final s in remove) {
      if (s == id) continue;
      final song = await getSong(s);
      if (song == null || (mayEdit != null && !mayEdit(song))) continue;
      await unlinkLanguageVersion(s);
    }
    final notLinked = <String>[];
    for (final s in add) {
      if (!await linkLanguageVersions(id, s, mayEdit: mayEdit)) {
        notLinked.add(s);
      }
    }
    return (notLinked: notLinked, before: before);
  }

  /// Puts [id] into the group [work] again, e.g. to undo
  /// [unlinkLanguageVersion] (ADR-0053).
  Future<void> setWorkId(String id, String? work) => _write(() async {
    final song = await getSong(id);
    if (song == null || song.workId == work) return;
    await _setLink(id, song.libraryId, SongLinkField.workId, work);
  });

  /// The [limit] songs of the library created last, not in the trash,
  /// newest first; songs without a known creation date are left out
  /// (*Newest songs* on the overview, ADR-0045, #868).
  Stream<List<SongEntry>> watchNewestSongs({int limit = 5}) =>
      (db.select(db.songs)
            ..where(
              (s) =>
                  s.libraryId.equals(libraryId) &
                  s.deleted.equals(false) &
                  s.createdAt.isNotNull(),
            )
            ..orderBy([
              (s) => OrderingTerm.desc(s.createdAt),
              (s) => OrderingTerm.asc(s.title),
            ])
            ..limit(limit))
          .watch();

  /// The language versions of the work of [id] that are not in the trash,
  /// including [id] itself; empty while it has no group (ADR-0053).
  Stream<List<SongEntry>> watchLanguageVersions(String id) => db
      .customSelect(
        'SELECT o.* FROM songs s JOIN songs o '
        'ON o.work_id = s.work_id AND o.library_id = s.library_id '
        'WHERE s.id = ? AND o.deleted = 0 ORDER BY o.title',
        variables: [Variable.withString(id)],
        readsFrom: {db.songs},
      )
      .watch()
      .map((rows) => [for (final r in rows) db.songs.map(r.data)]);

  /// Songs of [library] in the group [work], also those in the trash:
  /// restored, they are linked again.
  Future<List<SongEntry>> _workSongs(String library, String work) => (db.select(
    db.songs,
  )..where((s) => s.libraryId.equals(library) & s.workId.equals(work))).get();

  /// Removes [id] from its group of language versions (ADR-0053). A version
  /// left alone keeps the group ID; it shows no other versions.
  Future<void> unlinkLanguageVersion(String id) => _write(() async {
    final song = await getSong(id);
    if (song == null || song.workId == null) return;
    await _setLink(id, song.libraryId, SongLinkField.workId, null);
  });

  /// Sets the language of [id] by hand (ADR-0053): a code of
  /// [songLanguages], or null for the detected one.
  Future<void> setLanguage(String id, String? language) => _write(() async {
    if (language != null && !songLanguages.contains(language)) {
      throw ArgumentError.value(language, 'language');
    }
    final song = await getSong(id);
    if (song == null || song.language == language) return;
    await _setLink(id, song.libraryId, SongLinkField.language, language);
  });

  /// Names the version [id] of its work (ADR-0077): free text on one line of
  /// at most [songVersionLabelMaxLength] characters, trimmed; null or blank
  /// removes the label. The label is kept when the song leaves its group.
  Future<void> setVersionLabel(String id, String? label) => _write(() async {
    final trimmed = label?.trim() ?? '';
    final value = trimmed.isEmpty ? null : trimmed;
    if (value != null && !isSongVersionLabel(value)) {
      throw ArgumentError.value(label, 'label');
    }
    final song = await getSong(id);
    if (song == null || song.versionLabel == value) return;
    await _setLink(id, song.libraryId, SongLinkField.versionLabel, value);
  });

  /// Creates a new version of the song [id] (ADR-0077): a new song of its
  /// library with the same ChordPro text and language set by hand, named
  /// [label], in the group of [id] (a new group if it had none, which needs
  /// the right to edit [id]). Attachments, band arrangements, personal
  /// adjustments and the review status are not copied. Returns the new
  /// song's ID, or null if [id] is gone.
  Future<String?> createVersion(String id, {String? label}) => _write(() async {
    final song = await getSong(id);
    if (song == null) return null;
    if (song.libraryId != libraryId) {
      throw ArgumentError('Versions belong to one library');
    }
    final newId = await createSong(
      source: song.chordproSource,
      title: song.title,
      artist: song.artist,
    );
    await setLanguage(newId, song.language);
    await setVersionLabel(newId, label);
    final work = song.workId ?? _uuid.v4();
    await setWorkId(id, work);
    await setWorkId(newId, work);
    return newId;
  });

  /// The other language versions of [id] (ADR-0053) that are not in the
  /// trash, by title.
  Future<List<SongEntry>> languageVersions(String id) async {
    final song = await getSong(id);
    final work = song?.workId;
    if (song == null || work == null) return const [];
    return (db.select(db.songs)
          ..where(
            (s) =>
                s.libraryId.equals(song.libraryId) &
                s.workId.equals(work) &
                s.id.equals(id).not() &
                s.deleted.equals(false),
          )
          ..orderBy([(s) => OrderingTerm.asc(s.title)]))
        .get();
  }

  /// Writes a link field and queues it for the sync on its own, last
  /// writer wins (ADR-0053). The last editor stays, as on the server.
  Future<void> _setLink(
    String id,
    String library,
    SongLinkField field,
    String? value,
  ) async {
    await (db.update(
      db.songs,
    )..where((s) => s.id.equals(id))).write(switch (field) {
      SongLinkField.workId => SongsCompanion(workId: Value(value)),
      SongLinkField.language => SongsCompanion(language: Value(value)),
      SongLinkField.versionLabel => SongsCompanion(versionLabel: Value(value)),
    });
    await markDirty(
      db,
      SyncCollection.songLinks,
      songLinkRecordId(id, field.serverName),
      scope: library,
    );
  }

  /// Soft-deletes a song with its attachments and removes it from all
  /// sets. The attachment files are kept for an undo ([restoreSong]) until
  /// [purgeFiles].
  Future<DeletedSong> deleteSong(String id) => _write(() async {
    final song = await (db.select(
      db.songs,
    )..where((s) => s.id.equals(id))).getSingleOrNull();
    final files = await (db.select(
      db.attachments,
    )..where((a) => a.songId.equals(id) & a.deleted.equals(false))).get();
    final setIds =
        await (db.selectOnly(db.setItems)
              ..addColumns([db.setItems.setId])
              ..where(db.setItems.songId.equals(id)))
            .map((r) => r.read(db.setItems.setId)!)
            .get();
    final items = await itemsToRemove(db, setIds, (i) => i.songId == id);
    // Sets that lose the song are changed, too.
    final sets = await (db.select(
      db.setlists,
    )..where((s) => s.id.isIn(setIds))).get();
    // One time for the song and its attachments: restoring the song from
    // the trash brings back the attachments deleted with it (ADR-0043).
    final now = DateTime.now();
    await (db.update(db.songs)..where((s) => s.id.equals(id))).write(
      SongsCompanion(
        deleted: const Value(true),
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await (db.update(
      db.attachments,
    )..where((a) => a.songId.equals(id) & a.deleted.equals(false))).write(
      AttachmentsCompanion(deleted: const Value(true), deletedAt: Value(now)),
    );
    await (db.delete(db.setItems)..where((i) => i.songId.equals(id))).go();
    if (song != null) {
      await markDirty(db, SyncCollection.songs, id, scope: song.libraryId);
    }
    for (final set in sets) {
      await markDirty(db, SyncCollection.setlists, set.id, scope: set.bandId);
    }
    return DeletedSong(id, attachments: files, setItems: items);
  });

  /// Undoes [deleteSong]: the song, its attachments and its set items are
  /// back, as a new local change that is synced like an edit (#267).
  Future<void> restoreSong(DeletedSong deleted) => _write(() async {
    final song = await (db.select(
      db.songs,
    )..where((s) => s.id.equals(deleted.songId))).getSingleOrNull();
    if (song == null) return;
    await (db.update(db.songs)..where((s) => s.id.equals(song.id))).write(
      SongsCompanion(
        deleted: const Value(false),
        deletedAt: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await (db.update(
          db.attachments,
        )..where((a) => a.id.isIn([for (final a in deleted.attachments) a.id])))
        .write(
          const AttachmentsCompanion(
            deleted: Value(false),
            deletedAt: Value(null),
          ),
        );
    await markDirty(db, SyncCollection.songs, song.id, scope: song.libraryId);
    for (final set in await restoreSetItems(db, deleted.setItems)) {
      await markDirty(db, SyncCollection.setlists, set.id, scope: set.bandId);
    }
  });

  /// Runs a change together with its outbox entries ([markDirty]) in one
  /// transaction, so that no change is stored without being synced.
  Future<T> _write<T>(Future<T> Function() change) => db.transaction(change);

  // Personal overlays --------------------------------------------------------

  SimpleSelectStatement<$PersonalOverlaysTable, SongOverlay> _overlay(
    String owner,
    String songId,
  ) =>
      db.select(db.personalOverlays)
        ..where((o) => o.ownerId.equals(owner) & o.songId.equals(songId));

  Stream<SongOverlay> watchOverlay(String songId) =>
      Stream.fromFuture(_overlayOwnerOf(songId)).asyncExpand(
        (owner) => _overlay(owner, songId).watchSingleOrNull().map(
          (o) => o ?? defaultOverlay(songId, ownerId: owner),
        ),
      );

  Future<SongOverlay> getOverlay(String songId) async {
    final owner = await _overlayOwnerOf(songId);
    return await _overlay(owner, songId).getSingleOrNull() ??
        defaultOverlay(songId, ownerId: owner);
  }

  /// Changes the personal adjustments of a song (song screen, set view).
  Future<void> updateOverlay(
    String songId,
    SongOverlay Function(SongOverlay) change,
  ) async => saveOverlay(change(await getOverlay(songId)));

  /// The keyboard programs of [overlay] per device profile (ADR-0042).
  /// While none were written, a v0.16.0 program in `midi` (ADR-0039)
  /// counts for [deviceProfile], the profile of this device.
  static MidiPrograms midiProgramsOf(
    SongOverlay overlay,
    String deviceProfile,
  ) =>
      overlay.midiPrograms ??
      switch (overlay.midi) {
        final legacy? => MidiPrograms({deviceProfile: legacy}),
        null => const MidiPrograms(),
      };

  /// The keyboard program of a song for [profile], the profile of this
  /// device (ADR-0039, ADR-0042), part of the personal adjustments; null =
  /// none, live mode sends nothing.
  Future<MidiProgram?> midiProgram(String songId, String profile) async =>
      midiProgramsOf(await getOverlay(songId), profile)[profile];

  /// The keyboard programs of a song per profile, as they change (e.g.
  /// after a sync); [deviceProfile] as in [midiProgramsOf].
  Stream<MidiPrograms> watchMidiPrograms(String songId, String deviceProfile) =>
      watchOverlay(songId)
          .map((o) => midiProgramsOf(o, deviceProfile))
          .distinct();

  /// Stores the keyboard program of a song for [profile]; null removes it.
  /// The first change moves a v0.16.0 program to [deviceProfile] (the
  /// profile of this device); `midi` itself stays for older clients.
  /// Synced with the other personal adjustments (last writer wins,
  /// ADR-0020).
  Future<void> setMidiProgram(
    String songId,
    String profile,
    MidiProgram? program, {
    required String deviceProfile,
  }) => updateOverlay(
    songId,
    (o) => o.copyWith(
      midiPrograms: Value(
        midiProgramsOf(o, deviceProfile).withProgram(profile, program),
      ),
    ),
  );

  /// Puts back the keyboard programs of a song as [stored] in the overlay
  /// before a change, null included (never written: a v0.16.0 program
  /// counts again), to undo a change in live mode (#607).
  Future<void> restoreMidiPrograms(String songId, MidiPrograms? stored) =>
      updateOverlay(songId, (o) => o.copyWith(midiPrograms: Value(stored)));

  /// Removes the keyboard program of a song for [profile].
  Future<void> removeMidiProgram(
    String songId,
    String profile, {
    required String deviceProfile,
  }) => setMidiProgram(songId, profile, null, deviceProfile: deviceProfile);

  /// Whether [overlay] has musical adjustments (ADR-0053): a transposition,
  /// a capo, keyboard programs or the click. Notes, the font size, the
  /// display and annotations are not musical; they are never copied.
  static bool hasMusicalAdjustments(SongOverlay overlay) =>
      overlay.transpose != 0 ||
      overlay.capoFret != null ||
      !(overlay.midiPrograms?.isEmpty ?? overlay.midi == null) ||
      overlay.clickGrouping != null ||
      overlay.clickSubdivision != null ||
      overlay.clickAccent != null;

  /// The other language versions of [songId] whose personal adjustments
  /// are musical (ADR-0053), with them, by title.
  Future<List<(SongEntry, SongOverlay)>> musicalAdjustmentSources(
    String songId,
  ) async => [
    for (final version in await languageVersions(songId))
      if (await getOverlay(version.id) case final o
          when hasMusicalAdjustments(o))
        (version, o),
  ];

  /// Copies the musical adjustments of [from] to [to] (ADR-0053), replacing
  /// those of [to]; the rest of [to]'s adjustments stays. Returns what [to]
  /// had before, for an undo with [saveOverlay].
  Future<SongOverlay> copyMusicalAdjustments({
    required String from,
    required String to,
  }) => _write(() async {
    final source = await getOverlay(from);
    final before = await getOverlay(to);
    await saveOverlay(
      before.copyWith(
        transpose: source.transpose,
        capoFret: Value(source.capoFret),
        midi: Value(source.midi),
        midiPrograms: Value(source.midiPrograms),
        clickGrouping: Value(source.clickGrouping),
        clickSubdivision: Value(source.clickSubdivision),
        clickAccent: Value(source.clickAccent),
      ),
    );
    return before;
  });

  /// No adjustments: as written in the song.
  static SongOverlay defaultOverlay(
    String songId, {
    String ownerId = localOwnerId,
  }) => SongOverlay(
    ownerId: ownerId,
    songId: songId,
    transpose: 0,
    capo: 0,
    fontScale: 1.0,
    revision: 0,
    hideAnnotations: false,
  );

  /// Saves all fields, including null values (e.g. resetting Nashville to
  /// the device setting or removing a note), always for the owner the
  /// song's library calls for; adjustments of organization songs are synced
  /// with the account (ADR-0020).
  Future<void> saveOverlay(SongOverlay overlay) => _write(() async {
    final library = await _libraryOf(overlay.songId);
    final owner = overlayOwnerFor(library, userId);
    await db
        .into(db.personalOverlays)
        .insertOnConflictUpdate(
          overlay
              .copyWith(ownerId: owner)
              .toCompanion(false)
              // What the sync knows of the server is kept as stored.
              .copyWith(
                revision: const Value.absent(),
                syncedData: const Value.absent(),
              ),
        );
    if (owner != localOwnerId) {
      await markDirty(
        db,
        SyncCollection.overlays,
        overlayRecordId(owner, overlay.songId),
        scope: library,
      );
    }
  });
}
