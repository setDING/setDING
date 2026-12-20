import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/editor_outline_panel.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The outline of the editor and the numbers of new verses (#1867).
void main() {
  const source =
      '{title: T}\n\n{start_of_verse: label="Verse 1"}\none\n{end_of_verse}\n\n'
      '{start_of_chorus}\nsing\n{end_of_chorus}\n\n{chorus}';

  Future<(TestApp, TextEditingController)> open(
    WidgetTester tester,
    String text, {
    bool outline = true,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: text)),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    if (outline) {
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-outline')));
      await tester.pumpAndSettle();
    }
    return (app, controller);
  }

  final panel = find.byType(EditorOutlinePanel);
  Finder inPanel(String text) =>
      find.descendant(of: panel, matching: find.text(text));

  testWidgets('lists the sections; a tap goes to one', (tester) async {
    final (app, controller) = await open(tester, source);
    expect(inPanel('Verse 1'), findsOneWidget);
    expect(inPanel('one'), findsOneWidget);
    expect(inPanel('Chorus'), findsOneWidget);
    expect(inPanel('Repeat chorus'), findsOneWidget);
    await tester.tap(inPanel('Chorus'));
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(
      controller.selection.baseOffset,
      source.indexOf('{start_of_chorus}'),
    );
    await app.dispose(tester);
  });

  testWidgets('moves a section by its handle and duplicates it', (
    tester,
  ) async {
    final (app, controller) = await open(tester, source);
    final handle = find.descendant(
      of: find.byKey(const ValueKey('outline-0')),
      matching: find.byIcon(Icons.drag_handle),
    );
    final height = tester
        .getSize(find.byKey(const ValueKey('outline-0')))
        .height;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(Offset(0, height / 2));
    await tester.pump();
    await gesture.moveBy(Offset(0, height / 2 + 8));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      controller.text,
      '{title: T}\n\n{start_of_chorus}\nsing\n{end_of_chorus}\n\n'
      '{start_of_verse: label="Verse 1"}\none\n{end_of_verse}\n\n{chorus}',
    );

    // The panel stays open and shows the new order.
    await tester.tap(find.byKey(const ValueKey('outline-duplicate-1')));
    await tester.pumpAndSettle();
    expect(inPanel('Verse 2'), findsOneWidget);
    expect(controller.text, contains('label="Verse 2"}\none\n'));
    await app.dispose(tester);
  });

  testWidgets('a song without sections says so', (tester) async {
    final (app, _) = await open(tester, 'la la');
    expect(find.textContaining('has no sections yet'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('an inserted verse continues the numbers', (tester) async {
    final (app, controller) = await open(tester, source, outline: false);
    controller.selection = TextSelection.collapsed(offset: source.length);
    await tester.tap(find.byKey(const ValueKey('editor-menu-sections')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verse').last);
    await tester.pumpAndSettle();
    expect(
      controller.text,
      endsWith(
        '{chorus}\n{start_of_verse: label="Verse 2"}\n\n{end_of_verse}\n',
      ),
    );
    await app.dispose(tester);
  });
}
