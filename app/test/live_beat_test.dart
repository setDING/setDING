import 'dart:async';

import 'package:chordpro/chordpro.dart' show Subdivision;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/audio/click_sound.dart';
import 'package:setding/audio/metronome.dart';
import 'package:setding/data/database.dart' show SongOverlay;
import 'package:setding/ui/live/live_beat.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/settings/settings.dart';

import 'fake_click_output.dart';
import 'test_app.dart';

/// Beat display, count-in, edge flash and tempo on stage of the drummer
/// mode (ADR-0026, #333).
void main() {
  Future<LiveItem> song(
    WidgetTester tester,
    TestApp app,
    String title, {
    String meta = '{tempo: 120}\n{time: 4/4}\n',
  }) async => (await tester.runAsync(() async {
    final id = await app.songs.createSong(
      source: '{title: $title}\n$meta[G]Line one [C]and two',
    );
    return LiveItem.song((await app.songs.getSong(id))!, setItemId: title);
  }))!;

  Future<(TestApp, List<LiveItem>)> open(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    List<String?>? metas,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    final items = [
      for (final (i, meta) in (metas ?? const <String?>[null, null]).indexed)
        meta == null
            ? await song(tester, app, 'Song ${i + 1}')
            : await song(tester, app, 'Song ${i + 1}', meta: meta),
    ];
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pump();
    await tester.pump();
    return (app, items);
  }

  /// Opens or closes a menu and lets the database answer.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Moves the audio clock to [ms] after the first beat of the latest bar
  /// played and draws a frame. The audio clock jumps here, so a display
  /// that rests until the next change (#2020) is woken by a whole beat.
  Future<void> at(WidgetTester tester, FakeClickOutput out, int ms) async {
    out.time = out.plays.last.at + Duration(milliseconds: ms);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 16));
  }

  // Regression test for #2020: a frame on every vsync kept the raster thread
  // of the reference tablet busy, also when nothing changed.
  testWidgets('the dots ask for a frame only when one changes', (tester) async {
    final (app, _) = await open(
      tester,
      prefs: {
        'beatDisplay': true,
        'click': true,
        'clickStart': 'automatic',
        'countInBars': 0,
      },
    );
    // Time for the pages to be prepared. The audio clock runs along.
    final out = app.clickOutput;
    Future<bool> frameAfter(int ms) async {
      out.time += Duration(milliseconds: ms);
      await tester.binding.delayed(Duration(milliseconds: ms));
      final asked = tester.binding.hasScheduledFrame;
      if (asked) await tester.pump();
      return asked;
    }

    for (var i = 0; i < 300; i++) {
      await frameAfter(16);
    }
    // Two seconds at 120 BPM: each of the four beats lights and goes out.
    var frames = 0, changes = 0;
    var lit = find.byKey(const Key('beat-dot-lit')).evaluate().isNotEmpty;
    for (var i = 0; i < 125; i++) {
      if (await frameAfter(16)) frames++;
      final now = find.byKey(const Key('beat-dot-lit')).evaluate().isNotEmpty;
      if (now != lit) changes++;
      lit = now;
    }
    expect(changes, inInclusiveRange(7, 9));
    expect(frames, lessThanOrEqualTo(2 * changes + 2));
    await app.dispose(tester);
  });

  testWidgets('drums: counts in automatically, then the dots follow', (
    tester,
  ) async {
    final (app, _) = await open(tester, prefs: {'instrument': 'drums'});
    final out = app.clickOutput;
    expect(out.plays, hasLength(1));

    await at(tester, out, 0);
    expect(find.text('1'), findsWidgets);
    expect(find.byKey(const Key('count-in-number')), findsOneWidget);
    expect(find.text('Bar 1 of 2'), findsOneWidget);
    await at(tester, out, 500);
    expect(
      tester.widget<Text>(find.byKey(const Key('count-in-number'))).data,
      '2',
    );
    await at(tester, out, 2500);
    expect(find.text('Bar 2 of 2'), findsOneWidget);

    // After two bars of 4/4 at 120 BPM the song starts: no count-in.
    await at(tester, out, 4000);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('count-in-number')), findsNothing);
    expect(find.byKey(const Key('beat-dots')), findsOneWidget);
    await at(tester, out, 4500);
    expect(find.byKey(const Key('beat-dot-lit')), findsOneWidget);
    expect(find.byKey(const Key('edge-flash-on')), findsOneWidget);
    await at(tester, out, 4800);
    expect(find.byKey(const Key('beat-dot-lit')), findsNothing);
    expect(find.byKey(const Key('edge-flash-on')), findsNothing);

    // The next song stops the beat and counts in again (automatic start).
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(out.stops.first.handle, 'handle-0');
    expect(out.plays, hasLength(2));
    await app.dispose(tester);
  });

  group('subdivisions in the large beat (#1743)', () {
    /// Starts the beat of a drummer with [prefs]; after the count-in of two
    /// bars of 4/4 at 120 BPM the song's first beat is at 4000 ms.
    Future<(TestApp, FakeClickOutput)> start(
      WidgetTester tester,
      Map<String, Object> prefs,
    ) async {
      final (app, _) = await open(
        tester,
        prefs: {'instrument': 'drums', ...prefs},
      );
      final out = app.clickOutput;
      await at(tester, out, 4000);
      await tester.pump(const Duration(milliseconds: 300));
      return (app, out);
    }

    Finder stepLit() => find.byKey(const Key('beat-step-lit'));

    testWidgets('eighths: a small dot lights on each "and"', (tester) async {
      final (app, out) = await start(tester, {'beatSubdivision': 'eighths'});
      expect(find.byKey(const Key('large-beat')), findsOneWidget);
      await at(tester, out, 4100);
      expect(find.byKey(const Key('beat-dot-lit')), findsOneWidget);
      expect(stepLit(), findsNothing);
      // The "and" of a beat of 500 ms is at 250 ms; lit for half a step.
      await at(tester, out, 4260);
      expect(stepLit(), findsOneWidget);
      expect(find.byKey(const Key('beat-dot-lit')), findsNothing);
      await at(tester, out, 4450);
      expect(stepLit(), findsNothing);
      await at(tester, out, 5760);
      expect(stepLit(), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('off: the beats only', (tester) async {
      final (app, out) = await start(tester, {'clickSubdivision': 'eighths'});
      await at(tester, out, 4260);
      expect(stepLit(), findsNothing);
      await app.dispose(tester);
    });

    group('compound meters show every eighth (#1961)', () {
      const sixEight = '{tempo: 60}\n{time: 6/8}\n';

      /// 6/8 at 60 dotted quarters: a beat of 1000 ms, no count-in.
      Future<(TestApp, FakeClickOutput)> compound(
        WidgetTester tester, [
        Map<String, Object> prefs = const {},
      ]) async {
        final (app, _) = await open(
          tester,
          prefs: {'instrument': 'drums', 'countInBars': 0, ...prefs},
          metas: [sixEight],
        );
        return (app, app.clickOutput);
      }

      Finder eighths() => find.byWidgetPredicate(
        (w) => switch (w.key) {
          ValueKey(value: final String k) =>
            k.startsWith('beat-eighth-') || k == 'beat-step-lit',
          _ => false,
        },
      );

      testWidgets('standard: six dots, the 1 and the 4 large', (tester) async {
        // Regression test for #1961.
        final (app, out) = await compound(tester);
        await at(tester, out, 100);
        final one = find.byKey(const Key('beat-dot-lit'));
        expect(one, findsOneWidget);
        expect(eighths(), findsNWidgets(4));
        final oneRect = tester.getRect(one);
        final small = [
          for (final e in eighths().evaluate())
            tester.getRect(find.byWidget(e.widget)),
        ];
        await at(tester, out, 1100);
        final four = tester.getRect(find.byKey(const Key('beat-dot-lit')));
        expect(four.width, closeTo(oneRect.width, 0.1));
        expect(small.first.width, lessThan(oneRect.width));
        // In order: 1, two eighths, 4, two eighths.
        expect(small[1].right, lessThan(four.left));
        expect(small[2].left, greaterThan(four.right));
        // The eighths light at a third and two thirds of the beat.
        for (final (ms, dot) in [(340, 0), (680, 1), (1340, 2), (1680, 3)]) {
          await at(tester, out, ms);
          expect(stepLit(), findsOneWidget, reason: '$ms ms');
          expect(
            tester.getCenter(stepLit()).dx,
            closeTo(small[dot].center.dx, 0.1),
          );
        }
        await app.dispose(tester);
      });

      testWidgets('the tempo names the dotted quarter', (tester) async {
        final (app, _) = await compound(tester);
        expect(find.text('♩. = 60'), findsWidgets);
        expect(find.textContaining('60 BPM'), findsNothing);
        await app.dispose(tester);
      });

      testWidgets('sixteenths: small dots between the eighths', (tester) async {
        final (app, out) = await compound(tester, {
          'beatSubdivision': 'sixteenths',
        });
        await at(tester, out, 180);
        // The lit step is a sixteenth; the four eighths stay.
        expect(stepLit(), findsOneWidget);
        expect(eighths(), findsNWidgets(5));
        await app.dispose(tester);
      });

      testWidgets('standard ignores a style chosen before', (tester) async {
        final (app, _) = await compound(tester, {
          'beatSubdivisionStyle': 'pie',
        });
        expect(find.byKey(const Key('beat-pie-0')), findsNothing);
        expect(eighths(), findsNWidgets(4));
        await app.dispose(tester);
      });

      testWidgets('12/8 fits a phone', (tester) async {
        final (app, _) = await open(
          tester,
          prefs: {'instrument': 'drums', 'countInBars': 0},
          metas: ['{tempo: 60}\n{time: 12/8}\n'],
        );
        tester.view.physicalSize = const Size(400, 860);
        await tester.pump();
        expect(eighths(), findsNWidgets(8));
        expect(tester.takeException(), isNull);
        final dots = tester.getRect(find.byKey(const Key('beat-dots')));
        expect(dots.left, greaterThanOrEqualTo(0));
        expect(dots.right, lessThanOrEqualTo(400));
        await app.dispose(tester);
      });
    });

    testWidgets('as the click: the click\'s subdivision', (tester) async {
      // Without the click the beat runs on the wall clock, which a widget
      // test does not drive; `usesClickSubdivision` covers that case.
      final (app, out) = await start(tester, {
        'beatSubdivision': 'asClick',
        'clickSubdivision': 'sixteenths',
      });
      // Sixteenths: steps at 125, 250 and 375 ms of the beat.
      for (final ms in [4130, 4260, 4380]) {
        await at(tester, out, ms);
        expect(stepLit(), findsOneWidget, reason: '$ms ms');
      }
      await app.dispose(tester);
    });

    testWidgets('rings, eighths: the ring lights on the "and" (#1744)', (
      tester,
    ) async {
      final (app, out) = await start(tester, {
        'beatSubdivision': 'eighths',
        'beatSubdivisionStyle': 'rings',
      });
      await at(tester, out, 4100);
      expect(find.byKey(const Key('beat-dot-lit')), findsOneWidget);
      expect(find.byKey(const Key('beat-ring-lit')), findsNothing);
      await at(tester, out, 4260);
      expect(find.byKey(const Key('beat-ring-lit')), findsOneWidget);
      expect(find.byKey(const Key('beat-ring-outer-lit')), findsNothing);
      // No small dots between the beats with rings.
      expect(stepLit(), findsNothing);
      await at(tester, out, 4450);
      expect(find.byKey(const Key('beat-ring-lit')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('rings, sixteenths: outside "e" and "a", inside the "and"', (
      tester,
    ) async {
      final (app, out) = await start(tester, {
        'beatSubdivision': 'sixteenths',
        'beatSubdivisionStyle': 'rings',
      });
      for (final (ms, inner, outer) in [
        (4130, false, true),
        (4260, true, false),
        (4380, false, true),
      ]) {
        await at(tester, out, ms);
        expect(
          find.byKey(const Key('beat-ring-lit')),
          inner ? findsOneWidget : findsNothing,
          reason: '$ms ms',
        );
        expect(
          find.byKey(const Key('beat-ring-outer-lit')),
          outer ? findsOneWidget : findsNothing,
          reason: '$ms ms',
        );
      }
      await app.dispose(tester);
    });

    BeatPiePainter pie(WidgetTester tester, int beat) =>
        tester.widget<CustomPaint>(find.byKey(Key('beat-pie-$beat'))).painter!
            as BeatPiePainter;

    testWidgets('pie, in steps: the pieces of the beat fill (#1745)', (
      tester,
    ) async {
      final (app, out) = await start(tester, {
        'beatSubdivision': 'sixteenths',
        'beatSubdivisionStyle': 'pie',
      });
      expect(pie(tester, 0).pieces, 4);
      // 1 e + a at 0, 125, 250 and 375 ms of a beat of 500 ms.
      for (final (ms, filled) in [(4010, 1), (4130, 2), (4260, 3), (4380, 4)]) {
        await at(tester, out, ms);
        expect(pie(tester, 0).filled, filled, reason: '$ms ms');
        expect(pie(tester, 0).sweep, isNull);
        expect(pie(tester, 1).filled, 0);
      }
      // The next beat empties the first pie.
      await at(tester, out, 4510);
      expect(pie(tester, 0).filled, 0);
      expect(pie(tester, 1).filled, 1);
      // No small dots or rings with the pie.
      expect(stepLit(), findsNothing);
      expect(find.byKey(const Key('beat-ring-lit')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('pie, flowing: filled like a clock hand', (tester) async {
      final (app, out) = await start(tester, {
        'beatSubdivision': 'eighths',
        'beatSubdivisionStyle': 'pie',
        'beatPieFlowing': true,
      });
      await at(tester, out, 4250);
      expect(pie(tester, 0).sweep, closeTo(0.5, 0.05));
      expect(pie(tester, 1).sweep, isNull);
      await at(tester, out, 4400);
      expect(pie(tester, 0).sweep, closeTo(0.8, 0.05));
      await app.dispose(tester);
    });

    BeatBallPainter ball(WidgetTester tester) =>
        tester
                .widget<CustomPaint>(find.byKey(const Key('beat-ball')))
                .foregroundPainter!
            as BeatBallPainter;
    Offset ballOnScreen(WidgetTester tester) =>
        tester.getTopLeft(find.byKey(const Key('beat-ball'))) +
        ball(tester).ball;

    /// The layer that is painted again when [finder] changes.
    RenderObject layerOf(WidgetTester tester, Finder finder) {
      var render = tester.renderObject(finder);
      while (!render.isRepaintBoundary) {
        render = render.parent!;
      }
      return render;
    }

    testWidgets('ball and flowing pie move without a rebuild, in a layer of '
        'the beat (#2020)', (tester) async {
      var (app, out) = await start(tester, {
        'beatSubdivision': 'sixteenths',
        'beatSubdivisionStyle': 'ball',
      });
      final own = find.descendant(
        of: find.byType(BeatDots),
        matching: find.byType(RepaintBoundary),
      );
      // Both within the lit part of the first sixteenth of the beat.
      await at(tester, out, 4010);
      final widget = tester.widget(find.byKey(const Key('beat-ball')));
      final from = ball(tester).ball;
      await at(tester, out, 4100);
      expect(tester.widget(find.byKey(const Key('beat-ball'))), same(widget));
      expect(ball(tester).ball.dx, greaterThan(from.dx));
      expect(
        layerOf(tester, find.byKey(const Key('beat-ball'))),
        same(tester.renderObject(own)),
      );
      await app.dispose(tester);

      (app, out) = await start(tester, {
        'beatSubdivision': 'eighths',
        'beatSubdivisionStyle': 'pie',
        'beatPieFlowing': true,
      });
      await at(tester, out, 4010);
      final first = tester.widget(find.byKey(const Key('beat-pie-0')));
      await at(tester, out, 4100);
      expect(tester.widget(find.byKey(const Key('beat-pie-0'))), same(first));
      expect(pie(tester, 0).sweep, closeTo(0.2, 0.05));
      expect(
        layerOf(tester, find.byKey(const Key('beat-pie-0'))),
        same(tester.renderObject(own)),
      );
      await app.dispose(tester);
    });

    testWidgets('ball: lands on the beat, the "and" at the top (#1746)', (
      tester,
    ) async {
      final (app, out) = await start(tester, {
        'beatSubdivision': 'sixteenths',
        'beatSubdivisionStyle': 'ball',
      });
      // Landing: on the lit dot, just above it.
      await at(tester, out, 4005);
      final dot = find.byKey(const Key('beat-dot-lit'));
      expect(dot, findsOneWidget);
      final landed = ballOnScreen(tester);
      expect(landed.dx, closeTo(tester.getCenter(dot).dx, 3));
      expect(landed.dy, lessThan(tester.getTopLeft(dot).dy));
      expect(landed.dy, greaterThan(tester.getTopLeft(dot).dy - 30));
      // The "and": at the top of the arc, halfway to the 2.
      await at(tester, out, 4250);
      final painter = ball(tester);
      final top = painter.ball;
      expect(top.dy, closeTo(painter.ballRadius, 1));
      expect(
        top.dx,
        closeTo((painter.landing(0).dx + painter.landing(1).dx) / 2, 1),
      );
      // On the 2 the ball lands on the next dot.
      await at(tester, out, 4505);
      expect(
        ballOnScreen(tester).dx,
        closeTo(tester.getCenter(find.byKey(const Key('beat-dot-lit'))).dx, 3),
      );
      // From the 4 back to the 1.
      await at(tester, out, 5750);
      expect(ball(tester).beat, 3);
      expect(
        ball(tester).arcAt(3, 1).dx,
        closeTo(ball(tester).landing(0).dx, 0.01),
      );
      // No small dots with the ball.
      expect(stepLit(), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('ball: the marks light as the ball passes', (tester) async {
      final (app, out) = await start(tester, {
        'beatSubdivision': 'sixteenths',
        'beatSubdivisionStyle': 'ball',
      });
      for (final (ms, lit) in [(4010, 0), (4130, 1), (4260, 2), (4380, 3)]) {
        await at(tester, out, ms);
        expect(ball(tester).litMarks, lit, reason: '$ms ms');
      }
      expect(ball(tester).steps, 4);
      await app.dispose(tester);
    });

    testWidgets('ball: dots where the height is too small', (tester) async {
      final (app, out) = await start(tester, {
        'beatSubdivision': 'eighths',
        'beatSubdivisionStyle': 'ball',
      });
      expect(find.byKey(const Key('beat-ball')), findsOneWidget);
      // A phone: too little height for the arc, so dots.
      for (final size in [const Size(800, 230), const Size(400, 860)]) {
        tester.view.physicalSize = size;
        await tester.pump();
        await at(tester, out, 4260);
        expect(find.byKey(const Key('large-beat')), findsOneWidget);
        expect(
          find.byKey(const Key('beat-ball')),
          findsNothing,
          reason: '$size',
        );
        expect(stepLit(), findsOneWidget, reason: '$size');
      }
      await app.dispose(tester);
    });

    testWidgets('the dots in the header keep the beats', (tester) async {
      final (app, _) = await open(
        tester,
        prefs: {
          'instrument': 'guitar',
          'beatDisplay': true,
          'click': true,
          'beatSubdivision': 'eighths',
        },
      );
      final out = app.clickOutput;
      expect(find.byKey(const Key('large-beat')), findsNothing);
      await tester.tap(find.byKey(const Key('stage-tempo-button')));
      await tester.pump();
      await tester.pump();
      await at(tester, out, 4000);
      await tester.pump(const Duration(milliseconds: 300));
      await at(tester, out, 4260);
      expect(find.byKey(const Key('beat-dots')), findsOneWidget);
      expect(stepLit(), findsNothing);
      await app.dispose(tester);
    });
  });

  testWidgets('manual start: a tap on the tempo starts and stops the beat', (
    tester,
  ) async {
    final (app, _) = await open(
      tester,
      prefs: {'instrument': 'guitar', 'beatDisplay': true, 'click': true},
    );
    final out = app.clickOutput;
    expect(out.plays, isEmpty);
    expect(find.byKey(const Key('beat-dots')), findsOneWidget);
    expect(find.byKey(const Key('edge-flash-on')), findsNothing);

    await tester.tap(find.byKey(const Key('stage-tempo-button')));
    await tester.pump();
    await tester.pump();
    expect(out.loops, hasLength(1));
    await at(tester, out, 10);
    expect(find.byKey(const Key('count-in-number')), findsOneWidget);

    await tester.tap(find.byKey(const Key('stage-tempo-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(out.loopStops, hasLength(1));
    expect(find.byKey(const Key('count-in-number')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('a start by hand counts from the touch, not the release, with '
      'the audio held ready (#2012)', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'instrument': 'drums', 'clickStart': 'manual'},
    );
    var touch = Duration.zero;
    app.touchClock = () => touch;
    final items = [await song(tester, app, 'Song')];
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await settle(tester);
    final out = app.clickOutput;
    expect(out.awake, isTrue);
    final loaded = out.loaded.length;
    expect(loaded, greaterThan(0));

    out.time = const Duration(seconds: 5);
    await tester.tapAt(tester.getCenter(find.byType(LiveScreen)));
    await settle(tester);
    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('beat-toggle'))),
    );
    touch += const Duration(milliseconds: 80);
    out.time += const Duration(milliseconds: 80);
    await finger.up();
    await tester.pump();
    await tester.pump();
    expect(out.loops.single.at, const Duration(seconds: 7));
    expect(out.loaded, hasLength(loaded));

    // In the background the beat stops and the audio may sleep.
    void lifecycle(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.hidden);
    await tester.pump();
    expect(out.loopStops, hasLength(1));
    expect(out.awake, isFalse);
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.resumed);
    await settle(tester);
    expect(out.awake, isTrue);

    // Leaving live mode lets it sleep, too.
    await app.dispose(tester);
    expect(out.awake, isFalse);
  });

  testWidgets('no beat for a song without a tempo or with the beat off', (
    tester,
  ) async {
    final (app, _) = await open(
      tester,
      prefs: {'instrument': 'drums'},
      metas: ['{time: 4/4}\n'],
    );
    expect(app.clickOutput.plays, isEmpty);
    expect(find.byKey(const Key('beat-dots')), findsNothing);
    expect(find.byKey(const Key('stage-tempo-button')), findsNothing);
    await app.dispose(tester);

    final (guitar, _) = await open(tester, prefs: {'instrument': 'guitar'});
    expect(find.byKey(const Key('beat-dots')), findsNothing);
    expect(find.byKey(const Key('stage-tempo-button')), findsNothing);
    expect(find.text('120 BPM'), findsOneWidget);
    await guitar.dispose(tester);
  });

  testWidgets('tempo on stage: faster, slower, back; marked in the beat band', (
    tester,
  ) async {
    final (app, _) = await open(
      tester,
      prefs: {'instrument': 'drums', 'clickStart': 'manual'},
    );
    // The middle of the screen, also beside the wide song map's panel.
    final center = tester.getCenter(find.byType(LiveScreen));
    await tester.tapAt(center);
    await tester.pump();
    expect(find.byKey(const Key('stage-tempo-controls')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tempo-faster')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tempo-faster')));
    await tester.pump();
    // Marked in the beat band, which replaces the tempo of the song map's
    // header (#1719).
    expect(find.byKey(const Key('stage-tempo')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('large-beat')),
        matching: find.text('122 BPM *'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('tempo-slower')));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('stage-tempo-value'))).data,
      '121 BPM',
    );

    // Started with the changed tempo.
    await tester.tap(find.byKey(const Key('beat-toggle')));
    await tester.pump();
    await tester.pump();
    final metronome = ProviderScope.containerOf(
      tester.element(find.byType(LiveScreen)),
    ).read(metronomeProvider);
    expect(metronome.tempo.value, 121);

    await tester.tap(find.byKey(const Key('tempo-reset')));
    await tester.pump();
    await tester.pump();
    expect(find.text('120 BPM *'), findsNothing);
    expect(metronome.tempo.value, 120);
    await tester.tap(find.byKey(const Key('beat-toggle')));
    await tester.pump(const Duration(milliseconds: 300));
    await app.dispose(tester);
  });

  testWidgets('grouping and subdivisions of the click per song, stored in '
      'the personal adjustments (#698)', (tester) async {
    final (app, items) = await open(
      tester,
      prefs: {'instrument': 'drums', 'clickStart': 'manual'},
      metas: ['{tempo: 120}\n{time: 7/8}\n{x_time_grouping: 2+2+3}\n'],
    );
    final out = app.clickOutput;
    final center = tester.getCenter(find.byType(LiveScreen));
    await tester.tapAt(center);
    await tester.pump();
    expect(find.text('2+2+3'), findsWidgets);

    await tester.tap(find.byKey(const Key('click-grouping-button')));
    await settle(tester);
    expect(find.text('As in the song (2+2+3)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('click-grouping-3+2+2')));
    await settle(tester);
    final songId = items.single.song!.id;
    final overlay = await tester.runAsync(() => app.songs.getOverlay(songId));
    expect(overlay!.clickGrouping, '3+2+2');

    // Started with the personal grouping.
    await tester.tap(find.byKey(const Key('beat-toggle')));
    await tester.pump();
    await tester.pump();
    final metronome = ProviderScope.containerOf(
      tester.element(find.byType(LiveScreen)),
    ).read(metronomeProvider);
    expect(metronome.timeline!.meter.groups, [3, 2, 2]);
    expect(out.loops, hasLength(1));

    // Sixteenths while it runs: a new bar from the next bar line on.
    out.time = metronome.timeline!.start + const Duration(milliseconds: 500);
    await tester.tap(find.byKey(const Key('click-subdivision-button')));
    await settle(tester);
    expect(
      tester
          .widget<MenuItemButton>(
            find.byKey(const Key('click-subdivision-eighths')),
          )
          .onPressed,
      isNull,
      reason: 'eighths are the beats of 7/8',
    );
    await tester.tap(find.byKey(const Key('click-subdivision-sixteenths')));
    await settle(tester);
    expect(
      (await tester.runAsync(() => app.songs.getOverlay(songId)))!
          .clickSubdivision,
      Subdivision.sixteenths,
    );
    await tester.pump();
    expect(out.loops, hasLength(2));
    expect(
      out.loops.last.at,
      metronome.timeline!.start + metronome.timeline!.barLength(120),
    );

    // Back to the song's grouping.
    await tester.tap(find.byKey(const Key('click-grouping-button')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('click-grouping-song')));
    await settle(tester);
    await tester.pump();
    expect(metronome.timeline!.meter.groups, [2, 2, 3]);
    await tester.tap(find.byKey(const Key('beat-toggle')));
    await tester.pump(const Duration(milliseconds: 300));
    await app.dispose(tester);
  });

  testWidgets('the accent on the 1 per song, stored in the personal '
      'adjustments (#1666)', (tester) async {
    final (app, items) = await open(
      tester,
      prefs: {'instrument': 'drums', 'clickStart': 'manual'},
      metas: ['{tempo: 120}\n{time: 4/4}\n'],
    );
    final out = app.clickOutput;
    await tester.tapAt(tester.getCenter(find.byType(LiveScreen)));
    await tester.pump();

    await tester.tap(find.byKey(const Key('click-accent-button')));
    await settle(tester);
    expect(find.text('As in the settings (On)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('click-accent-false')));
    await settle(tester);
    final songId = items.single.song!.id;
    expect(
      (await tester.runAsync(() => app.songs.getOverlay(songId)))!.clickAccent,
      isFalse,
    );

    // Started without the accent.
    await tester.tap(find.byKey(const Key('beat-toggle')));
    await tester.pump();
    await tester.pump();
    final metronome = ProviderScope.containerOf(
      tester.element(find.byType(LiveScreen)),
    ).read(metronomeProvider);
    final meter = metronome.timeline!.meter;
    expect(
      out.wavOf(out.loops.last),
      renderClickBar(meter, 120, accent: false),
    );

    // Back to the setting while it runs: from the next bar line on.
    out.time = metronome.timeline!.start + const Duration(milliseconds: 500);
    await tester.tap(find.byKey(const Key('click-accent-button')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('click-accent-settings')));
    await settle(tester);
    await tester.pump();
    expect(out.loops, hasLength(2));
    expect(
      out.loops.last.at,
      metronome.timeline!.start + metronome.timeline!.barLength(120),
    );
    expect(out.wavOf(out.loops.last), renderClickBar(meter, 120));
    await tester.tap(find.byKey(const Key('beat-toggle')));
    await tester.pump(const Duration(milliseconds: 300));
    await app.dispose(tester);
  });

  test('tap tempo: the mean of the last taps, a pause starts again', () {
    final tap = TapTempo();
    Duration ms(int v) => Duration(milliseconds: v);
    expect(tap.add(ms(0)), isNull);
    expect(tap.add(ms(500)), 120);
    expect(tap.add(ms(1020)), 118);
    // A pause of more than two seconds starts again.
    expect(tap.add(ms(4000)), isNull);
    expect(tap.add(ms(4600)), 100);
    // Only the last five taps count.
    for (var t = 5200; t <= 9000; t += 600) {
      tap.add(ms(t));
    }
    expect(tap.add(ms(9400 + 0)), isNotNull);
  });

  group('in the background (#424)', () {
    Future<void> hide(WidgetTester tester) async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
    }

    Future<void> show(WidgetTester tester) async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    }

    testWidgets('the beat and the click stop by default', (tester) async {
      final (app, _) = await open(tester, prefs: {'instrument': 'drums'});
      final out = app.clickOutput;
      expect(out.plays, hasLength(1));
      expect(out.stops, isEmpty);

      await hide(tester);
      expect(out.stops, hasLength(1));
      await show(tester);
      // Not started again by itself.
      expect(out.plays, hasLength(1));
      expect(find.byIcon(Icons.play_arrow), findsWidgets);
      await app.dispose(tester);
    });

    testWidgets('they keep playing when the settings say so', (tester) async {
      final (app, _) = await open(
        tester,
        prefs: {'instrument': 'drums', 'clickInBackground': 'keepPlaying'},
      );
      final out = app.clickOutput;
      expect(out.plays, hasLength(1));

      await hide(tester);
      expect(out.stops, isEmpty);
      await show(tester);
      expect(out.stops, isEmpty);
      await app.dispose(tester);
    });
  });

  testWidgets('an overlay loaded after leaving live mode is ignored (#825)', (
    tester,
  ) async {
    final app = await TestApp.create(prefs: const {'language': 'en'});
    final item = await song(tester, app, 'Song 1');
    final loading = Completer<SongOverlay?>();
    final beat = LiveBeat(
      metronome: Metronome(output: FakeClickOutput()),
      items: [item],
      settings: () => const AppSettings(),
      loadOverlay: (_) => loading.future,
    );
    var notified = 0;
    beat.addListener(() => notified++);
    final shown = beat.onItemShown(0);
    beat.dispose();
    loading.complete(null);
    await shown;
    expect(notified, 0);
    expect(tester.takeException(), isNull);
    await app.dispose(tester);
  });

  testWidgets('a start while the beat of another item runs keeps its '
      'display', (tester) async {
    // Regression test for #2016: the metronome stops the running beat
    // first, and that stop cleared the item that had just been set.
    final app = await TestApp.create(prefs: const {'language': 'en'});
    final items = [
      await song(tester, app, 'Song 1'),
      await song(tester, app, 'Song 2'),
    ];
    final out = FakeClickOutput();
    final beat = LiveBeat(
      metronome: Metronome(output: out),
      items: items,
      settings: () =>
          const AppSettings(instrument: 'drums', clickStart: ClickStart.manual),
    );
    await beat.start(0);
    expect(beat.isRunning(0), isTrue);

    // The touch of the beat area just after a turn, before the turn has
    // stopped the beat of the song left.
    await beat.toggle(1);
    expect(beat.metronome.running.value, isTrue);
    expect(beat.activeIndex, 1);

    // Turning on stops it.
    await beat.onItemShown(0);
    expect(beat.metronome.running.value, isFalse);
    expect(beat.activeIndex, isNull);
    beat.dispose();
    await app.dispose(tester);
  });

  testWidgets('two quick turns: only the song on stage counts in', (
    tester,
  ) async {
    // Regression test for #2017: the overlay of the song left finished
    // loading last and started its beat.
    final app = await TestApp.create(prefs: const {'language': 'en'});
    final items = [
      await song(tester, app, 'Song 1'),
      await song(tester, app, 'Song 2'),
    ];
    final loading = {
      for (final item in items) item.song!.id: Completer<SongOverlay?>(),
    };
    final out = FakeClickOutput();
    final beat = LiveBeat(
      metronome: Metronome(output: out),
      items: items,
      // Drums: the beat starts by itself.
      settings: () => const AppSettings(instrument: 'drums'),
      loadOverlay: (id) => loading[id]!.future,
    );
    final first = beat.onItemShown(0);
    final second = beat.onItemShown(1);
    loading[items[1].song!.id]!.complete(null);
    await second;
    expect(beat.activeIndex, 1);
    expect(out.loops, hasLength(1));

    loading[items[0].song!.id]!.complete(null);
    await first;
    expect(beat.activeIndex, 1);
    expect(out.loops, hasLength(1));
    expect(out.stops, isEmpty);
    beat.dispose();
    await app.dispose(tester);
  });

  testWidgets('the count-in and the edge flash are painted in layers of '
      'their own (#2020)', (tester) async {
    final (app, _) = await open(tester, prefs: {'instrument': 'drums'});
    final out = app.clickOutput;
    RenderObject layerOf(Finder finder) {
      var render = tester.renderObject(finder);
      while (!render.isRepaintBoundary) {
        render = render.parent!;
      }
      return render;
    }

    RenderObject ownLayer(Type widget) => tester.renderObject(
      find.descendant(
        of: find.byType(widget),
        matching: find.byType(RepaintBoundary),
      ),
    );

    // One frame only: once faded in, the number has a layer more.
    out.time = out.plays.last.at;
    await tester.pump(const Duration(milliseconds: 16));
    expect(
      layerOf(find.byKey(const Key('count-in-number'))),
      same(ownLayer(CountInOverlay)),
    );
    await at(tester, out, 4500);
    expect(
      layerOf(find.byKey(const Key('edge-flash-on'))),
      same(ownLayer(EdgeFlash)),
    );
    await app.dispose(tester);
  });
}
