import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

/// A turn closes the controls of live mode (#1660, ADR-0007): whoever
/// turns is playing again.
void main() {
  Future<TestApp> open(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final title in ['One', 'Two', 'Three']) {
        final id = await app.songs.createSong(source: '{title: $title}\n[G]La');
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    return app;
  }

  Rect page(WidgetTester tester) => tester.getRect(find.byType(PageView));

  /// A tap in the middle opens the controls.
  Future<void> openControls(WidgetTester tester) async {
    await tester.tapAt(page(tester).center);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-top-bar')), findsOneWidget);
  }

  void expectClosed(WidgetTester tester, String position) {
    expect(find.byKey(const Key('live-top-bar')), findsNothing);
    expect(find.byKey(const Key('live-exit')), findsNothing);
    expect(find.text(position), findsOneWidget);
  }

  testWidgets('a tap on the right or left third closes them', (tester) async {
    final app = await open(tester);
    await openControls(tester);
    final p = page(tester);
    // Halfway down: the control bar at the bottom keeps its taps.
    await tester.tapAt(Offset(p.left + p.width * 0.9, p.center.dy));
    await tester.pumpAndSettle();
    expectClosed(tester, '2 / 3');

    await openControls(tester);
    await tester.tapAt(Offset(p.left + p.width * 0.1, p.center.dy));
    await tester.pumpAndSettle();
    expectClosed(tester, '1 / 3');
    await app.dispose(tester);
  });

  testWidgets('a swipe closes them', (tester) async {
    final app = await open(tester);
    await openControls(tester);
    await tester.flingFrom(
      Offset(page(tester).center.dx, page(tester).top + 100),
      const Offset(-400, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expectClosed(tester, '2 / 3');
    await app.dispose(tester);
  });

  testWidgets('a page turner closes them, forward and back', (tester) async {
    final app = await open(tester);
    await openControls(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expectClosed(tester, '2 / 3');

    await openControls(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    expectClosed(tester, '1 / 3');
    await app.dispose(tester);
  });

  testWidgets('a jump from the set overview closes them', (tester) async {
    final app = await open(tester);
    await openControls(tester);
    await tester.tap(find.byTooltip('Set overview'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(ListTile), matching: find.text('Three')),
    );
    await tester.pumpAndSettle();
    expectClosed(tester, '3 / 3');
    await app.dispose(tester);
  });

  testWidgets('the end of the set closes them too', (tester) async {
    final app = await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    await openControls(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expectClosed(tester, '3 / 3');
    expect(find.text('End of the set'), findsOneWidget);
    await app.dispose(tester);
  });
}
