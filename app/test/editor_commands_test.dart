import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// Line and chord commands of the ChordPro editor (#361); the text
/// operations themselves are tested in the chordpro package.
/// Opens the submenu [name] of *More* in the editor toolbar.
Future<void> openMore(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('editor-menu-$name')));
  await tester.pumpAndSettle();
}

void main() {
  convertTests();

  Future<(TestApp, TextEditingController)> pumpEditor(
    WidgetTester tester,
    String source,
    TextSelection selection,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: source)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pump();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    controller.selection = selection;
    await tester.pump();
    return (app, controller);
  }

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    LogicalKeyboardKey? modifier,
    bool shift = false,
  }) async {
    if (modifier != null) await tester.sendKeyDownEvent(modifier);
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    if (modifier != null) await tester.sendKeyUpEvent(modifier);
    await tester.pump();
  }

  testWidgets('Alt+arrows move lines and chords', (tester) async {
    final (app, controller) = await pumpEditor(
      tester,
      'one\nt[C]wo\nthree',
      const TextSelection.collapsed(offset: 6),
    );
    await press(
      tester,
      LogicalKeyboardKey.arrowDown,
      modifier: LogicalKeyboardKey.altLeft,
    );
    expect(controller.text, 'one\nthree\nt[C]wo');
    await press(
      tester,
      LogicalKeyboardKey.arrowUp,
      modifier: LogicalKeyboardKey.altLeft,
    );
    await press(
      tester,
      LogicalKeyboardKey.arrowUp,
      modifier: LogicalKeyboardKey.altLeft,
    );
    expect(controller.text, 't[C]wo\none\nthree');
    expect(controller.selection, const TextSelection.collapsed(offset: 2));

    await press(
      tester,
      LogicalKeyboardKey.arrowRight,
      modifier: LogicalKeyboardKey.altLeft,
    );
    // To the end of the word, as it has one syllable (#1864).
    expect(controller.text, 'two[C]\none\nthree');
    await press(
      tester,
      LogicalKeyboardKey.arrowLeft,
      modifier: LogicalKeyboardKey.altLeft,
      shift: true,
    );
    expect(controller.text, 'tw[C]o\none\nthree');
    await press(
      tester,
      LogicalKeyboardKey.arrowLeft,
      modifier: LogicalKeyboardKey.altLeft,
    );
    expect(controller.text, '[C]two\none\nthree');
    await app.dispose(tester);
  });

  testWidgets('shortcuts duplicate, delete and comment out lines', (
    tester,
  ) async {
    final (app, controller) = await pumpEditor(
      tester,
      'a\nb',
      const TextSelection.collapsed(offset: 0),
    );
    await press(
      tester,
      LogicalKeyboardKey.keyD,
      modifier: LogicalKeyboardKey.controlLeft,
    );
    expect(controller.text, 'a\na\nb');
    await press(
      tester,
      LogicalKeyboardKey.slash,
      modifier: LogicalKeyboardKey.controlLeft,
    );
    expect(controller.text, 'a\n# a\nb');
    await press(
      tester,
      LogicalKeyboardKey.keyK,
      modifier: LogicalKeyboardKey.controlLeft,
      shift: true,
    );
    expect(controller.text, 'a\nb');
    await app.dispose(tester);
  });

  testWidgets('the More menu moves lines and chords, undo and redo', (
    tester,
  ) async {
    final (app, controller) = await pumpEditor(
      tester,
      'one\n[G]two',
      const TextSelection.collapsed(offset: 5),
    );
    IconButton undo() =>
        tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo));
    expect(undo().onPressed, isNull);
    // The undo history records the text after a short pause.
    await tester.pump(const Duration(seconds: 1));

    await openMore(tester, 'lines');
    await tester.tap(find.text('Move line up'));
    await tester.pumpAndSettle();
    expect(controller.text, '[G]two\none');
    // The menu is still open (#1973).
    await tester.tap(find.byKey(const ValueKey('editor-menu-chords')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move chord right'));
    await tester.pumpAndSettle();
    expect(controller.text, 'two[G]\none');

    // Closing it gives the text its focus back.
    final focus = tester.widget<TextField>(find.byType(TextField)).focusNode!;
    expect(focus.hasFocus, isFalse);
    await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
    await tester.pumpAndSettle();
    expect(find.text('Move chord right'), findsNothing);
    expect(focus.hasFocus, isTrue);

    // The undo history records the commands.
    await tester.pump(const Duration(seconds: 1));
    expect(undo().onPressed, isNotNull);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.undo));
    await tester.pump();
    expect(controller.text, '[G]two\none');
    await tester.tap(find.widgetWithIcon(IconButton, Icons.undo));
    await tester.pump();
    expect(controller.text, 'one\n[G]two');
    await tester.tap(find.widgetWithIcon(IconButton, Icons.redo));
    await tester.pump();
    await tester.tap(find.widgetWithIcon(IconButton, Icons.redo));
    await tester.pump();
    expect(controller.text, 'two[G]\none');
    await app.dispose(tester);
  });

  testWidgets('the second row moves chords and lines click by click (#1973)', (
    tester,
  ) async {
    final (app, controller) = await pumpEditor(
      tester,
      'one\ntwo\n[C]one two three',
      const TextSelection.collapsed(offset: 9),
    );
    Future<void> click(String command) async {
      await tester.tap(find.byKey(ValueKey('editor-command-$command')));
      await tester.pump();
    }

    await click('moveChordRight');
    final once = controller.text;
    await click('moveChordRight');
    final twice = controller.text;
    expect({'one\ntwo\n[C]one two three', once, twice}, hasLength(3));
    await click('moveChordLeft');
    expect(controller.text, once);
    await click('moveChordLeft');
    await click('moveLinesUp');
    await click('moveLinesUp');
    expect(controller.text, '[C]one two three\none\ntwo');
    await click('moveLinesDown');
    expect(controller.text, 'one\n[C]one two three\ntwo');
    await click('duplicateLines');
    expect(controller.text, 'one\n[C]one two three\n[C]one two three\ntwo');
    await click('deleteLines');
    expect(controller.text, 'one\n[C]one two three\ntwo');
    await click('toggleComment');
    expect(controller.text, contains('\n#'));
    // The keyboard goes on in the text.
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );
    await app.dispose(tester);
  });

  testWidgets('moving a chord with the cursor in it suggests no chords '
      '(#1973)', (tester) async {
    final (app, controller) = await pumpEditor(
      tester,
      '[C]one two\n[G]three',
      const TextSelection.collapsed(offset: 2),
    );
    await tester.tap(
      find.byKey(const ValueKey('editor-command-moveChordRight')),
    );
    await tester.pumpAndSettle();
    expect(controller.text, isNot(startsWith('[C]')));
    // The icon of a suggestion; the buttons have larger ones.
    final suggestion = find.byWidgetPredicate(
      (w) => w is Icon && w.icon == Icons.music_note && w.size == 16,
    );
    expect(suggestion, findsNothing);
    // Typing still suggests.
    final at = controller.selection.baseOffset;
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: controller.text.replaceRange(at, at, 'm'),
        selection: TextSelection.collapsed(offset: at + 1),
      ),
    );
    await tester.pumpAndSettle();
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: controller.text.replaceRange(at, at + 1, ''),
        selection: TextSelection.collapsed(offset: at),
      ),
    );
    await tester.pumpAndSettle();
    expect(suggestion, findsWidgets);
    await app.dispose(tester);
  });

  testWidgets('phone: the More menu stays open while moving (#1973)', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(420, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: const SongEditorScreen(initialSource: 'a\nb\nc')),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    controller.selection = const TextSelection.collapsed(offset: 5);
    await openMore(tester, 'lines');
    await tester.tap(find.text('Move line up'));
    await tester.pumpAndSettle();
    expect(controller.text, 'a\nc\nb');
    await tester.tap(find.text('Move line up'));
    await tester.pumpAndSettle();
    expect(controller.text, 'c\na\nb');
    // A command that is run once closes it.
    await tester.tap(find.text('Duplicate line'));
    await tester.pumpAndSettle();
    expect(controller.text, 'c\nc\na\nb');
    expect(find.text('Move line up'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the More menu lists all commands', (tester) async {
    final (app, controller) = await pumpEditor(
      tester,
      'a\nb',
      const TextSelection.collapsed(offset: 3),
    );
    await openMore(tester, 'chords');
    expect(find.text('Move chord left'), findsOneWidget);
    expect(find.text('Move chord right'), findsOneWidget);
    expect(find.text('One character left'), findsOneWidget);
    expect(find.text('One character right'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('editor-menu-lines')));
    await tester.pumpAndSettle();
    for (final label in [
      'Move line up',
      'Move line down',
      'Duplicate line',
      'Delete line',
      'Comment out line (#)',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    // The conversions have their own menu (#1413).
    expect(find.text('Convert chords above lyrics'), findsNothing);
    await tester.tap(find.text('Duplicate line'));
    await tester.pumpAndSettle();
    expect(controller.text, 'a\nb\nb');
    await openMore(tester, 'convert');
    for (final label in [
      'Convert chords above lyrics',
      'Convert bar lines to chord grids',
      'Split long grid rows into rows of four bars',
      'Convert comment headings to sections',
      'Translate section labels to English',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Move line up'), findsNothing);
    await app.dispose(tester);
  });
}

void convertTests() {
  testWidgets('the Convert menu converts chords above lyrics', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: const SongEditorScreen(initialSource: 'C    G\nla   la')),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    await openMore(tester, 'convert');
    await tester.tap(find.text('Convert chords above lyrics'));
    await tester.pumpAndSettle();
    expect(controller.text, '[C]la   [G]la');
    await app.dispose(tester);
  });

  testWidgets('pasting chords above lyrics offers the conversion', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: const SongEditorScreen(initialSource: '{title: T}\n')),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    controller.value = const TextEditingValue(
      text: '{title: T}\nAm      F\nHello there\n',
      selection: TextSelection.collapsed(offset: 31),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('The pasted text has chords above the lyrics.'),
      findsOneWidget,
    );
    final action = find.descendant(
      of: find.byType(SnackBar),
      matching: find.text('Convert'),
    );
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(controller.text, '{title: T}\n[Am]Hello th[F]ere\n');

    // Typing does not show the hint.
    controller.text = '${controller.text}x';
    await tester.pumpAndSettle();
    expect(action, findsNothing);
    await app.dispose(tester);
  });

  group('CCLI bar lines (#481)', () {
    const source = '{comment: Turnaround}\n[|][G] [.] [C] [.][|][D][|]\n';
    const converted =
        '{start_of_grid shape="2x4" label="Turnaround"}\n'
        '| G . C . | D . . . |\n{end_of_grid}\n';

    Future<(TestApp, TextEditingController)> pump(WidgetTester tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(
        app.build(home: const SongEditorScreen(initialSource: source)),
      );
      await tester.pumpAndSettle();
      final controller = tester
          .widget<TextField>(find.byType(TextField))
          .controller!;
      return (app, controller);
    }

    testWidgets('a hint offers the conversion', (tester) async {
      final (app, controller) = await pump(tester);
      expect(
        find.text('A block of bar lines can be shown as a chord grid.'),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('improvement-ccliGrids')),
          matching: find.widgetWithText(TextButton, 'Convert'),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.text, converted);
      expect(find.byKey(const ValueKey('improvement-ccliGrids')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('the hint can be hidden', (tester) async {
      final (app, controller) = await pump(tester);
      await tester.tap(find.byTooltip('Hide hint'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('improvement-ccliGrids')), findsNothing);
      expect(controller.text, source);
      await app.dispose(tester);
    });

    testWidgets('the Convert menu converts them', (tester) async {
      final (app, controller) = await pump(tester);
      await openMore(tester, 'convert');
      await tester.tap(find.text('Convert bar lines to chord grids'));
      await tester.pumpAndSettle();
      expect(controller.text, converted);
      await app.dispose(tester);
    });
  });

  testWidgets('the Convert menu translates German section labels', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: const SongEditorScreen(
          initialSource:
              '{start_of_verse: label="Vers 1"}\nla\n{end_of_verse}\n'
              '{c: Refrain}\nja\n',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    await openMore(tester, 'convert');
    await tester.tap(find.text('Translate section labels to English'));
    await tester.pumpAndSettle();
    expect(
      controller.text,
      '{start_of_verse: label="Verse 1"}\nla\n{end_of_verse}\n'
      '{c: Chorus}\nja\n',
    );
    await app.dispose(tester);
  });
}
