import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/data/song_attachments.dart';
import 'package:setding/ui/live/live_control_bar.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/live/set_progress_bar.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// A PDF with [pages] pages without content (300 x 400 pt each).
Uint8List _pdfWith(int pages) {
  final kids = [for (var i = 0; i < pages; i++) '${i + 3} 0 R'].join(' ');
  return utf8.encode('''%PDF-1.1
1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj
2 0 obj<</Type/Pages/Kids[$kids]/Count $pages>>endobj
${[for (var i = 0; i < pages; i++) '${i + 3} 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 300 400]>>endobj'].join('\n')}
trailer<</Root 1 0 R>>
%%EOF
''');
}

/// [verses] verses of short chord lines: the height limits the font.
String _versesSong(int verses) =>
    '{title: Long}\n${List.generate(verses, (_) => '{start_of_verse}\n${List.filled(4, '[C]La la [G]la').join('\n')}\n{end_of_verse}').join('\n')}';

final _bar = find.byKey(const Key('live-set-progress'));

/// The progress bar of the set shows where the set stands and whether more
/// of the current song follows (ADR-0007, issue #311).
void main() {
  Future<List<LiveItem>> createSongs(
    WidgetTester tester,
    TestApp app,
    List<String> sources, {
    Uint8List? pdfOnFirst,
  }) async => (await tester.runAsync(() async {
    final items = <LiveItem>[];
    for (final (i, source) in sources.indexed) {
      final id = await app.songs.createSong(source: source);
      if (pdfOnFirst != null && i == 0) {
        await app.songs.addAttachment(id, name: 'sheet.pdf', bytes: pdfOnFirst);
      }
      items.add(LiveItem.song((await app.songs.getSong(id))!));
    }
    return items;
  }))!;

  void usePdfCache() {
    final cache = Directory.systemTemp.createTempSync('setding_pdfrx');
    addTearDown(() => cache.deleteSync(recursive: true));
    Pdfrx.cacheDirectoryPath = cache.path;
  }

  Future<void> tapRight(WidgetTester tester, {bool pdf = false}) async {
    final page = tester.getRect(find.byType(PageView));
    await tester.tapAt(Offset(page.right - 20, page.center.dy));
    pdf ? await settlePdf(tester) : await tester.pumpAndSettle();
  }

  StageProgress progress(WidgetTester tester) =>
      tester.widget<SetProgressBar>(_bar).progress;

  Color colorOf(WidgetTester tester, String key) =>
      tester.widget<ColoredBox>(find.byKey(ValueKey(key))).color;

  ColorScheme scheme(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(SetProgressBar))).colorScheme;

  testWidgets('shows the items of the set and the pages of the song', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = await createSongs(tester, app, [
      _versesSong(16),
      '{title: Second}\n[D]Two',
    ]);
    await tester.pumpWidget(
      app.build(
        home: LiveScreen(
          items: [...items, const LiveItem.marker(MarkerIcons.breakIcon, null)],
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Across the whole width, between the page and the bottom bar.
    final page = tester.getRect(find.byType(PageView));
    final bar = tester.getRect(_bar);
    expect(bar.width, page.width);
    expect(bar.top, page.bottom);
    expect(tester.widget<SetProgressBar>(find.byType(SetProgressBar)).markers, [
      false,
      false,
      true,
    ]);

    expect(find.text('Page 1/2'), findsOneWidget);
    expect(progress(tester), (index: 0, pages: 2, page: 0, scroll: null));
    final primary = scheme(tester).primary;
    // The pages of the song fill the height of the bar and carry their
    // numbers, the other items are lower (#2180).
    for (final key in ['progress-page-0', 'progress-page-1']) {
      expect(tester.getSize(find.byKey(ValueKey(key))).height, bar.height);
    }
    for (final number in ['1', '2']) {
      expect(
        find.descendant(of: _bar, matching: find.text(number)),
        findsOneWidget,
      );
    }
    final other = tester.getRect(find.byKey(const ValueKey('progress-item-1')));
    expect(other.height, setProgressHeight);
    expect(other.bottom, bar.bottom);
    expect(colorOf(tester, 'progress-page-0'), primary);
    // The next page is still to come: a light accent tone.
    expect(colorOf(tester, 'progress-page-1'), primary.withValues(alpha: 0.35));

    await tapRight(tester);
    expect(progress(tester), (index: 0, pages: 2, page: 1, scroll: null));
    expect(colorOf(tester, 'progress-page-1'), primary);
    expect(colorOf(tester, 'progress-page-0'), isNot(primary));

    await tapRight(tester);
    expect(progress(tester), (index: 1, pages: 1, page: 0, scroll: null));
    expect(colorOf(tester, 'progress-page-0'), primary);
    // One page: as low as the others, without a number, and the page keeps
    // its size, so no song is fitted again.
    expect(
      tester.getSize(find.byKey(const ValueKey('progress-page-0'))).height,
      setProgressHeight,
    );
    expect(
      find.descendant(of: _bar, matching: find.byType(Text)),
      findsNothing,
    );
    expect(tester.getRect(find.byType(PageView)), page);
    await app.dispose(tester);
  });

  final continues = find.byKey(const Key('live-continues'));

  testWidgets('the bottom bar says that the song continues (#2180)', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = await createSongs(tester, app, [
      _versesSong(16),
      '{title: Second}\n[D]Two',
    ]);
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    final info = find.byKey(const Key('live-info'));
    final height = tester.getSize(info).height;
    // The parts on the next page, named as in a sequence; not the next song.
    expect(
      find.descendant(
        of: continues,
        matching: find.textContaining(
          RegExp(r'^Continues on page 2: V\d+.*, V16$'),
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Next: Second'), findsNothing);

    await tapRight(tester);
    expect(continues, findsNothing);
    expect(find.text('Next: Second'), findsOneWidget);
    expect(tester.getSize(info).height, height);

    await tapRight(tester);
    expect(continues, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the control bar stands on the bar without a gap (#2180)', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = await createSongs(tester, app, [
      '{title: First}\n[D]One',
      _versesSong(16),
    ]);
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    final background = find.byKey(const Key('live-set-progress-background'));
    final page = tester.getRect(find.byType(PageView));
    expect(tester.widget<ColoredBox>(background).color, Colors.transparent);

    await tester.tapAt(page.center);
    await tester.pumpAndSettle();
    final controls = find.byType(LiveControlBar);
    expect(tester.getRect(controls).bottom, tester.getRect(_bar).top);
    expect(
      tester.widget<ColoredBox>(background).color,
      tester
          .widget<Material>(
            find
                .descendant(of: controls, matching: find.byType(Material))
                .first,
          )
          .color,
    );
    expect(tester.getRect(find.byType(PageView)), page);
    await app.dispose(tester);
  });

  testWidgets('a pause is dashed, in the accent colour when current', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: const LiveScreen(
          items: [
            LiveItem.marker(MarkerIcons.breakIcon, 'Break'),
            LiveItem.marker(MarkerIcons.announcement, 'Hello'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    Color dashColor(int item) =>
        (tester
                    .widget<CustomPaint>(
                      find.descendant(
                        of: find.byKey(ValueKey('progress-item-$item')),
                        matching: find.byType(CustomPaint),
                      ),
                    )
                    .painter!
                as DashedLinePainter)
            .color;
    // Never filled: no page boxes for a pause.
    expect(find.byKey(const ValueKey('progress-page-0')), findsNothing);
    expect(dashColor(0), scheme(tester).primary);
    expect(dashColor(1), isNot(scheme(tester).primary));

    await tapRight(tester);
    expect(dashColor(1), scheme(tester).primary);
    expect(dashColor(0), isNot(scheme(tester).primary));
    await app.dispose(tester);
  });

  testWidgets('a song that scrolls fills its segment', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'autoFit': false},
    );
    final items = await createSongs(tester, app, [demoSongSource]);
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    final start = progress(tester).scroll!;
    expect(start, inExclusiveRange(0, 1));

    await tapRight(tester);
    expect(progress(tester).scroll, greaterThan(start));
    for (var i = 0; i < 20 && progress(tester).scroll! < 1; i++) {
      await tapRight(tester);
    }
    expect(progress(tester).scroll, 1.0);
    await app.dispose(tester);
  });

  testWidgets('PDF pages are the pages of the song', (tester) async {
    // Portrait with the margin kept: one page at a time in the PDF viewer.
    useTabletSize(tester, landscape: false);
    usePdfCache();
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = await createSongs(tester, app, [
      '{title: First}',
      '{title: Second}\n[D]Two',
    ], pdfOnFirst: _pdfWith(2));
    await keepPdfMargin(tester, app.songs, items[0].song!.id);
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await settlePdf(tester);
    expect(find.byType(PdfViewer), findsOneWidget);
    expect(progress(tester), (index: 0, pages: 2, page: 0, scroll: null));
    expect(find.text('Continues on the next page'), findsOneWidget);

    await tapRight(tester, pdf: true);
    expect(progress(tester), (index: 0, pages: 2, page: 1, scroll: null));
    expect(continues, findsNothing);
    await app.dispose(tester);
    await settlePdf(tester);
  });

  testWidgets('PDF spreads are the pages of the song', (tester) async {
    useTabletSize(tester);
    usePdfCache();
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = await createSongs(tester, app, [
      '{title: First}',
      '{title: Second}\n[D]Two',
    ], pdfOnFirst: _pdfWith(3));
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await settlePdf(tester);
    expect(progress(tester), (index: 0, pages: 2, page: 0, scroll: null));

    await tapRight(tester, pdf: true);
    expect(find.byKey(const ValueKey('pdf-spread-page-3')), findsOneWidget);
    expect(progress(tester), (index: 0, pages: 2, page: 1, scroll: null));
    await app.dispose(tester);
    await settlePdf(tester);
  });

  testWidgets('the bar can be switched off', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'setProgress': false},
    );
    final items = await createSongs(tester, app, [_versesSong(16)]);
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    expect(find.text('Page 1/2'), findsOneWidget);
    expect(_bar, findsNothing);
    // The bottom bar still says that the song continues (#2180).
    expect(continues, findsOneWidget);
    // Without the bar no scrubbing either (#979).
    expect(find.byKey(const Key('live-set-progress-touch')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the display settings switch the bar', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-category-display')));
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(SwitchListTile, 'Progress bar of the set');
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    // A personal setting (ADR-0027).
    expect(app.personal()['setProgress'], isFalse);
    await app.dispose(tester);
  });

  group('hold and drag on the bar jumps (#979)', () {
    final four = [
      for (final (i, key) in ['C', 'D', 'E', 'G'].indexed)
        '{title: Song ${i + 1}}\n{key: $key}\n[$key]La la',
    ];
    final label = find.byKey(const Key('live-set-progress-label'));
    final scrub = find.byKey(const Key('live-set-progress-scrub'));

    /// The centre of item [i] of the bar below the page.
    Offset itemCenter(WidgetTester tester, int i) => tester
        .getRect(
          find.descendant(
            of: _bar,
            matching: find.byKey(ValueKey('progress-item-$i')),
          ),
        )
        .center;

    Future<TestApp> openLive(WidgetTester tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      final items = await createSongs(tester, app, four);
      await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
      await tester.pumpAndSettle();
      return app;
    }

    Future<TestGesture> hold(WidgetTester tester, Offset at) async {
      final gesture = await tester.startGesture(at);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      return gesture;
    }

    testWidgets('a tap on the bar does nothing, the page still turns', (
      tester,
    ) async {
      final app = await openLive(tester);
      await tester.tapAt(itemCenter(tester, 2));
      await tester.pumpAndSettle();
      expect(progress(tester).index, 0);
      expect(scrub, findsNothing);

      // The touch zone reaches into the page, but taps go through to it.
      final page = tester.getRect(find.byType(PageView));
      await tester.tapAt(Offset(page.right - 120, page.bottom - 12));
      await tester.pumpAndSettle();
      expect(progress(tester).index, 1);
      await app.dispose(tester);
    });

    testWidgets('holding shows the item under the finger, release jumps', (
      tester,
    ) async {
      final app = await openLive(tester);
      final bar = tester.getRect(_bar);
      // The mapping matches the bar as laid out.
      for (var i = 0; i < 4; i++) {
        expect(
          SetProgressBar.itemAt(
            itemCenter(tester, i).dx - bar.left,
            bar.width,
            4,
            progress(tester),
          ),
          i,
        );
        expect(
          SetProgressBar.centerOf(i, bar.width, 4, progress(tester)),
          moreOrLessEquals(itemCenter(tester, i).dx - bar.left),
        );
      }

      // Held a little above the bar, inside the touch zone.
      final gesture = await hold(
        tester,
        itemCenter(tester, 1).translate(0, -16),
      );
      expect(scrub, findsOneWidget);
      expect(tester.getSize(scrub).height, greaterThan(bar.height * 2));
      expect(
        find.descendant(of: label, matching: find.text('Song 2 (D)')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('progress-selected')), findsOneWidget);
      // Still the first song until released.
      expect(progress(tester).index, 0);

      await gesture.moveTo(itemCenter(tester, 3));
      await tester.pump();
      expect(
        find.descendant(of: label, matching: find.text('Song 4 (G)')),
        findsOneWidget,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scrub, findsNothing);
      expect(progress(tester).index, 3);
      expect(find.text('Song 4'), findsWidgets);
      await app.dispose(tester);
    });

    testWidgets('released on the current item or far above, nothing happens', (
      tester,
    ) async {
      final app = await openLive(tester);
      var gesture = await hold(tester, itemCenter(tester, 2));
      await gesture.moveTo(itemCenter(tester, 0));
      await tester.pump();
      expect(
        find.descendant(of: label, matching: find.text('Song 1 (C)')),
        findsOneWidget,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(progress(tester).index, 0);

      gesture = await hold(tester, itemCenter(tester, 2));
      await gesture.moveTo(itemCenter(tester, 2).translate(0, -150));
      await tester.pump();
      expect(label, findsNothing);
      expect(scrub, findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scrub, findsNothing);
      expect(progress(tester).index, 0);
      await app.dispose(tester);
    });

    testWidgets('a short hold starts scrubbing (#1403)', (tester) async {
      final app = await openLive(tester);
      final gesture = await tester.startGesture(itemCenter(tester, 2));
      await tester.pump(const Duration(milliseconds: 150));
      expect(scrub, findsNothing);
      await tester.pump(const Duration(milliseconds: 150));
      expect(scrub, findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      await app.dispose(tester);
    });

    testWidgets('no scrubbing while the control bar is shown', (tester) async {
      final app = await openLive(tester);
      final touch = find.byKey(const Key('live-set-progress-touch'));
      expect(touch, findsOneWidget);
      final page = tester.getRect(find.byType(PageView));
      await tester.tapAt(page.center);
      await tester.pumpAndSettle();
      expect(touch, findsNothing);
      await app.dispose(tester);
    });
  });

  group('scrubbing performance (#1403)', () {
    /// Counts how often the page is painted.
    var paints = 0;
    var builds = 0;
    final progress = ValueNotifier<StageProgress>((
      index: 0,
      pages: 1,
      page: 0,
      scroll: null,
    ));

    Future<void> pumpScrubber(WidgetTester tester) async {
      paints = 0;
      builds = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SetProgressScrubber(
              showBar: true,
              enabled: true,
              markers: const [false, false, false, false],
              progress: progress,
              labelOf: (i) {
                builds++;
                return 'Song $i';
              },
              onJump: (_) {},
              child: CustomPaint(
                painter: _CountingPainter(() => paints++),
                size: Size.infinite,
              ),
            ),
          ),
        ),
      );
    }

    Offset itemCenter(WidgetTester tester, int i) => tester
        .getRect(
          find.descendant(
            of: _bar,
            matching: find.byKey(ValueKey('progress-item-$i')),
          ),
        )
        .center;

    testWidgets('moving the finger does not paint the page again', (
      tester,
    ) async {
      await pumpScrubber(tester);
      final gesture = await tester.startGesture(itemCenter(tester, 0));
      await tester.pump(kLongPressTimeout);
      final before = paints;
      for (final i in [1, 2, 3, 2, 1]) {
        await gesture.moveTo(itemCenter(tester, i));
        await tester.pump();
      }
      expect(paints, before);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('moves on the same item do not rebuild', (tester) async {
      await pumpScrubber(tester);
      final center = itemCenter(tester, 1);
      final gesture = await tester.startGesture(center);
      await tester.pump(kLongPressTimeout);
      final before = builds;
      for (var dx = 1.0; dx <= 5; dx++) {
        await gesture.moveTo(center.translate(dx, 0));
        await tester.pump();
      }
      expect(builds, before);
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });
}

class _CountingPainter extends CustomPainter {
  _CountingPainter(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_CountingPainter old) => false;
}
