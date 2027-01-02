/// Importing backup archives (ADR-0043): restoring personal data, the
/// preview and import of a library as a copy, replacing the local library
/// (ADR-0054) and importing songs with their attachments.
library;

import 'package:chordpro/chordpro.dart' show Subdivision;
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'arrangement_repository.dart';
import 'attachment_storage.dart';
import 'backup.dart';
import 'database.dart';
import 'demo_song.dart' show demoSongSource;
import 'marker_icons.dart';
import 'outbox.dart';
import 'set_dates.dart';
import 'set_repository.dart';
import 'song_repository.dart';

const _uuid = Uuid();

/// The import side of [BackupService].
extension BackupImport on BackupService {
  /// Restores the person's adjustments and annotations of [personal] on
  /// the songs that are on this device with the same ID (the organization's
  /// songs). Adjustments replace the current ones; annotations are added by
  /// stroke ID. Returns the number of songs.
  Future<int> restorePersonal(PersonalBackup personal) async {
    final songs = SongRepository(
      db,
      storage,
      maxFileBytes: maxFileBytes,
      libraryId: personal.libraryId,
      userId: userId,
    );
    final owner = overlayOwnerFor(personal.libraryId, userId);
    final present = {
      for (final s
          in await (db.select(db.songs)..where(
                (s) =>
                    s.libraryId.equals(personal.libraryId) &
                    s.deleted.equals(false),
              ))
              .get())
        s.id,
    };
    final attachments = {
      for (final a in await (db.select(
        db.attachments,
      )..where((a) => a.deleted.equals(false))).get())
        a.id,
    };
    final restored = <String>{};
    for (final o in personal.overlays) {
      final songId = o['songId'] as String?;
      if (songId == null || !present.contains(songId)) continue;
      final liveView = o['liveView'] as String?;
      await songs.saveOverlay(
        _overlayFrom(
          await songs.getOverlay(songId),
          o,
          liveView != null && attachments.contains(liveView) ? liveView : null,
        ),
      );
      restored.add(songId);
    }
    await db.transaction(() async {
      for (final x in personal.annotations) {
        final songId = x['songId'] as String?;
        final target = x['target'] as String? ?? '';
        if (songId == null || !present.contains(songId)) continue;
        if (target.isNotEmpty && !attachments.contains(target)) continue;
        await db
            .into(db.annotations)
            .insert(
              AnnotationsCompanion.insert(
                id: x['id'] as String? ?? _uuid.v4(),
                ownerId: owner,
                songId: songId,
                target: Value(target),
                stroke: Value(x['stroke'] as String?),
                updatedAt:
                    (x['updatedAt'] as int?) ??
                    DateTime.now().millisecondsSinceEpoch,
                pending: const Value(1),
              ),
              mode: InsertMode.insertOrIgnore,
            );
        restored.add(songId);
      }
    });
    return restored.length;
  }

  /// Restores the person's own PDFs of a full backup (ADR-0083, #1723) to
  /// their songs that are on this device (the organization's songs), as
  /// personal PDFs of the signed-in person; synced like new ones. One the
  /// song already has (same name and size) and those over the number per
  /// song are left out. Returns the number restored.
  Future<int> restorePersonalPdfs(List<PersonalPdfBackup> pdfs) async {
    final me = userId;
    if (me == null) return 0;
    var restored = 0;
    for (final pdf in pdfs) {
      final song =
          await (db.select(db.songs)..where(
                (s) =>
                    s.id.equals(pdf.songId) &
                    s.libraryId.equals(pdf.organizationId) &
                    s.deleted.equals(false),
              ))
              .getSingleOrNull();
      if (song == null) continue;
      final mine =
          await (db.select(db.attachments)..where(
                (a) =>
                    a.songId.equals(song.id) &
                    a.ownerId.equals(me) &
                    a.deleted.equals(false),
              ))
              .get();
      if (mine.length >= maxPersonalPdfsPerSong ||
          mine.any(
            (a) => a.name == pdf.name && a.sizeBytes == pdf.bytes.length,
          )) {
        continue;
      }
      await SongRepository(
        db,
        storage,
        maxFileBytes: maxFileBytes,
        libraryId: pdf.organizationId,
        userId: me,
      ).addAttachment(
        song.id,
        name: pdf.name,
        bytes: pdf.bytes,
        pages: pdf.pages,
        ownerId: me,
      );
      restored++;
    }
    return restored;
  }

