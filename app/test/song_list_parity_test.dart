import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/songs/song_list.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'sync_ui_test.dart' show syncNow;
import 'test_app.dart';

/// What a screen shows: the line with the number of songs, the offered filter chips with their menu items,
/// the section headers and the songs in order.
typedef Shown = ({
  String count,
  Map<String, List<String>> filters,
  List<String> sections,
  List<String> songs,
});

/// The song picker of a set stays in step with the song list (#884, #886):
/// with the same songs, both offer the same filters and show the same songs
/// in the same sections for every order and filter. A filter or order added
/// to only one of them fails here; the overview's To do filters are the one
/// deliberate difference (see [SongFilters.attentionFilters]).
void main() {
  const chips = ['songs-sort', 'songs-language', 'songs-tags', 'songs-played'];

  bool isFilterKey(Key? key) =>
      key is ValueKey<String> &&
      key.value.startsWith('songs-') &&
      !key.value.startsWith('songs-attention-');

  Future<Shown> shown(WidgetTester tester) async {
    final filters = <String, List<String>>{};
    for (final chip in chips) {
      final finder = find.byKey(Key(chip));
      if (finder.evaluate().isEmpty) continue;
      await tester.tap(finder);
      await tester.pumpAndSettle();
      // The items of the open menu, in order.
      filters[chip] = [
        for (final e
            in find
                .byWidgetPredicate(
                  (w) =>
                      (w is MenuItemButton || w is CheckboxMenuButton) &&
                      isFilterKey(w.key),
                )
                .evaluate())
          (e.widget.key! as ValueKey<String>).value,
      ];
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
    }
    return (
      count: tester.widget<Text>(find.byKey(const Key('song-count'))).data!,
      filters: filters,
      sections: [
        for (final h in tester.widgetList<SongSectionHeader>(
          find.byType(SongSectionHeader),
        ))
          h.label,
      ],
      songs: [
        for (final t in tester.widgetList<SongTile>(find.byType(SongTile)))
          t.song.title,
      ],
    );
  }

  /// Chooses [item] in the menu of [chip]; a tag is ticked. The chip
  /// `search` types [item] into the search field instead, the chip `on`
  /// switches on the toggle [item] of the search field (it is stored, so
  /// the second screen finds it on already).
  Future<void> choose(WidgetTester tester, String chip, String item) async {
    if (chip == 'on') {
      final toggle = find.byKey(Key(item));
      if (tester.widget<IconButton>(toggle).isSelected != true) {
        await tester.tap(toggle);
        await tester.pumpAndSettle();
      }
      return;
    }
    if (chip == 'search') {
      await tester.enterText(
        find.descendant(
          of: find.byType(SongSearchBar),
          matching: find.byType(TextField),
        ),
        item,
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      return;
    }
    await tester.tap(find.byKey(Key(chip)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey(item)).first);
    await tester.pumpAndSettle();
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
  }

  // Each case: the menu items chosen, in order.
  const cases = <String, List<(String, String)>>{
    'all songs': [],
    'by artist': [('songs-sort', 'songs-sort-artist')],
    'by key': [('songs-sort', 'songs-sort-key')],
    'by last edit': [('songs-sort', 'songs-sort-recent')],
    'by last play': [('songs-sort', 'songs-sort-lastPlayed')],
    'a tag': [('songs-tags', 'songs-tag-Jazz')],
    'two tags': [
      ('songs-tags', 'songs-tag-Jazz'),
      ('songs-tags', 'songs-tag-Ballad'),
    ],
    // Songs with all of the chosen tags, and songs without a tag (#1555).
    'all of two tags': [
      ('songs-tags', 'songs-tag-Jazz'),
      ('songs-tags', 'songs-tag-Ballad'),
      ('songs-tags', 'songs-tags-match-all'),
    ],
    'without tags': [('songs-tags', 'songs-tags-none')],
    'a language': [('songs-language', 'songs-language-de')],
    'no language': [('songs-language', 'songs-language-none')],
    // The search finds a song by its version label (ADR-0077, #1512).
    'a version label': [('search', 'acoustic')],
    // The search only in the titles (#1930).
    'titles only': [('on', 'song-search-title-only'), ('search', 'morning')],
    'never played': [('songs-played', 'songs-played-never')],
    'not played for a while': [('songs-played', 'songs-played-stale')],
    'tag, language and plays': [
      ('songs-sort', 'songs-sort-artist'),
      ('songs-tags', 'songs-tag-Jazz'),
      ('songs-language', 'songs-language-en'),
      ('songs-played', 'songs-played-never'),
    ],
  };

  for (final MapEntry(key: name, value: steps) in cases.entries) {
    testWidgets('the song picker shows what the song list shows: $name', (
      tester,
    ) async {
      useTabletSize(tester);
      // Tall enough that the list builds every song: the test compares
      // the tiles that are built (#1919).
      tester.view.physicalSize = Size(
        tester.view.physicalSize.width,
        tester.view.physicalSize.height * 2,
      );
      final app = await TestApp.create(prefs: {'language': 'en'});
      final set = (await tester.runAsync(() async {
        final ids = <String>[];
        for (final source in [
          '{title: River}\n{subtitle: As sung by Ann}\n{artist: Bea}\n{key: G}\n{tag: Jazz}\n'
              'I walk along the river and you are always there with me,\n'
              'when the wind is in the willows and the night is calling me.',
          '{title: Fluss}\n{artist: Anna}\n{key: D}\n{tag: Ballad}\n'
              'Ich gehe durch die Nacht und du bist immer bei mir,\n'
              'wenn der Wind über das Land zieht, singe ich mit dir.',
          '{title: Morning}\n{artist: Bea}\n{key: C}\n{tag: Jazz}\n'
              '{tag: Ballad}\nThe morning sun is rising over the hills and '
              'all the birds are singing in the trees for you and me.',
          '{title: Groove}\n{key: Am}\n[Am]x',
          '{title: Abend}\n{artist: Carl}\n{tag: Jazz}\n'
              'Am Abend sitzen wir zusammen und singen unsere Lieder,\n'
              'die Sonne geht unter und wir sehen uns morgen wieder.',
        ]) {
          ids.add(await app.songs.createSong(source: source));
        }
        await app.songs.setVersionLabel(ids[2], 'Acoustic');
        final now = DateTime.now();
        final recent = await app.sets.createSet(
          name: 'Recent',
          gigDate: now.subtract(const Duration(days: 10)),
        );
        await app.sets.addSongs(recent, [ids[0]]);
        final old = await app.sets.createSet(
          name: 'Old',
          gigDate: now.subtract(const Duration(days: 800)),
        );
        await app.sets.addSongs(old, [ids[1], ids[4]]);
        return app.sets.createSet(name: 'Next');
      }))!;

      await tester.pumpWidget(
        KeyedSubtree(
          key: UniqueKey(),
          child: app.build(home: const SongsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      for (final (chip, item) in steps) {
        await choose(tester, chip, item);
      }
      final list = await shown(tester);

      await tester.pumpWidget(
        KeyedSubtree(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: set)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add songs'));
      await tester.pumpAndSettle();
      for (final (chip, item) in steps) {
        await choose(tester, chip, item);
      }
      final picker = await shown(tester);

      // Every chip of [chips] is offered here, so a renamed or new one
      // needs this test to follow.
      expect(list.filters.keys, chips);
      expect(picker.filters, list.filters);
      expect(picker.sections, list.sections);
      expect(picker.songs, list.songs);
      expect(list.songs, isNotEmpty, reason: 'the case shows songs');
      // How many songs are shown, of how many when it is not all (#2199).
      expect(picker.count, list.count);
      expect(
        list.count,
        list.songs.length == 5 ? '5 songs' : '${list.songs.length} of 5 songs',
      );
      await app.dispose(tester);
    });
  }

  // The band's key as an order next to the song's (#1965, ADR-0025).
  testWidgets('both sort by the key the band plays the songs in', (
    tester,
  ) async {
    useTabletSize(tester);
    const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: ann,
    );
    app.backend.addBand('b1', 'Rock', admin: ann, organizationId: 'o1');
    await tester.pumpWidget(app.build(home: const Scaffold()));
    // The band comes with the first sync.
    await syncNow(tester);
    final arrangements = ArrangementRepository(app.db);
    final songs = TestApp.songsIn(app, 'o1');
    final river = await songs.createSong(source: '{title: River}\n{key: G}');
    await songs.createSong(source: '{title: Zebra}\n{key: A}');
    final fluss = await songs.createSong(source: '{title: Fluss}\n{key: D}');
    final open = await songs.createSong(source: '{title: Open}');
    await arrangements.save('b1', river, transpose: 2);
    await arrangements.save('b1', fluss, transpose: -2);
    await arrangements.save('b1', open, transpose: 3);
    final set = await SetRepository(
      app.db,
      app.storage,
      bandId: 'b1',
    ).createSet(name: 'Next');
    await tester.pumpWidget(
      KeyedSubtree(
        key: UniqueKey(),
        child: app.build(home: const SongsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await choose(tester, 'songs-sort', 'songs-sort-key');
    var list = await shown(tester);
    expect(list.sections, ['D', 'G', 'A', 'No key']);

    await choose(tester, 'songs-sort', 'songs-sort-bandKey');
    list = await shown(tester);
    expect(app.prefs.getString('songSort'), 'bandKey');
    expect(list.sections, ['C', 'A', 'No key']);
    // Within a key by title, whatever key the song is written in.
    expect(list.songs, ['Fluss', 'River', 'Zebra', 'Open']);

    await tester.pumpWidget(
      KeyedSubtree(
        key: UniqueKey(),
        child: app.build(home: SetScreen(setId: set)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add songs'));
    await tester.pumpAndSettle();
    final picker = await shown(tester);
    expect(picker.filters['songs-sort'], list.filters['songs-sort']);
    expect(picker.sections, list.sections);
    expect(picker.songs, list.songs);

    // A changed arrangement moves the song at once.
    await tester.runAsync(() => arrangements.save('b1', river, transpose: -5));
    await tester.pumpAndSettle();
    expect((await shown(tester)).sections, ['C', 'D', 'A', 'No key']);
    await app.dispose(tester);
  });

  testWidgets("without a band the band's key is the song's key", (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'songSort': 'bandKey'},
    );
    await tester.runAsync(() async {
      await app.songs.createSong(source: '{title: Alpha}\n{key: G}');
      await app.songs.createSong(source: '{title: Bravo}\n{key: D}');
    });
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    await tester.pumpAndSettle();
    final list = await shown(tester);
    expect(list.filters['songs-sort'], isNot(contains('songs-sort-bandKey')));
    expect(
      find.descendant(
        of: find.byKey(const Key('songs-sort')),
        matching: find.text('Key'),
      ),
      findsOne,
    );
    expect(list.sections, ['D', 'G']);
    expect(list.songs, ['Bravo', 'Alpha']);
    await app.dispose(tester);
  });
}
