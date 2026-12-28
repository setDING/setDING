import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// Inserted sections have a label, selected to be replaced (#1977).
void main() {
  Future<(TestApp, TextEditingController)> open(
    WidgetTester tester,
    String text, {
    bool typingAids = true,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'editorTypingAids': typingAids},
    );
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: text)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pump();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    controller.selection = TextSelection.collapsed(offset: text.length);
    await tester.pump();
    return (app, controller);
  }

  Future<void> insert(WidgetTester tester, String section) async {
    await tester.tap(find.byKey(const ValueKey('editor-menu-sections')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(section).last);
    await tester.pumpAndSettle();
  }

  /// Types [text] over the selection, as the keyboard does.
  Future<void> type(
    WidgetTester tester,
    TextEditingController controller,
    String text,
  ) async {
    final sel = controller.selection;
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: controller.text.replaceRange(sel.start, sel.end, text),
        selection: TextSelection.collapsed(offset: sel.start + text.length),
      ),
    );
    await tester.pumpAndSettle();
  }

  String selected(TextEditingController c) => c.selection.textInside(c.text);

  for (final typingAids in [true, false]) {
    testWidgets('Enter keeps the label and goes to the text '
        '(typing aids: $typingAids)', (tester) async {
      final (app, controller) = await open(tester, '', typingAids: typingAids);
      await insert(tester, 'Verse');
      expect(selected(controller), 'Verse 1');
      expect(find.byIcon(Icons.label_outline), findsNothing);
      await type(tester, controller, '\n');
      await type(tester, controller, 'la');
      expect(
        controller.text,
        '{start_of_verse: label="Verse 1"}\nla\n{end_of_verse}\n',
      );
      await app.dispose(tester);
    });
  }

  testWidgets('Tab goes to the text too', (tester) async {
    final (app, controller) = await open(tester, '');
    await insert(tester, 'Chorus');
    expect(selected(controller), 'Chorus');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await type(tester, controller, 'la');
    expect(
      controller.text,
      '{start_of_chorus: label="Chorus"}\nla\n{end_of_chorus}\n',
    );
    await app.dispose(tester);
  });

  testWidgets('F2 and the menu select the label of the section (#1979)', (
    tester,
  ) async {
    Future<void> rename() async {
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-rename-section')));
      await tester.pumpAndSettle();
    }

    const source = '{title: T}\n{soc}\nla\n{eoc}';
    final (app, controller) = await open(tester, source);
    controller.selection = TextSelection.collapsed(
      offset: source.indexOf('la'),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    expect(selected(controller), 'Chorus');
    await type(tester, controller, 'Hook');
    await type(tester, controller, '\n');
    expect(controller.text, '{title: T}\n{soc: label="Hook"}\nla\n{eoc}');

    await rename();
    expect(selected(controller), 'Hook');

    controller.selection = const TextSelection.collapsed(offset: 0);
    await rename();
    expect(find.text('Put the cursor in a section first.'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a grid is named; typing suggests names', (tester) async {
    final (app, controller) = await open(tester, '');
    await insert(tester, 'Chord grid');
    expect(selected(controller), 'Intro');
    await type(tester, controller, 'So');
    expect(find.byIcon(Icons.label_outline), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    const start = '{start_of_grid: label="Solo"}\n';
    expect(controller.text, '$start| C . . . | G . . . |\n{end_of_grid}\n');
    expect(controller.selection.baseOffset, start.length);
    await app.dispose(tester);
  });
}
