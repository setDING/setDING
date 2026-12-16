/// Reading and checking the manifest of an archive (ADR-0043, #1244).
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import 'backup_types.dart';

/// The manifest [raw] of an archive of [format]; throws
/// [BackupFormatException] if it is none or newer than [maxVersion].
Map<String, dynamic> decodeArchiveManifest(
  Uint8List? raw,
  String format,
  int maxVersion,
) {
  if (raw == null) throw const BackupFormatException();
  final Object? manifest;
  try {
    manifest = jsonDecode(utf8.decode(raw));
  } on FormatException {
    throw const BackupFormatException();
  }
  if (manifest is! Map || manifest['format'] != format) {
    throw const BackupFormatException();
  }
  final version = manifest['formatVersion'];
  if (version is! int) throw const BackupFormatException();
  if (version > maxVersion) {
    throw BackupFormatException(newerVersion: version);
  }
  // The import reads its fields with type casts: a manifest with a
  // field of another type is refused here, not halfway through an import
  // or in the build of its dialog (#1244).
  if (!_wellTyped(manifest)) throw const BackupFormatException();
  return manifest.cast<String, dynamic>();
}

/// Fields of an archive manifest whose value is a list of objects.
const _objectLists = {
  'songs',
  'bands',
  'sets',
  'arrangements',
  'overlays',
  'annotations',
  'personal',
  'attachments',
  'items',
  'libraries',
};

/// Fields of an archive manifest whose value is text.
const _texts = {
  'id',
  'title',
  'artist',
  'file',
  'name',
  'bandId',
  'clickGrouping',
  'createdAt',
  'details',
  'device',
  'gigDate',
  'language',
  'liveView',
  'notes',
  'note',
  'path',
  'reviewReason',
  'sequence',
  'songId',
  'stroke',
  'target',
  'venue',
  'versionLabel',
  'workId',
  'kind',
};

/// Fields of an archive manifest whose value is a whole number.
const _ints = {
  'capoFret',
  'pages',
  'tempo',
  'transpose',
  'updatedAt',
  'formatVersion',
};

/// Lists whose objects need an `id`: the import keys them by it.
const _withId = {'songs', 'bands', 'attachments'};

/// Whether every known field of [json] (and of the objects in it) has the
/// type the import reads it with; settings and export options are read
/// leniently and not checked.
bool _wellTyped(Object? json, [String? list]) {
  if (json is List) return json.every((e) => _wellTyped(e, list));
  if (json is! Map) return true;
  if (_withId.contains(list) && json['id'] is! String) return false;
  for (final MapEntry(:key, :value) in json.entries) {
    if (key == 'settings' || key == 'options') {
      if (value != null && value is! Map) return false;
      continue;
    }
    if (value == null) continue;
    final ok = switch (key) {
      _ when _objectLists.contains(key) =>
        value is List && value.every((e) => e is Map),
      _ when _texts.contains(key) => value is String,
      _ when _ints.contains(key) => value is int,
      'fontScale' => value is num,
      'hideAnnotations' => value is bool,
      'band' || 'source' => value is Map,
      _ => true,
    };
    if (!ok) return false;
    if (!_wellTyped(value, key is String ? key : null)) return false;
  }
  return true;
}
