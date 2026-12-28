import 'package:setding/ui/render/song_header.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/ui/songs/editor_toolbar.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';
import 'package:setding/ui/widgets/sequence_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  Future<(TestApp, TextField)> pumpEditor(
    WidgetTester tester,
    String source, {
    int? cursor,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: source)),
    );
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField));
    field.controller!.selection = TextSelection.collapsed(
      offset: cursor ?? source.length,
    );
    await tester.pump();
    return (app, field);
  }

  /// Chooses [item] in the menu with the key `editor-menu-[menu]`, through
  /// the submenu [sub] if given.
  Future<void> choose(
    WidgetTester tester,
    String menu,
    String item, {
    String? sub,
  }) async {
    await tester.tap(find.byKey(ValueKey('editor-menu-$menu')));
    await tester.pumpAndSettle();
    for (final label in [?sub, item]) {
      // Long menus scroll on a landscape tablet.
      await tester.ensureVisible(find.text(label).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }
  }

  /// Opens the sequence dialog from the song details.
  Future<void> openSequence(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('songDetail-x_sequence')));
    await tester.pumpAndSettle();
  }

  /// Takes the sequence over and confirms the song details.
  Future<void> saveSequence(WidgetTester tester) async {
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('grouped menus insert snippets on their own line', (
    tester,
  ) async {
    final (app, field) = await pumpEditor(tester, '{title: T}\nla la');
    await choose(tester, 'sections', 'Pre-chorus');
    expect(
      field.controller!.text,
      '{title: T}\nla la\n{start_of_verse: label="Pre-chorus"}\n\n{end_of_verse}\n',
    );
    // The label is selected, to type another one (#1977).
    expect(
      field.controller!.selection.textInside(field.controller!.text),
      'Pre-chorus',
    );
    await app.dispose(tester);
  });

  testWidgets('section types without an environment are labelled', (
    tester,
  ) async {
    final (app, field) = await pumpEditor(tester, '');
    await choose(tester, 'sections', 'Refrain', sub: 'More sections');
    expect(
      field.controller!.text,
      '{start_of_chorus: label="Refrain"}\n\n{end_of_chorus}\n',
    );
    field.controller!.text = '';
    await choose(tester, 'sections', 'Breakdown', sub: 'More sections');
    expect(
      field.controller!.text,
      '{start_of_verse: label="Breakdown"}\n\n{end_of_verse}\n',
    );
    final menu = EditorSnippets(lookupAppLocalizations(const Locale('en')));
    final sections = [
      for (final item in menu.sections.items.nonNulls) ...[
        item.label,
        if (item is EditorSnippetGroup)
          for (final s in item.items.nonNulls) s.label,
      ],
    ];
    expect(
      sections,
      containsAll([
        'Ending',
        'Instrumental',
        'Interlude',
        'Tag',
        'Turnaround',
        'Vamp',
        'Post-chorus',
      ]),
    );
    await app.dispose(tester);
  });

  testWidgets('a section wraps the selected lines', (tester) async {
    final (app, field) = await pumpEditor(tester, 'one\ntwo\n');
    field.controller!.selection = const TextSelection(
      baseOffset: 0,
      extentOffset: 8,
    );
    await tester.pump();
    await choose(tester, 'sections', 'Bridge');
    expect(
      field.controller!.text,
      '{start_of_bridge: label="Bridge"}\none\ntwo\n{end_of_bridge}\n',
    );
    await app.dispose(tester);
  });

  testWidgets('a section wraps the whole lines of a partial selection', (
    tester,
  ) async {
    final (app, field) = await pumpEditor(tester, 'one\ntwo\nthree');
    // From "ne" in the first line to "t" in the second.
    field.controller!.selection = const TextSelection(
      baseOffset: 1,
      extentOffset: 5,
    );
    await tester.pump();
    await choose(tester, 'sections', 'Chorus');
    expect(
      field.controller!.text,
      '{start_of_chorus: label="Chorus"}\none\ntwo\n{end_of_chorus}\nthree',
    );
    // A selection ending at the start of a line does not include it.
    field.controller!.selection = const TextSelection(
      baseOffset: 38,
      extentOffset: 42,
    );
    await tester.pump();
    expect(field.controller!.text.substring(38, 42), 'two\n');
    await choose(tester, 'sections', 'Bridge');
    expect(
      field.controller!.text,
      '{start_of_chorus: label="Chorus"}\none\n'
      '{start_of_bridge: label="Bridge"}\ntwo\n{end_of_bridge}\n'
      '{end_of_chorus}\nthree',
    );
    await app.dispose(tester);
  });

  testWidgets('every song info is edited in the song details (#1862)', (
    tester,
  ) async {
    const source = '{title: T}\n{key: G}\n[G]la';
    final (app, field) = await pumpEditor(tester, source);
    final more = find.byKey(const ValueKey('songDetail-more'));
    Finder input(String name) => find.byKey(ValueKey('songDetail-$name'));
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    // The rarely used ones are folded away.
    expect(input('composer'), findsNothing);
    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();
    const values = {
      'subtitle': 'Sub',
      'composer': 'Bach',
      'lyricist': 'Anon',
      'copyright': 'Me',
      'album': 'One',
      'year': '1999',
      'duration': '3:30',
    };
    for (final MapEntry(:key, :value) in values.entries) {
      await tester.ensureVisible(input(key));
      await tester.enterText(input(key), value);
    }
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final text = field.controller!.text;
    for (final MapEntry(:key, :value) in values.entries) {
      expect(text, contains('{$key: $value}'));
    }
    expect(text, startsWith('{title: T}'));
    expect(text, endsWith('[G]la'));

    // With one of them, they are shown at once.
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    expect(input('composer'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, text);
    await app.dispose(tester);
  });

  testWidgets('keyboard shortcuts', (tester) async {
    final (app, field) = await pumpEditor(tester, 'la');
    await tester.tap(find.byType(TextField));
    await tester.pump();
    field.controller!.selection = const TextSelection.collapsed(offset: 0);
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(field.controller!.text, '[]la');

    field.controller!.selection = const TextSelection(
      baseOffset: 2,
      extentOffset: 4,
    );
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(field.controller!.text, '[]<b>la</b>');

    field.controller!.selection = const TextSelection.collapsed(offset: 0);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(
      field.controller!.text,
      '{start_of_chorus: label="Chorus"}\n\n{end_of_chorus}\n[]<b>la</b>',
    );
    await app.dispose(tester);
  });

  testWidgets('the preview follows the text shortly after typing', (
    tester,
  ) async {
    final (app, field) = await pumpEditor(tester, '{title: Before}\n[C]la');
    String previewTitle() =>
        tester.widget<SongHeader>(find.byType(SongHeader)).title;
    expect(previewTitle(), 'Before');

    field.controller!.text = '{title: After}\n[C]la';
    await tester.pump();
    expect(previewTitle(), 'Before');
    await tester.pump(editorPreviewDelay);
    expect(previewTitle(), 'After');

    // Moving the cursor keeps the preview.
    field.controller!.selection = const TextSelection.collapsed(offset: 3);
    await tester.pump();
    expect(previewTitle(), 'After');
    await app.dispose(tester);
  });

  testWidgets('the preview is aligned to the top', (tester) async {
    final (app, _) = await pumpEditor(tester, '{title: Short}\n[C]la');
    final header = tester.getTopLeft(find.byType(SongHeader));
    expect(header.dy, lessThan(150));
    await app.dispose(tester);
  });

  testWidgets('song sequence dialog suggests the parts in order (#1448)', (
    tester,
  ) async {
    const source =
        '{title: T}\n{sov}\na\n{eov}\n{soc}\nc\n{eoc}\n{sov}\nb\n{eov}\n'
        '{chorus}';
    final (app, field) = await pumpEditor(tester, source, cursor: 0);
    await openSequence(tester);
    final suggestion = find.byKey(const ValueKey('sequence-suggestion'));
    expect(suggestion, findsOneWidget);
    // Cancel writes nothing.
    // The sequence, then the song details.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
    }
    expect(field.controller!.text, source);

    await openSequence(tester);
    await tester.tap(find.byKey(const ValueKey('sequence-suggestion-use')));
    await tester.pump();
    // Taken over as entries that can still be changed.
    expect(suggestion, findsNothing);
    expect(find.byKey(const ValueKey('sequence-entry')), findsNWidgets(4));
    await saveSequence(tester);
    expect(
      field.controller!.text,
      source.replaceFirst(
        '{title: T}\n',
        '{title: T}\n{x_sequence: V1, C, V2, C}\n',
      ),
    );

    // With a sequence there is no suggestion.
    await openSequence(tester);
    expect(suggestion, findsNothing);
    // The sequence, then the song details.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
    }
    await app.dispose(tester);
  });

  testWidgets('song sequence is built from the parts of the song', (
    tester,
  ) async {
    const source =
        '{title: T}\n{sov}\na\n{eov}\n{start_of_verse: Pre-Chorus}\nb\n'
        '{eov}\n{soc}\nc\n{eoc}';
    final (app, field) = await pumpEditor(tester, source, cursor: 0);
    await openSequence(tester);
    await tester.tap(find.byKey(const ValueKey('sequence-part-V')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sequence-part-PreC')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sequence-part-C')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sequence-part-C')));
    await tester.pump();
    await saveSequence(tester);
    expect(
      field.controller!.text,
      source.replaceFirst(
        '{title: T}\n',
        '{title: T}\n{x_sequence: V, PreC, C x2}\n',
      ),
    );

    // Editing again replaces the directive; clearing removes it.
    await openSequence(tester);
    expect(find.byKey(const ValueKey('sequence-entry')), findsNWidgets(3));
    await tester.tap(find.text('Clear'));
    await tester.pump();
    await saveSequence(tester);
    expect(field.controller!.text, source);
    await app.dispose(tester);
  });

  testWidgets('the delete x of a repeated sequence entry removes one repeat '
      '(#1908)', (tester) async {
    const source =
        '{title: T}\n{x_sequence: V, C x3}\n{sov}\na\n{eov}\n'
        '{soc}\nc\n{eoc}';
    final (app, field) = await pumpEditor(tester, source, cursor: 0);
    await openSequence(tester);
    Future<void> deleteChorus() async {
      final chorus = find.byKey(const ValueKey('sequence-entry')).last;
      await tester.tap(
        find.descendant(of: chorus, matching: find.byIcon(Icons.close)),
      );
      await tester.pump();
    }

    await deleteChorus();
    expect(find.byKey(const ValueKey('sequence-entry')), findsNWidgets(2));
    await deleteChorus();
    expect(find.byKey(const ValueKey('sequence-entry')), findsNWidgets(2));
    await saveSequence(tester);
    expect(field.controller!.text, source.replaceFirst('C x3', 'C'));
    // Without repeat, the entry itself goes.
    await openSequence(tester);
    await deleteChorus();
    expect(find.byKey(const ValueKey('sequence-entry')), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('song sequence entries are moved by drag and drop', (
    tester,
  ) async {
    const source =
        '{title: T}\n{x_sequence: V, PC, C}\n{sov}\na\n{eov}\n'
        '{start_of_verse: Pre-Chorus}\nb\n{eov}\n{soc}\nc\n{eoc}\n'
        '{sob}\nd\n{eob}';
    final (app, field) = await pumpEditor(tester, source, cursor: 0);
    await openSequence(tester);
    final entries = find.byKey(const ValueKey('sequence-entry'));
    expect(entries, findsNWidgets(3));
    expect(
      find.text('Long-press a part to move it to another position.'),
      findsOneWidget,
    );

    // Long-presses [from] and drops it on [to].
    Future<void> drag(Finder from, Finder to) async {
      final gesture = await tester.startGesture(tester.getCenter(from));
      await tester.pump(sequenceDragDelay + const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(5, 5));
      await tester.pump();
      await gesture.moveTo(tester.getCenter(to));
      await tester.pump();
      expect(find.byKey(const ValueKey('sequence-drop-marker')), findsWidgets);
      await gesture.up();
      await tester.pump();
    }

    // Move C in front of V: C, V, PC.
    await drag(entries.at(2), entries.at(0));
    // Insert the bridge from the parts in front of PC: C, V, B, PC.
    await drag(find.byKey(const ValueKey('sequence-part-B')), entries.at(2));
    // Move C onto PC, i.e. to the end: V, B, PC, C.
    await drag(entries.at(0), entries.at(3));
    // A tap still appends.
    await tester.tap(find.byKey(const ValueKey('sequence-part-V')));
    await tester.pump();
    await saveSequence(tester);
    expect(
      field.controller!.text,
      source.replaceFirst('V, PC, C', 'V, B, PC, C, V'),
    );
    await app.dispose(tester);
  });

  testWidgets('equal parts next to each other merge into a repeat (#1916)', (
    tester,
  ) async {
    const source =
        '{title: T}\n{x_sequence: V, C, V, B}\n{sov}\na\n{eov}\n'
        '{soc}\nc\n{eoc}\n{sob}\nd\n{eob}';
    final (app, field) = await pumpEditor(tester, source, cursor: 0);
    await openSequence(tester);
    final entries = find.byKey(const ValueKey('sequence-entry'));

    Future<void> drag(Finder from, Finder to) async {
      final gesture = await tester.startGesture(tester.getCenter(from));
      await tester.pump(sequenceDragDelay + const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(5, 5));
      await tester.pump();
      await gesture.moveTo(tester.getCenter(to));
      await tester.pump();
      await gesture.up();
      await tester.pump();
    }

    // Deleting the part between two verses merges them: V x2, B.
    await tester.tap(
      find.descendant(of: entries.at(1), matching: find.byIcon(Icons.close)),
    );
    await tester.pump();
    expect(entries, findsNWidgets(2));
    // A verse dragged in next to them adds a repeat: V x3, B.
    await drag(find.byKey(const ValueKey('sequence-part-V')), entries.at(1));
    expect(entries, findsNWidgets(2));
    // Tapping appends: V x3, B, C, V.
    for (final code in ['C', 'V']) {
      await tester.tap(find.byKey(ValueKey('sequence-part-$code')));
      await tester.pump();
    }
    expect(entries, findsNWidgets(4));
    // Moving the last verse next to the others merges it: V x4, B, C.
    await drag(entries.at(3), entries.at(1));
    expect(entries, findsNWidgets(3));
    await saveSequence(tester);
    expect(
      field.controller!.text,
      source.replaceFirst('V, C, V, B', 'V x4, B, C'),
    );
    await app.dispose(tester);
  });

  testWidgets('equal parts typed as text stay as typed (#1916)', (
    tester,
  ) async {
    const source = '{title: T}\n{x_sequence: V, V, C}\n{sov}\na\n{eov}';
    final (app, field) = await pumpEditor(tester, source, cursor: 0);
    await openSequence(tester);
    expect(find.byKey(const ValueKey('sequence-entry')), findsNWidgets(3));
    await saveSequence(tester);
    expect(field.controller!.text, source);
    await app.dispose(tester);
  });

  // #1026: chips start dragging after 250 ms instead of the default 500 ms.
  testWidgets('sequence chips start dragging after 250 ms', (tester) async {
    const source = '{title: T}\n{x_sequence: V}\n{sov}\na\n{eov}';
    final (app, _) = await pumpEditor(tester, source, cursor: 0);
    await openSequence(tester);
    expect(sequenceDragDelay, const Duration(milliseconds: 250));
    // The raised chip that follows the pointer while dragging.
    final feedback = find.byWidgetPredicate(
      (widget) => widget is Chip && widget.elevation == 4,
    );
    for (final chip in [
      find.byKey(const ValueKey('sequence-part-V')),
      find.byKey(const ValueKey('sequence-entry')),
    ]) {
      final gesture = await tester.startGesture(tester.getCenter(chip));
      await tester.pump(const Duration(milliseconds: 200));
      // Not yet dragging: no chip follows the pointer.
      expect(feedback, findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(feedback, findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
    }
    await app.dispose(tester);
  });

  testWidgets('parts dropped on the free space of the sequence are appended', (
    tester,
  ) async {
    const source = '{title: T}\n{sov}\na\n{eov}\n{soc}\nc\n{eoc}';
    final (app, field) = await pumpEditor(tester, source, cursor: 0);
    await openSequence(tester);
    final area = find.byKey(const ValueKey('sequence-drop-area'));
    for (final code in ['C', 'V']) {
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(ValueKey('sequence-part-$code'))),
      );
      await tester.pump(sequenceDragDelay + const Duration(milliseconds: 50));
      await gesture.moveTo(tester.getBottomRight(area) - const Offset(8, 8));
      await tester.pump();
      await gesture.up();
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('sequence-entry')), findsNWidgets(2));
    await saveSequence(tester);
    expect(
      field.controller!.text,
      source.replaceFirst('{title: T}\n', '{title: T}\n{x_sequence: C, V}\n'),
    );
    await app.dispose(tester);
  });

  Future<void> pick(WidgetTester tester, String field, String item) async {
    await tester.tap(find.byKey(ValueKey('songDetail-$field')));
    await tester.pumpAndSettle();
    // The menu scrolls when it has more items than fit.
    await tester.scrollUntilVisible(
      find.text(item),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  testWidgets('song details edit the metadata in a form', (tester) async {
    const source = '{t: Old}\n{key: G}\n{capo: 2}\n\n[G]la';
    final (app, field) = await pumpEditor(tester, source);
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();

    Finder input(String name) => find.byKey(ValueKey('songDetail-$name'));
    expect(
      tester.widget<TextFormField>(input('title')).controller!.text,
      'Old',
    );
    // Key and capo are dropdowns showing the current values.
    expect(
      find.descendant(of: input('key'), matching: find.text('G')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: input('capo'), matching: find.text('Capo: 2 (A)')),
      findsOneWidget,
    );

    await tester.enterText(input('title'), 'New');
    await pick(tester, 'key', 'Bb');
    await pick(tester, 'capo', 'No capo');
    await tester.enterText(input('tempo'), '9a0');
    await tester.enterText(input('time'), '6/8');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      field.controller!.text,
      '{t: New}\n{key: Bb}\n{tempo: 90}\n{time: 6/8}\n\n[G]la',
    );
    // The preview follows.
    await tester.pump(editorPreviewDelay);
    expect(find.text('New'), findsWidgets);
    await app.dispose(tester);
  });

  testWidgets('song details add key and capo, cancel changes nothing', (
    tester,
  ) async {
    const source = '{title: T}\nla';
    final (app, field) = await pumpEditor(tester, source);
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    await pick(tester, 'key', 'F#m');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, source);

    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    await pick(tester, 'key', 'F#m');
    await pick(tester, 'capo', 'Capo: 3 (Am)');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, '{title: T}\n{key: F#m}\n{capo: 3}\nla');
    await app.dispose(tester);
  });

  testWidgets('song details suggest a key from the chords (#919)', (
    tester,
  ) async {
    const source = '{title: T}\n[Am]La [F]la [C]la [G]la [Am]la';
    final (app, field) = await pumpEditor(tester, source);
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    expect(find.text('Suggested from the chords:'), findsOneWidget);
    // The best key and the relative major, nothing written yet.
    final am = find.byKey(const ValueKey('songDetail-keyGuess-Am'));
    expect(am, findsOneWidget);
    expect(find.byKey(const ValueKey('songDetail-keyGuess-C')), findsOneWidget);
    expect(field.controller!.text, source);

    await tester.tap(am);
    await tester.pumpAndSettle();
    // The key field shows it and the suggestion is gone.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('songDetail-key')),
        matching: find.text('Am'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('songDetail-keyGuess')), findsNothing);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      field.controller!.text,
      '{title: T}\n{key: Am}\n[Am]La [F]la [C]la [G]la [Am]la',
    );
    await app.dispose(tester);
  });

  testWidgets(
    'song details suggest no key when there is one or too few chords',
    (tester) async {
      for (final source in [
        '{title: T}\n{key: G}\n[G]La [C]la [D]la',
        '{title: T}\n[G]La [D]la',
      ]) {
        final (app, _) = await pumpEditor(tester, source);
        await tester.tap(find.byKey(const ValueKey('editor-details')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('songDetail-keyGuess')), findsNothing);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await app.dispose(tester);
      }
    },
  );

  testWidgets('song details suggest a sequence from the parts (#1445)', (
    tester,
  ) async {
    const source =
        '{title: T}\n{sov}\na\n{eov}\n{soc}\nc\n{eoc}\n'
        '{sov}\nb\n{eov}\n{chorus}';
    final (app, field) = await pumpEditor(tester, source);
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    final suggestion = find.byKey(const ValueKey('songDetail-sequenceGuess'));
    expect(suggestion, findsOneWidget);
    expect(find.text("Suggested from the song's parts:"), findsOneWidget);
    // Shown, not written: Cancel leaves the source as it is.
    await tester.tap(
      find.byKey(const ValueKey('songDetail-sequenceGuess-use')),
    );
    await tester.pumpAndSettle();
    expect(suggestion, findsNothing);
    final sequence = find.byKey(const ValueKey('songDetail-x_sequence'));
    expect(
      find.descendant(of: sequence, matching: find.byType(SongSequenceView)),
      findsOneWidget,
    );
    expect(field.controller!.text, source);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, source);

    // Picked and confirmed, it becomes the song's sequence.
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('songDetail-sequenceGuess-use')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      field.controller!.text,
      source.replaceFirst(
        '{title: T}\n',
        '{title: T}\n{x_sequence: V1, C, V2, C}\n',
      ),
    );
    await app.dispose(tester);
  });

  testWidgets(
    'song details suggest no sequence when there is one or too few parts',
    (tester) async {
      for (final source in [
        '{title: T}\n{x_sequence: C}\n{sov}\na\n{eov}\n{soc}\nc\n{eoc}',
        '{title: T}\n{sov}\na\n{eov}',
      ]) {
        final (app, _) = await pumpEditor(tester, source);
        await tester.tap(find.byKey(const ValueKey('editor-details')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('songDetail-sequenceGuess')),
          findsNothing,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await app.dispose(tester);
      }
    },
  );

  testWidgets('song details edit the sequence in the dialog of the sets', (
    tester,
  ) async {
    const source = '{title: T}\n{sov}\na\n{eov}\n{soc}\nc\n{eoc}';
    final (app, field) = await pumpEditor(tester, source);
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    final sequence = find.byKey(const ValueKey('songDetail-x_sequence'));
    expect(
      find.descendant(of: sequence, matching: find.text('No sequence')),
      findsOneWidget,
    );

    await tester.tap(sequence);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sequence-part-V')));
    await tester.tap(find.byKey(const ValueKey('sequence-part-C')));
    await tester.tap(find.byKey(const ValueKey('sequence-part-C')));
    await tester.pump();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    // The form shows the new sequence; the source changes only on OK.
    expect(
      find.descendant(of: sequence, matching: find.byType(SongSequenceView)),
      findsOneWidget,
    );
    expect(field.controller!.text, source);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      field.controller!.text,
      source.replaceFirst(
        '{title: T}\n',
        '{title: T}\n{x_sequence: V, C x2}\n',
      ),
    );

    // Clearing the sequence removes the directive.
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    await tester.tap(sequence);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sequence-entry')), findsNWidgets(2));
    await tester.tap(find.text('Clear'));
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(field.controller!.text, source);
    await app.dispose(tester);
  });
}
