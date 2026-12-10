/// The format of backup archives (ADR-0043) and what reading, previewing and
/// importing one returns.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show immutable;

import 'backup.dart';
import 'database.dart';
import 'import_export.dart' show sourceWithMeta;

/// `format` of a backup archive's manifest (ADR-0043).
const backupFormat = 'setding-backup';

/// Newest `formatVersion` this app reads. A minor addition (an optional
/// field) keeps the version; anything an older app would misread needs a
/// new one.
const backupFormatVersion = 2;

/// `formatVersion` of the archive of one library (ADR-0043).
const backupLibraryFormatVersion = 1;

/// `formatVersion` of a full backup (#639): several libraries in folders,
/// the person's own adjustments of other libraries and their settings.
const backupFullFormatVersion = 2;

/// Name of the manifest inside the archive.
const backupManifestName = 'manifest.json';

/// The archive is not a backup, or one this app cannot read.
class BackupFormatException implements Exception {
  const BackupFormatException({this.newerVersion});

  /// The archive was written by a newer app ([backupFormatVersion] is
  /// lower).
  final int? newerVersion;

  @override
  String toString() => newerVersion == null
      ? 'Not a setDING backup'
      : 'Backup format $newerVersion is newer than $backupFormatVersion';
}

/// An attachment file could not be read for the export (not downloaded,
/// web: not loadable).
class BackupFileMissingException implements Exception {
  const BackupFileMissingException(this.songTitle, this.name);

  final String songTitle;
  final String name;

  @override
  String toString() => 'Attachment "$name" of "$songTitle" is not available';
}

/// Why an organization cannot be exported right now (ADR-0043): the archive
/// would miss something that is not on this device yet.
enum BackupBlocker {
  /// Local changes are waiting to be pushed.
  pendingChanges,

  /// Songs of the library have open sync conflicts.
  conflicts,

  /// Attachment files are not downloaded yet (native apps).
  missingFiles,
}

/// How songs of the archive that exist in the target library with a
/// different ChordPro text are imported.
enum BackupDuplicates {
  /// As additional songs next to the existing ones.
  addAll,

  /// Not at all: the existing song is used.
  keepExisting,
}

/// A backup archive read into memory.
@immutable
class BackupContents {
  const BackupContents(this.manifest, this.files);

  final Map<String, dynamic> manifest;

  /// Files of the archive by their path.
  final Map<String, Uint8List> files;

  List<Map<String, dynamic>> _list(String key) => [
    for (final e in (manifest[key] as List?) ?? const [])
      (e as Map).cast<String, dynamic>(),
  ];

  List<Map<String, dynamic>> get songs => _list('songs');
  List<Map<String, dynamic>> get bands => _list('bands');
  List<Map<String, dynamic>> get sets => _list('sets');
  List<Map<String, dynamic>> get arrangements => _list('arrangements');
  List<Map<String, dynamic>> get overlays => _list('overlays');
  List<Map<String, dynamic>> get annotations => _list('annotations');

  /// Name of the library the archive was made from.
  String get sourceName =>
      ((manifest['source'] as Map?)?['name'] as String?) ?? '';

  /// The device that wrote the archive (automatic backup), or null.
  String? get device => (manifest['source'] as Map?)?['device'] as String?;

  /// When the archive was written, or null.
  DateTime? get createdAt =>
      DateTime.tryParse(manifest['createdAt'] as String? ?? '')?.toLocal();

  /// The ChordPro text of a song of the archive ('' for PDF-only songs).
  String sourceOf(Map<String, dynamic> song) {
    final file = song['file'] as String?;
    final bytes = file == null ? null : files[file];
    return bytes == null ? '' : utf8.decode(bytes, allowMalformed: true);
  }
}

/// The person's own adjustments and annotations of an organization without
/// library rights, from a full backup (#639).
@immutable
class PersonalBackup {
  const PersonalBackup(
    this.libraryId,
    this.name,
    this.overlays,
    this.annotations,
  );

  final String libraryId;
  final String name;
  final List<Map<String, dynamic>> overlays;
  final List<Map<String, dynamic>> annotations;

  int get songs => {
    for (final o in [...overlays, ...annotations]) o['songId'],
  }.length;
}

/// A personal PDF of the person in a full backup (ADR-0083): restored to
/// its song when the song is on the device.
@immutable
class PersonalPdfBackup {
  const PersonalPdfBackup({
    required this.organizationId,
    required this.songId,
    required this.name,
    required this.bytes,
    this.pages,
  });

  final String organizationId;
  final String songId;
  final String name;
  final Uint8List bytes;
  final int? pages;
}

/// A backup archive: one library (version 1) or a full backup (version 2,
/// #639) with several libraries, personal data and settings.
@immutable
class FullBackup {
  const FullBackup(this.manifest, this.libraries, [this.files = const {}]);

  final Map<String, dynamic> manifest;
  final List<BackupContents> libraries;

  /// The files of the archive by their path, for [personalPdfs].
  final Map<String, Uint8List> files;

