import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// Taking the chords of a section over to others in the editor (#1866).
void main() {
  const source =
      '{title: T}\n{start_of_verse: label="Verse 1"}\n[G]One [C]two\n'
      '{end_of_verse}\n{start_of_verse: label="Verse 2"}\nfive six\n'
      '{end_of_verse}\n{start_of_chorus}\n[D]sing it\n{end_of_chorus}';
  const copied =
      '{title: T}\n{start_of_verse: label="Verse 1"}\n[G]One [C]two\n'
      '{end_of_verse}\n{start_of_verse: label="Verse 2"}\n[G]five [C]six\n'
      '{end_of_verse}\n{start_of_chorus}\n[D]sing it\n{end_of_chorus}';

  Future<(TestApp, TextEditingController)> open(
    WidgetTester tester,
    String text,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: text)),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    await tester.tap(find.byType(TextField));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-copy-chords')));
    await tester.pumpAndSettle();
    return (app, controller);
  }

  final ok = find.byKey(const ValueKey('copy-chords-ok'));

  testWidgets('suggests the verse without chords, one undo step', (
    tester,
  ) async {
    final (app, controller) = await open(tester, source);
    expect(find.text('Verse 2'), findsWidgets);
    expect(find.textContaining('They are replaced'), findsNothing);
    await tester.tap(ok);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(controller.text, copied);
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('says that it replaces chords; without a target no button', (
    tester,
  ) async {
    final (app, controller) = await open(tester, copied);
    // Every section has chords: nothing is suggested.
    expect(tester.widget<FilledButton>(ok).onPressed, isNull);
    await tester.tap(
      find.descendant(
        of: find.byType(CheckboxListTile),
        matching: find.text('Verse 2'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('They are replaced'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Replace'), findsOneWidget);
    await tester.tap(ok);
    await tester.pumpAndSettle();
    expect(controller.text, contains('[D]five six'));
    await app.dispose(tester);
  });

  testWidgets('a song with one section gets an explanation', (tester) async {
    final (app, _) = await open(tester, '{title: T}\n{sov}\n[C]la\n{eov}');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('two sections with lyrics'), findsOneWidget);
    await app.dispose(tester);
  });
}
