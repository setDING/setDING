import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// *More → Renumber verses* (#1985).
void main() {
  testWidgets('numbers the verses and the sequence in one step', (
    tester,
  ) async {
    const source =
        '{x_sequence: V2, V1}\n{sov: Verse 2}\na\n{eov}\n'
        '{sov: Verse 1}\nb\n{eov}';
    const numbered =
        '{x_sequence: V1, V2}\n{sov: Verse 1}\na\n{eov}\n'
        '{sov: Verse 2}\nb\n{eov}';
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: const SongEditorScreen(initialSource: source)),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    Future<void> run() async {
      await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('editor-renumber-verses')));
      await tester.pumpAndSettle();
    }

    // The undo history takes changes within half a second as one.
    await tester.pump(const Duration(seconds: 1));
    await run();
    expect(controller.text, numbered);
    expect(find.text('Verses renumbered.'), findsOneWidget);

    await run();
    expect(controller.text, numbered);
    expect(find.text('No verses to renumber.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(controller.text, source);
    await app.dispose(tester);
  });

  // Regression test for #1985: the undo history began with the first cursor
  // in the text, so a command before it could not be undone.
  testWidgets('a command before the first tap in the text can be undone', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: const SongEditorScreen(initialSource: '{title: T}\nla')),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    await tester.tap(find.byKey(const ValueKey('editor-menu-sections')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bridge').last);
    await tester.pumpAndSettle();
    // At the end of the text, as nobody placed the cursor.
    expect(
      controller.text,
      '{title: T}\nla\n{start_of_bridge: label="Bridge"}\n\n{end_of_bridge}\n',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(controller.text, '{title: T}\nla');
    await app.dispose(tester);
  });

  testWidgets('a stored song points to the sequences of the bands', (
    tester,
  ) async {
    const source = '{sov: Verse 2}\na\n{eov}';
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final id = (await tester.runAsync(
      () => app.songs.createSong(source: source),
    ))!;
    await tester.pumpWidget(
      app.build(
        home: SongEditorScreen(songId: id, initialSource: source),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-renumber-verses')));
    await tester.pumpAndSettle();
    expect(find.textContaining('has its own song sequence'), findsOneWidget);
    await app.dispose(tester);
  });
}
