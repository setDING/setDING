import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:setding/data/song_attachments.dart';
import 'package:setding/ui/annotations/annotated_page.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/live/pdf_crop.dart';
import 'package:setding/ui/live/pdf_spread_view.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

/// A PDF with [pages] pages of 300 × 400 pt; each holds a black square in
/// its middle (100 pt, a third of the width and a quarter of the height).
Uint8List _pdfWith(int pages) {
  const content = '0 0 0 rg 100 150 100 100 re f';
  final kids = [for (var i = 0; i < pages; i++) '${i + 4} 0 R'].join(' ');
  return utf8.encode('''%PDF-1.1
1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj
2 0 obj<</Type/Pages/Kids[$kids]/Count $pages>>endobj
3 0 obj<</Length ${content.length}>>stream
$content
endstream
endobj
${[for (var i = 0; i < pages; i++) '${i + 4} 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 300 400]/Contents 3 0 R>>endobj'].join('\n')}
trailer<</Root 1 0 R>>
%%EOF
''');
}

/// The square of [_pdfWith] with the room kept around the content.
const _crop = Rect.fromLTRB(1 / 3 - 0.015, 0.36, 2 / 3 + 0.015, 0.64);

/// Live mode cuts off the white margin of PDFs (#1578, ADR-0009).
void main() {
  setUp(() {
    final cache = Directory.systemTemp.createTempSync('setding_pdfrx');
    addTearDown(() => cache.deleteSync(recursive: true));
    Pdfrx.cacheDirectoryPath = cache.path;
  });

  /// A song with a PDF of [pages] pages and no ChordPro text.
  Future<LiveItem> pdfSong(
    WidgetTester tester,
    TestApp app, {
    int pages = 3,
  }) async => (await tester.runAsync(() async {
    final id = await app.songs.createSong(source: '{title: Score}');
    await app.songs.addAttachment(
      id,
      name: 'sheet.pdf',
      bytes: _pdfWith(pages),
    );
    return LiveItem.song((await app.songs.getSong(id))!);
  }))!;

  Finder pdfPage(int n) => find.byKey(ValueKey('pdf-spread-page-$n'));

  /// Where the content of page [n] is on the screen.
  Rect contentOf(WidgetTester tester, int n) {
    final page = tester.getRect(pdfPage(n));
    return Rect.fromLTRB(
      page.left + _crop.left * page.width,
      page.top + _crop.top * page.height,
      page.left + _crop.right * page.width,
      page.top + _crop.bottom * page.height,
    );
  }

  testWidgets('finds the content of the pages of a PDF', (tester) async {
    final crop = await tester.runAsync(() async {
      await pdfrxFlutterInitialize();
      final document = await PdfDocument.openData(_pdfWith(2));
      try {
        final crop = await pdfContentCrop(document);
        // Kept with the document: not rendered again.
        expect(pdfContentCrop(document), same(pdfContentCrop(document)));
        return crop;
      } finally {
        await document.dispose();
      }
    });
    // Within a pixel of the small rendering.
    for (final (found, expected) in [
      (crop!.left, _crop.left),
      (crop.top, _crop.top),
      (crop.right, _crop.right),
      (crop.bottom, _crop.bottom),
    ]) {
      expect(found, closeTo(expected, 0.01));
    }
  });

  testWidgets('landscape: the content of two pages fills the screen', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final item = await pdfSong(tester, app);
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await settlePdf(tester);

    final view = tester.getRect(find.byType(PdfSpreadView));
    // The content is as wide as its half of the view (within a pixel of
    // the small rendering); the pages are far larger and reach out of it.
    final left = contentOf(tester, 1);
    final right = contentOf(tester, 2);
    expect(left.width, closeTo((view.width - 24) / 2, 0.02 * view.width));
    expect(tester.getRect(pdfPage(1)).width, greaterThan(view.width));
    // Side by side at the middle of the view.
    expect(left.right, closeTo(view.center.dx - 4, 0.02 * view.width));
    expect(right.left, closeTo(view.center.dx + 4, 0.02 * view.width));
    // Annotations lie on the whole page, where they were drawn (ADR-0032).
    expect(
      tester.getRect(find.byType(AnnotatedPage).first),
      tester.getRect(pdfPage(1)),
    );
    await app.dispose(tester);
    await settlePdf(tester);
  });

  testWidgets('portrait: one cropped page at a time, turned page by page', (
    tester,
  ) async {
    useTabletSize(tester, landscape: false);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final item = await pdfSong(tester, app);
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await settlePdf(tester);

    expect(find.byType(PdfViewer), findsNothing);
    final view = tester.getRect(find.byType(PdfSpreadView));
    expect(pdfPage(1), findsOneWidget);
    expect(pdfPage(2), findsNothing);
    // The content is as wide as the view and centered.
    final content = contentOf(tester, 1);
    expect(content.width, closeTo(view.width - 16, 0.02 * view.width));
    expect(content.center.dy, closeTo(view.center.dy, 0.02 * view.height));

    final page = tester.getRect(find.byType(PageView));
    Future<void> tap(double x) async {
      await tester.tapAt(Offset(x, page.center.dy));
      await settlePdf(tester);
    }

    await tap(page.right - 20);
    expect(pdfPage(2), findsOneWidget);
    expect(pdfPage(1), findsNothing);
    await tap(page.right - 20);
    expect(pdfPage(3), findsOneWidget);
    await tap(page.left + 20);
    expect(pdfPage(2), findsOneWidget);
    await app.dispose(tester);
    await settlePdf(tester);
  });

  testWidgets('turning the device keeps the page', (tester) async {
    useTabletSize(tester, landscape: false);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final item = await pdfSong(tester, app, pages: 4);
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await settlePdf(tester);
    final page = tester.getRect(find.byType(PageView));
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(Offset(page.right - 20, page.center.dy));
      await settlePdf(tester);
    }
    expect(pdfPage(4), findsOneWidget);

    // Landscape shows the spread that holds the page.
    useTabletSize(tester);
    await settlePdf(tester);
    expect(pdfPage(3), findsOneWidget);
    expect(pdfPage(4), findsOneWidget);
    await app.dispose(tester);
    await settlePdf(tester);
  });

  testWidgets('the margin is kept for a song with the switch off', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final item = await pdfSong(tester, app);
    final id = item.song!.id;
    await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
    await tester.pumpAndSettle();

    final toggle = find.byKey(const Key('pdf-crop-margin'));
    expect(find.text('Cut off the white margin of PDFs'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    Future<bool?> stored() async =>
        (await tester.runAsync(() => app.songs.getOverlay(id)))!.cropPdf;
    expect(await stored(), isFalse);
    // Switched on again, the default: stored as no choice.
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(await stored(), isNull);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(await stored(), isFalse);

    // Live mode shows the whole pages inside the view.
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await settlePdf(tester);
    final view = tester.getRect(find.byType(PdfSpreadView));
    final whole = tester.getRect(pdfPage(1));
    expect(whole.height, closeTo(view.height - 16, 1));
    expect(whole.right, closeTo(view.center.dx - 4, 1));
    await app.dispose(tester);
    await settlePdf(tester);
  });

  // Regression tests for #2024: every page was read before the first one
  // was shown, again on every visit.
  testWidgets('the pages asked for are read first', (tester) async {
    await tester.runAsync(() async {
      await pdfrxFlutterInitialize();
      final document = await PdfDocument.openData(_pdfWith(20));
      try {
        final scan = PdfCropScan.of(document);
        expect(scan.cropNow([1, 2]), isNull);
        var done = false;
        final whole = scan.whole.then((_) => done = true);
        final crop = await scan.cropFor([15, 16]);
        expect(done, isFalse);
        expect(crop.left, closeTo(_crop.left, 0.01));
        // Neither waited for nor read: the pages before them.
        expect(scan.cropNow([1, 2, 3, 4]), isNull);
        await whole;
        expect(scan.cropNow([1, 2, 3, 4]), isNotNull);
        expect(scan.failed, isFalse);
      } finally {
        await document.dispose();
      }
    });
  });

  testWidgets('the crop is stored and used at once the next time', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final item = await pdfSong(tester, app);
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await settlePdf(tester);
    final attachment = (await tester.runAsync(
      () => app.db.select(app.db.attachments).getSingle(),
    ))!;
    final prefs = await SharedPreferences.getInstance();
    final store = PdfCropStore(prefs);
    final found = store.lookup(attachment.id, attachment.sizeBytes)!;
    expect(found.left, closeTo(_crop.left, 0.01));
    expect(found.bottom, closeTo(_crop.bottom, 0.01));

    // What is stored is shown, without reading the pages again.
    await store.save(
      attachment.id,
      attachment.sizeBytes,
      const Rect.fromLTRB(0, 0, 0.5, 0.5),
    );
    await tester.pumpWidget(const SizedBox());
    await settlePdf(tester);
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await settlePdf(tester);
    final view = tester.getRect(find.byType(PdfSpreadView));
    expect(
      tester.getRect(pdfPage(1)).height,
      closeTo((view.height - 16) * 2, 1),
    );
    expect(store.lookup(attachment.id, attachment.sizeBytes)!.right, 0.5);
    await app.dispose(tester);
    await settlePdf(tester);
  });
}