  /// The person's own PDFs (ADR-0083, #1723): an optional part, so that
  /// older archives stay readable; one without its file is left out.
  List<PersonalPdfBackup> get personalPdfs => [
    for (final e in (manifest['personalPdfs'] as List?) ?? const [])
      if (e is Map &&
          e['organization'] is String &&
          e['songId'] is String &&
          e['name'] is String &&
          files[e['file']] != null)
        PersonalPdfBackup(
          organizationId: e['organization'] as String,
          songId: e['songId'] as String,
          name: e['name'] as String,
          bytes: files[e['file']]!,
          pages: e['pages'] is int ? e['pages'] as int : null,
        ),
  ];

  /// A full backup (version 2), not the archive of one library.
  bool get isFull => manifest['formatVersion'] != backupLibraryFormatVersion;

  List<PersonalBackup> get personal => [
    for (final e in (manifest['personal'] as List?) ?? const [])
      if (e is Map)
        PersonalBackup(
          e['id'] as String? ?? '',
          e['name'] as String? ?? '',
          [
            for (final o in (e['overlays'] as List?) ?? const [])
              (o as Map).cast<String, dynamic>(),
          ],
          [
            for (final x in (e['annotations'] as List?) ?? const [])
              (x as Map).cast<String, dynamic>(),
          ],
        ),
  ];

  Map<String, Object?> _settings(String scope) =>
      switch ((manifest['settings'] as Map?)?[scope]) {
        final Map<dynamic, dynamic> m => m.cast<String, Object?>(),
        _ => const {},
      };

  /// Personal settings (ADR-0027) at the time of the backup.
  Map<String, Object?> get personalSettings => _settings('personal');

  /// Settings of the device the backup was made on.
  Map<String, Object?> get deviceSettings => _settings('device');

  bool get hasSettings =>
      personalSettings.isNotEmpty || deviceSettings.isNotEmpty;
}

/// What importing an archive into a library would find (ADR-0043).
@immutable
class BackupPreview {
  const BackupPreview({
    required this.songs,
    required this.identical,
    required this.differing,
  });

  final int songs;

  /// Songs that exist with the same ChordPro text: the existing ones are
  /// used.
  final int identical;

  /// Songs that exist (same ID, or same title and artist) with a different
  /// text: the person chooses [BackupDuplicates].
  final int differing;
}

/// Result of an import.
@immutable
class BackupImportResult {
  const BackupImportResult({
    required this.imported,
    required this.identical,
    required this.additional,
    required this.keptExisting,
    required this.sets,
    required this.files,
    this.skippedFiles = const [],
  });

  /// Songs imported as new songs (including [additional]).
  final int imported;

  /// Songs not imported because they exist with the same text.
  final int identical;

  /// Songs imported next to an existing song with a different text, as
  /// (new ID, title), to compare and delete.
  final List<({String id, String title})> additional;

  /// Songs with a different text not imported ([BackupDuplicates.keepExisting]).
  final int keptExisting;

  final int sets;
  final int files;

  /// Attachments not imported because they are too large (ADR-0070).
  final List<SkippedFile> skippedFiles;
}

/// What [BackupService.importSongs] did.
class SongImport {
  /// Original song ID -> song in the target library.
  final songIds = <String, String>{};

  /// Original attachment ID -> new attachment ID.
  final attachmentIds = <String, String>{};

  /// Original song IDs imported as new songs.
  final imported = <String>{};

  /// New songs next to an existing song with a different text.
  final additional = <({String id, String title})>[];

  int identical = 0;
  int keptExisting = 0;

  /// Attachment files added, to new and to existing songs.
  int files = 0;

  /// Of [files]: attachments added to existing songs (ADR-0043 §1c).
  int completed = 0;

  /// Attachments not imported because they are over the maximum size of
  /// their type (1 MB for a PDF or an image, ADR-0070), or images whose
  /// content is not their type (#1227), in import order.
  final skippedFiles = <SkippedFile>[];
}

/// An archived attachment that was not imported because it is larger than
/// [limitBytes] (ADR-0070), or, with [wrongType], because it is an image
/// whose content is not the type its name says (#1227): its [name], its
/// [song]'s title and its size.
typedef SkippedFile = ({
  String song,
  String name,
  int sizeBytes,
  int limitBytes,
  bool wrongType,
});

/// Songs of the target library, to find an archive's songs in it.
class ExistingSongs {
  ExistingSongs(List<SongEntry> songs)
    : _byId = {for (final s in songs) s.id: s},
      _byName = {for (final s in songs) _key(s.title, s.artist): s};

  final Map<String, SongEntry> _byId;
  final Map<String, SongEntry> _byName;

  static String _key(String? title, String? artist) =>
      '${(title ?? '').trim().toLowerCase()}\n'
      '${(artist ?? '').trim().toLowerCase()}';

  /// The existing song for an archive song (same ID, else same title and
  /// artist) and whether its ChordPro text is the same.
  (SongEntry?, bool) match(Map<String, dynamic> song, String source) {
    final found =
        _byId[song['id']] ??
        _byName[_key(song['title'] as String?, song['artist'] as String?)];
    if (found == null) return (null, false);
    // A set archive adds title and artist directives that are missing.
    return (
      found,
      found.chordproSource == source ||
          sourceWithMeta(found.chordproSource, found.title, found.artist) ==
              source,
    );
  }
}
