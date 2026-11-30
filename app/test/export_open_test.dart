import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/widgets/export_file.dart';
import 'package:setding/ui/pdf/page_setup.dart';
import 'package:setding/ui/sets/set_screen.dart';

import 'test_app.dart';

/// "Open" in the message after a PDF export (#721, ADR-0048).
void main() {
  /// The PDF is built outside the fake clock (fonts, isolates): waits for
  /// [done] in real time.
  Future<void> waitFor(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(done(), isTrue);
    await tester.pump();
  }

  Future<(TestApp, List<(String, Uint8List, String)>)> exportPdf(
    WidgetTester tester, {
    bool openSucceeds = true,
    Map<String, Object> prefs = const {},
    Future<void> Function()? inDialog,
    List<Uint8List>? savedBytes,
  }) async {
    useTabletSize(tester);
    final saved = <(String, Uint8List)>[];
    final opened = <(String, Uint8List, String)>[];
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    final setId = (await tester.runAsync(() async {
      final song = await app.songs.createSong(source: '{title: Hello}\n[C]x');
      final set = await app.sets.createSet(name: 'Gig');
      await app.sets.addSongs(set, [song]);
      return set;
    }))!;
    await tester.pumpWidget(
      app.build(
        home: SetScreen(setId: setId),
        extra: [
          saveFileProvider.overrideWithValue((
            name,
            bytes, {
            mimeType = '',
          }) async {
            saved.add((name, bytes));
            return true;
          }),
          openFileProvider.overrideWithValue((
            name,
            bytes, {
            required mimeType,
          }) async {
            opened.add((name, bytes, mimeType));
            return openSucceeds;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export …'));
    await tester.pumpAndSettle();
    await inDialog?.call();
    await tester.tap(find.byKey(const Key('set-export-start')));
    await waitFor(tester, () => saved.isNotEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    expect(saved.single.$1, 'Gig.pdf');
    savedBytes?.add(saved.single.$2);
    return (app, opened);
  }

  testWidgets('the exported PDF opens from the message', (tester) async {
    final (app, opened) = await exportPdf(tester);
    expect(find.text('Exported'), findsOneWidget);
    expect(opened, isEmpty);

    await tester.tap(find.widgetWithText(SnackBarAction, 'Open'));
    await tester.pump();
    expect(opened.single.$1, 'Gig.pdf');
    expect(opened.single.$3, 'application/pdf');
    // The same bytes that were saved: a PDF.
    expect(String.fromCharCodes(opened.single.$2.take(4)), '%PDF');
    await tester.pumpAndSettle();
    expect(find.text('No app could open the file.'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('a file no app can open is reported', (tester) async {
    final (app, _) = await exportPdf(tester, openSucceeds: false);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Open'));
    await tester.pumpAndSettle();
    expect(find.text('No app could open the file.'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the message with "Open" goes away on its own', (tester) async {
    final (app, _) = await exportPdf(tester);
    expect(find.text('Exported'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text('Exported'), findsNothing);
    await app.dispose(tester);
  });

  /// The page sizes of [bytes] in points, from the pages' `/MediaBox`.
  List<(int, int)> pageSizes(List<int> bytes) => [
    for (final m in RegExp(
      r'/MediaBox\s*\[\s*0 0 ([\d.]+) ([\d.]+)\s*\]',
    ).allMatches(String.fromCharCodes(bytes)))
      (double.parse(m[1]!).round(), double.parse(m[2]!).round()),
  ];

  bool selected<T>(WidgetTester tester, String key, T value) => tester
      .widget<SegmentedButton<T>>(find.byKey(Key(key)))
      .selected
      .contains(value);

  testWidgets('the set list is landscape A4 unless chosen otherwise', (
    tester,
  ) async {
    final bytes = <Uint8List>[];
    final (app, _) = await exportPdf(
      tester,
      savedBytes: bytes,
      inDialog: () async {
        expect(find.text('Page'), findsOneWidget);
        expect(selected(tester, 'pdf-paper', PaperSize.a4), isTrue);
        expect(
          selected(tester, 'pdf-orientation', PaperOrientation.landscape),
          isTrue,
        );
      },
    );
    expect(pageSizes(bytes.single), [(842, 595)]);
    await app.dispose(tester);
  });

  testWidgets('the chosen page is used and remembered on the device', (
    tester,
  ) async {
    final bytes = <Uint8List>[];
    final (app, _) = await exportPdf(
      tester,
      savedBytes: bytes,
      inDialog: () async {
        await tester.tap(find.byKey(const Key('pdf-paper-a5')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('pdf-orientation-portrait')));
        await tester.pump();
      },
    );
    expect(pageSizes(bytes.single), [(420, 595)]);
    expect(app.prefs.getString('pdfPageSetup.setList'), 'a5-portrait');
    await app.dispose(tester);
  });

  testWidgets('a remembered page is preselected', (tester) async {
    final bytes = <Uint8List>[];
    final (app, _) = await exportPdf(
      tester,
      prefs: {'pdfPageSetup.setList': 'letter-portrait'},
      savedBytes: bytes,
      inDialog: () async {
        expect(selected(tester, 'pdf-paper', PaperSize.letter), isTrue);
        expect(
          selected(tester, 'pdf-orientation', PaperOrientation.portrait),
          isTrue,
        );
      },
    );
    expect(pageSizes(bytes.single), [(612, 792)]);
    await app.dispose(tester);
  });

  testWidgets('the songs are attached when chosen, and it is remembered', (
    tester,
  ) async {
    final bytes = <Uint8List>[];
    final (app, _) = await exportPdf(
      tester,
      savedBytes: bytes,
      inDialog: () async {
        // Off by default (ADR-0074 §7).
        expect(
          find.byKey(const Key('set-export-song-orientation')),
          findsNothing,
        );
        await tester.tap(find.byKey(const Key('set-export-attach-songs')));
        await tester.pump();
        expect(
          selected(
            tester,
            'set-export-song-orientation',
            PaperOrientation.portrait,
          ),
          isTrue,
        );
        expect(
          find.byKey(const Key('set-export-pdf-adjustments')),
          findsOneWidget,
        );
      },
    );
    // The set list in landscape, the song in portrait.
    expect(pageSizes(bytes.single), [(842, 595), (595, 842)]);
    expect(app.prefs.getBool('pdfAttachSongs'), isTrue);
    expect(app.prefs.getString('pdfPageSetup.songs'), 'a4-portrait');
    await app.dispose(tester);
  });

  test('a page setup is stored and read back; anything else is ignored', () {
    for (final paper in PaperSize.values) {
      for (final orientation in PaperOrientation.values) {
        final setup = PdfPageSetup(paper: paper, orientation: orientation);
        expect(PdfPageSetup.decode(setup.encode()), setup);
      }
    }
    for (final bad in [null, '', 'a4', 'a3-portrait', 'a4-sideways', 'a-b-c']) {
      expect(PdfPageSetup.decode(bad), isNull, reason: bad);
    }
    expect(
      PdfKind.setList.defaultSetup.orientation,
      PaperOrientation.landscape,
    );
    expect(PdfKind.songs.defaultSetup.orientation, PaperOrientation.portrait);
  });
}
