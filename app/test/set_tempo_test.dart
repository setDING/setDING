import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/database.dart';
import 'package:setding/ui/sets/set_screen.dart';

import 'test_app.dart';

/// The set screen shows each song's tempo: the band's, otherwise the
/// song's, in a column next to the key; on a phone after the artist (#1755).
void main() {
  /// A set with a song at 92 BPM, one the band plays at 104 instead of 80
  /// and one without a tempo.
  Future<(TestApp, List<String>)> pumpSet(
    WidgetTester tester,
    Size size,
  ) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final ids = (await tester.runAsync(() async {
      final a = await app.songs.createSong(
        source:
            '{title: Late Train Home}\n{artist: Example}\n{key: G}\n'
            '{tempo: 92}\n[G]La',
      );
      final b = await app.songs.createSong(
        source: '{title: Blue Monday}\n{key: Bb}\n{tempo: 80}\n[Bb]La',
      );
      await ArrangementRepository(app.db)
          .save(localBandId, b, transpose: 0, tempo: 104);
      final c = await app.songs.createSong(
        source: '{title: Quiet}\n{key: C}\n[C]La',
      );
      final id = await app.sets.createSet(name: 'Summer Festival');
      await app.sets.addSongs(id, [a, b, c]);
      return (id, [for (final v in await app.sets.getItems(id)) v.item.id]);
    }))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: ids.$1)));
    await tester.pumpAndSettle();
    return (app, ids.$2);
  }

  Finder tempoOf(String item) => find.byKey(ValueKey('set-item-tempo-$item'));

  testWidgets('a tablet shows the tempo in its own column', (tester) async {
    final (app, ids) = await pumpSet(tester, const Size(1280, 800));
    expect(
      find.descendant(
        of: tempoOf(ids[0]),
        matching: find.text('92 BPM'),
        matchRoot: true,
      ),
      findsOneWidget,
    );
    // The band's tempo replaces the song's.
    expect(
      find.descendant(
        of: tempoOf(ids[1]),
        matching: find.text('104 BPM'),
        matchRoot: true,
      ),
      findsOneWidget,
    );
    expect(find.text('80 BPM'), findsNothing);
    expect(tempoOf(ids[2]), findsNothing);
    // One column: the tempi end at the same place.
    expect(
      tester.getTopRight(tempoOf(ids[0])).dx,
      tester.getTopRight(tempoOf(ids[1])).dx,
    );
    await app.dispose(tester);
  });

  testWidgets('a phone shows the tempo after the artist', (tester) async {
    final (app, ids) = await pumpSet(tester, const Size(420, 900));
    expect(
      find.descendant(
        of: tempoOf(ids[0]),
        matching: find.text('Example · 92 BPM', findRichText: true),
        matchRoot: true,
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: tempoOf(ids[1]),
        matching: find.text('104 BPM', findRichText: true),
        matchRoot: true,
      ),
      findsOneWidget,
    );
    expect(tempoOf(ids[2]), findsNothing);
    await app.dispose(tester);
  });
}
