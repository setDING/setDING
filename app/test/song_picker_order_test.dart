import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/sets/song_picker.dart';
import 'package:setding/ui/songs/song_list.dart';

import 'test_app.dart';

/// The place of a song in the selection of the song picker (#1464).
void main() {
  // Regression test for #1464: the number was at the end of the tile, in
  // the gap between the two columns, next to the other column's song.
  testWidgets('the selection order is shown at its own song', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      for (final title in [
        'All of Me',
        'Autumn Leaves',
        'Misty',
        'Moondance',
      ]) {
        await app.songs.createSong(source: '{title: $title}\n[C]La');
      }
    });
    List<String>? picked;
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await pickSongs(context),
            child: const Text('Pick'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Misty'));
    await tester.pump();
    await tester.tap(find.text('All of Me'));
    await tester.pumpAndSettle();

    Rect tileOf(String title) => tester.getRect(
      find.ancestor(of: find.text(title), matching: find.byType(SongTile)),
    );
    for (final (title, order) in [('Misty', '1'), ('All of Me', '2')]) {
      final tile = tileOf(title);
      final number = tester.getRect(
        find.descendant(
          of: find.ancestor(
            of: find.text(title),
            matching: find.byType(SongTile),
          ),
          matching: find.text(order),
        ),
      );
      // In the leading part of its own tile, before the title.
      expect(tile.contains(number.center), isTrue, reason: title);
      expect(
        number.right,
        lessThan(tester.getRect(find.text(title)).left),
        reason: title,
      );
    }

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(picked, hasLength(2));
    await app.dispose(tester);
  });

  // #1903: a song played twice in a set is chosen twice in one go.
  testWidgets('a chosen song can be added once more', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final ids = (await tester.runAsync(() async {
      return {
        for (final title in ['Washed', 'Misty', 'Moondance'])
          title: await app.songs.createSong(source: '{title: $title}\n[C]La'),
      };
    }))!;
    List<String>? picked;
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await pickSongs(context),
            child: const Text('Pick'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();

    Finder again(String title) =>
        find.byKey(ValueKey('song-pick-again-${ids[title]}'));
    // Only a chosen song offers to be added again.
    expect(again('Washed'), findsNothing);
    await tester.tap(find.text('Washed'));
    await tester.pump();
    await tester.tap(find.text('Misty'));
    await tester.pump();
    await tester.tap(find.text('Moondance'));
    await tester.pump();
    await tester.tap(again('Washed'));
    await tester.pumpAndSettle();
    expect(find.text('1, 4'), findsOne);
    expect(find.text('4 selected'), findsOne);

    // Unchoosing takes back the last place only.
    await tester.tap(again('Misty'));
    await tester.pump();
    expect(find.text('2, 5'), findsOne);
    await tester.tap(find.text('Misty'));
    await tester.pump();
    expect(find.text('2'), findsOne);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(picked, [
      ids['Washed'],
      ids['Misty'],
      ids['Moondance'],
      ids['Washed'],
    ]);
    await app.dispose(tester);
  });
}
