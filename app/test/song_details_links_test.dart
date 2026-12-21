import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The sources (`{x_link}`) of a song in the song details (#1928).
void main() {
  Future<(TestApp, TextEditingController)> openDetails(
    WidgetTester tester,
    String source,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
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

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  Future<void> confirmDetails(WidgetTester tester) async {
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the links; unchanged links are not rewritten', (
    tester,
  ) async {
    const source =
        '{title: Song}\n{x_link: youtu.be/abc | Live 2009}\n'
        '{x_link: nonsense}\n\nla\n';
    final (app, controller) = await openDetails(tester, source);
    expect(find.text('Sources'), findsOneWidget);
    expect(find.text('Live 2009'), findsOneWidget);
    expect(find.text('https://youtu.be/abc'), findsOneWidget);
    expect(find.byKey(const ValueKey('songDetail-link-1')), findsNothing);
    await confirmDetails(tester);
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('adds a link with a label', (tester) async {
    final (app, controller) = await openDetails(
      tester,
      '{title: Song}\n{key: G}\n\nla',
    );
    await tapKey(tester, 'songDetail-addLink');
    await tester.enterText(
      find.byKey(const Key('song-link-url')),
      'https://open.spotify.com/track/1',
    );
    await tester.enterText(find.byKey(const Key('song-link-label')), 'Album');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Album'), findsOneWidget);
    // Nothing is written before the details are confirmed.
    expect(controller.text, '{title: Song}\n{key: G}\n\nla');
    await confirmDetails(tester);
    expect(
      controller.text,
      '{title: Song}\n{key: G}\n'
      '{x_link: https://open.spotify.com/track/1 | Album}\n\nla',
    );
    await app.dispose(tester);
  });

  testWidgets('rejects a URL that is no web link', (tester) async {
    final (app, _) = await openDetails(tester, '{title: Song}\n\nla');
    await tapKey(tester, 'songDetail-addLink');
    await tester.enterText(find.byKey(const Key('song-link-url')), 'nonsense');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('song-link-url')), findsOneWidget);
    expect(find.byKey(const ValueKey('songDetail-link-0')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('edits and removes links', (tester) async {
    final (app, controller) = await openDetails(
      tester,
      '{title: Song}\n{x_link: https://a.com | A}\n'
      '{x_link: https://b.com | B}\n\nla',
    );
    await tapKey(tester, 'songDetail-editLink-0');
    await tester.enterText(find.byKey(const Key('song-link-label')), 'First');
    // The editor has a save button of its own.
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(AlertDialog, 'Edit link'),
        matching: find.text('Save'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);

    await tapKey(tester, 'songDetail-editLink-1');
    await tester.tap(find.byKey(const Key('delete-song-link')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('B'), findsNothing);

    await confirmDetails(tester);
    expect(
      controller.text,
      '{title: Song}\n{x_link: https://a.com | First}\n\nla',
    );
    await app.dispose(tester);
  });
}
