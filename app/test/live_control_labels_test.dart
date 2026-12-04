import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

/// Short labels under the controls of live mode on wide screens (#1463).
void main() {
  Future<TestApp> pumpLive(
    WidgetTester tester,
    Size size, {
    double ratio = 1,
    String language = 'en',
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': language});
    final item = (await tester.runAsync(() async {
      final id = await app.songs.createSong(
        source: '{title: X}\n{key: G}\n[G]One [C]two',
      );
      return LiveItem.song((await app.songs.getSong(id))!);
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await tester.pumpAndSettle();
    // A tap in the middle shows the control bar.
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('on a tablet in landscape every control has a label', (
    tester,
  ) async {
    final app = await pumpLive(tester, const Size(1280, 800));
    expect(tester.takeException(), isNull);
    for (final label in ['Exit', 'Set', 'Key', 'Capo', 'Font', 'More']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // The chord view toggle names the views.
    expect(
      tester
          .widget<Text>(find.byKey(const Key('live-chord-view-numerals')))
          .data,
      'Numerals',
    );
    // A label does what its button does.
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the label of the font menu opens it (#1491)', (tester) async {
    final app = await pumpLive(tester, const Size(1280, 800));
    await tester.tap(find.text('Font'));
    await tester.pumpAndSettle();
    expect(find.text('Larger text'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the label of the overflow menu opens it (#1487)', (
    tester,
  ) async {
    final app = await pumpLive(tester, const Size(1280, 800));
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Report a mistake …'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('on a phone the bar has no labels', (tester) async {
    final app = await pumpLive(tester, const Size(1080, 2340), ratio: 2.75);
    expect(tester.takeException(), isNull);
    expect(find.text('Exit'), findsNothing);
    expect(find.byTooltip('Exit live mode'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('live-chord-view-numerals')))
          .data,
      'I',
    );
    // The overflow menu is in the row above, with the extra buttons (#1487).
    expect(find.byKey(const Key('live-more')), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('without room for them the labels are left out', (tester) async {
    // Wide enough to try, but the long German labels in the test font
    // (every glyph a square), enlarged by the system text size, do not fit.
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await pumpLive(tester, const Size(1100, 800), language: 'de');
    expect(tester.takeException(), isNull);
    expect(find.text('Beenden'), findsNothing);
    expect(find.byTooltip('Live-Modus beenden'), findsOneWidget);
    await app.dispose(tester);
  });
}
