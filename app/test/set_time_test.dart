import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/sync/pocketbase_records.dart';
import 'package:setding/ui/home_tab.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/sets/sets_screen.dart';

import 'test_app.dart';

/// The optional time of day of a set (#1838).
void main() {
  group('gig time', () {
    test('a set without a time is at local midnight', () {
      expect(hasGigTime(DateTime(2026, 12, 20)), isFalse);
      expect(hasGigTime(DateTime(2026, 12, 20, 9, 30)), isTrue);
      expect(hasGigTime(DateTime(2026, 12, 20, 0, 15)), isTrue);
      expect(
        gigDateAt(DateTime(2026, 12, 20, 17, 45), hour: 11),
        DateTime(2026, 12, 20, 11),
      );
      expect(gigDateAt(DateTime(2026, 12, 20, 17, 45)), DateTime(2026, 12, 20));
    });

    test('the time survives the server format', () {
      for (final date in [
        DateTime(2026, 12, 20),
        DateTime(2026, 12, 20, 9, 30),
        DateTime(2026, 6, 21, 23, 59),
      ]) {
        final back = DateTime.parse(dateValue(date)).toLocal();
        expect(back, date);
        expect(hasGigTime(back), hasGigTime(date));
      }
    });

    test('sets of one day sort by their time', () {
      SetSummary s(String name, DateTime date) => SetSummary(
        SetlistEntry(
          id: name,
          bandId: localBandId,
          name: name,
          gigDate: date,
          revision: 0,
          updatedAt: DateTime(2026),
          deleted: false,
          purged: false,
          lineup: const [],
          lineupCustom: false,
          lineupContacts: const [],
          extraDates: const [],
        ),
        0,
      );
      final today = DateTime(2026, 12, 19);
      final groups = groupSets([
        s('11:00', DateTime(2026, 12, 20, 11)),
        s('none', DateTime(2026, 12, 20)),
        s('9:30', DateTime(2026, 12, 20, 9, 30)),
      ], today);
      expect(groups.upcoming.map((g) => g.set.name), ['none', '9:30', '11:00']);
    });
  });

  testWidgets('the set dialog sets and clears the time; it is shown', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final id = (await tester.runAsync(
      () => app.sets.createSet(name: 'Service', gigDate: DateTime(2027, 1, 3)),
    ))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: id)));
    await tester.pumpAndSettle();
    // No time: only the date.
    expect(find.textContaining('Jan 3, 2027'), findsWidgets);
    expect(find.textContaining('Jan 3, 2027,'), findsNothing);

    await tester.tap(find.byKey(const Key('edit-set')));
    await tester.pumpAndSettle();
    final timeTile = find.byKey(const Key('set-dialog-time'));
    expect(
      find.descendant(of: timeTile, matching: find.text('No time')),
      findsOneWidget,
    );
    await tester.tap(timeTile);
    await tester.pumpAndSettle();
    // The time picker starts at 10:00; switch to typing and enter 9:30.
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(fields.evaluate().length - 2), '9');
    await tester.enterText(fields.last, '30');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    var set = await tester.runAsync(() => app.sets.getSet(id));
    expect(set!.gigDate, DateTime(2027, 1, 3, 9, 30));
    expect(find.textContaining('Jan 3, 2027, 9:30 AM'), findsWidgets);

    // Clearing the time keeps the date.
    await tester.tap(find.byKey(const Key('edit-set')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    set = await tester.runAsync(() => app.sets.getSet(id));
    expect(set!.gigDate, DateTime(2027, 1, 3));

    // Clearing the date also clears the time.
    await tester.runAsync(
      () => app.sets.updateSet(
        id,
        name: 'Service',
        gigDate: DateTime(2027, 1, 3, 11),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-set')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove time'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove date'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('set-dialog-time')), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });

  testWidgets('the sets list shows the time next to the date', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      await app.sets.createSet(
        name: 'Early',
        gigDate: DateTime(2030, 3, 3, 9, 30),
      );
      await app.sets.createSet(name: 'Late', gigDate: DateTime(2030, 3, 3, 11));
    });
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await openTab(tester, HomeTab.sets);
    expect(find.textContaining('Mar 3, 2030, 9:30 AM'), findsWidgets);
    expect(find.textContaining('Mar 3, 2030, 11:00 AM'), findsWidgets);
    // Same day: the earlier service first.
    final early = tester.getTopLeft(find.text('Early').first).dy;
    final late = tester.getTopLeft(find.text('Late').first).dy;
    expect(early, lessThan(late));
    expect(find.byType(SetsScreen), findsOneWidget);
    await app.dispose(tester);
  });
}
