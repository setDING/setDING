import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/ui/songs/editor_toolbar.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The editor toolbar on phones: one row that scrolls sideways (#1460).
void main() {
  Future<TestApp> pumpEditor(WidgetTester tester, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: demoSongSource)),
    );
    await tester.pumpAndSettle();
    return app;
  }

  double toolbarHeight(WidgetTester tester) =>
      tester.getSize(find.byType(EditorToolbar)).height;

  testWidgets('on a phone the toolbar is one row', (tester) async {
    final app = await pumpEditor(tester, const Size(420, 900));
    expect(find.byKey(const ValueKey('editor-toolbar-row')), findsOneWidget);
    // One row of buttons, not the five wrapped rows (about 300 high).
    expect(toolbarHeight(tester), lessThan(64));

    // The editing buttons at the end are reached by scrolling sideways.
    final lines = find.byKey(const ValueKey('editor-menu-lines'));
    expect(lines, findsOneWidget);
    await tester.scrollUntilVisible(
      lines,
      200,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('editor-toolbar-row')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(lines);
    await tester.pumpAndSettle();
    expect(find.text('Duplicate line'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('on a tablet the toolbar wraps', (tester) async {
    final app = await pumpEditor(tester, const Size(1280, 800));
    expect(find.byKey(const ValueKey('editor-toolbar-row')), findsNothing);
    expect(toolbarHeight(tester), greaterThan(64));
    await app.dispose(tester);
  });
}
