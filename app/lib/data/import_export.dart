import 'dart:convert';
import 'dart:typed_data';

import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter/foundation.dart' show compute;
import 'package:path/path.dart' as p;

import 'attachment_storage.dart';
import 'backup.dart' show SkippedFile;
import 'database.dart';
import 'set_repository.dart';
import 'song_repository.dart';
import 'song_review.dart' show SongReviewRepository;
import 'zip_reader.dart';

/// File extensions recognised as ChordPro files.
const chordProExtensions = ['cho', 'chordpro', 'chopro', 'crd', 'pro', 'txt'];

/// A file selected for import.
class ImportFile {
  const ImportFile(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

/// An imported song whose ChordPro source has problems (#314).
typedef ImportProblem = ({
  String songId,
  String title,

  /// Number of problems (`validateChordPro`).
  int count,

  /// At least one of them can be fixed automatically.
  bool fixable,
});

/// An imported song without `{key}` and the key suggested from its chords
/// (#925, ADR-0056); a person picks it in the import report.
typedef ImportKeySuggestion = ({
  String songId,
  String title,
  cp.KeyGuess guess,
});

/// Result of an import.
class ImportResult {
  const ImportResult(
    this.imported,
    this.skipped, [
    this.problems = const [],
    this.legacyLabels = const [],
    this.keySuggestions = const [],
    this.songIds = const [],
    this.skippedFiles = const [],
  ]);

  final int imported;
  final List<String> skipped;

  /// Imported songs with ChordPro problems, in import order.
  final List<ImportProblem> problems;

  /// Ids of imported songs with section labels in the short form
  /// `{start_of_verse: Verse 1}` (#672), in import order.
  final List<String> legacyLabels;

  /// Imported songs without `{key}` with a key suggested from their
  /// chords, in import order.
  final List<ImportKeySuggestion> keySuggestions;

  /// Ids of all imported songs, in import order (#1027).
  final List<String> songIds;

  /// Images of a ZIP that `{image}` refers to but that were not attached:
  /// over the maximum size (ADR-0070) or not the type their name says (#1227), in
  /// import order.
  final List<SkippedFile> skippedFiles;

  /// The id of the only imported song; null for none or several.
  String? get singleSongId => songIds.length == 1 ? songIds.single : null;

  /// Whether the import has something to report beyond the counts.
  bool get needsReview =>
      problems.isNotEmpty ||
      legacyLabels.isNotEmpty ||
      keySuggestions.isNotEmpty ||
      skippedFiles.isNotEmpty;

  /// Whether the report still offers something to do: fix problems,
  /// convert labels or pick a key.
  bool get hasActions =>
      problems.any((p) => p.fixable) ||
      legacyLabels.isNotEmpty ||
      keySuggestions.isNotEmpty;

  ImportResult copyWith({
    List<ImportProblem>? problems,
    List<String>? legacyLabels,
    List<ImportKeySuggestion>? keySuggestions,
  }) => ImportResult(
    imported,
    skipped,
    problems ?? this.problems,
    legacyLabels ?? this.legacyLabels,
    keySuggestions ?? this.keySuggestions,
    songIds,
    skippedFiles,
  );
}

/// Decodes text files leniently (UTF-8 with BOM, fallback Latin-1).
String decodeText(Uint8List bytes) {
  var data = bytes;
  if (data.length >= 3 &&
      data[0] == 0xEF &&
      data[1] == 0xBB &&
      data[2] == 0xBF) {
    data = data.sublist(3);
  }
  try {
    return utf8.decode(data);
  } on FormatException {
    return latin1.decode(data);
  }
}

bool _isChordPro(String name) => chordProExtensions.contains(
  p.extension(name).replaceFirst('.', '').toLowerCase(),
);

/// Import and export of ChordPro files (sets: [SetArchiveService]).
class ImportExportService {
  ImportExportService(this.songs, this.sets);

  final SongRepository songs;
  final SetRepository sets;

  /// Imports ChordPro files and ZIP archives containing ChordPro files.
  ///
  /// The CCLI footer of SongSelect files is removed; song number and
  /// copyright are kept as metadata (`removeCcliFooters`, #785).
  ///
  /// With [germanNotation], chords are converted from H/B to international
  /// notation before saving (ADR-0003).
  ///
  /// With [reviewReason] (e.g. "After import" in the person's language),
  /// every imported song waits for a check (ADR-0060).
  ///
  /// Every imported song gets [tags] as `{tag}` lines, next to its own
  /// (#1554).
  Future<ImportResult> importFiles(
    List<ImportFile> files, {
    bool germanNotation = false,
    String? reviewReason,
    List<String> tags = const [],
  }) async {
    final review = reviewReason == null
        ? null
        : SongReviewRepository(songs.db, songs.storage, userId: songs.userId);
    var imported = 0;
    final skipped = <String>[];
    final problems = <ImportProblem>[];
    final legacyLabels = <String>[];
    final keySuggestions = <ImportKeySuggestion>[];
    final songIds = <String>[];
    final skippedFiles = <SkippedFile>[];

    Future<void> importOne(
      String name,
      Uint8List bytes, {
      Map<String, (String, Uint8List)> images = const {},
    }) async {
      if (!_isChordPro(name)) {
        skipped.add(name);
        return;
      }
      // SongSelect directives outside the specification (#777).
      var text = cp.normalizeSongSelectDirectives(decodeText(bytes));
      if (germanNotation) text = cp.convertGermanToInternational(text);
      // The CCLI footer of SongSelect files would be shown as lyrics (#785).
      text = cp.removeCcliFooters(text);
      // A file may contain several songs separated by {new_song}.
      final parts = [
        for (final part in cp.splitChordProSongs(text))
          tags.isEmpty
              ? part
              : cp.setSourceTags(part, [...cp.sourceTags(part), ...tags]),
      ];
      final base = p.basenameWithoutExtension(name);
      for (var i = 0; i < parts.length; i++) {
        final title = parts.length == 1 ? base : '$base (${i + 1})';
        final id = await songs.createSong(source: parts[i], title: title);
        imported++;
        songIds.add(id);
        await review?.setToReview(id, reason: reviewReason);
        final song = cp.parseChordPro(parts[i]);
        final found = cp.validateChordPro(parts[i]);
        if (found.isNotEmpty) {
          problems.add((
            songId: id,
            title: song.title ?? title,
            count: found.length,
            fixable: found.any(cp.canFixChordProProblem),
          ));
        }
        if (cp.findLegacySectionLabels(parts[i]).isNotEmpty) {
          legacyLabels.add(id);
        }
        // No guess for a song with {key} (ADR-0056).
        if (cp.guessKey(song) case final guess?) {
          keySuggestions.add((
            songId: id,
            title: song.title ?? title,
            guess: guess,
          ));
        }
        // Attach images from the same archive that {image} refers to.
        if (images.isNotEmpty) {
          skippedFiles.addAll(
            await _attachImages(id, song.title ?? title, parts[i], images),
          );
        }
      }
    }

    for (final file in files) {
      if (p.extension(file.name).toLowerCase() == '.zip') {
        final List<(String, Uint8List)> entries;
        try {
          entries = await unzipFiles(file.bytes);
        } catch (_) {
          // A damaged archive or a ZIP bomb is reported as skipped; the
          // other files are still imported (#1244).
          skipped.add(file.name);
          continue;
        }
        final images = <String, (String, Uint8List)>{
          for (final (name, bytes) in entries)
            if (isImageFile(name))
              p.basename(name).toLowerCase(): (name, bytes),
        };
        for (final (name, bytes) in entries) {
          if (isImageFile(name)) continue;
          await importOne(name, bytes, images: images);
        }
      } else {
        await importOne(file.name, file.bytes);
      }
    }
    return ImportResult(
      imported,
      skipped,
      problems,
      legacyLabels,
      keySuggestions,
      songIds,
      skippedFiles,
    );
  }

  /// Fixes the ChordPro problems of [songIds] that can be fixed
  /// automatically (`fixChordProProblems`, #314); returns how many songs
  /// changed.
  Future<int> fixProblems(Iterable<String> songIds) async {
    var fixed = 0;
    for (final id in songIds) {
      final song = await songs.getSong(id);
      if (song == null) continue;
      final source = cp.fixChordProProblems(song.chordproSource);
      if (source == song.chordproSource) continue;
      await songs.updateSource(id, source);
      fixed++;
    }
    return fixed;
  }

  /// Applies every conversion the editor offers to [songIds]
  /// (`applyChordProConversions`, #798); returns how many songs changed.
  Future<int> convertAll(Iterable<String> songIds) async {
    var converted = 0;
    for (final id in songIds) {
      final song = await songs.getSong(id);
      if (song == null) continue;
      final source = cp.applyChordProConversions(song.chordproSource);
      if (source == song.chordproSource) continue;
      await songs.updateSource(id, source);
      converted++;
    }
    return converted;
  }

  /// Converts the section labels of [songIds] to the attribute form
  /// `{start_of_verse: label="Verse 1"}` (#672); returns how many songs
  /// changed.
  Future<int> convertLegacyLabels(Iterable<String> songIds) async {
    var converted = 0;
    for (final id in songIds) {
      final song = await songs.getSong(id);
      if (song == null) continue;
      final source = cp.convertLegacySectionLabels(song.chordproSource);
      if (source == song.chordproSource) continue;
      await songs.updateSource(id, source);
      converted++;
    }
    return converted;
  }

  /// Writes [key] as the `{key}` of [songId], picked in the import report
  /// (#925, ADR-0056); false when the song is gone.
  Future<bool> setKey(String songId, cp.Key key) async {
    final song = await songs.getSong(songId);
    if (song == null) return false;
    final source = cp.setSourceMetadata(
      song.chordproSource,
      'key',
      key.format(cp.ChordNotation.international),
    );
    if (source != song.chordproSource) {
      await songs.updateSource(songId, source);
    }
    return true;
  }

  /// Attaches the images of [images] that [source] refers to with
  /// `{image}`; returns those left out: over the maximum size (ADR-0070) or not the
  /// type their name says (#1227).
  Future<List<SkippedFile>> _attachImages(
    String songId,
    String songTitle,
    String source,
    Map<String, (String, Uint8List)> images,
  ) async {
    final song = cp.parseChordPro(source);
    final attached = <String>{};
    final skipped = <SkippedFile>[];
    for (final line in song.sections.expand((s) => s.lines)) {
      if (line is! cp.ImageLine) continue;
      final key = p
          .basename((line.src ?? '').replaceAll(r'\', '/'))
          .toLowerCase();
      final image = images[key];
      if (image == null || !attached.add(key)) continue;
      final (name, bytes) = image;
      final tooLarge =
          bytes.length > maxAttachmentBytesFor(name, songs.maxFileBytes());
      if (tooLarge || !contentMatchesType(name, bytes)) {
        skipped.add((
          song: songTitle,
          name: p.basename(name),
          sizeBytes: bytes.length,
          limitBytes: maxAttachmentBytesFor(name, songs.maxFileBytes()),
          wrongType: !tooLarge,
        ));
        continue;
      }
      await songs.addAttachment(
        songId,
        name: name,
        bytes: bytes,
        extension: p.extension(name).replaceFirst('.', ''),
      );
    }
    return skipped;
  }

  /// A ChordPro file for a single song.
  Uint8List exportSong(SongEntry song) => Uint8List.fromList(
    utf8.encode(sourceWithMeta(song.chordproSource, song.title, song.artist)),
  );

  String songFileName(SongEntry song) => '${safeFileName(song.title)}.cho';
}

/// [source] with title and artist directives added if it lacks them, so
/// an exported file is complete without setDING.
String sourceWithMeta(String source, String title, String? artist) {
  final parsed = cp.parseChordPro(source);
  final header = StringBuffer();
  if (parsed.title == null && title.isNotEmpty) {
    header.writeln('{title: $title}');
  }
  if (parsed.artist == null && artist != null) {
    header.writeln('{artist: $artist}');
  }
  return header.isEmpty ? source : '$header$source';
}

/// The files of a ZIP archive as (base name, bytes), without folders, hidden
/// files and macOS metadata; decoded outside the UI isolate. Throws
/// [ArchiveTooLargeException] for a ZIP bomb (#1244).
Future<List<(String, Uint8List)>> unzipFiles(Uint8List zip) =>
    compute(_unzip, zip);

List<(String, Uint8List)> _unzip(Uint8List zip) => [
  for (final (name, bytes) in readZipFiles(zip))
    // A name from Windows separates its folders with backslashes (#1244).
    if (p.posix.basename(name.replaceAll(r'\', '/')) case final base
        when base.isNotEmpty &&
            !base.startsWith('.') &&
            !name.contains('__MACOSX'))
      (base, bytes),
];

/// The extension of the archives setDING writes (songs, sets, backups):
/// still a ZIP for every other tool, but recognisable as setDING's (#874).
/// Imports recognise an archive by its manifest, not by this name.
const archiveExtension = '.setDING.zip';

/// Removes characters that are not allowed in file names.
String safeFileName(String name) {
  final cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '').trim();
  return cleaned.isEmpty ? 'untitled' : cleaned;
}
