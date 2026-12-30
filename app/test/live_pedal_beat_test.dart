import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

/// The beat is started and stopped with a long press of the forward pedal
/// or with Enter (ADR-0026, #335), and with Space when chosen (#969).
void main() {
  Future<TestApp> open(
    WidgetTester tester, {
    Map<String, Object> prefs = const {
      'instrument': 'drums',
      'clickStart': 'manual',
    },
    String meta = '{tempo: 100}\n{time: 4/4}\n',
    Duration Function()? touchClock,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    app.touchClock = touchClock;
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final title in ['One', 'Two']) {
        final id = await app.songs.createSong(
          source: '{title: $title}\n$meta[G]Line',
        );
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pump();
    await tester.pump();
    return app;
  }

  Future<void> hold(
    WidgetTester tester,
    LogicalKeyboardKey key,
    Duration duration,
  ) async {
    await tester.sendKeyDownEvent(key);
    await tester.pump(duration);
    await tester.sendKeyUpEvent(key);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('a long press of the forward pedal starts and stops the beat', (
    tester,
  ) async {
    final app = await open(tester);
    final out = app.clickOutput;
    expect(find.text('1 / 2'), findsOneWidget);

    await hold(tester, LogicalKeyboardKey.pageDown, const Duration(seconds: 1));
    expect(out.loops, hasLength(1));
    expect(find.text('1 / 2'), findsOneWidget, reason: 'it does not turn');

    await hold(tester, LogicalKeyboardKey.pageDown, const Duration(seconds: 1));
    expect(out.loopStops, hasLength(1));
    expect(find.text('1 / 2'), findsOneWidget);

    // A short press turns when released.
    await hold(
      tester,
      LogicalKeyboardKey.pageDown,
      const Duration(milliseconds: 100),
    );
    expect(find.text('2 / 2'), findsOneWidget);
    expect(out.loops, hasLength(1));
    await app.dispose(tester);
  });

  // Regression test for #2021: the beat counted from the end of the 0.6 s.
  testWidgets('the beat counts from the press of the pedal', (tester) async {
    const ms = Duration(milliseconds: 1);
    var touch = const Duration(seconds: 3);
    final app = await open(
      tester,
      meta: '{tempo: 120}\n{time: 4/4}\n',
      touchClock: () => touch,
    );
    final out = app.clickOutput..time = const Duration(seconds: 10);
    const press = Duration(seconds: 10);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.pageDown);
    await tester.pump(ms * 500);
    expect(out.plays, isEmpty, reason: 'it may still be a turn');
    // The long press is recognized 0.6 s after the press.
    touch += ms * 600;
    out.time += ms * 600;
    await tester.pump(ms * 100);
    await tester.pump();
    // On the beats after the press: the clicks at 0 and 500 ms are gone, and
    // the loop begins with the next bar.
    expect(
      [
        for (final p in out.plays)
          if (!p.loop) (p.at - press).inMilliseconds,
      ],
      [1000, 1500],
    );
    expect(out.loops.single.at - press, ms * 2000);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.pageDown);
    await tester.pump();
    await app.dispose(tester);
  });

  testWidgets('starting the beat keeps the controls open, a turn closes '
      'them (#1660)', (tester) async {
    final app = await open(tester);
    await tester.pumpAndSettle();
    final screen = tester.getRect(find.byType(LiveScreen));
    await tester.tapAt(screen.center);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-top-bar')), findsOneWidget);

    await hold(tester, LogicalKeyboardKey.pageDown, const Duration(seconds: 1));
    expect(app.clickOutput.loops, hasLength(1));
    expect(find.byKey(const Key('live-top-bar')), findsOneWidget);

    await hold(
      tester,
      LogicalKeyboardKey.pageDown,
      const Duration(milliseconds: 100),
    );
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.byKey(const Key('live-top-bar')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('Enter starts and stops the beat', (tester) async {
    final app = await open(tester);
    final out = app.clickOutput;
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(out.loops, hasLength(1));
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    await tester.pump(const Duration(milliseconds: 400));
    expect(out.loopStops, hasLength(1));
    expect(find.text('1 / 2'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('Space turns forward unless it is chosen for the beat', (
    tester,
  ) async {
    final app = await open(tester);
    await hold(
      tester,
      LogicalKeyboardKey.space,
      const Duration(milliseconds: 100),
    );
    expect(find.text('2 / 2'), findsOneWidget);
    expect(app.clickOutput.plays, isEmpty);
    await app.dispose(tester);
  });

  testWidgets('Space starts and stops the beat when chosen (#969)', (
    tester,
  ) async {
    final app = await open(
      tester,
      prefs: const {
        'instrument': 'drums',
        'clickStart': 'manual',
        'spaceStartsBeat': true,
      },
    );
    final out = app.clickOutput;
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump();
    expect(out.loops, hasLength(1));
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 400));
    expect(out.loopStops, hasLength(1));
    expect(find.text('1 / 2'), findsOneWidget, reason: 'it does not turn');
    // The other forward keys still turn.
    await hold(
      tester,
      LogicalKeyboardKey.pageDown,
      const Duration(milliseconds: 100),
    );
    expect(find.text('2 / 2'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('without a beat the pedal turns at once, as before', (
    tester,
  ) async {
    final app = await open(tester, prefs: const {'instrument': 'guitar'});
    await tester.sendKeyDownEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.pageDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(app.clickOutput.plays, isEmpty);
    await app.dispose(tester);
  });
}
