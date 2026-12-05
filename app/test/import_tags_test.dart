import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/import_export.dart';
import 'package:setding/ui/songs/import_dialog.dart';

import 'test_app.dart';

/// Tags for every song of an import (#1554).
void main() {
  ImportFile file(String name, String text) =>
      ImportFile(name, Uint8List.fromList(utf8.encode(text)));

  testWidgets('every imported song gets the tags of the import', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(
      () => app.songs.createSong(source: '{title: Old}\n{tag: Christmas}\n'),
    );
    await tester.pumpWidget(
      app.build(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showImportDialog(
                context,
                pick: ({extensions}) async => [
                  file('a.cho', '{title: A}\n{key: C}\n[C]a [G]b'),
                  file(
                    'b.cho',
                    '{title: B}\n{key: C}\n{tag: christmas}\n[C]a [G]b\n'
                        '{new_song}\n{title: C}\n{key: G}\n[G]a [D]b',
                  ),
                ],
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(
      find.text('Every imported song gets these tags, e.g. "Christmas 2026".'),
      findsOneWidget,
    );

    // A tag of the library, suggested, and one typed and not added yet.
    await tester.enterText(find.byKey(const ValueKey('tags-input')), 'chr');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tag-option-Christmas')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('tags-input')), '2026');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose files'));
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (find.text('Choose files').evaluate().isEmpty) break;
    }
    await tester.pumpAndSettle();

    final songs = (await tester.runAsync(
      () => app.db.select(app.db.songs).get(),
    ))!;
    final sources = {for (final s in songs) s.title: s.chordproSource};
    expect(
      sources['A']!.trim(),
      '{title: A}\n{key: C}\n{tag: Christmas}\n{tag: 2026}\n[C]a [G]b',
    );
    // A tag the song has keeps its line and spelling.
    expect(
      sources['B']!.trim(),
      '{title: B}\n{key: C}\n{tag: christmas}\n{tag: 2026}\n[C]a [G]b',
    );
    expect(
      sources['C']!.trim(),
      '{title: C}\n{key: G}\n{tag: Christmas}\n{tag: 2026}\n[G]a [D]b',
    );
    expect(sources['Old'], '{title: Old}\n{tag: Christmas}\n');
    await app.dispose(tester);
  });
}
