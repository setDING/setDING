import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:setding/platform/open_file_io.dart';

/// The file an exported PDF is opened from. On Windows `open_filex` passes its
/// path to `cmd /c start`, and its name comes from other people: the name of an
/// attachment, a song or a set.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final bytes = Uint8List.fromList([1, 2, 3]);
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('setding-open-test');
    messenger.setMockMethodCallHandler(channel, (_) async => temp.path);
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    temp.deleteSync(recursive: true);
  });

  /// The name of the file handed to the system for [fileName].
  Future<String> openedAs(String fileName) async {
    String? opened;
    final ok = await openFileInDefaultApp(
      fileName,
      bytes,
      mimeType: 'application/pdf',
      open: (path, {type}) async {
        opened = path;
        expect(File(path).readAsBytesSync(), bytes);
        expect(type, 'application/pdf');
        return OpenResult(type: ResultType.done);
      },
    );
    expect(ok, isTrue, reason: fileName);
    expect(p.dirname(opened!), p.join(temp.path, 'opened'));
    return p.basename(opened!);
  }

  test('no character of a command line reaches the system', () async {
    for (final name in [
      'Horns&calc&x.pdf',
      'Horns & calc.pdf',
      'a&&b.pdf',
      'a^&b.pdf',
      '%PATH%.pdf',
      '!PATH!.pdf',
      '(a).pdf',
      'a;b,c=d.pdf',
      "it's `x` \$(y) {z} [w] @v #u ~t +s.pdf",
      'a|b<c>d"e.pdf',
      'a\nb\tc.pdf',
      'a\u00a0b.pdf',
      'a.p&calc',
    ]) {
      expect(
        await openedAs(name),
        matches(RegExp(r'^[A-Za-z0-9 ._-]+$')),
        reason: name,
      );
    }
    expect(await openedAs('Horns&calc&x.pdf'), 'Horns_calc_x.pdf');
  });

  test('ordinary names stay readable', () async {
    for (final name in [
      'Horns.pdf',
      'Sommerfest 2026-07-04.pdf',
      'Für Elise_2.v1.pdf',
      'Çà et là - ñandú.pdf',
      'Песня 東京.pdf',
      'e\u0301tude.pdf',
    ]) {
      expect(await openedAs(name), name);
    }
  });
}