  /// Existing songs of [libraryId] by ID and by title and artist.
  Future<ExistingSongs> existingSongs(String libraryId) async {
    final songs =
        await (db.select(db.songs)..where(
              (s) => s.libraryId.equals(libraryId) & s.deleted.equals(false),
            ))
            .get();
    return ExistingSongs(songs);
  }

  /// What importing [contents] into [libraryId] would find.
  Future<BackupPreview> preview(
    BackupContents contents,
    String libraryId,
  ) async {
    final existing = await existingSongs(libraryId);
    var identical = 0, differing = 0;
    for (final song in contents.songs) {
      switch (existing.match(song, contents.sourceOf(song))) {
        case (_, true):
          identical++;
        case (_?, false):
          differing++;
        case (null, _):
          break;
      }
    }
    return BackupPreview(
      songs: contents.songs.length,
      identical: identical,
      differing: differing,
    );
  }

  /// Imports [contents] into the library [libraryId] as copies with new
  /// IDs. [bands] maps each band of the archive to a band of the target
  /// library, or null to skip its sets and arrangements.
  Future<BackupImportResult> import(
    BackupContents contents, {
    required String libraryId,
    required Map<String, String?> bands,
    BackupDuplicates duplicates = BackupDuplicates.addAll,
  }) async {
    final songs = await importSongs(
      contents,
      libraryId: libraryId,
      duplicates: duplicates,
    );
    await importPersonal(contents, libraryId: libraryId, songs: songs);
    final songMap = songs.songIds;
    final arrangements = ArrangementRepository(db);
    for (final a in contents.arrangements) {
      final band = bands[a['bandId']];
      final songId = songMap[a['songId']];
      if (band == null || songId == null) continue;
      // An existing song keeps the band's current arrangement.
      if (await arrangements.get(band, songId) != null) continue;
      await arrangements.save(
        band,
        songId,
        transpose: (a['transpose'] as int?) ?? 0,
        sequence: a['sequence'] as String?,
        tempo: a['tempo'] as int?,
      );
    }

    var setCount = 0;
    for (final s in contents.sets) {
      final band = bands[s['bandId']];
      if (band == null) continue;
      final repo = SetRepository(db, storage, bandId: band);
      final gigDate = DateTime.tryParse(s['gigDate'] as String? ?? '');
      final setId = await repo.createSet(
        name: s['name'] as String? ?? '',
        gigDate: gigDate,
        extraDates: readExtraDates(s['extraDates']),
        venue: s['venue'] as String?,
      );
      await _insertItems(s, setId: setId, band: band, songMap: songMap);
      setCount++;
    }

    return BackupImportResult(
      imported: songs.imported.length,
      identical: songs.identical,
      additional: songs.additional,
      keptExisting: songs.keptExisting,
      sets: setCount,
      files: songs.files,
      skippedFiles: songs.skippedFiles,
    );
  }

  /// Inserts the items of the archive set [s] into the set [setId] of
  /// [band]; song items whose song is not in [songMap] are left out.
  Future<void> _insertItems(
    Map<String, dynamic> s, {
    required String setId,
    required String band,
    required Map<String, String> songMap,
  }) => db.transaction(() async {
    var position = 0;
    for (final i in [
      for (final e in (s['items'] as List?) ?? const [])
        (e as Map).cast<String, dynamic>(),
    ]) {
      final (:type, :icon) = readItemType(i['type'], i['icon']);
      final songId = songMap[i['songId']];
      // A song item whose song is not in the archive is left out.
      if (type == SetItemType.song && songId == null) continue;
      await db
          .into(db.setItems)
          .insert(
            SetItemsCompanion.insert(
              id: _uuid.v4(),
              setId: setId,
              songId: Value(songId),
              position: position++,
              transpose: Value((i['transpose'] as int?) ?? 0),
              sequence: Value(i['sequence'] as String?),
              note: Value(i['note'] as String?),
              type: type,
              icon: Value(icon),
              details: Value(
                type == SetItemType.marker ? i['details'] as String? : null,
              ),
              played: Value(switch (i['played']) {
                final Map<String, dynamic> played => PlayedValues.fromJson(
                  played,
                ),
                _ => null,
              }),
            ),
          );
    }
    await markDirty(db, SyncCollection.setlists, setId, scope: band);
  });

