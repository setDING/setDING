import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';
import 'package:setding/ui/widgets/tags_field.dart';

import 'test_app.dart';

/// The tags of a song in the song details (#1550).
void main() {
  test('addTag cleans the input and takes the library spelling', () {
    expect(addTag(['Rock'], ' live ', ['Live']), ['Rock', 'Live']);
    expect(addTag(['Rock'], 'New {tag}', const []), ['Rock', 'New tag']);
    final tags = ['Rock'];
    expect(identical(addTag(tags, 'rock', const []), tags), isTrue);
    expect(identical(addTag(tags, '  ', const []), tags), isTrue);
  });

  Future<(TestApp, TextEditingController)> openDetails(
    WidgetTester tester,
    String source,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      await app.songs.createSong(source: '{title: A}\n{tag: Advent}\n');
      await app.songs.createSong(source: '{title: B}\n{tag: Rock}\n');
      await app.songs.createSong(source: '{title: C}\n{tag: Archive}\n');
    });
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: source)),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    await tester.tap(find.byKey(const ValueKey('editor-details')));
    await tester.pumpAndSettle();
    return (app, controller);
  }

  const input = ValueKey('tags-input');

  testWidgets('shows the tags; unchanged tags are not rewritten', (
    tester,
  ) async {
    const source = '{title: Song}\n{meta: tag Rock}\n\nla\n{tag: Live}\n';
    final (app, controller) = await openDetails(tester, source);
    expect(find.byKey(const ValueKey('tag-Rock')), findsOneWidget);
    expect(find.byKey(const ValueKey('tag-Live')), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('adds a suggested and a typed tag, removes one', (tester) async {
    final (app, controller) = await openDetails(
      tester,
      '{title: Song}\n{tag: Rock}\n\nla',
    );
    await tester.enterText(find.byKey(input), 'a');
    await tester.pumpAndSettle();
    // The library's tags starting with "a", not the song's own.
    expect(find.byKey(const ValueKey('tag-option-Advent')), findsOneWidget);
    expect(find.byKey(const ValueKey('tag-option-Archive')), findsOneWidget);
    expect(find.byKey(const ValueKey('tag-option-Rock')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tag-option-Archive')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tag-Archive')), findsOneWidget);

    // Enter adds what was typed, in the library's spelling.
    await tester.enterText(find.byKey(input), 'ADVENT');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tag-Advent')), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('tag-Rock')),
        matching: find.byTooltip('Remove'),
      ),
    );
    await tester.pumpAndSettle();
    // Still in the input when confirming: added too.
    await tester.enterText(find.byKey(input), 'New one');
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      controller.text,
      '{title: Song}\n{tag: Archive}\n{tag: Advent}\n{tag: New one}\n\nla',
    );
    await app.dispose(tester);
  });

  testWidgets('a comma adds the tag', (tester) async {
    final (app, _) = await openDetails(tester, '{title: Song}\n');
    await tester.enterText(find.byKey(input), 'Live,');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tag-Live')), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(input)).controller!.text, '');
    await app.dispose(tester);
  });

  // A tag the library writes differently (#1551).
  testWidgets('the hint takes over the spelling of the library', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(
      () => app.songs.createSong(source: '{title: A}\n{tag: Rock}\n'),
    );
    const source = '{title: Song}\n{tag: rock}\n{tag: New}\nla';
    await tester.pumpWidget(
      app.build(home: const SongEditorScreen(initialSource: source)),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    expect(
      find.text('The library spells these tags differently: Rock'),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('improvement-tagSpelling')),
        matching: find.widgetWithText(TextButton, 'Use'),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.text, '{title: Song}\n{tag: Rock}\n{tag: New}\nla');
    expect(find.byKey(const ValueKey('improvement-tagSpelling')), findsNothing);

    // Hiding leaves the text as it is.
    controller.text = source;
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('improvement-tagSpelling')),
        matching: find.byTooltip('Hide hint'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('improvement-tagSpelling')), findsNothing);
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('no hint for a tag only this song has', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: const SongEditorScreen(initialSource: '{title: S}\n{tag: rock}'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('improvement-tagSpelling')), findsNothing);
    await app.dispose(tester);
  });
}
