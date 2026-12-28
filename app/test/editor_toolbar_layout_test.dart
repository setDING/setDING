import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/ui/songs/editor_toolbar.dart';
import 'package:setding/ui/songs/song_editor_preview.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The main row of the editor toolbar holds every button at every width
/// (#1862), from tablets on a second one has the commands (#1973), and the
/// eye shows or hides the preview.
void main() {
  Future<TestApp> pumpEditor(
    WidgetTester tester,
    Size size, {
    Map<String, Object> prefs = const {},
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: demoSongSource)),
    );
    await tester.pumpAndSettle();
    return app;
  }

  double toolbarHeight(WidgetTester tester) =>
      tester.getSize(find.byType(EditorToolbar)).height;

  final commandRow = find.byKey(const ValueKey('editor-command-row'));
  final toggle = find.byKey(const ValueKey('editor-preview-toggle'));

  for (final width in [360.0, 420.0, 800.0, 960.0, 1280.0, 1600.0]) {
    testWidgets('every button fits at $width', (tester) async {
      final app = await pumpEditor(tester, Size(width, 900));
      // Phones keep one row (#1973).
      expect(commandRow, width < 600 ? findsNothing : findsOneWidget);
      expect(toolbarHeight(tester), lessThan(width < 600 ? 64 : 104));
      for (final key in [
        'editor-undo',
        'editor-redo',
        'editor-chord',
        'editor-menu-sections',
        'editor-menu-insert',
        'editor-search-button',
        'editor-menu-more',
        'editor-preview-toggle',
      ]) {
        final rect = tester.getRect(find.byKey(ValueKey(key)));
        expect(rect.left, greaterThanOrEqualTo(0), reason: key);
        expect(rect.right, lessThanOrEqualTo(width), reason: key);
      }
      // The song details have a button or are in More.
      final details = find.byKey(const ValueKey('editor-details'));
      if (details.evaluate().isEmpty) {
        await tester.tap(find.byKey(const ValueKey('editor-menu-more')));
        await tester.pumpAndSettle();
      }
      await tester.tap(details);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await app.dispose(tester);
    });
  }

  testWidgets('no second row on a phone in landscape', (tester) async {
    final app = await pumpEditor(tester, const Size(850, 400));
    expect(commandRow, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('no second row when it is switched off', (tester) async {
    final app = await pumpEditor(
      tester,
      const Size(1280, 800),
      prefs: {'editorCommandRow': false},
    );
    expect(commandRow, findsNothing);
    expect(toolbarHeight(tester), lessThan(64));
    await app.dispose(tester);
  });

  testWidgets('no second row while only the preview is shown', (tester) async {
    final app = await pumpEditor(tester, const Size(800, 1000));
    expect(commandRow, findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(commandRow, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('large text does not overflow the row', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await pumpEditor(tester, const Size(1280, 800));
    expect(tester.takeException(), isNull);
    await app.dispose(tester);
  });

  testWidgets('wide: the preview is hidden and stays hidden', (tester) async {
    final app = await pumpEditor(tester, const Size(1280, 800));
    expect(find.byType(SongEditorPreview), findsOneWidget);
    final before = tester.getSize(find.byType(TextField)).width;
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(SongEditorPreview), findsNothing);
    expect(
      tester.getSize(find.byType(TextField)).width,
      greaterThan(before * 1.8),
    );

    // Opened again, the editor remembers it.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: demoSongSource)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SongEditorPreview), findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(SongEditorPreview), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('phone: the preview replaces the text, which keeps its undo '
      'history', (tester) async {
    final app = await pumpEditor(tester, const Size(420, 900));
    expect(find.byType(SongEditorPreview), findsNothing);
    await tester.tap(find.byType(TextField));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), '{title: New}\n[C]la');
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(SongEditorPreview), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(const ValueKey('editor-chord')), findsNothing);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(SongEditorPreview), findsNothing);
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      demoSongSource,
    );
    await app.dispose(tester);
  });
}
