import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/song_list_entry.dart';
import 'package:setding/ui/songs/song_list.dart';

import 'test_app.dart';

/// The tag filter with all of the chosen tags and with songs without a
/// tag (#1555).
void main() {
  SongListEntry song(String title, List<String> tags) => SongListEntry(
    id: title,
    title: title,
    tags: tags.isEmpty ? null : '\n${tags.join('\n')}\n',
  );

  test('filterSongList keeps songs with all tags, or without any', () {
    final songs = [
      song('Both', ['Jazz', 'ballad']),
      song('Jazz', ['Jazz']),
      song('Plain', []),
    ];
    List<String> titles(SongListFilter filter) => [
      for (final s in filter.apply(songs)) s.title,
    ];
    expect(titles(const SongListFilter(tags: {'Jazz', 'Ballad'})), [
      'Both',
      'Jazz',
      'Plain',
    ]);
    expect(
      titles(const SongListFilter(tags: {'Jazz', 'Ballad'}, allTags: true)),
      ['Both'],
    );
    expect(titles(const SongListFilter(untagged: true)), ['Plain']);
    // Ticking a tag ends "without tags"; "all" survives it.
    final filter = const SongListFilter(untagged: true)
        .withAllTags(true)
        .withTags({'Jazz'});
    expect(filter.untagged, isFalse);
    expect(filter.allTags, isTrue);
  });

  Future<TestApp> openSongs(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    for (final source in [
      '{title: Carol}\n{tag: Advent}\n{tag: Live}',
      '{title: Hymn}\n{tag: Advent}',
      '{title: Rocker}\n{tag: Live}',
      '{title: Plain}',
    ]) {
      await tester.runAsync(() => app.songs.createSong(source: source));
    }
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Songs').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-tags')));
    await tester.pumpAndSettle();
    return app;
  }

  List<String> titles(WidgetTester tester) => [
    for (final t in tester.widgetList<SongTile>(find.byType(SongTile)))
      t.song.title,
  ];

  testWidgets('all of the chosen tags instead of any', (tester) async {
    final app = await openSongs(tester);
    await tester.tap(find.byKey(const ValueKey('songs-tag-Advent')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('songs-tag-Live')).first);
    await tester.pumpAndSettle();
    expect(titles(tester), ['Carol', 'Hymn', 'Rocker']);
    // The menu stays open for the switch.
    await tester.tap(find.byKey(const Key('songs-tags-match-all')).first);
    await tester.pumpAndSettle();
    expect(titles(tester), ['Carol']);
    await tester.tap(find.byKey(const Key('songs-tags-match-all')).first);
    await tester.pumpAndSettle();
    expect(titles(tester), ['Carol', 'Hymn', 'Rocker']);
    await app.dispose(tester);
  });

  testWidgets('songs without tags; All and a tag end it', (tester) async {
    final app = await openSongs(tester);
    await tester.tap(find.byKey(const Key('songs-tags-none')));
    await tester.pumpAndSettle();
    expect(titles(tester), ['Plain']);
    final chip = find.byKey(const Key('songs-tags'));
    expect(
      find.descendant(of: chip, matching: find.text('Without tags')),
      findsOneWidget,
    );

    await tester.tap(chip);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('songs-tag-Advent')).first);
    await tester.pumpAndSettle();
    expect(titles(tester), ['Carol', 'Hymn']);

    await tester.tap(find.byKey(const Key('songs-tags-none')));
    await tester.pumpAndSettle();
    expect(titles(tester), ['Plain']);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-tags-all')));
    await tester.pumpAndSettle();
    expect(titles(tester), ['Carol', 'Hymn', 'Plain', 'Rocker']);
    await app.dispose(tester);
  });

  testWidgets('no song with all chosen tags: the filter says so', (
    tester,
  ) async {
    final app = await openSongs(tester);
    await tester.runAsync(
      () => app.songs.createSong(source: '{title: Solo}\n{tag: Rock}'),
    );
    await tester.pumpAndSettle();
    for (final tag in ['Advent', 'Rock']) {
      await tester.tap(find.byKey(ValueKey('songs-tag-$tag')).first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('songs-tags-match-all')).first);
    await tester.pumpAndSettle();
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    expect(titles(tester), isEmpty);
    expect(find.text('No songs left in this filter.'), findsOneWidget);
    await app.dispose(tester);
  });
}
