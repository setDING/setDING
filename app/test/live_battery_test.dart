import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/platform/device_battery.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/live/live_battery.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// The battery level in the info line of live mode (#1515, ADR-0007).
void main() {
  test('low: at or below 20 % and not on the charger', () {
    expect(const BatteryReading(level: 21, onCharger: false).low, isFalse);
    expect(const BatteryReading(level: 20, onCharger: false).low, isTrue);
    expect(const BatteryReading(level: 5, onCharger: true).low, isFalse);
  });

  group('live mode', () {
    Future<TestApp> pumpLive(
      WidgetTester tester, {
      BatteryReading? reading,
      Map<String, Object> prefs = const {'liveBattery': true},
      Size? size,
      bool wakeLockFails = false,
    }) async {
      useTabletSize(tester);
      if (size != null) tester.view.physicalSize = size;
      final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
      app.battery.reading = reading;
      app.wakeLock.fail = wakeLockFails;
      final id = (await tester.runAsync(
        () => app.songs.createSong(source: '{title: One}\n[C]La la'),
      ))!;
      final song = (await tester.runAsync(() => app.songs.getSong(id)))!;
      await tester.pumpWidget(
        app.build(home: LiveScreen(items: [LiveItem.song(song)])),
      );
      await tester.pumpAndSettle();
      return app;
    }

    final normal = find.byKey(const Key('live-battery'));
    final onCharger = find.byKey(const Key('live-battery-on-charger'));
    final low = find.byKey(const Key('live-battery-low'));

    testWidgets('not shown by default', (tester) async {
      final app = await pumpLive(
        tester,
        reading: const BatteryReading(level: 64, onCharger: false),
        prefs: const {},
      );
      expect(find.byType(LiveBattery), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('the level in percent', (tester) async {
      final app = await pumpLive(
        tester,
        reading: const BatteryReading(level: 64, onCharger: false),
      );
      expect(
        find.descendant(of: normal, matching: find.text('64%')),
        findsOneWidget,
      );
      expect(onCharger, findsNothing);
      expect(low, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('nothing on a device without a battery', (tester) async {
      final app = await pumpLive(tester);
      expect(find.byType(LiveBattery), findsOneWidget);
      expect(normal, findsNothing);
      expect(find.textContaining('%'), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('read again every minute', (tester) async {
      final app = await pumpLive(
        tester,
        reading: const BatteryReading(level: 64, onCharger: false),
      );
      app.battery.reading = const BatteryReading(level: 63, onCharger: false);
      await tester.pump(const Duration(seconds: 59));
      await tester.pump();
      expect(find.text('64%'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('63%'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('a low battery stands out in the error colour until it is on '
        'the charger, at once', (tester) async {
      final app = await pumpLive(
        tester,
        reading: const BatteryReading(level: 15, onCharger: false),
      );
      expect(low, findsOneWidget);
      final context = tester.element(low);
      final error = Theme.of(context).colorScheme.error;
      Text text() => tester.widget<Text>(find.text('15%'));
      expect(text().style?.color, error);
      expect(
        tester
            .widget<Icon>(find.descendant(of: low, matching: find.byType(Icon)))
            .color,
        error,
      );
      expect(
        find.byTooltip('Battery almost empty – connect the charger'),
        findsOneWidget,
      );

      // Plugged in: no wait for the next minute.
      app.battery.plug(onCharger: true);
      await tester.pump();
      await tester.pump();
      expect(low, findsNothing);
      expect(onCharger, findsOneWidget);
      expect(text().style?.color, isNot(error));
      expect(find.byTooltip('Battery on the charger'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('stands between the playing time and the time of day', (
      tester,
    ) async {
      final app = await pumpLive(
        tester,
        reading: const BatteryReading(level: 64, onCharger: false),
        prefs: {'liveBattery': true, 'liveClock': true, 'liveElapsed': true},
      );
      final battery = tester.getRect(normal);
      expect(
        battery.left,
        greaterThan(
          tester.getRect(find.byKey(const Key('live-elapsed'))).right,
        ),
      );
      expect(
        battery.right,
        lessThan(tester.getRect(find.byKey(const Key('live-clock'))).left),
      );
      await app.dispose(tester);
    });

    testWidgets('drummer mode on a small screen in landscape: not shown, '
        'also when the line shows for a notice', (tester) async {
      final app = await pumpLive(
        tester,
        reading: const BatteryReading(level: 15, onCharger: false),
        prefs: {'instrument': 'drums', 'liveBattery': true},
        size: const Size(780, 360),
        wakeLockFails: true,
      );
      expect(find.byKey(const Key('live-wakelock-notice')), findsOneWidget);
      expect(find.byType(LiveBattery), findsNothing);
      await app.dispose(tester);
    });
  });

  group('settings', () {
    test('a device setting, off by default, kept in the JSON', () {
      const d = AppSettings();
      expect(d.liveBattery, isFalse);
      expect(AppSettings.scopes['liveBattery'], SettingSyncScope.device);
      expect(d.copyWith(liveBattery: true).toJson()['liveBattery'], isTrue);
    });

    testWidgets('an own switch, apart from the time and the playing time', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(app.build(home: const SettingsScreen()));
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'live');
      final tile = find.byKey(const Key('settings-live-battery'));
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(app.prefs.getBool('liveBattery'), isTrue);
      expect(app.prefs.getBool('liveClock'), isNot(true));
      expect(app.prefs.getBool('liveElapsed'), isNot(true));
      // Never synced with the account (ADR-0027).
      expect(app.personal().containsKey('liveBattery'), isFalse);
      await app.dispose(tester);
    });
  });
}
