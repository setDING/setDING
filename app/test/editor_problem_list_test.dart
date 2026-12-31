import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/editor_problem_list.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The warning triangle of the editor and its list (#1879).
void main() {
  final triangle = find.descendant(
    of: find.byKey(const ValueKey('editor-problems')),
    matching: find.byType(IconButton),
  );
  final panel = find.byType(EditorProblemsPanel);

  Future<(TestApp, TextEditingController)> open(
    WidgetTester tester,
    String text,
  ) async {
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

  testWidgets('lists the problems and goes to one', (tester) async {
    useTabletSize(tester);
    const source = '{title: T}\n[G]la [AB]la\nla [C la';
    final (app, controller) = await open(tester, source);
    expect(
      find.descendant(of: triangle, matching: find.text('2')),
      findsOneWidget,
    );
    await tester.tap(triangle);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: panel, matching: find.textContaining('Line 2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: panel, matching: find.textContaining('Line 3')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('editor-problem-0')));
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(controller.selection.textInside(source), contains('AB'));
    await app.dispose(tester);
  });

  testWidgets('fixes what it can in one undo step', (tester) async {
    useTabletSize(tester);
    const source = '{title: T}\n{key: G} soft\n[G]la';
    final (app, controller) = await open(tester, source);
    await tester.tap(find.byType(TextField));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(triangle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-problems-fix')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      controller.text,
      '{title: T}\n{comment_italic: soft}\n{key: G}\n[G]la',
    );
    expect(find.text('No problems found.'), findsOneWidget);
    expect(triangle, findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('corrects a chord with (4) (#2152)', (tester) async {
    useTabletSize(tester);
    final (app, controller) = await open(tester, '{title: T}\n[F(4)]la');
    await tester.tap(triangle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-problems-fix')));
    await tester.pumpAndSettle();
    expect(controller.text, '{title: T}\n[F(add4)]la');
    await tester.pump(const Duration(seconds: 1));
    expect(triangle, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('follows the text after a pause', (tester) async {
    useTabletSize(tester);
    final (app, controller) = await open(tester, '{title: T}\n[G]la');
    expect(triangle, findsNothing);
    // Typing a chord passes through names setDING does not know.
    controller.text = '{title: T}\n[G]la [Csu]';
    await tester.pump(const Duration(milliseconds: 200));
    controller.text = '{title: T}\n[G]la [Csus4]';
    await tester.pump(const Duration(seconds: 1));
    expect(triangle, findsNothing);
    controller.text = '{title: T}\n[G]la [AB]';
    await tester.pump(const Duration(seconds: 1));
    expect(triangle, findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('on a phone, it leads from the preview to the text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (app, controller) = await open(tester, '{title: T}\n[AB]la');
    await tester.tap(find.byKey(const ValueKey('editor-preview-toggle')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.tap(triangle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-problem-0')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(controller.selection.isCollapsed, isFalse);
    await app.dispose(tester);
  });
}
