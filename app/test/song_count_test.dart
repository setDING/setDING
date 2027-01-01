import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_list.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'test_app.dart';

/// The line with the number of songs above the song list (#2199). That the
/// song picker of a set shows the same is in song_list_parity_test.dart.
void main() {
  String count(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('song-count'))).data!;

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(SongSearchBar),
        matching: find.byType(TextField),
      ),
      text,
    );
    await tester.pump(songSearchDelay);
    await tester.pumpAndSettle();
  }

  testWidgets('counts the songs shown, and of how many when narrowed', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    await tester.pumpAndSettle();
    expect(count(tester), 'No songs');

    await app.songs.createSong(source: '{title: River}\n{tag: Jazz}');
    await app.songs.createSong(source: '{title: Morning}\n{tag: Ballad}');
    await app.songs.createSong(source: '{title: Groove}');
    await tester.pumpAndSettle();
    expect(count(tester), '3 songs');

    final chips = find.byType(SongFilters);
    final top = tester.getTopLeft(chips);
    // Between the search field and the filters.
    final line = tester.getRect(find.byKey(const Key('song-count')));
    expect(
      line.top,
      greaterThanOrEqualTo(tester.getRect(find.byType(SongSearchBar)).bottom),
    );
    expect(line.bottom, lessThanOrEqualTo(top.dy));

    await search(tester, 'river');
    expect(count(tester), '1 of 3 songs');
    await search(tester, 'nothing like this');
    expect(count(tester), '0 of 3 songs');
    // Nothing moves, also without a song found.
    expect(tester.getTopLeft(chips), top);
    await search(tester, '');
    expect(count(tester), '3 songs');

    // Follows the tags while their menu is open.
    await tester.tap(find.byKey(const Key('songs-tags')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('songs-tag-Jazz')).first);
    await tester.pumpAndSettle();
    expect(count(tester), '1 of 3 songs');
    await tester.tap(find.byKey(const ValueKey('songs-tag-Ballad')).first);
    await tester.pumpAndSettle();
    expect(count(tester), '2 of 3 songs');
    await app.dispose(tester);
  });
}
