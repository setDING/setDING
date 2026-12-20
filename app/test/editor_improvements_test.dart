import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The bar above the editor's text that collects the conversions (#1863).
void main() {
  const source =
      '{title: T}\n{ccli: 123}\n\n{comment: Vers 1}\n[C]a\n\n'
      '{start_of_chorus: Refrain}\n[G]b\n{end_of_chorus}\n\n'
      '{comment: Turnaround}\n[|][G] [.] [C] [.][|][D][|]\n';
  const improved =
      '{title: T}\n{x_ccli: 123}\n\n'
      '{start_of_verse: label="Verse 1"}\n[C]a\n{end_of_verse}\n\n'
      '{start_of_chorus: label="Chorus"}\n[G]b\n{end_of_chorus}\n\n'
      '{start_of_grid shape="2x4" label="Turnaround"}\n'
      '| G . C . | D . . . |\n{end_of_grid}\n';

  final bar = find.byKey(const ValueKey('improvements'));
  Finder row(EditorImprovement improvement) =>
      find.byKey(ValueKey('improvement-${improvement.name}'));

  Future<(TestApp, TextEditingController)> pump(
    WidgetTester tester, [
    String text = source,
  ]) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: text)),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    return (app, controller);
  }

  testWidgets('several improvements are one bar, applied as one undo step', (
    tester,
  ) async {
    final (app, controller) = await pump(tester);
    expect(bar, findsOneWidget);
    expect(find.text('5 improvements possible'), findsOneWidget);
    expect(find.byTooltip('Hide hint'), findsOneWidget);

    await tester.tap(find.byType(TextField));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Apply all'));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.text, improved);
    expect(bar, findsNothing);
    expect(find.byTooltip('Hide hint'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pump();
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('the list applies and hides single ones', (tester) async {
    final (app, controller) = await pump(tester);
    for (final improvement in EditorImprovement.values) {
      expect(row(improvement), findsNothing);
    }
    await tester.tap(find.byTooltip('Show the improvements'));
    await tester.pumpAndSettle();
    expect(row(EditorImprovement.songSelectDirectives), findsOneWidget);
    expect(row(EditorImprovement.commentHeadings), findsOneWidget);
    // A line above each of the five entries separates them.
    expect(
      find.descendant(
        of: find.byType(EditorImprovementBar),
        matching: find.byType(Divider),
      ),
      findsNWidgets(5),
    );

    await tester.tap(
      find.descendant(
        of: row(EditorImprovement.songSelectDirectives),
        matching: find.text('Convert'),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.text, source.replaceFirst('{ccli', '{x_ccli'));
    expect(find.text('4 improvements possible'), findsOneWidget);

    // A hidden one is not counted and not applied with all others.
    await tester.tap(
      find.descendant(
        of: row(EditorImprovement.commentHeadings),
        matching: find.byTooltip('Hide hint'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 improvements possible'), findsOneWidget);
    await tester.tap(find.text('Apply all'));
    await tester.pumpAndSettle();
    expect(controller.text, contains('{comment: '));
    expect(controller.text, contains('label="Chorus"'));
    expect(controller.text, contains('{start_of_grid'));
    await app.dispose(tester);
  });

  testWidgets('hiding the bar hides all of them', (tester) async {
    final (app, controller) = await pump(tester);
    await tester.tap(find.byTooltip('Hide hint'));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(find.byTooltip('Hide hint'), findsNothing);
    expect(controller.text, source);
    await app.dispose(tester);
  });
}
