import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/editor_start.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The choices in the empty editor of a new song (#1868).
void main() {
  final start = find.byType(EditorStart);

  Future<(TestApp, TextEditingController)> open(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SongEditorScreen()),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    return (app, controller);
  }

  void clipboard(WidgetTester tester, String? text) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData' && text != null
          ? <String, Object?>{'text': text}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  testWidgets('pastes a song; undo leads back to the choice', (tester) async {
    final (app, controller) = await open(tester);
    clipboard(tester, 'Amazing Grace\n\nVerse 1\nG       C\nAmazing grace');
    expect(start, findsOneWidget);
    await tester.tap(find.text('Paste text'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      controller.text,
      '{title: Amazing Grace}\n\n{start_of_verse: label="Verse 1"}\n'
      '[G]Amazing [C]grace\n{end_of_verse}\n',
    );
    expect(start, findsNothing);
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
    expect(start, findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('an empty clipboard is explained', (tester) async {
    final (app, controller) = await open(tester);
    clipboard(tester, null);
    await tester.tap(find.text('Paste text'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The clipboard has no text'), findsOneWidget);
    expect(controller.text, isEmpty);
    await app.dispose(tester);
  });

  testWidgets('the template has the cursor in the title; leaving it '
      'untouched does not ask', (tester) async {
    final (app, controller) = await open(tester);
    await tester.tap(find.text('Start with a template'));
    await tester.pumpAndSettle();
    expect(controller.text, newSongTemplate);
    expect(controller.selection.baseOffset, '{title: '.length);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SongEditorScreen), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('typing right away works; leaving asks', (tester) async {
    final (app, controller) = await open(tester);
    // The first line and the empty place below the choices are the text.
    final field = tester.widget<TextField>(find.byType(TextField));
    for (final at in [
      tester.getTopLeft(find.byType(TextField)) + const Offset(40, 24),
      tester.getBottomLeft(find.byType(TextField)) + const Offset(40, -24),
    ]) {
      field.focusNode!.unfocus();
      await tester.pumpAndSettle();
      await tester.tapAt(at);
      await tester.pumpAndSettle();
      expect(field.focusNode!.hasFocus, isTrue);
    }
    await tester.enterText(find.byType(TextField), 'la la');
    await tester.pumpAndSettle();
    expect(start, findsNothing);
    expect(controller.text, 'la la');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await app.dispose(tester);
  });
}