  // Replacing the local library (ADR-0054 section 2) -------------------------

  /// The oldest change to the local library after [since] (all changes
  /// when null) that is not in the trash, or null when there is none. The
  /// demo song alone does not count.
  Future<DateTime?> oldestLocalChange({DateTime? since}) async {
    final after = Variable<DateTime>(since ?? DateTime(1970));
    final row = await db
        .customSelect(
          'SELECT MIN(t) AS oldest FROM ('
          'SELECT updated_at AS t FROM songs WHERE library_id = ? AND '
          'deleted = 0 AND updated_at > ? AND chordpro_source <> ? '
          'UNION ALL SELECT updated_at AS t FROM setlists WHERE band_id = ? '
          'AND deleted = 0 AND updated_at > ?)',
          variables: [
            Variable.withString(localBandId),
            after,
            Variable.withString(demoSongSource),
            Variable.withString(localBandId),
            after,
          ],
          readsFrom: {db.songs, db.setlists},
        )
        .getSingle();
    return row.readNullable<DateTime>('oldest');
  }

  /// The songs and sets of the local library now (not in the trash).
  Future<({int songs, int sets})> localCounts() async {
    final songs =
        await (db.select(db.songs)..where(
              (s) => s.libraryId.equals(localBandId) & s.deleted.equals(false),
            ))
            .get();
    final sets =
        await (db.select(db.setlists)..where(
              (s) => s.bandId.equals(localBandId) & s.deleted.equals(false),
            ))
            .get();
    return (songs: songs.length, sets: sets.length);
  }

