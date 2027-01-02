import 'set_dates.dart';

import 'dart:convert';
import 'dart:typed_data' show BytesBuilder;

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' show sha256;
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:path/path.dart' as p;

import 'attachment_storage.dart';
import 'backup_manifest.dart';
import 'backup_types.dart';
import 'database.dart';
import 'import_export.dart' show archiveExtension, safeFileName;
import 'marker_icons.dart';
import 'outbox.dart';
import 'song_repository.dart';
import 'song_review.dart' show SongReviewRepository, songToReview;
import 'zip_reader.dart';

export 'backup_import.dart' show BackupImport;
export 'backup_types.dart';
export 'zip_reader.dart' show ArchiveTooLargeException;

/// Backup archive of a whole library (ADR-0043): export and import, always
/// as a copy with new IDs.
class BackupService {
  BackupService(
    this.db,
    this.storage, {
    this.userId,
    this.appVersion = '',
    this.maxFileBytes = defaultMaxFileBytesOf,
  });

  /// The maximum size of a PDF or image attachment now (ADR-0070).
  final int Function() maxFileBytes;

  final AppDatabase db;
  final AttachmentStorage storage;

  /// The signed-in user: their own personal adjustments and annotations go
  /// into the archive and are imported for them (ADR-0020).
  final String? userId;

  /// Written into the manifest.
  final String appVersion;

  // Export --------------------------------------------------------------------

  /// What keeps [libraryId] from being exported after a sync, or null.
  /// [checkFiles] is false on the web client, which loads the files for the
  /// export instead.
  Future<BackupBlocker?> blocker(
    String libraryId, {
    bool checkFiles = true,
  }) async {
    if (libraryId == localBandId) return null;
    if ((await db.select(db.syncOutbox).get()).isNotEmpty) {
      return BackupBlocker.pendingChanges;
    }
    final conflicts = await (db.select(db.songConflicts).join([
      innerJoin(db.songs, db.songs.id.equalsExp(db.songConflicts.songId)),
    ])..where(db.songs.libraryId.equals(libraryId))).get();
    if (conflicts.isNotEmpty) return BackupBlocker.conflicts;
    if (checkFiles) {
      for (final (a, _) in await _attachments(libraryId)) {
        if (!await storage.exists(a.fileName)) {
          return BackupBlocker.missingFiles;
        }
      }
    }
    return null;
  }

  /// The attachments of the library's songs that are not deleted, with
  /// their song.
  Future<List<(AttachmentEntry, SongEntry)>> _attachments(
    String libraryId,
  ) async =>
      (await (db.select(db.attachments).join([
                  innerJoin(
                    db.songs,
                    db.songs.id.equalsExp(db.attachments.songId),
                  ),
                ])
                ..where(
                  db.songs.libraryId.equals(libraryId) &
                      db.songs.deleted.equals(false) &
                      db.attachments.deleted.equals(false) &
                      // Personal PDFs (ADR-0083) are not the library's.
                      db.attachments.ownerId.isNull(),
                )
                ..orderBy([OrderingTerm.asc(db.attachments.name)]))
              .get())
          .map((r) => (r.readTable(db.attachments), r.readTable(db.songs)))
          .toList();

  /// Exports [libraryId] (the local library or an organization, named
  /// [libraryName]) with the sets and arrangements of its bands on this
  /// device. [readFile] reads an attachment file (default: from the
  /// storage); null or an error means it is missing, which aborts the
  /// export with [BackupFileMissingException].
  Future<Uint8List> export(
    String libraryId, {
    required String libraryName,
    Future<Uint8List?> Function(AttachmentEntry attachment)? readFile,
    DateTime? now,
    String? device,
  }) async => compute(
    _zip,
    await _collect(
      libraryId,
      libraryName: libraryName,
      readFile: readFile,
      now: now,
      device: device,
    ),
  );

