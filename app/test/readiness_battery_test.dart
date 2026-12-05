import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/platform/device_battery.dart';
import 'package:setding/ui/overview/readiness.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// The battery in the overview's *Ready to play* (#1522): only a low one
/// that is not on the charger gets a line, a warning.
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('batteryReadiness', () {
    test('at or below 25 % off the charger: a warning with the level', () {
      final item = batteryReadiness(
        l10n,
        const BatteryReading(level: 25, onCharger: false),
      )!;
      expect(item.check, ReadinessCheck.battery);
      expect(item.level, ReadinessLevel.warning);
      expect(item.title, 'Battery at 25% – connect the charger');
      expect(item.category, SettingsCategory.live);
      expect(
        batteryReadiness(
          l10n,
          const BatteryReading(level: 3, onCharger: false),
        )!.title,
        'Battery at 3% – connect the charger',
      );
    });

    test('nothing to say above the threshold, on the charger or without a '
        'battery', () {
      expect(
        batteryReadiness(
          l10n,
          const BatteryReading(level: 26, onCharger: false),
        ),
        isNull,
      );
      expect(
        batteryReadiness(l10n, const BatteryReading(level: 5, onCharger: true)),
        isNull,
      );
      expect(batteryReadiness(l10n, null), isNull);
    });
  });

  group('overview', () {
    final line = find.byKey(const ValueKey('overview-readiness-battery'));
    final allSet = find.byKey(const Key('overview-readiness-all-set'));
    final details = find.byKey(const Key('overview-readiness-details'));

    Future<TestApp> pumpOverview(
      WidgetTester tester,
      BatteryReading? reading,
    ) async {
      tester.view.physicalSize = const Size(400, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'userName': 'Ann'},
      );
      app.battery.reading = reading;
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('a low battery is always shown and leads to the live '
        'settings', (tester) async {
      final app = await pumpOverview(
        tester,
        const BatteryReading(level: 18, onCharger: false),
      );
      expect(
        find.descendant(
          of: line,
          matching: find.text('Battery at 18% – connect the charger'),
        ),
        findsOneWidget,
      );
      expect(allSet, findsNothing);

      await tester.ensureVisible(line);
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings-live-battery')), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('no line for a battery that is fine, not even in the '
        'details', (tester) async {
      final app = await pumpOverview(
        tester,
        const BatteryReading(level: 80, onCharger: false),
      );
      expect(line, findsNothing);
      expect(allSet, findsOneWidget);
      await tester.ensureVisible(details);
      await tester.tap(details);
      await tester.pumpAndSettle();
      expect(line, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('no line without a battery', (tester) async {
      final app = await pumpOverview(tester, null);
      expect(line, findsNothing);
      expect(allSet, findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('the line goes when the charger is connected and comes '
        'back when it is taken off', (tester) async {
      final app = await pumpOverview(
        tester,
        const BatteryReading(level: 18, onCharger: false),
      );
      expect(line, findsOneWidget);

      app.battery.plug(onCharger: true);
      await tester.pumpAndSettle();
      expect(line, findsNothing);
      expect(allSet, findsOneWidget);

      app.battery.plug(onCharger: false);
      await tester.pumpAndSettle();
      expect(line, findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('a battery that runs low while the overview is open', (
      tester,
    ) async {
      final app = await pumpOverview(
        tester,
        const BatteryReading(level: 26, onCharger: false),
      );
      expect(line, findsNothing);
      app.battery.reading = const BatteryReading(level: 25, onCharger: false);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(line, findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('independent of the setting that shows the level in live '
        'mode', (tester) async {
      final app = await pumpOverview(
        tester,
        const BatteryReading(level: 18, onCharger: false),
      );
      expect(app.prefs.getBool('liveBattery'), isNot(true));
      expect(line, findsOneWidget);
      await app.dispose(tester);
    });
  });
}