  /// Replaces the whole local library by [contents] (ADR-0054 section 2):
  /// its songs, attachments, sets, arrangements, personal adjustments and
  /// annotations and its trash are removed on the device, then the
  /// archive's records are written with their original IDs. An ID that is
  /// already used outside the local library gets a new one. The play
  /// history of the local band comes from its sets and is restored with
  /// them; settings and organizations are not touched.
  Future<BackupImportResult> replaceLocal(BackupContents contents) async {
    final songs = SongRepository(
      db,
      storage,
      maxFileBytes: maxFileBytes,
      libraryId: localBandId,
    );
    final oldFiles = <String>{};
    final newFiles = <String>{};
    var songCount = 0, setCount = 0, fileCount = 0;
    final skipped = <SkippedFile>[];
    await db.transaction(() async {
      // Remove -----------------------------------------------------------
      final songIds = [
        for (final s in await (db.select(
          db.songs,
        )..where((s) => s.libraryId.equals(localBandId))).get())
          s.id,
      ];
      final setIds = [
        for (final s in await (db.select(
          db.setlists,
        )..where((s) => s.bandId.equals(localBandId))).get())
          s.id,
      ];
      oldFiles.addAll([
        for (final a in await (db.select(
          db.attachments,
        )..where((a) => a.songId.isIn(songIds))).get())
          a.fileName,
      ]);
      await (db.delete(
        db.annotations,
      )..where((a) => a.songId.isIn(songIds))).go();
      await (db.delete(
        db.personalOverlays,
      )..where((o) => o.songId.isIn(songIds))).go();
      await (db.delete(db.bandArrangements)..where(
            (a) => a.bandId.equals(localBandId) | a.songId.isIn(songIds),
          ))
          .go();
      await (db.delete(
        db.setItems,
      )..where((i) => i.setId.isIn(setIds) | i.songId.isIn(songIds))).go();
      await (db.delete(
        db.setlists,
      )..where((s) => s.bandId.equals(localBandId))).go();
      await (db.delete(
        db.attachments,
      )..where((a) => a.songId.isIn(songIds))).go();
      await (db.delete(
        db.songConflicts,
      )..where((c) => c.songId.isIn(songIds))).go();
      await (db.delete(
        db.songDrafts,
      )..where((d) => d.draftKey.isIn(songIds))).go();
      await (db.delete(
        db.songs,
      )..where((s) => s.libraryId.equals(localBandId))).go();

      // Write ------------------------------------------------------------
      // An ID from the archive is kept only if it is one: an attachment's
      // file is named after its ID, so `../x` would be written outside the
      // attachment folder (#1244).
      Future<String> keep(
        String? id,
        Future<bool> Function(String id) used,
      ) async =>
          id == null || !isArchiveId(id) || await used(id) ? _uuid.v4() : id;
      final songMap = <String, String>{};
      final attachmentMap = <String, String>{};
      for (final song in contents.songs) {
        final original = song['id'] as String;
        final id = await keep(
          original,
          (id) async =>
              await (db.select(
                db.songs,
              )..where((s) => s.id.equals(id))).getSingleOrNull() !=
              null,
        );
        await songs.createSong(
          source: contents.sourceOf(song),
          title: song['title'] as String?,
          artist: song['artist'] as String?,
          id: id,
        );
        // The song keeps when it was created, so the restored songs do not
        // show as *Newest songs*; unknown in archives without it (#876).
        await (db.update(db.songs)..where((s) => s.id.equals(id))).write(
          SongsCompanion(
            createdAt: Value(
              DateTime.tryParse(song['createdAt'] as String? ?? '')?.toLocal(),
            ),
          ),
        );
        songMap[original] = id;
        songCount++;
        await BackupService.restoreLanguageAndLabel(songs, id, song);
        // The IDs are kept, so the language version groups too (ADR-0053).
        if (song['workId'] case final String work when work.isNotEmpty) {
          await songs.setWorkId(id, work);
        }
        await BackupService.restoreReview(songs, id, song);
        for (final a in BackupService.attachmentsOf(song)) {
          final bytes = contents.files[a['file'] as String? ?? ''];
          if (bytes == null) continue;
          // Over the maximum size of its type (ADR-0070) or not its type.
          if (_skippedFile(contents, maxFileBytes(), song, a)
              case final tooLarge?) {
            skipped.add(tooLarge);
            continue;
          }
          final attachmentId = await keep(
            a['id'] as String?,
            (id) async =>
                await (db.select(
                  db.attachments,
                )..where((x) => x.id.equals(id))).getSingleOrNull() !=
                null,
          );
          final ext = p
              .extension(a['file'] as String)
              .replaceFirst('.', '')
              .toLowerCase();
          await songs.addAttachment(
            id,
            name: a['name'] as String? ?? '',
            bytes: bytes,
            pages: a['pages'] as int?,
            extension: ext.isEmpty ? 'pdf' : ext,
            id: attachmentId,
          );
          final stored = await (db.select(
            db.attachments,
          )..where((x) => x.id.equals(attachmentId))).getSingle();
          newFiles.add(stored.fileName);
          if (a['id'] case final String original) {
            attachmentMap[original] = attachmentId;
          }
          fileCount++;
        }
      }
      for (final o in contents.overlays) {
        final songId = songMap[o['songId']];
        if (songId == null) continue;
        final liveView = o['liveView'] as String?;
        await songs.saveOverlay(
          _overlayFrom(
            await songs.getOverlay(songId),
            o,
            liveView == null ? null : attachmentMap[liveView],
          ),
        );
      }
      for (final x in contents.annotations) {
        final songId = songMap[x['songId']];
        final target = x['target'] as String? ?? '';
        final newTarget = target.isEmpty ? '' : attachmentMap[target];
        if (songId == null || newTarget == null) continue;
        await db
            .into(db.annotations)
            .insert(
              AnnotationsCompanion.insert(
                id: await keep(
                  x['id'] as String?,
                  (id) async =>
                      await (db.select(
                        db.annotations,
                      )..where((a) => a.id.equals(id))).getSingleOrNull() !=
                      null,
                ),
                ownerId: localOwnerId,
                songId: songId,
                target: Value(newTarget),
                stroke: Value(x['stroke'] as String?),
                updatedAt:
                    (x['updatedAt'] as int?) ??
                    DateTime.now().millisecondsSinceEpoch,
              ),
            );
      }
      final arrangements = ArrangementRepository(db);
      for (final a in contents.arrangements) {
        final songId = songMap[a['songId']];
        if (songId == null) continue;
        await arrangements.save(
          localBandId,
          songId,
          transpose: (a['transpose'] as int?) ?? 0,
          sequence: a['sequence'] as String?,
          tempo: a['tempo'] as int?,
        );
      }
      final sets = SetRepository(db, storage, bandId: localBandId);
      for (final s in contents.sets) {
        final setId = await sets.createSet(
          id: await keep(
            s['id'] as String?,
            (id) async =>
                await (db.select(
                  db.setlists,
                )..where((x) => x.id.equals(id))).getSingleOrNull() !=
                null,
          ),
          name: s['name'] as String? ?? '',
          gigDate: DateTime.tryParse(s['gigDate'] as String? ?? ''),
          extraDates: readExtraDates(s['extraDates']),
          venue: s['venue'] as String?,
        );
        await _insertItems(
          s,
          setId: setId,
          band: localBandId,
          songMap: songMap,
        );
        setCount++;
      }
    });
    // Files of removed attachments that no restored one uses.
    for (final f in oldFiles.difference(newFiles)) {
      try {
        await storage.delete(f);
      } catch (_) {}
    }
    return BackupImportResult(
      imported: songCount,
      identical: 0,
      additional: const [],
      keptExisting: 0,
      sets: setCount,
      files: fileCount,
      skippedFiles: skipped,
    );
  }

