import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/ui/songs/editor_toolbar.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// The editor's sections menu in song order, and a chord button that says
/// what it inserts (#1466).
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('the sections menu starts in song order, shortcuts in sequence', () {
    final group = EditorSnippets(l10n).sections;
    final labels = [for (final s in group.items) s?.label];
    expect(labels.take(4), [
      l10n.sectionVerse,
      l10n.sectionPreChorus,
      l10n.sectionChorus,
      l10n.sectionBridge,
    ]);
    final keys = [
      for (final s in group.items.take(4))
        (s! as EditorSnippet).shortcut!.trigger,
    ];
    expect(keys, [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
    ]);
    // Pre-chorus is in the menu only once.
    expect(labels.where((l) => l == l10n.sectionPreChorus), hasLength(1));
  });

  testWidgets('the chord button says what it inserts', (tester) async {
    tester.view
      // The test font is wide: room for the labels.
      ..physicalSize = const Size(2400, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: demoSongSource)),
    );
    await tester.pumpAndSettle();
    final chip = find.byKey(const ValueKey('editor-chord'));
    expect(
      find.descendant(of: chip, matching: find.text('Chord')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: chip, matching: find.byIcon(Icons.music_note)),
      findsOneWidget,
    );
    expect(find.text('[ ]'), findsNothing);
    await app.dispose(tester);
  });
}
