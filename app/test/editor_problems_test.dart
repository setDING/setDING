import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/app.dart';
import 'package:setding/ui/songs/chordpro_editing_controller.dart';
import 'package:setding/ui/songs/editor_problems.dart';
import 'package:setding/ui/songs/line_number_gutter.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// Problems marked and explained in the editor text (#1854).
void main() {
  const source = '{title: T}\n{key: Ab}\n[Ab]la [AB]li [Db]lo [Eb]lu [Ab]le\n';

  Future<(TestApp, ChordProEditingController)> pumpEditor(
    WidgetTester tester,
    String source, {
    Brightness brightness = Brightness.light,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: Theme(
          data: SetdingApp.theme(brightness),
          child: SongEditorScreen(initialSource: source),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final controller =
        tester.widget<TextField>(find.byType(TextField)).controller!
            as ChordProEditingController;
    return (app, controller);
  }

  /// The middle of the first [part] in the editor, in global coordinates.
  Offset centreOf(WidgetTester tester, String part) {
    final editable = findRenderEditable(
      tester.widget<LineNumberGutter>(find.byType(LineNumberGutter)).fieldKey,
    )!;
    final at = editable.plainText.indexOf(part);
    final box = editable
        .getBoxesForSelection(
          TextSelection(baseOffset: at, extentOffset: at + part.length),
        )
        .first;
    return editable.localToGlobal(box.toRect().center);
  }

  TextStyle? styleOf(WidgetTester tester, String part) {
    TextStyle? style;
    tester
        .state<EditableTextState>(find.byType(EditableText))
        .renderEditable
        .text!
        .visitChildren((child) {
          if (child is TextSpan && child.text == part) style = child.style;
          return style == null;
        });
    return style;
  }

  final explanation = find.textContaining(
    'setDING does not understand the chord [AB]',
  );

  testWidgets('an unknown chord stands out in both themes', (tester) async {
    for (final brightness in Brightness.values) {
      final (app, _) = await pumpEditor(tester, source, brightness: brightness);
      final scheme = SetdingApp.theme(brightness).colorScheme;
      final style = styleOf(tester, '[AB]')!;
      expect(style.backgroundColor, scheme.errorContainer);
      expect(style.color, scheme.onErrorContainer);
      expect(style.decorationStyle, TextDecorationStyle.wavy);
      expect(styleOf(tester, '[Db]')!.backgroundColor, isNull);
      await app.dispose(tester);
    }
  });

  testWidgets('directives with a problem are underlined', (tester) async {
    const source = '{key: Xyz}\n[G]la\n{start_of_abc}\nX:1\n';
    final (app, _) = await pumpEditor(tester, source);
    for (final part in ['{key: ', '{start_of_abc']) {
      TextStyle? found;
      tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable
          .text!
          .visitChildren((child) {
            if (child is TextSpan &&
                child.text != null &&
                child.text!.startsWith(part.trim())) {
              found = child.style;
            }
            return found == null;
          });
      expect(found?.decorationStyle, TextDecorationStyle.wavy, reason: part);
    }
    await app.dispose(tester);
  });

  testWidgets('hovering a marked chord explains it', (tester) async {
    final (app, _) = await pumpEditor(tester, source);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    Future<void> hover(Offset at) async {
      await tester.sendEventToBinding(mouse.hover(at));
      await tester.pump();
      await tester.pump(EditorProblemHover.delay);
      await tester.pump();
    }

    await hover(centreOf(tester, '[Db]'));
    expect(explanation, findsNothing);

    final chord = centreOf(tester, '[AB]');
    await hover(chord);
    expect(explanation, findsOneWidget);
    // Below the chord, so it stays readable.
    expect(tester.getTopLeft(explanation).dy, greaterThan(chord.dy));

    await hover(centreOf(tester, '[Db]'));
    expect(explanation, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the explanation goes when the chord is corrected', (
    tester,
  ) async {
    final (app, controller) = await pumpEditor(tester, source);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(centreOf(tester, '[AB]')));
    await tester.pump(EditorProblemHover.delay);
    await tester.pump();
    expect(explanation, findsOneWidget);
    controller.text = source.replaceFirst('[AB]', '[Ab]');
    await tester.pumpAndSettle();
    expect(find.textContaining('does not understand'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('tapping a marked chord explains it below the text', (
    tester,
  ) async {
    final (app, controller) = await pumpEditor(tester, source);
    expect(explanation, findsNothing);
    await tester.tapAt(centreOf(tester, '[AB]'));
    await tester.pump(EditorProblemLine.delay);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(EditorProblemLine),
        matching: explanation,
      ),
      findsOneWidget,
    );

    controller.selection = const TextSelection.collapsed(offset: 0);
    await tester.pump(EditorProblemLine.delay);
    await tester.pumpAndSettle();
    expect(explanation, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('a chord being typed is not explained at once', (tester) async {
    final (app, controller) = await pumpEditor(tester, '[C]la ');
    controller.value = const TextEditingValue(
      text: '[C]la [Csu]',
      selection: TextSelection.collapsed(offset: 10),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('does not understand'), findsNothing);
    controller.value = const TextEditingValue(
      text: '[C]la [Csus4]',
      selection: TextSelection.collapsed(offset: 12),
    );
    await tester.pump(EditorProblemLine.delay);
    await tester.pumpAndSettle();
    expect(find.textContaining('does not understand'), findsNothing);
    await app.dispose(tester);
  });
}