  /// Imports the songs of [contents] into [libraryId]: a song that exists
  /// with the same text (or, with [BackupDuplicates.keepExisting], with a
  /// different one) is not imported; the existing one is used. Without
  /// [create] (the person may not create songs, ADR-0023) only existing
  /// songs are used and the others are left out. [attachments]: whether
  /// the attachments of new songs are imported. [completeAttachments]:
  /// whether an existing song that is used gets the archive's attachments
  /// it does not have ([missingAttachments], ADR-0043 §1c); null keeps
  /// existing songs unchanged.
  Future<SongImport> importSongs(
    BackupContents contents, {
    required String libraryId,
    BackupDuplicates duplicates = BackupDuplicates.addAll,
    bool create = true,
    bool attachments = true,
    bool Function(SongEntry song)? completeAttachments,
  }) async {
    final songs = SongRepository(
      db,
      storage,
      maxFileBytes: maxFileBytes,
      libraryId: libraryId,
      userId: userId,
    );
    final existing = await existingSongs(libraryId);
    final result = SongImport();
    // New songs by the language version group they had in the archive
    // (ADR-0053).
    final newByWork = <String, List<String>>{};
    for (final song in contents.songs) {
      final originalId = song['id'] as String;
      final source = contents.sourceOf(song);
      final (match, same) = existing.match(song, source);
      if (match != null &&
          (same || duplicates == BackupDuplicates.keepExisting || !create)) {
        result.songIds[originalId] = match.id;
        same ? result.identical++ : result.keptExisting++;
        if (attachments && (completeAttachments?.call(match) ?? false)) {
          for (final a in await missingAttachments(contents, song, match.id)) {
            if (_skippedFile(contents, maxFileBytes(), song, a)
                case final skipped?) {
              result.skippedFiles.add(skipped);
              continue;
            }
            final id = await _addAttachment(songs, match.id, contents, a);
            if (id == null) continue;
            result.attachmentIds[a['id'] as String] = id;
            result.files++;
            result.completed++;
          }
        }
        continue;
      }
      if (!create) continue;
      final id = await songs.createSong(
        source: source,
        title: song['title'] as String?,
        artist: song['artist'] as String?,
      );
      result.songIds[originalId] = id;
      result.imported.add(originalId);
      await BackupService.restoreLanguageAndLabel(songs, id, song);
      if (song['workId'] case final String work when work.isNotEmpty) {
        (newByWork[work] ??= []).add(id);
      }
      await BackupService.restoreReview(songs, id, song);
      if (match != null) {
        result.additional.add((
          id: id,
          title: (song['title'] as String?) ?? '',
        ));
      }
      if (!attachments) continue;
      for (final a in BackupService.attachmentsOf(song)) {
        if (_skippedFile(contents, maxFileBytes(), song, a)
            case final skipped?) {
          result.skippedFiles.add(skipped);
          continue;
        }
        final added = await _addAttachment(songs, id, contents, a);
        if (added == null) continue;
        result.attachmentIds[a['id'] as String] = added;
        result.files++;
      }
    }
    // The new songs that were language versions of each other in the
    // archive are linked again under a new group; never with songs that were
    // already in the library, also not with an identical one that was reused
    // (ADR-0053).
    for (final ids in newByWork.values) {
      if (ids.length < 2) continue;
      final work = _uuid.v4();
      for (final id in ids) {
        await songs.setWorkId(id, work);
      }
    }
    return result;
  }

