import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/sets/song_picker.dart';
import 'package:setding/ui/songs/song_list.dart';

import 'test_app.dart';

/// The next gig of a song as text in its tile, in the song picker too
/// (#1467).
void main() {
  testWidgets('the song picker shows the next gig of a song', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      final a = await app.songs.createSong(source: '{title: Misty}\n[C]La');
      await app.songs.createSong(source: '{title: Moondance}\n[C]La');
      final set = await app.sets.createSet(
        name: 'Summer Festival',
        gigDate: DateTime.now().add(const Duration(days: 3)),
      );
      await app.sets.addSongs(set, [a]);
    });
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => pickSongs(context),
            child: const Text('Pick'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();

    Finder gigOf(String title) => find.descendant(
      of: find.ancestor(of: find.text(title), matching: find.byType(SongTile)),
      matching: find.byKey(const ValueKey('song-next-gig')),
    );
    expect(gigOf('Misty'), findsOneWidget);
    expect(
      find.descendant(
        of: gigOf('Misty'),
        matching: find.textContaining('Summer Festival · '),
      ),
      findsOneWidget,
    );
    expect(gigOf('Moondance'), findsNothing);
    await app.dispose(tester);
  });
}
