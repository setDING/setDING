import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_clock.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

/// Leaving live mode: easy on purpose, hard by accident, and resumed in
/// one tap (#1657, ADR-0007).
void main() {
  late DateTime now;
  late List<LiveResume> resumed;

  /// Opens live mode of [sources] from a screen with a *Play* button, so
  /// leaving it has somewhere to go back to.
  Future<TestApp> open(
    WidgetTester tester,
    List<String> sources, {
    bool resumable = true,
  }) async {
    useTabletSize(tester);
    now = DateTime(2026, 12, 8, 20, 0);
    resumed = [];
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final source in sources) {
        final id = await app.songs.createSong(source: source);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => LiveScreen(
                    items: items,
                    onResume: resumable ? resumed.add : null,
                  ),
                ),
              ),
              child: const Text('Play'),
            ),
          ),
        ),
        extra: [liveNowProvider.overrideWithValue(() => now)],
      ),
    );
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.byType(LiveScreen), findsOneWidget);
    return app;
  }

  Future<void> tapMiddle(WidgetTester tester) async {
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
  }

  /// A back of the system: the Android back gesture or button.
  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('the controls show a bar at the top with the way out', (
    tester,
  ) async {
    final app = await open(tester, ['{title: First}\n[C]One']);
    expect(find.byKey(const Key('live-top-bar')), findsNothing);
    await tapMiddle(tester);
    final bar = tester.getRect(find.byKey(const Key('live-top-bar')));
    expect(bar.top, 0);
    // At the top left, with the title of the item on stage.
    final exit = tester.getRect(find.byKey(const Key('live-exit')));
    expect(exit.left, lessThan(24));
    expect(
      find.descendant(
        of: find.byKey(const Key('live-top-bar')),
        matching: find.text('First'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Exit live mode'), findsOneWidget);
    // The control bar no longer has its own way out.
    expect(find.byIcon(Icons.close), findsNothing);

    await tester.tap(find.byKey(const Key('live-exit')));
    await tester.pumpAndSettle();
    expect(find.byType(LiveScreen), findsNothing);
    expect(find.text('Play'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a back of the system leaves only when repeated', (tester) async {
    final app = await open(tester, ['{title: First}\n[C]One']);
    await systemBack(tester);
    expect(find.byType(LiveScreen), findsOneWidget);
    expect(find.text('Go back again to leave live mode'), findsOneWidget);

    // Too late for the second one: it only says it again.
    now = now.add(liveBackAgainWithin + const Duration(seconds: 1));
    await systemBack(tester);
    expect(find.byType(LiveScreen), findsOneWidget);

    now = now.add(const Duration(seconds: 1));
    await systemBack(tester);
    expect(find.byType(LiveScreen), findsNothing);
    expect(find.text('Play'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the guard of the browser back asks the open live mode', (
    tester,
  ) async {
    final app = await open(tester, ['{title: First}\n[C]One']);
    expect(await LiveScreen.mayLeaveOpenLive(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Go back again to leave live mode'), findsOneWidget);
    expect(await LiveScreen.mayLeaveOpenLive(), isTrue);
    await app.dispose(tester);
    // No live mode open: nothing holds the browser back.
    expect(await LiveScreen.mayLeaveOpenLive(), isTrue);
  });

  testWidgets('after leaving a set, resume opens it where it was left', (
    tester,
  ) async {
    final app = await open(tester, [
      '{title: First}\n[C]One',
      '{title: Second}\n[D]Two',
    ]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(LiveScreen), findsNothing);
    expect(find.text('Live mode left at Second'), findsOneWidget);

    await tester.tap(find.byKey(const Key('live-resume')));
    await tester.pumpAndSettle();
    expect(resumed, hasLength(1));
    final resume = resumed.single;
    expect(resume.index, 1);
    expect(resume.songPage, 0);
    expect(resume.items.map((i) => i.song?.title), ['First', 'Second']);
    // The playing time goes on.
    expect(resume.playingSince, DateTime(2026, 12, 8, 20, 0));
    await app.dispose(tester);
  });

  testWidgets('a single song offers no resume', (tester) async {
    final app = await open(tester, [
      '{title: First}\n[C]One',
    ], resumable: false);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(LiveScreen), findsNothing);
    expect(find.byKey(const Key('live-ended')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('a resumed live mode starts at the item, the page and the '
      'playing time it was left at', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    // Twenty verses: more than one page on a tablet.
    final long =
        '{title: Long}\n${List.generate(20, (v) => '{start_of_verse}\n${List.generate(4, (l) => '[C]Verse ${v + 1} line ${l + 1}').join('\n')}\n{end_of_verse}').join('\n')}';
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final source in ['{title: First}\n[C]One', long]) {
        final id = await app.songs.createSong(source: source);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    final since = DateTime(2026, 12, 8, 20, 0);
    await tester.pumpWidget(
      app.build(
        home: LiveScreen(
          items: items,
          initialIndex: 1,
          initialSongPage: 1,
          playingSince: since,
        ),
        extra: [
          liveNowProvider.overrideWithValue(
            () => since.add(const Duration(minutes: 37)),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.textContaining('Page 2/'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a turn past the end of the set says so, with the way out', (
    tester,
  ) async {
    final app = await open(tester, [
      '{title: First}\n[C]One',
      '{title: Second}\n[D]Two',
    ]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-end')), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('End of the set'), findsOneWidget);
    expect(find.byType(LiveScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('live-end-leave')));
    await tester.pumpAndSettle();
    expect(find.byType(LiveScreen), findsNothing);
    await app.dispose(tester);
  });
}
