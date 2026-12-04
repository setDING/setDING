import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/sets/song_picker.dart';
import 'package:setding/ui/songs/song_list.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'test_app.dart';

/// Search, filters and list share one left edge on wide screens (#1468).
void main() {
  Future<TestApp> withSongs(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      for (final title in ['All of Me', 'Misty']) {
        await app.songs.createSong(source: '{title: $title}\n[C]La');
      }
    });
    return app;
  }

  void expectOneEdge(WidgetTester tester) {
    expect(tester.view.physicalSize.width, 1280);
    final search = tester.getRect(find.byType(SearchBar)).left;
    // The leftmost chip of the filter row.
    final filter = [
      for (final e
          in find
              .descendant(
                of: find.byType(SongFilters),
                matching: find.byType(RawChip),
              )
              .evaluate())
        tester.getRect(find.byWidget(e.widget)).left,
    ].reduce((a, b) => a < b ? a : b);
    // Where the first tile's content starts: its checkbox in the picker,
    // else its key.
    final first = find.byType(SongTile).first;
    final tile = [
      for (final type in [Checkbox, SongKeyBadge])
        for (final e
            in find
                .descendant(of: first, matching: find.byType(type))
                .evaluate())
          tester.getRect(find.byWidget(e.widget)).left,
    ].reduce((a, b) => a < b ? a : b);
    expect(search, filter);
    expect(search, tile);
  }

  testWidgets('in the song list', (tester) async {
    final app = await withSongs(tester);
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    await tester.pumpAndSettle();
    expectOneEdge(tester);
    await app.dispose(tester);
  });

  testWidgets('in the song picker', (tester) async {
    final app = await withSongs(tester);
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
    expectOneEdge(tester);
    await app.dispose(tester);
  });
}