  /// The attachments of the archive's [song] that the existing song
  /// [songId] does not have: none of its attachments has the same name
  /// (ignoring case and surrounding spaces) (ADR-0043 §1c).
  Future<List<Map<String, dynamic>>> missingAttachments(
    BackupContents contents,
    Map<String, dynamic> song,
    String songId,
  ) async {
    final archived = BackupService.attachmentsOf(song);
    if (archived.isEmpty) return const [];
    String key(String? name) => (name ?? '').trim().toLowerCase();
    final present = {
      for (final a in await (db.select(
        db.attachments,
      )..where((a) => a.songId.equals(songId) & a.deleted.equals(false))).get())
        key(a.name),
    };
    return [
      for (final a in archived)
        if (contents.files.containsKey(a['file']) &&
            present.add(key(a['name'] as String?)))
          a,
    ];
  }

  /// Adds the attachment [a] of [contents] to [songId]; null if its file is
  /// missing or too large.
  Future<String?> _addAttachment(
    SongRepository songs,
    String songId,
    BackupContents contents,
    Map<String, dynamic> a,
  ) async {
    final bytes = contents.files[a['file'] as String? ?? ''];
    // Over the maximum size of its type (ADR-0070) or not its type (#1227).
    if (bytes == null ||
        _skippedFile(contents, maxFileBytes(), const {}, a) != null) {
      return null;
    }
    final ext = p
        .extension(a['file'] as String)
        .replaceFirst('.', '')
        .toLowerCase();
    return songs.addAttachment(
      songId,
      name: a['name'] as String? ?? '',
      bytes: bytes,
      pages: a['pages'] as int?,
      extension: ext.isEmpty ? 'pdf' : ext,
    );
  }

  /// Imports the person's adjustments and annotations of [contents] for the
  /// songs [songs] imported as new songs: existing songs keep the person's
  /// current ones.
  Future<void> importPersonal(
    BackupContents contents, {
    required String libraryId,
    required SongImport songs,
  }) async {
    final repo = SongRepository(
      db,
      storage,
      maxFileBytes: maxFileBytes,
      libraryId: libraryId,
      userId: userId,
    );
    for (final o in contents.overlays) {
      final original = o['songId'] as String?;
      if (!songs.imported.contains(original)) continue;
      final songId = songs.songIds[original]!;
      final current = await repo.getOverlay(songId);
      final liveView = o['liveView'] as String?;
      await repo.saveOverlay(
        _overlayFrom(
          current,
          o,
          liveView == null ? null : songs.attachmentIds[liveView],
        ),
      );
    }
    final owner = overlayOwnerFor(libraryId, userId);
    await db.transaction(() async {
      for (final x in contents.annotations) {
        final original = x['songId'] as String?;
        if (!songs.imported.contains(original)) continue;
        final target = x['target'] as String? ?? '';
        final newTarget = target.isEmpty ? '' : songs.attachmentIds[target];
        if (newTarget == null) continue;
        await db
            .into(db.annotations)
            .insert(
              AnnotationsCompanion.insert(
                id: _uuid.v4(),
                ownerId: owner,
                songId: songs.songIds[original]!,
                target: Value(newTarget),
                stroke: Value(x['stroke'] as String?),
                updatedAt:
                    (x['updatedAt'] as int?) ??
                    DateTime.now().millisecondsSinceEpoch,
                // Synced as strokes that never reached the server.
                pending: const Value(1),
              ),
            );
      }
    });
  }
}

