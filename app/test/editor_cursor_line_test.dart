import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/section_backgrounds.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The line of the cursor stands out in the editor (#1888).
void main() {
  Rect? painted(WidgetTester tester) =>
      (tester
                  .widget<CustomPaint>(
                    find
                        .descendant(
                          of: find.byType(SectionBackgrounds),
                          matching: find.byType(CustomPaint),
                        )
                        .first,
                  )
                  .painter!
              as SectionBackgroundPainter)
          .lastCursorLine;

  testWidgets('the whole line of the cursor, not with a selection', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final long = 'word ' * 60;
    final text = '{title: T}\nshort\n$long\n';
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: text)),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byType(TextField).first)
        .controller!;
    Future<Rect?> at(int base, [int? extent]) async {
      controller.selection = TextSelection(
        baseOffset: base,
        extentOffset: extent ?? base,
      );
      await tester.pump();
      return painted(tester);
    }

    final short = (await at(text.indexOf('short') + 2))!;
    expect(short.left, 0);
    expect(short.width, tester.getSize(find.byType(SectionBackgrounds)).width);
    // At the start and the end of the line it is the same line.
    expect(await at(text.indexOf('short')), short);
    expect(await at(text.indexOf('short') + 5), short);

    // All rows of a wrapped line, wherever the cursor is in it.
    final wrapped = (await at(text.indexOf('word')))!;
    expect(wrapped.top, greaterThanOrEqualTo(short.bottom - 1));
    expect(wrapped.height, greaterThan(short.height * 2));
    expect(await at(text.indexOf('word') + 200), wrapped);

    // The empty last line.
    final last = (await at(text.length))!;
    expect(last.height, closeTo(short.height, 1));
    expect(last.top, greaterThanOrEqualTo(wrapped.bottom - 1));

    expect(await at(0, 5), isNull);

    // Without text there is no line to mark.
    controller.value = const TextEditingValue(
      selection: TextSelection.collapsed(offset: 0),
    );
    await tester.pump();
    expect(painted(tester), isNull);
    await app.dispose(tester);
  });
}
