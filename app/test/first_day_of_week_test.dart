import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// First day of the week in the calendars of the app (#1837).
void main() {
  Future<MaterialLocalizations> localizations(WidgetTester tester) async {
    await tester.pumpAndSettle();
    return MaterialLocalizations.of(
      tester.element(find.byType(Scaffold).first),
    );
  }

  group('first day of the week', () {
    for (final (language, expected) in [('de', 1), ('en', 0)]) {
      testWidgets('automatic follows the language $language', (tester) async {
        final app = await TestApp.create(prefs: {'language': language});
        await tester.pumpWidget(app.build(home: const Scaffold()));
        expect((await localizations(tester)).firstDayOfWeekIndex, expected);
        await app.dispose(tester);
      });
    }

    for (final (language, setting, expected) in [
      ('de', 'sunday', 0),
      ('en', 'monday', 1),
      ('fr', 'sunday', 0),
    ]) {
      testWidgets('$setting overrides the language $language', (tester) async {
        final app = await TestApp.create(
          prefs: {'language': language, 'firstDayOfWeek': setting},
        );
        await tester.pumpWidget(app.build(home: const Scaffold()));
        final l = await localizations(tester);
        expect(l.firstDayOfWeekIndex, expected);
        // Everything else stays as the language has it.
        final date = DateTime(2026, 12, 20);
        final plain = await GlobalMaterialLocalizations.delegate.load(
          Locale(language),
        );
        expect(l.formatFullDate(date), plain.formatFullDate(date));
        expect(l.narrowWeekdays, plain.narrowWeekdays);
        expect(l.formatMonthYear(date), plain.formatMonthYear(date));
        await app.dispose(tester);
      });
    }

    testWidgets('the date picker starts the week with the chosen day', (
      tester,
    ) async {
      final app = await TestApp.create(
        prefs: {'language': 'en', 'firstDayOfWeek': 'monday'},
      );
      await tester.pumpWidget(
        app.build(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDatePicker(
                  context: context,
                  initialDate: DateTime(2026, 12, 20),
                  firstDate: DateTime(2026),
                  lastDate: DateTime(2027),
                ),
                child: const Text('pick'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('pick'));
      await tester.pumpAndSettle();
      // December 2026 starts on a Tuesday: with Monday first, the 1st is
      // the second cell of the first row, right of the Monday header "M".
      final monday = tester.getTopLeft(find.text('M'));
      final first = tester.getTopLeft(find.text('1'));
      expect(first.dx, greaterThan(monday.dx));
      await app.dispose(tester);
    });

    testWidgets('is a personal setting in the settings', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(app.build(home: const SettingsScreen()));
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'general');
      final tile = find.byKey(const Key('settings-first-day-of-week'));
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: tile, matching: find.text('Sunday')),
      );
      await tester.pumpAndSettle();
      // Synced with the account (ADR-0027), not kept on the device.
      expect(app.personal()['firstDayOfWeek'], 'sunday');
      expect(AppSettings.scopes['firstDayOfWeek'], SettingSyncScope.personal);
      expect((await localizations(tester)).firstDayOfWeekIndex, 0);
      await app.dispose(tester);
    });
  });
}
