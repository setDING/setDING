import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/chord_mode.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// Chords set, changed, moved and deleted in the preview (#1865).
void main() {
  const source =
      '{title: T}\n{key: G}\n{start_of_verse}\nwon der [C]land\n[D]so [C]la\n'
      '{end_of_verse}';

  Future<(TestApp, TextEditingController)> pump(
    WidgetTester tester, {
    String text = source,
    Map<String, Object> prefs = const {},
    bool landscape = true,
  }) async {
    useTabletSize(tester, landscape: landscape);
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: text)),
    );
    await tester.pumpAndSettle();
    if (!landscape) {
      await tester.tap(find.byKey(const ValueKey('editor-preview-toggle')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('editor-chord-mode')));
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField, skipOffstage: false))
        .controller!;
    return (app, controller);
  }

  final bar = find.byKey(const ValueKey('chord-bar'));
  Finder chip(String name) => find.byKey(ValueKey('chord-$name'));
  Finder shown(String text) => find.descendant(
    of: find.byType(ChordModeLayer),
    matching: find.textContaining(text, findRichText: true),
  );

  Future<void> tapStart(WidgetTester tester, Finder finder) async {
    final rect = tester.getRect(finder);
    await tester.tapAt(Offset(rect.left + 2, rect.center.dy));
    await tester.pumpAndSettle();
  }

  testWidgets('tap a syllable, choose, change and delete its chord', (
    tester,
  ) async {
    final (app, controller) = await pump(tester);
    // Nothing selected: the chords cannot be chosen.
    expect(find.text('Tap a syllable, a gap or a chord.'), findsOneWidget);
    expect(tester.widget<ChoiceChip>(chip('C')).onSelected, isNull);

    await tapStart(tester, shown('won'));
    expect(find.text('Choose a chord for this place'), findsOneWidget);
    await tester.tap(chip('G'));
    await tester.pumpAndSettle();
    expect(controller.text, source.replaceFirst('won', '[G]won'));
    expect(shown('G'), findsOneWidget);

    // The new chord stays selected, so it can be changed at once.
    expect(tester.widget<ChoiceChip>(chip('G')).selected, isTrue);
    await tester.tap(chip('Em'));
    await tester.pumpAndSettle();
    expect(controller.text, source.replaceFirst('won', '[Em]won'));

    await tester.tap(find.byKey(const ValueKey('chord-remove')));
    await tester.pumpAndSettle();
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('a chord in the gap between two words (#1887)', (tester) async {
    const text = '{title: T}\nGrössi dini Güeti';
    final (app, controller) = await pump(tester, text: text);
    final line = shown('Grössi dini');
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: line,
        matching: find.byType(RichText),
        matchRoot: true,
      ),
    );
    double x(int offset) => paragraph
        .localToGlobal(
          paragraph.getOffsetForCaret(TextPosition(offset: offset), Rect.zero),
        )
        .dx;
    final y = tester.getRect(line).center.dy;
    // A finger beside the gap still means it; the middle of a word does not.
    await tester.tapAt(Offset(x('Grössi dini'.length) - 4, y));
    await tester.pumpAndSettle();
    await tester.tap(chip('G'));
    await tester.pumpAndSettle();
    expect(controller.text, '{title: T}\nGrössi dini [G] Güeti');
    await tester.tap(find.byKey(const ValueKey('chord-left')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chord-left')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chord-left')));
    await tester.pumpAndSettle();
    expect(controller.text, '{title: T}\nGrössi [G] dini Güeti');
    await tester.tap(find.byKey(const ValueKey('chord-remove')));
    await tester.pumpAndSettle();
    expect(controller.text, text);
    await app.dispose(tester);
  });

  testWidgets('each change is one undo step', (tester) async {
    final (app, controller) = await pump(tester);
    await tester.pump(const Duration(seconds: 1));
    await tapStart(tester, shown('won'));
    await tester.tap(chip('G'));
    await tester.pump(const Duration(seconds: 1));
    final set = controller.text;
    await tester.tap(chip('Em'));
    await tester.pump(const Duration(seconds: 1));
    final undo = find.byKey(const ValueKey('editor-undo'));
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(controller.text, set);
    await tester.tap(undo);
    await tester.pump(const Duration(seconds: 1));
    expect(controller.text, source);
    // The place selected before belongs to another text.
    expect(find.text('Tap a syllable, a gap or a chord.'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the bar has the chords by use, then those of the key', (
    tester,
  ) async {
    final (app, _) = await pump(tester);
    final names = [
      for (final c in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)))
        (c.label as Text).data,
    ];
    expect(names, ['C', 'D', 'G', 'Am', 'Bm', 'Em', 'D7']);
    await app.dispose(tester);
  });

  testWidgets('another chord is typed, in the notation shown', (tester) async {
    final (app, controller) = await pump(tester, prefs: {'notation': 'german'});
    await tapStart(tester, shown('won'));
    await tester.tap(find.byKey(const ValueKey('chord-other')));
    await tester.pumpAndSettle();
    final input = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(input, 'xy');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('This is not a chord'), findsOneWidget);
    await tester.enterText(input, 'Hm7');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.text, contains('[Bm7]won'));
    await app.dispose(tester);
  });

  testWidgets('a chord moves by syllable and by dragging', (tester) async {
    final (app, controller) = await pump(tester);
    await tester.tapAt(tester.getCenter(shown('D')));
    await tester.pumpAndSettle();
    expect(
      find.text('Change the chord, or drag it in the preview'),
      findsOneWidget,
    );

    // With the mouse at once, onto "won" in the line above.
    final word = tester.getRect(shown('won'));
    final mouse = await tester.startGesture(
      tester.getCenter(shown('D')),
      kind: PointerDeviceKind.mouse,
    );
    await mouse.moveBy(const Offset(0, -10));
    await tester.pump();
    expect(find.byKey(const ValueKey('chord-drag')), findsOneWidget);
    await mouse.moveTo(Offset(word.left + 4, word.center.dy));
    await tester.pump();
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chord-drag')), findsNothing);
    expect(controller.text, contains('[D]won der [C]land\nso [C]la'));

    await tester.tap(find.byKey(const ValueKey('chord-right')));
    await tester.pumpAndSettle();
    // First the gap (#1887), then the next word.
    expect(controller.text, contains('won [D] der [C]land'));
    await tester.tap(find.byKey(const ValueKey('chord-right')));
    await tester.pumpAndSettle();
    expect(controller.text, contains('won [D]der [C]land'));

    // With a finger after a short press.
    final finger = await tester.startGesture(tester.getCenter(shown('D')));
    await tester.pump(const Duration(milliseconds: 300));
    await finger.moveTo(Offset(word.left + 4, word.center.dy));
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();
    expect(controller.text, contains('[D]won der [C]land'));
    await app.dispose(tester);
  });

  testWidgets('on a phone the preview edits chords too', (tester) async {
    final (app, controller) = await pump(tester, landscape: false);
    expect(bar, findsOneWidget);
    await tapStart(tester, shown('won'));
    // The preview stays open.
    expect(bar, findsOneWidget);
    await tester.tap(chip('G'));
    await tester.pumpAndSettle();
    expect(controller.text, contains('[G]won der'));
    await app.dispose(tester);
  });

  testWidgets('leaving the mode: a tap shows the source again', (tester) async {
    final (app, controller) = await pump(tester);
    await tester.tap(find.byKey(const ValueKey('chord-done')));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(find.byType(ChordModeLayer), findsNothing);
    final rect = tester.getRect(
      find.textContaining('won', findRichText: true).last,
    );
    await tester.tapAt(Offset(rect.left + 2, rect.center.dy));
    await tester.pumpAndSettle();
    expect(controller.selection.baseOffset, source.indexOf('won'));
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('the mode shows the key of the text', (tester) async {
    final (app, _) = await pump(tester);
    expect(find.byKey(const ValueKey('editor-preview-key')), findsNothing);
    await app.dispose(tester);
  });
}
