import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_preview.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The preview follows the cursor of the editor (#1861).
void main() {
  final source = [
    '{title: T}',
    for (var i = 1; i <= 60; i++) '[C]Line $i',
  ].join('\n');

  late TextEditingController controller;

  Future<void> pump(WidgetTester tester, {bool landscape = true}) async {
    useTabletSize(tester, landscape: landscape);
    final app = await TestApp.create(prefs: {'language': 'en'});
    addTearDown(() => app.dispose(tester));
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: source)),
    );
    await tester.pumpAndSettle();
    controller = tester.widget<TextField>(find.byType(TextField)).controller!;
  }

  ScrollPosition preview(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SongEditorPreview),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  Future<void> cursorAt(WidgetTester tester, String text) async {
    controller.selection = TextSelection.collapsed(
      offset: controller.text.indexOf(text),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a line out of view is scrolled into view', (tester) async {
    await pump(tester);
    expect(preview(tester).pixels, 0);
    await cursorAt(tester, 'Line 50');
    final offset = preview(tester).pixels;
    expect(offset, greaterThan(0));

    // A line next to it is visible already: the preview stays.
    await cursorAt(tester, 'Line 51');
    expect(preview(tester).pixels, offset);

    await cursorAt(tester, 'title');
    expect(preview(tester).pixels, 0);
  });

  testWidgets('typing keeps the changed line in view', (tester) async {
    await pump(tester);
    final text = '${controller.text}\n[G]New line';
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    await tester.pump(editorPreviewDelay);
    await tester.pumpAndSettle();
    expect(preview(tester).pixels, preview(tester).maxScrollExtent);
  });

  testWidgets('a tap in the preview does not move it', (tester) async {
    await pump(tester);
    await cursorAt(tester, 'Line 30');
    final offset = preview(tester).pixels;
    final box = tester.getRect(find.byType(SongEditorPreview));
    await tester.tapAt(Offset(box.left + 30, box.center.dy));
    await tester.pumpAndSettle();
    expect(preview(tester).pixels, offset);
  });

  testWidgets('on a narrow screen the preview opens at the cursor', (
    tester,
  ) async {
    await pump(tester, landscape: false);
    await cursorAt(tester, 'Line 55');
    await tester.tap(find.byKey(const ValueKey('editor-preview-toggle')));
    await tester.pumpAndSettle();
    expect(preview(tester).pixels, greaterThan(0));
  });
}
