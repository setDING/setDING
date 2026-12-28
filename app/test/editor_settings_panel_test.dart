import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';
import 'package:setding/ui/widgets/side_panel.dart';

import 'test_app.dart';

/// The editor settings inside the editor (#1893).
void main() {
  final panel = find.byType(SidePanel);
  final sample = find.byKey(const ValueKey('editor-settings-sample'));

  Future<TestApp> open(WidgetTester tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: const SongEditorScreen(initialSource: 'la [G]la')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
    await tester.pumpAndSettle();
    final item = find.byKey(const ValueKey('editor-settings'));
    await tester.ensureVisible(item);
    await tester.tap(item);
    await tester.pumpAndSettle();
    return app;
  }

  double textSize(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).first).style!.fontSize!;

  Future<void> largest(WidgetTester tester) async {
    final slider = tester.getRect(
      find.descendant(of: panel, matching: find.byType(Slider)),
    );
    await tester.tapAt(slider.centerRight - const Offset(2, 0));
    await tester.pump();
  }

  testWidgets('a change shows in the text behind the panel at once', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await open(tester);
    expect(find.text('Editor settings'), findsOneWidget);
    expect(textSize(tester), 15);
    // The text is not covered, so it needs no sample.
    expect(sample, findsNothing);
    expect(
      tester.getRect(panel).left,
      greaterThan(tester.getRect(find.byType(TextField).first).center.dx),
    );
    await largest(tester);
    expect(panel, findsOneWidget);
    expect(textSize(tester), 32);

    // The second row of the toolbar goes at once (#1973).
    final row = find.byKey(const ValueKey('editor-command-row'));
    expect(row, findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-editor-command-row')));
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(app.prefs.getBool('editorCommandRow'), isFalse);
    expect(app.prefs.getDouble('editorFontSize'), 32);
    await app.dispose(tester);
  });

  testWidgets('on a phone a sample shows the size', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await open(tester);
    expect(tester.widget<Text>(sample).style!.fontSize, 15);
    await largest(tester);
    expect(tester.widget<Text>(sample).style!.fontSize, 32);
    await app.dispose(tester);
  });
}