/// [current] with the adjustments of an archive entry [o].
SongOverlay _overlayFrom(
  SongOverlay current,
  Map<String, dynamic> o,
  String? liveView,
) => current.copyWith(
  transpose: (o['transpose'] as int?) ?? 0,
  capoFret: Value(o['capoFret'] as int?),
  fontScale: (o['fontScale'] as num?)?.toDouble() ?? 1.0,
  notes: Value(o['notes'] as String?),
  chordView: Value(chordViewOf(o['chordView'], o['nashville'])),
  liveView: Value(liveView),
  hideAnnotations: (o['hideAnnotations'] as bool?) ?? false,
  // All chords and choruses not stacked are a choice only with their mark;
  // without it the song follows the setting of the device (#1493).
  verseChords: Value(switch (VerseChords.values.asNameMap()[o['verseChords']]) {
    VerseChords.all when o['verseChordsChosen'] != true => null,
    final mode => mode,
  }),
  stackedChoruses: Value(switch (o['stackedChoruses']) {
    true => true,
    false when o['stackedChorusesChosen'] == true => false,
    _ => null,
  }),
  diagrams: Value(switch (o['diagrams']) {
    final bool on => on,
    _ => null,
  }),
  cropPdf: Value(switch (o['cropPdf']) {
    final bool on => on,
    _ => null,
  }),
  midi: Value(MidiProgram.fromJson(o['midi'])),
  midiPrograms: Value(MidiPrograms.fromJson(o['midiPrograms'])),
  clickGrouping: Value(o['clickGrouping'] as String?),
  clickSubdivision: Value(
    Subdivision.values.asNameMap()[o['clickSubdivision']],
  ),
  clickAccent: Value(switch (o['clickAccent']) {
    final bool on => on,
    _ => null,
  }),
  noteSpace: Value(NoteSpace.values.asNameMap()[o['noteSpace']]),
  partNotes: Value(PartNotes.fromJson(o['partNotes'])),
);

/// The attachment [a] of [song] in [contents] as it is reported when it
/// is not imported: its file is over the maximum size of its type
/// (ADR-0070), or it is an image whose content is not its type (the
/// server would refuse it, #1227); null otherwise.
SkippedFile? _skippedFile(
  BackupContents contents,
  int maxFileBytes,
  Map<String, dynamic> song,
  Map<String, dynamic> a,
) {
  final file = a['file'] as String?;
  final bytes = contents.files[file ?? ''];
  if (bytes == null) return null;
  final limit = _maxBytesOf(file, maxFileBytes);
  final tooLarge = bytes.length > limit;
  final wrongType = isImageFile(file!) && !contentMatchesType(file, bytes);
  if (!tooLarge && !wrongType) return null;
  return (
    song: (song['title'] as String?) ?? '',
    name: (a['name'] as String?) ?? '',
    sizeBytes: bytes.length,
    limitBytes: limit,
    wrongType: !tooLarge,
  );
}

/// The maximum size of the archived attachment file [file] ([maxFileBytes]
/// for a PDF or an image, ADR-0070); a file without an extension is stored as a PDF.
int _maxBytesOf(String? file, int maxFileBytes) {
  final ext = p.extension(file ?? '').replaceFirst('.', '').toLowerCase();
  return maxAttachmentBytesFor(
    'file.${ext.isEmpty ? 'pdf' : ext}',
    maxFileBytes,
  );
}