  /// A fingerprint of what [export] would write for [libraryId], without
  /// reading the attachment files (their ID, file and last change stand in
  /// for them) and without zipping: it changes when the library changes, so
  /// the automatic backup (ADR-0054) runs only after changes.
  Future<String> fingerprint(String libraryId) async {
    final files = await _collect(
      libraryId,
      libraryName: '',
      readFile: (a) async => Uint8List.fromList(
        utf8.encode('${a.id} ${a.fileName} ${a.updatedAt.toIso8601String()}'),
      ),
      now: DateTime.utc(2000),
    );
    final all = BytesBuilder(copy: false);
    for (final name in files.keys.toList()..sort()) {
      all
        ..add(utf8.encode('$name\n'))
        ..add(files[name]!);
    }
    return sha256.convert(all.takeBytes()).toString();
  }

  /// The files of the archive of one library (see [export]).
  Future<Map<String, Uint8List>> _collect(
    String libraryId, {
    required String libraryName,
    Future<Uint8List?> Function(AttachmentEntry attachment)? readFile,
    DateTime? now,
    String? device,
  }) async {
    final files = <String, Uint8List>{};
    final used = <String>{};
    String unique(String path) {
      var candidate = path;
      var n = 2;
      final ext = p.extension(path);
      final stem = path.substring(0, path.length - ext.length);
      while (!used.add(candidate.toLowerCase())) {
        candidate = '$stem ($n)$ext';
        n++;
      }
      return candidate;
    }

    final songs =
        await (db.select(db.songs)
              ..where(
                (s) => s.libraryId.equals(libraryId) & s.deleted.equals(false),
              )
              ..orderBy([(s) => OrderingTerm.asc(s.title)]))
            .get();
    final attachmentsBySong = <String, List<AttachmentEntry>>{};
    for (final (a, song) in await _attachments(libraryId)) {
      attachmentsBySong.putIfAbsent(song.id, () => []).add(a);
    }
    final songJson = <Map<String, dynamic>>[];
    for (final song in songs) {
      final base = safeFileName(song.title);
      final short = song.id.length > 8 ? song.id.substring(0, 8) : song.id;
      String? file;
      if (song.chordproSource.isNotEmpty) {
        file = unique('songs/$base ($short).cho');
        files[file] = Uint8List.fromList(utf8.encode(song.chordproSource));
      }
      final attachments = <Map<String, dynamic>>[];
      for (final a in attachmentsBySong[song.id] ?? const <AttachmentEntry>[]) {
        Uint8List? bytes;
        try {
          bytes = await (readFile?.call(a) ?? readStored(a));
        } catch (_) {
          bytes = null;
        }
        if (bytes == null) throw BackupFileMissingException(song.title, a.name);
        final ext = p.extension(a.fileName);
        final stem = p.basenameWithoutExtension(a.name);
        final path = unique(
          'attachments/$base ($short) - ${safeFileName(stem)}$ext',
        );
        files[path] = bytes;
        attachments.add({
          'id': a.id,
          'name': a.name,
          'file': path,
          'pages': ?a.pages,
        });
      }
      songJson.add({
        'id': song.id,
        'title': song.title,
        'artist': ?song.artist,
        'file': ?file,
        'attachments': attachments,
        ...songFieldsJson(song),
        // Kept when the local library is replaced (ADR-0054, #876).
        'createdAt': ?song.createdAt?.toUtc().toIso8601String(),
      });
    }

    final bands =
        await (db.select(db.bands)..where(
              (b) =>
                  b.deleted.equals(false) &
                  (libraryId == localBandId
                      ? b.id.equals(localBandId)
                      : b.organizationId.equals(libraryId)),
            ))
            .get();
    final bandIds = [for (final b in bands) b.id];
    final songIds = {for (final s in songs) s.id};
    final sets =
        await (db.select(db.setlists)
              ..where((s) => s.bandId.isIn(bandIds) & s.deleted.equals(false))
              ..orderBy([(s) => OrderingTerm.asc(s.name)]))
            .get();
    final setJson = <Map<String, dynamic>>[];
    for (final set in sets) {
      final items =
          await (db.select(db.setItems)
                ..where((i) => i.setId.equals(set.id))
                ..orderBy([(i) => OrderingTerm.asc(i.position)]))
              .get();
      setJson.add({
        'id': set.id,
        'bandId': set.bandId,
        'name': set.name,
        'gigDate': ?set.gigDate?.toIso8601String(),
        if (set.extraDates.isNotEmpty) 'extraDates': writeExtraDates(set),
        'venue': ?set.venue,
        'items': [
          for (final i in items)
            {
              'type': writeItemType(i.type, i.icon),
              if (i.songId != null && songIds.contains(i.songId))
                'songId': i.songId,
              if (i.transpose != 0) 'transpose': i.transpose,
              'sequence': ?i.sequence,
              'note': ?i.note,
              if (i.type == SetItemType.marker) ...{
                'icon': ?i.icon,
                'details': ?i.details,
              },
              if (i.played case final played? when !played.isEmpty)
                'played': played.toJson(),
            },
        ],
      });
    }
    final arrangements =
        await (db.select(db.bandArrangements)..where(
              (a) =>
                  a.bandId.isIn(bandIds) &
                  a.songId.isIn(songIds) &
                  a.deleted.equals(false),
            ))
            .get();
    final (overlays, strokes) = await personalData(libraryId, songIds);

    final manifest = {
      'format': backupFormat,
      'formatVersion': backupLibraryFormatVersion,
      'app': appVersion,
      'createdAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'source': {
        'kind': libraryId == localBandId ? 'local' : 'organization',
        'id': libraryId,
        'name': libraryName,
        // The device that wrote it (automatic backup, ADR-0054).
        'device': ?device,
      },
      'songs': songJson,
      'bands': [
        for (final b in bands) {'id': b.id, 'name': b.name},
      ],
      'sets': setJson,
      'arrangements': [
        for (final a in arrangements)
          {
            'bandId': a.bandId,
            'songId': a.songId,
            'transpose': a.transpose,
            'sequence': ?a.sequence,
            'tempo': ?a.tempo,
          },
      ],
      'overlays': [for (final o in overlays) overlayJson(o)],
      'annotations': [for (final x in strokes) strokeJson(x)],
    };
    files[backupManifestName] = json(manifest);
    return files;
  }

  /// [value] as indented JSON.
  static Uint8List json(Object value) => Uint8List.fromList(
    utf8.encode(const JsonEncoder.withIndent('  ').convert(value)),
  );

  /// A full backup (#639): the archives of [libraries] (which the person may
  /// export) in folders, the person's own adjustments and annotations of
  /// [personalOnly] (organizations without library rights), and the
  /// [personalSettings] and [deviceSettings].
  Future<Uint8List> exportAll({
    required List<({String id, String name})> libraries,
    List<({String id, String name})> personalOnly = const [],
    Map<String, Object?> personalSettings = const {},
    Map<String, Object?> deviceSettings = const {},
    Future<Uint8List?> Function(AttachmentEntry attachment)? readFile,
    DateTime? now,
  }) async {
    final files = <String, Uint8List>{};
    final entries = <Map<String, dynamic>>[];
    for (final (index, library) in libraries.indexed) {
      final folder = 'libraries/${index + 1}/';
      final library_ = await _collect(
        library.id,
        libraryName: library.name,
        readFile: readFile,
        now: now,
      );
      for (final MapEntry(:key, :value) in library_.entries) {
        files['$folder$key'] = value;
      }
      entries.add({
        'kind': library.id == localBandId ? 'local' : 'organization',
        'id': library.id,
        'name': library.name,
        'path': folder,
      });
    }
    final personal = <Map<String, dynamic>>[];
    for (final library in personalOnly) {
      final (overlays, strokes) = await personalData(library.id, null);
      personal.add({
        'id': library.id,
        'name': library.name,
        'overlays': [for (final o in overlays) overlayJson(o)],
        'annotations': [for (final x in strokes) strokeJson(x)],
      });
    }
    final personalPdfs = await _personalPdfs(
      [
        for (final l in [...libraries, ...personalOnly])
          if (l.id != localBandId) l.id,
      ],
      files,
      readFile,
    );
    files[backupManifestName] = json({
      'format': backupFormat,
      'formatVersion': backupFullFormatVersion,
      'app': appVersion,
      'createdAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'libraries': entries,
      'personal': personal,
      // Optional (ADR-0083, #1723): older apps ignore it.
      if (personalPdfs.isNotEmpty) 'personalPdfs': personalPdfs,
      'settings': {'personal': personalSettings, 'device': deviceSettings},
    });
    return compute(_zip, files);
  }

  /// The person's own PDFs (ADR-0083) of the songs of [organizationIds]
  /// that are not deleted, written into [files] under `personal-pdfs/`. One
  /// whose file is not on the device is left out: it is still on the
  /// server.
  Future<List<Map<String, dynamic>>> _personalPdfs(
    List<String> organizationIds,
    Map<String, Uint8List> files,
    Future<Uint8List?> Function(AttachmentEntry attachment)? readFile,
  ) async {
    final me = userId;
    if (me == null || organizationIds.isEmpty) return const [];
    final rows =
        await (db.select(db.attachments).join([
                innerJoin(
                  db.songs,
                  db.songs.id.equalsExp(db.attachments.songId),
                ),
              ])
              ..where(
                db.songs.libraryId.isIn(organizationIds) &
                    db.songs.deleted.equals(false) &
                    db.attachments.deleted.equals(false) &
                    db.attachments.ownerId.equals(me),
              )
              ..orderBy([
                OrderingTerm.asc(db.songs.title),
                OrderingTerm.asc(db.attachments.name),
              ]))
            .get();
    final entries = <Map<String, dynamic>>[];
    for (final r in rows) {
      final a = r.readTable(db.attachments);
      final song = r.readTable(db.songs);
      Uint8List? bytes;
      try {
        bytes = await (readFile?.call(a) ?? readStored(a));
      } catch (_) {
        bytes = null;
      }
      if (bytes == null) continue;
      var path =
          'personal-pdfs/${safeFileName(song.title)} - '
          '${safeFileName(a.name)}.pdf';
      for (var n = 2; files.containsKey(path); n++) {
        path =
            'personal-pdfs/${safeFileName(song.title)} - '
            '${safeFileName(a.name)} ($n).pdf';
      }
      files[path] = bytes;
      entries.add({
        'organization': song.libraryId,
        'songId': song.id,
        'id': a.id,
        'name': a.name,
        'file': path,
        'pages': ?a.pages,
      });
    }
    return entries;
  }

  /// The person's adjustments and annotations of the songs of [libraryId]
  /// ([songIds] if given, else all songs that are not deleted).
  Future<(List<SongOverlay>, List<AnnotationRow>)> personalData(
    String libraryId,
    Set<String>? songIds,
  ) async {
    final ids =
        songIds ??
        {
          for (final s
              in await (db.select(db.songs)..where(
                    (s) =>
                        s.libraryId.equals(libraryId) & s.deleted.equals(false),
                  ))
                  .get())
            s.id,
        };
    final owner = overlayOwnerFor(libraryId, userId);
    final overlays = await (db.select(
      db.personalOverlays,
    )..where((o) => o.ownerId.equals(owner) & o.songId.isIn(ids))).get();
    final strokes =
        await (db.select(db.annotations)..where(
              (x) =>
                  x.ownerId.equals(owner) &
                  x.songId.isIn(ids) &
                  x.stroke.isNotNull(),
            ))
            .get();
    return (overlays, strokes);
  }

  static Map<String, dynamic> strokeJson(AnnotationRow x) => {
    'id': x.id,
    'songId': x.songId,
    'target': x.target,
    'stroke': x.stroke,
    'updatedAt': x.updatedAt,
  };

  /// An attachment file from the storage, or null if it is not there.
  Future<Uint8List?> readStored(AttachmentEntry a) async {
    final file = storage.file(a.fileName);
    return await file.exists() ? file.readAsBytes() : null;
  }

  /// The language version group and the language set by hand of [song]
  /// in a manifest (ADR-0053): `workId` (the group in the exporting
  /// library) and `language`; its version label (ADR-0077): `versionLabel`;
  /// and its review status (ADR-0060): `reviewState` and `reviewReason`; each
  /// only when set.
  static Map<String, dynamic> songFieldsJson(SongEntry song) => {
    'workId': ?song.workId,
    'language': ?song.language,
    'versionLabel': ?song.versionLabel,
    'reviewState': ?song.reviewState,
    'reviewReason': ?song.reviewReason,
  };

  /// Sets the language set by hand and the version label a song had in an
  /// archive (ADR-0053, ADR-0077) on the new song [id]; a value setDING does
  /// not know (another language, a label that is too long or has several
  /// lines) is ignored.
  static Future<void> restoreLanguageAndLabel(
    SongRepository songs,
    String id,
    Map<String, dynamic> song,
  ) async {
    if (song['language'] case final String language
        when songLanguages.contains(language)) {
      await songs.setLanguage(id, language);
    }
    if (song['versionLabel'] case final String label
        when isSongVersionLabel(label.trim())) {
      await songs.setVersionLabel(id, label);
    }
  }

  /// Sets the review status a song had in an archive (ADR-0060): an
  /// archive import carries it, it never sets a song to review itself.
  static Future<void> restoreReview(
    SongRepository songs,
    String id,
    Map<String, dynamic> song,
  ) async {
    if (song['reviewState'] != songToReview) return;
    await SongReviewRepository(
      songs.db,
      songs.storage,
      userId: songs.userId,
    ).setToReview(id, reason: song['reviewReason'] as String?);
  }

  static Map<String, dynamic> overlayJson(SongOverlay o) => {
    'songId': o.songId,
    'transpose': o.transpose,
    'capoFret': ?o.capoFret,
    'fontScale': o.fontScale,
    'notes': ?o.notes,
    'chordView': ?o.chordView?.name,
    // For older app versions, which only know Nashville numbers.
    'nashville': ?o.chordView?.isDegrees,
    'liveView': ?o.liveView,
    'hideAnnotations': o.hideAnnotations,
    // Left out when the song follows the setting of the device (#1493).
    // Archives of older app versions have all chords and choruses not
    // stacked for every song, so those are a choice only with their mark.
    'verseChords': ?o.verseChords?.name,
    'stackedChoruses': ?o.stackedChoruses,
    if (o.verseChords == VerseChords.all) 'verseChordsChosen': true,
    if (o.stackedChoruses == false) 'stackedChorusesChosen': true,
    'midi': ?o.midi?.toJson(),
    'midiPrograms': ?o.midiPrograms?.toJson(),
    'clickGrouping': ?o.clickGrouping,
    'clickSubdivision': ?o.clickSubdivision?.name,
    'clickAccent': ?o.clickAccent,
    'noteSpace': ?o.noteSpace?.name,
    'partNotes': ?o.partNotes?.toJson(),
    'diagrams': ?o.diagrams,
    'cropPdf': ?o.cropPdf,
  };

  /// A file name for the archive of [libraryName] on [date].
  static String fileName(String libraryName, DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    final day = '${date.year}-${two(date.month)}-${two(date.day)}';
    return '${safeFileName('Backup $libraryName $day')}$archiveExtension';
  }

  // Import --------------------------------------------------------------------

  /// Whether [zip] is a backup archive (a ZIP with a backup manifest).
  static Future<bool> isBackup(Uint8List zip) async {
    try {
      await readFull(zip);
      return true;
    } on BackupFormatException catch (e) {
      // A newer backup is still a backup: the import reports it.
      return e.newerVersion != null;
    } catch (_) {
      return false;
    }
  }

  /// Reads the archive of one library; throws [BackupFormatException] if it
  /// is none, a newer one or a full backup ([readFull]).
  static Future<BackupContents> read(Uint8List zip) async {
    final full = await readFull(zip);
    if (full.isFull) throw const BackupFormatException();
    return full.libraries.single;
  }

  /// Reads a backup archive, of one library (version 1) or a full backup
  /// (version 2); throws [BackupFormatException] if it is none or a newer
  /// one.
  ///
  /// Throws [ArchiveTooLargeException] for an archive with too many or too
  /// large files (a ZIP bomb); a damaged archive or a manifest of the wrong
  /// shape is [BackupFormatException] too (#1244).
  static Future<FullBackup> readFull(Uint8List zip) async {
    final Map<String, Uint8List> files;
    try {
      files = await compute(_unzipPaths, zip);
    } on ArchiveTooLargeException {
      rethrow;
    } catch (_) {
      throw const BackupFormatException();
    }
    final manifest = _manifest(files[backupManifestName]);
    final version = manifest['formatVersion'] as int;
    if (version == backupLibraryFormatVersion) {
      return FullBackup(manifest, [BackupContents(manifest, files)]);
    }
    final libraries = <BackupContents>[];
    final listed = manifest['libraries'];
    if (listed != null && listed is! List) throw const BackupFormatException();
    for (final entry in (listed as List?) ?? const []) {
      if (entry is! Map || entry['path'] is! String?) {
        throw const BackupFormatException();
      }
      final folder = (entry['path'] as String?) ?? '';
      if (folder.isEmpty) continue;
      final inner = {
        for (final MapEntry(:key, :value) in files.entries)
          if (key.startsWith(folder)) key.substring(folder.length): value,
      };
      libraries.add(
        BackupContents(_manifest(inner[backupManifestName]), inner),
      );
    }
    return FullBackup(manifest, libraries, files);
  }

  static Map<String, dynamic> _manifest(Uint8List? raw) =>
      decodeManifest(raw, backupFormat, backupFormatVersion);

  /// The manifest [raw] of an archive of [format]; throws
  /// [BackupFormatException] if it is none or newer than [maxVersion].
  static Map<String, dynamic> decodeManifest(
    Uint8List? raw,
    String format,
    int maxVersion,
  ) => decodeArchiveManifest(raw, format, maxVersion);

  /// Whether [contents] is the archive of a local library: only those can
  /// replace the local library.
  static bool isLocalArchive(BackupContents contents) =>
      (contents.manifest['source'] as Map?)?['kind'] == 'local';

  /// The attachments of a song of an archive.
  static List<Map<String, dynamic>> attachmentsOf(Map<String, dynamic> song) =>
      [
        for (final e in (song['attachments'] as List?) ?? const [])
          (e as Map).cast<String, dynamic>(),
      ];
}

Uint8List _zip(Map<String, Uint8List> files) {
  final archive = Archive();
  for (final MapEntry(key: name, value: bytes) in files.entries) {
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// Zips [files] (path -> bytes) outside the UI isolate.
Future<Uint8List> zipArchive(Map<String, Uint8List> files) =>
    compute(_zip, files);

/// Whether [id] from an archive can be kept as a record ID: the UUIDs of
/// the app and the IDs of PocketBase, never a path (#1244).
bool isArchiveId(String id) => _archiveId.hasMatch(id);

final _archiveId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// The files of a ZIP archive by their path, outside the UI isolate.
Future<Map<String, Uint8List>> unzipArchive(Uint8List zip) =>
    compute(_unzipPaths, zip);

/// The files of a ZIP archive by their path (with folders), without macOS
/// metadata; throws [ArchiveTooLargeException] for a ZIP bomb (#1244).
Map<String, Uint8List> _unzipPaths(Uint8List zip) => {
  for (final (name, bytes) in readZipFiles(zip))
    if (!name.contains('__MACOSX')) name.replaceAll(r'\', '/'): bytes,
};
