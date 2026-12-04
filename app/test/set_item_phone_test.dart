import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/sets/set_screen.dart';

import 'test_app.dart';

/// Set items on a phone: the title gets the width, a long press drags the
/// row instead of a handle (#1461).
void main() {
  Future<(TestApp, String)> pumpSet(WidgetTester tester, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final setId = (await tester.runAsync(() async {
      final a = await app.songs.createSong(
        source:
            '{title: Late Train Home}\n{artist: setDING Example}\n'
            '{key: G}\n[G]La',
      );
      final b = await app.songs.createSong(
        source: '{title: Blue Monday Groove}\n{key: Bb}\n[Bb]La',
      );
      final id = await app.sets.createSet(name: 'Summer Festival');
      await app.sets.addSongs(id, [a, b]);
      return id;
    }))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: setId)));
    await tester.pumpAndSettle();
    return (app, setId);
  }

  /// The width the title gets: the test font's glyphs are squares as wide
  /// as the font size, so a wrapping title takes all of it.
  double titleWidth(WidgetTester tester) =>
      tester.getSize(find.text('Late Train Home')).width;

  testWidgets('on a phone the title fits on one line', (tester) async {
    final (app, _) = await pumpSet(tester, const Size(420, 900));
    expect(find.byIcon(Icons.drag_handle), findsNothing);
    // The controls at the end took 208 of 420, leaving the title about
    // 116, so it wrapped word by word.
    expect(titleWidth(tester), greaterThan(200));
    await app.dispose(tester);
  });

  testWidgets('on a phone a long press drags the row', (tester) async {
    final (app, setId) = await pumpSet(tester, const Size(420, 900));
    final from = tester.getCenter(find.text('Late Train Home'));
    final gesture = await tester.startGesture(from);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 15));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final titles = await tester.runAsync(
      () async => [
        for (final v in await app.sets.getItems(setId)) v.song!.title,
      ],
    );
    expect(titles, ['Blue Monday Groove', 'Late Train Home']);
    await app.dispose(tester);
  });

  testWidgets('on a tablet the rows keep their drag handles', (tester) async {
    final (app, _) = await pumpSet(tester, const Size(1280, 800));
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(2));
    await app.dispose(tester);
  });
}
