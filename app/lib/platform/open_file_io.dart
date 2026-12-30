import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens [bytes] as [fileName] in the system's default app for [mimeType].
/// Returns false if no app could open it.
///
/// Opens a copy in the app's cache, not the file the user saved: on Android
/// the save dialog does not tell where it saved the file (ADR-0048).
Future<bool> openFileInDefaultApp(
  String fileName,
  Uint8List bytes, {
  required String mimeType,
  @visibleForTesting
  Future<OpenResult> Function(String path, {String? type}) open =
      OpenFilex.open,
}) async {
  try {
    final dir = Directory(
      p.join((await getTemporaryDirectory()).path, 'opened'),
    );
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, _plainName(p.basename(fileName))));
    await file.writeAsBytes(bytes, flush: true);
    final result = await open(file.path, type: mimeType);
    return result.type == ResultType.done;
  } catch (_) {
    return false;
  }
}

/// Characters that mean nothing to a command interpreter. An allowlist, since
/// what `cmd` treats specially goes beyond the well-known `&`, `^` and `%`.
final _notPlain = RegExp(r'[^\p{L}\p{M}\p{N} ._-]', unicode: true);

/// The name of the copy that is opened: [name] with every other character
/// replaced by `_`. On Windows `open_filex` starts `cmd /c start` with the
/// path, where `a&b.pdf` would run `b.pdf` as a command, and the name often
/// comes from somebody else (an attachment, a song, a set of the band).
String _plainName(String name) => name.replaceAll(_notPlain, '_');
