import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';
import 'package:setding/ui/widgets/key_picker.dart';

import 'test_app.dart';

/// Transposing the text of the editor (#1869).
void main() {
  const source = '{title: T}\n{key: G}\n[G]la [C]la\n[D]lo';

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
    return (app, controller);
  }

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-transpose')));
    await tester.pumpAndSettle();
  }

  final ok = find.byKey(const ValueKey('transpose-ok'));

  testWidgets('the whole song with its key, in one undo step', (tester) async {
    final (app, controller) = await open(tester, source);
    await openDialog(tester);
    expect(tester.widget<FilledButton>(ok).onPressed, isNull);
    expect(find.text('Whole song'), findsNothing);
    await tester.tap(find.byTooltip('A semitone up'));
    await tester.tap(find.byTooltip('A semitone up'));
    await tester.pumpAndSettle();
    await tester.tap(ok);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(controller.text, '{title: T}\n{key: A}\n[A]la [D]la\n[E]lo');
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(controller.text, source);
    await app.dispose(tester);
  });

  testWidgets('only the selection', (tester) async {
    final (app, controller) = await open(tester, source);
    controller.selection = TextSelection(
      baseOffset: source.indexOf('[D]'),
      extentOffset: source.length,
    );
    await openDialog(tester);
    await tester.tap(find.byTooltip('A semitone down'));
    await tester.pumpAndSettle();
    await tester.tap(ok);
    await tester.pumpAndSettle();
    expect(controller.text, '{title: T}\n{key: G}\n[G]la [C]la\n[C#]lo');
    expect(controller.selection.textInside(controller.text), '[C#]lo');
    await app.dispose(tester);
  });

  testWidgets('suggests the key of the preview, which then is the song key', (
    tester,
  ) async {
    final (app, controller) = await open(tester, source);
    KeyPicker preview() => tester.widget<KeyPicker>(
      find.byKey(const ValueKey('editor-preview-key')),
    );
    preview().onChanged(5);
    await tester.pumpAndSettle();
    await openDialog(tester);
    await tester.tap(ok);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(controller.text, contains('{key: C}\n[C]la [F]la'));
    expect(preview().transpose, 0);
    await app.dispose(tester);
  });

  testWidgets('a text without chords says so', (tester) async {
    final (app, controller) = await open(tester, '{title: T}\nla');
    await openDialog(tester);
    await tester.tap(find.byTooltip('A semitone up'));
    await tester.pumpAndSettle();
    await tester.tap(ok);
    await tester.pumpAndSettle();
    expect(find.textContaining('no chords to transpose'), findsOneWidget);
    expect(controller.text, '{title: T}\nla');
    await app.dispose(tester);
  });
}
