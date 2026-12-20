import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The editor preview shows the song in another key, without changing the
/// source (#1402).
void main() {
  const source = '''{title: T}
{key: G}
[G]Amazing [C]grace [D7]how sweet''';

  Future<(TestApp, TextEditingController)> pump(
    WidgetTester tester,
    String text, {
    bool landscape = true,
  }) async {
    useTabletSize(tester, landscape: landscape);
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

  Finder picker() => find.byKey(const ValueKey('editor-preview-key'));

  Future<void> choose(WidgetTester tester, String key) async {
    await tester.tap(picker());
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text(key).last,
        matching: find.byType(CheckedPopupMenuItem<int>),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool shows(String chord) =>
      find.text(chord, findRichText: true).evaluate().isNotEmpty;

  testWidgets('another key transposes the preview only', (tester) async {
    final (app, controller) = await pump(tester, source);
    expect(
      find.descendant(of: picker(), matching: find.text('G')),
      findsOneWidget,
    );
    expect(shows('D7'), isTrue);

    await choose(tester, 'A');
    expect(
      find.descendant(of: picker(), matching: find.text('A')),
      findsOneWidget,
    );
    // G C D7 → A D E7.
    expect(shows('E7'), isTrue);
    expect(shows('D7'), isFalse);
    expect(controller.text, source);

    // Edits stay transposed in the preview.
    controller.text = '$source [Em]';
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(shows('F#m'), isTrue);

    await choose(tester, 'G');
    expect(shows('D7'), isTrue);
    await app.dispose(tester);
  });

  testWidgets('the key stays when switching tabs', (tester) async {
    final (app, controller) = await pump(tester, source, landscape: false);
    await tester.tap(find.byKey(const ValueKey('editor-preview-toggle')));
    await tester.pumpAndSettle();
    await choose(tester, 'A');
    await tester.tap(find.byKey(const ValueKey('editor-preview-toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-preview-toggle')));
    await tester.pumpAndSettle();
    expect(shows('E7'), isTrue);
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('without a key, semitones are offered', (tester) async {
    final (app, _) = await pump(tester, '{title: T}\n[G]La');
    await choose(tester, '+2');
    expect(shows('A'), isTrue);
    await app.dispose(tester);
  });
}
