import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The invariants and the codemap of ARCHITECTURE.md (issue #1703): layering
/// of the client, the package boundaries and a codemap that names every folder
/// and only paths that exist.
void main() {
  test('data, sync and settings do not import the UI', () {
    final files = [
      for (final dir in ['lib/data', 'lib/sync', 'lib/settings'])
        ...Directory(dir).listSync(recursive: true).whereType<File>(),
    ].where((f) => f.path.endsWith('.dart'));
    final offending = [
      for (final f in files)
        for (final line in f.readAsLinesSync())
          if (RegExp(r'''^(import|export) '(\.\./)+ui/''').hasMatch(line))
            '${f.path}: $line',
    ];
    expect(offending, isEmpty);
  });

  // ADR-0018: the web build shares all code with the apps, so `dart:io` is
  // only used in native-only files (`*_io.dart`). Those are reached through
  // a conditional import or export, or from other native-only files.
  test('dart:io is used only in native-only files', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('_io.dart'));
    final offending = [
      for (final f in files)
        for (final line in f.readAsLinesSync())
          if (RegExp(r"""^import 'dart:io'""").hasMatch(line) ||
              RegExp(r"""^(import|export) '[^']*_io\.dart';""").hasMatch(line))
            '${f.path}: $line',
    ];
    expect(offending, isEmpty);
  });

  test('only the sync layer uses the PocketBase SDK', () {
    final offending = [
      for (final f in _dartFiles('lib'))
        if (!f.path.startsWith('lib/sync/'))
          for (final line in f.readAsLinesSync())
            if (line.startsWith("import 'package:pocketbase/"))
              '${f.path}: $line',
    ];
    expect(offending, isEmpty);
  });

  test('the app uses only the public API of the chordpro package', () {
    final offending = [
      for (final dir in ['lib', 'test', 'integration_test', 'test_screenshots'])
        for (final f in _dartFiles(dir))
          for (final line in f.readAsLinesSync())
            if (RegExp(r"""^(import|export) 'package:chordpro/src/""")
                .hasMatch(line))
              '${f.path}: $line',
    ];
    expect(offending, isEmpty);
  });

  test('the chordpro package has no runtime dependencies', () {
    final pubspec = File('../packages/chordpro/pubspec.yaml').readAsLinesSync();
    expect(pubspec.where((l) => l.startsWith('dependencies:')), isEmpty);
  });

  group('ARCHITECTURE.md codemap', () {
    final doc = File('../ARCHITECTURE.md').readAsStringSync();
    final tracked = _trackedFiles();
    final names = {
      for (final m in RegExp(r'`([^`\s]+)`').allMatches(doc)) m.group(1)!,
    };

    test('names every top-level folder and every package', () {
      final folders = {
        for (final f in tracked)
          if (f.contains('/')) f.substring(0, f.indexOf('/') + 1),
        for (final f in tracked)
          if (f.startsWith('packages/')) '${f.split('/').take(2).join('/')}/',
      }..remove('packages/');
      expect(folders.where((d) => !names.contains(d)), isEmpty);
    });

    test('names every folder of app/lib and app/lib/ui', () {
      final missing = [
        for (final d in Directory('lib').listSync().whereType<Directory>())
          if (!names.contains('app/${d.path}/')) 'app/${d.path}/',
        for (final d in Directory('lib/ui').listSync().whereType<Directory>())
          if (!names.contains('${d.path.split('/').last}/') &&
              !names.contains('app/${d.path}/'))
            'app/${d.path}/',
      ];
      expect(missing, isEmpty);
    });

    test('names only paths that exist', () {
      final folders = {
        for (final f in tracked)
          for (var i = f.indexOf('/'); i > 0; i = f.indexOf('/', i + 1))
            f.substring(0, i + 1),
      };
      bool exists(String name) {
        if (name.contains('/') && tracked.any((f) => f.startsWith(name))) {
          return true;
        }
        if (name.endsWith('/')) {
          return folders.any((d) => d == name || d.endsWith('/$name'));
        }
        return tracked.any((f) => f == name || f.endsWith('/$name'));
      }

      final paths = names.where(
        (n) =>
            !n.contains('*') &&
            !n.startsWith('/') &&
            !n.contains(':') &&
            (n.endsWith('/') ||
                RegExp(r'\.(dart|js|py|sh|md|cho|yaml|json)$').hasMatch(n)),
      );
      expect(paths, isNotEmpty);
      expect(paths.where((n) => !exists(n)), isEmpty);
    });
  });
}

Iterable<File> _dartFiles(String dir) => Directory(dir).existsSync()
    ? Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
    : const [];

/// The files git tracks or has staged, relative to the repository root.
List<String> _trackedFiles() {
  final result = Process.runSync('git', [
    'ls-files',
    '--cached',
    '--others',
    '--exclude-standard',
  ], workingDirectory: '..');
  if (result.exitCode != 0) throw StateError('git ls-files: ${result.stderr}');
  return const LineSplitter().convert(result.stdout as String);
}
