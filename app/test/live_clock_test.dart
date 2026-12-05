import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/live/live_clock.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// The time of day and the playing time in the info line of live mode
/// (#1505, ADR-0007).
void main() {
  group('formatLiveClock', () {
    String system() => 'system';

    test('24 hours, with leading zeros', () {
      expect(
        formatLiveClock(
          DateTime(2026, 12, 5, 14, 5),
          ClockFormat.h24,
          systemText: system,
        ),
        '14:05',
      );
      expect(
        formatLiveClock(
          DateTime(2026, 12, 5, 0, 7),
          ClockFormat.h24,
          systemText: system,
        ),
        '00:07',
      );
    });

    test('12 hours, with AM and PM', () {
      expect(
        formatLiveClock(
          DateTime(2026, 12, 5, 14, 5),
          ClockFormat.h12,
          systemText: system,
        ),
        '2:05 PM',
      );
      expect(
        formatLiveClock(
          DateTime(2026, 12, 5, 0, 7),
          ClockFormat.h12,
          systemText: system,
        ),
        '12:07 AM',
      );
    });

    test('as the system: the text of the device', () {
      expect(
        formatLiveClock(
          DateTime(2026, 12, 5, 14, 5),
          ClockFormat.system,
          systemText: system,
        ),
        'system',
      );
    });
  });

  test('the playing time counts whole minutes and never below zero', () {
    final since = DateTime(2026, 12, 5, 20);
    expect(liveElapsedMinutes(since, since), 0);
    expect(
      liveElapsedMinutes(since, since.add(const Duration(seconds: 59))),
      0,
    );
    expect(
      liveElapsedMinutes(since, since.add(const Duration(minutes: 75))),
      75,
    );
    // The clock of the device was set back.
    expect(
      liveElapsedMinutes(since, since.subtract(const Duration(minutes: 5))),
      0,
    );
  });

  group('live mode', () {
    late DateTime now;

    Future<TestApp> pumpLive(
      WidgetTester tester, {
      Map<String, Object> prefs = const {},
      Size? size,
    }) async {
      useTabletSize(tester);
      if (size != null) tester.view.physicalSize = size;
      now = DateTime(2026, 12, 5, 14, 5, 30);
      final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
      final id = (await tester.runAsync(
        () => app.songs.createSong(source: '{title: One}\n[C]La la'),
      ))!;
      final song = (await tester.runAsync(() => app.songs.getSong(id)))!;
      await tester.pumpWidget(
        app.build(
          home: LiveScreen(items: [LiveItem.song(song)]),
          extra: [liveNowProvider.overrideWithValue(() => now)],
        ),
      );
      await tester.pumpAndSettle();
      return app;
    }

    /// Lets [time] pass, minute by minute like the timers of the widgets.
    Future<void> pass(WidgetTester tester, Duration time) async {
      now = now.add(time);
      await tester.pump(time);
      await tester.pump();
    }

    final clock = find.byKey(const Key('live-clock'));
    final elapsed = find.byKey(const Key('live-elapsed'));

    testWidgets('neither is shown by default', (tester) async {
      final app = await pumpLive(tester);
      expect(find.byKey(const Key('live-info')), findsOneWidget);
      expect(clock, findsNothing);
      expect(elapsed, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('the time alone, in the chosen format, follows the minute', (
      tester,
    ) async {
      final app = await pumpLive(
        tester,
        prefs: {'liveClock': true, 'liveClockFormat': 'h24'},
      );
      expect(tester.widget<Text>(clock).data, '14:05');
      expect(elapsed, findsNothing);
      // Not before the minute is over.
      await pass(tester, const Duration(seconds: 29));
      expect(tester.widget<Text>(clock).data, '14:05');
      await pass(tester, const Duration(seconds: 1));
      expect(tester.widget<Text>(clock).data, '14:06');
      await pass(tester, const Duration(minutes: 1));
      expect(tester.widget<Text>(clock).data, '14:07');
      await app.dispose(tester);
    });

    testWidgets('12 hours', (tester) async {
      final app = await pumpLive(
        tester,
        prefs: {'liveClock': true, 'liveClockFormat': 'h12'},
      );
      expect(tester.widget<Text>(clock).data, '2:05 PM');
      await app.dispose(tester);
    });

    testWidgets('as the system: 24 hours when the device asks for them', (
      tester,
    ) async {
      tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
      addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
      final app = await pumpLive(tester, prefs: {'liveClock': true});
      expect(tester.widget<Text>(clock).data, '14:05');
      await app.dispose(tester);
    });

    testWidgets('the playing time alone counts the minutes since live mode '
        'opened', (tester) async {
      final app = await pumpLive(tester, prefs: {'liveElapsed': true});
      expect(clock, findsNothing);
      expect(
        find.descendant(of: elapsed, matching: find.text('0 min')),
        findsOneWidget,
      );
      await pass(tester, const Duration(seconds: 59));
      expect(find.text('0 min'), findsOneWidget);
      await pass(tester, const Duration(seconds: 1));
      expect(find.text('1 min'), findsOneWidget);
      await pass(tester, const Duration(minutes: 1));
      expect(find.text('2 min'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('a tap starts the playing time again, undo takes it back', (
      tester,
    ) async {
      final app = await pumpLive(tester, prefs: {'liveElapsed': true});
      await pass(tester, const Duration(minutes: 1));
      await pass(tester, const Duration(minutes: 1));
      await pass(tester, const Duration(seconds: 20));
      expect(find.text('2 min'), findsOneWidget);

      await tester.tap(elapsed);
      await tester.pumpAndSettle();
      expect(find.text('0 min'), findsOneWidget);
      expect(find.text('Playing time starts again at zero'), findsOneWidget);
      // It counts from the tap on.
      await pass(tester, const Duration(minutes: 1));
      expect(find.text('1 min'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('3 min'), findsOneWidget);
      // And goes on from the old start: 3 min 20 s so far.
      await pass(tester, const Duration(seconds: 40));
      expect(find.text('4 min'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('both together', (tester) async {
      final app = await pumpLive(
        tester,
        prefs: {'liveClock': true, 'liveElapsed': true},
      );
      expect(clock, findsOneWidget);
      expect(elapsed, findsOneWidget);
      // The time stands at the very end of the line.
      expect(
        tester.getTopLeft(clock).dx,
        greaterThan(tester.getTopRight(elapsed).dx),
      );
      await app.dispose(tester);
    });

    testWidgets('drummer mode on a small screen in landscape: not shown, '
        'the line only shows for its notices', (tester) async {
      final app = await pumpLive(
        tester,
        // Drummer mode (ADR-0026): the beat needs the height.
        prefs: {'instrument': 'drums', 'liveClock': true, 'liveElapsed': true},
        size: const Size(780, 360),
      );
      expect(find.byKey(const Key('live-info-hidden')), findsOneWidget);
      expect(clock, findsNothing);
      expect(elapsed, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('nor when that line shows for a notice', (tester) async {
      useTabletSize(tester);
      tester.view.physicalSize = const Size(780, 360);
      now = DateTime(2026, 12, 5, 14, 5, 30);
      final app = await TestApp.create(
        prefs: {
          'language': 'en',
          'instrument': 'drums',
          'liveClock': true,
          'liveElapsed': true,
        },
      );
      app.wakeLock.fail = true;
      final id = (await tester.runAsync(
        () => app.songs.createSong(source: '{title: One}\n[C]La la'),
      ))!;
      final song = (await tester.runAsync(() => app.songs.getSong(id)))!;
      await tester.pumpWidget(
        app.build(
          home: LiveScreen(items: [LiveItem.song(song)]),
          extra: [liveNowProvider.overrideWithValue(() => now)],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live-wakelock-notice')), findsOneWidget);
      expect(clock, findsNothing);
      expect(elapsed, findsNothing);
      await app.dispose(tester);
    });
  });

  group('settings', () {
    test('device settings, off by default, kept in the JSON', () {
      const d = AppSettings();
      expect(d.liveClock, isFalse);
      expect(d.liveElapsed, isFalse);
      expect(d.liveClockFormat, ClockFormat.system);
      for (final key in ['liveClock', 'liveClockFormat', 'liveElapsed']) {
        expect(AppSettings.scopes[key], SettingSyncScope.device, reason: key);
      }
      final json = d
          .copyWith(
            liveClock: true,
            liveClockFormat: ClockFormat.h12,
            liveElapsed: true,
          )
          .toJson();
      expect(json['liveClock'], isTrue);
      expect(json['liveClockFormat'], 'h12');
      expect(json['liveElapsed'], isTrue);
    });

    testWidgets('two separate switches; the format only with the time', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(app.build(home: const SettingsScreen()));
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'live');
      final clockTile = find.byKey(const Key('settings-live-clock'));
      final formatTile = find.byKey(const Key('settings-live-clock-format'));
      final elapsedTile = find.byKey(const Key('settings-live-elapsed'));
      Future<void> show(Finder tile) async {
        await tester.scrollUntilVisible(
          tile,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
      }

      await show(elapsedTile);
      expect(formatTile, findsNothing);
      await tester.tap(elapsedTile);
      await tester.pumpAndSettle();
      expect(app.prefs.getBool('liveElapsed'), isTrue);
      expect(app.prefs.getBool('liveClock'), isNot(true));
      expect(formatTile, findsNothing);

      await show(clockTile);
      await tester.tap(clockTile);
      await tester.pumpAndSettle();
      expect(app.prefs.getBool('liveClock'), isTrue);
      await show(formatTile);
      await tester.tap(
        find.descendant(of: formatTile, matching: find.text('12 hours')),
      );
      await tester.pumpAndSettle();
      expect(app.prefs.getString('liveClockFormat'), 'h12');

      // Never synced with the account (ADR-0027).
      for (final key in ['liveClock', 'liveClockFormat', 'liveElapsed']) {
        expect(app.personal().containsKey(key), isFalse, reason: key);
      }
      await app.dispose(tester);
    });
  });
}
