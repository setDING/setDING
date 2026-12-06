import 'dart:convert';
import 'dart:io';

import 'session_store.dart';

/// Session in a plain file. Only for isolated test instances
/// (`SETDING_DATA_DIR`, see Makefile), which must not touch the session
/// of a normally installed app.
class FileSessionStore implements SessionStore {
  FileSessionStore(this.file);

  final File file;
  String? _current;
  var _remembered = <String, String>{};

  /// The sessions of the other remembered accounts (ADR-0078), a JSON
  /// object by user ID.
  File get _others => File('${file.path}.accounts');

  @override
  String? get current => _current;

  @override
  Map<String, String> get remembered => Map.unmodifiable(_remembered);

  @override
  Future<void> load() async {
    _current = await file.exists() ? await file.readAsString() : null;
    _remembered = await _others.exists()
        ? (jsonDecode(await _others.readAsString()) as Map)
              .cast<String, String>()
        : {};
  }

  @override
  Future<void> remember(String userId, String value) async {
    _remembered[userId] = value;
    await _writeOthers();
  }

  @override
  Future<void> forget(String userId) async {
    if (_remembered.remove(userId) != null) await _writeOthers();
  }

  Future<void> _writeOthers() async {
    await file.parent.create(recursive: true);
    await _others.writeAsString(jsonEncode(_remembered));
  }

  @override
  Future<void> write(String value) async {
    _current = value;
    await file.parent.create(recursive: true);
    await file.writeAsString(value);
  }

  @override
  Future<void> delete() async {
    _current = null;
    if (await file.exists()) await file.delete();
  }
}
