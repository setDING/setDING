import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/band_view.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/sets/repertoire_screen.dart';
import 'package:setding/ui/sets/sets_screen.dart';
import 'package:setding/ui/songs/song_list.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// The band repertoire in the sets tab and the song list by the band's plays
/// (ADR-0046, #661).
void main() {
  final now = DateTime.now();
  DateTime daysAgo(int days) => DateTime(now.year, now.month, now.day - days);
  String date(DateTime d) => DateFormat.yMMMd('en').format(d);

  /// A past set of [bandId] with [songIds], as the sync stores it.
  Future<void> gig(
    TestApp app,
    String name,
    DateTime day,
    List<String> songIds, {
    String bandId = localBandId,
  }) async {
    final id = '$name-set';
    await app.db
        .into(app.db.setlists)
        .insert(
          SetlistsCompanion.insert(
            id: id,
            bandId: bandId,
            name: name,
            gigDate: Value(day),
            updatedAt: day,
          ),
        );
    for (final (i, songId) in songIds.indexed) {
      await app.db
          .into(app.db.setItems)
          .insert(
            SetItemsCompanion.insert(
              id: '$id-$i',
              setId: id,
              songId: Value(songId),
              position: i,
              type: SetItemType.song,
            ),
          );
    }
  }

  /// The local library: Hit played often and lately, Oldie a year ago,
  /// Fresh never.
  Future<TestApp> local(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      final hit = await app.songs.createSong(source: '{title: Hit}');
      final oldie = await app.songs.createSong(
        source: '{title: Oldie}\n{artist: The Olds}',
      );
      await app.songs.createSong(source: '{title: Fresh}');
      await gig(app, 'A', daysAgo(3), [hit]);
      await gig(app, 'B', daysAgo(30), [hit]);
      await gig(app, 'C', daysAgo(370), [oldie, hit]);
    });
    return app;
  }

  /// The titles and counts of the played songs, in the order shown.
  List<(String, int)> playedTiles(WidgetTester tester) {
    final tiles = find.byWidgetPredicate(
      (w) => switch (w.key) {
        ValueKey<String>(:final value) => value.startsWith('most-played-'),
        _ => false,
      },
    );
    return [
      for (final e in tiles.evaluate())
        switch (tester
            .widgetList<Text>(
              find.descendant(
                of: find.byWidget(e.widget),
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data!)
            .toList()) {
          [final title, 'once'] => (title, 1),
          [final title, final count] => (
            title,
            int.parse(count.split(' ').first),
          ),
          final other => throw StateError('$other'),
        },
    ];
  }

  /// Chooses [value] in the menu of the chip 'repertoire-[chip]'.
  Future<void> choose(WidgetTester tester, String chip, String value) async {
    await tester.tap(find.byKey(Key('repertoire-$chip')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, value));
    await tester.pumpAndSettle();
  }

  /// Repertoire is an icon button in the sets tab's app bar (#882).
  Future<void> openRepertoire(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Repertoire'));
  }

  testWidgets('the sets tab opens the repertoire of the band', (tester) async {
    final app = await local(tester);
    await tester.pumpWidget(app.build(home: const SetsScreen()));
    await tester.pumpAndSettle();
    await openRepertoire(tester);
    await tester.pumpAndSettle();

    expect(find.byType(RepertoireScreen), findsOneWidget);
    Finder inSection(String key, Finder f) =>
        find.descendant(of: find.byKey(Key(key)), matching: f);
    // The last 12 months first, then all time.
    expect(inSection('repertoire-most-played', find.text('Hit')), findsOne);
    expect(inSection('repertoire-most-played', find.text('2 times')), findsOne);
    expect(
      inSection('repertoire-most-played', find.text('Oldie')),
      findsNothing,
    );
    await choose(tester, 'period', 'All time');
    expect(inSection('repertoire-most-played', find.text('3 times')), findsOne);
    expect(inSection('repertoire-most-played', find.text('once')), findsOne);

    expect(inSection('repertoire-stale', find.text('Oldie')), findsOneWidget);
    expect(
      inSection(
        'repertoire-stale',
        find.text('The Olds · Last played on ${date(daysAgo(370))}'),
      ),
      findsOneWidget,
    );
    expect(
      inSection(
        'repertoire-stale',
        find.text('Last played more than 6 months ago'),
      ),
      findsOneWidget,
    );
    expect(inSection('repertoire-never', find.text('Fresh')), findsOneWidget);
    expect(
      inSection('repertoire-never', find.text('Never played (1)')),
      findsOne,
    );
    // The local library keeps the default threshold.
    expect(find.byKey(const Key('repertoire-threshold')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the versions of a song are summed up as a tree (#1974)', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    late String e, ch;
    await tester.runAsync(() async {
      Future<String> version(String title, String language) async {
        final id = await app.songs.createSong(source: '{title: $title}');
        await app.songs.setLanguage(id, language);
        return id;
      }

      e = await version('Holy', 'en');
      ch = await version('Heilig', 'gsw');
      await app.songs.linkLanguageVersions(e, ch);
      final old = await version('Old', 'en');
      await app.songs.linkLanguageVersions(old, await version('Alt', 'de'));
      final never = await version('Never', 'en');
      await app.songs.linkLanguageVersions(never, await version('Nie', 'de'));
      await gig(app, 'A', daysAgo(3), [e, ch]);
      await gig(app, 'B', daysAgo(30), [ch]);
      await gig(app, 'C', daysAgo(370), [old]);
    });
    await tester.pumpWidget(app.build(home: const SetsScreen()));
    await tester.pumpAndSettle();
    await openRepertoire(tester);
    await tester.pumpAndSettle();

    Finder inTile(String key, String text) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.text(text),
    );
    expect(playedTiles(tester), [('Heilig', 3)]);
    expect(inTile('played-version-$ch', 'Swiss German'), findsOne);
    expect(inTile('played-version-$ch', '2 times'), findsOne);
    expect(inTile('played-version-$e', 'English'), findsOne);
    expect(inTile('played-version-$e', 'once'), findsOne);

    Finder inSection(String key, String text) =>
        find.descendant(of: find.byKey(Key(key)), matching: find.text(text));
    expect(inSection('repertoire-stale', 'Old'), findsOne);
    expect(inSection('repertoire-stale', 'German'), findsOne);
    expect(inSection('repertoire-stale', 'Never played'), findsOne);
    expect(inSection('repertoire-never', 'Never played (1)'), findsOne);
    expect(inSection('repertoire-never', 'English'), findsOne);
    expect(inSection('repertoire-never', 'German'), findsOne);

    // A version opens its own song.
    await tester.tap(find.byKey(ValueKey('played-version-$e')));
    await tester.pumpAndSettle();
    expect(find.byType(RepertoireScreen), findsNothing);
    expect(find.text('Holy'), findsWidgets);
    await app.dispose(tester);
  });

  testWidgets('members find Repertoire, without import and trash', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: _ann,
    );
    app.backend.addBand('b1', 'Rock', admin: _bob, organizationId: 'o1');
    app.backend.addMember('b1', _ann, BandRole.member);
    await tester.runAsync(() async {
      await app.db
          .into(app.db.organizations)
          .insert(OrganizationsCompanion.insert(id: 'o1', name: 'Org'));
      await app.db
          .into(app.db.bands)
          .insert(
            BandsCompanion.insert(
              id: 'b1',
              name: 'Rock',
              organizationId: const Value('o1'),
            ),
          );
    });
    await tester.pumpWidget(app.build(home: const SetsScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sets-repertoire')), findsOneWidget);
    expect(find.byKey(const Key('sets-trash')), findsNothing);
    // Members create no sets, so there is no "New set" dialog to import in.
    expect(find.byType(FloatingActionButton), findsNothing);
    await tester.tap(find.byKey(const Key('sets-repertoire')));
    await tester.pumpAndSettle();
    expect(find.text('Repertoire of Rock'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets(
    'set planners choose when songs count as not played for a while',
    (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'currentBandId': 'b1'},
        user: _ann,
      );
      app.backend.addBand('b1', 'Rock', admin: _bob, organizationId: 'o1');
      app.backend.addMember('b1', _ann, BandRole.planner);
      // The band as the band service stores it from the server.
      await tester.runAsync(() async {
        await app.db
            .into(app.db.organizations)
            .insert(OrganizationsCompanion.insert(id: 'o1', name: 'Org'));
        await app.db
            .into(app.db.bands)
            .insert(
              BandsCompanion.insert(
                id: 'b1',
                name: 'Rock',
                organizationId: const Value('o1'),
              ),
            );
        final song = await TestApp.songsIn(
          app,
          'o1',
        ).createSong(source: '{title: Ballad}');
        await gig(app, 'Spring', daysAgo(100), [song], bandId: 'b1');
      });
      await tester.pumpWidget(app.build(home: const SetsScreen()));
      await tester.pumpAndSettle();
      await openRepertoire(tester);
      await tester.pumpAndSettle();

      expect(find.text('Repertoire of Rock'), findsOneWidget);
      // 100 days are within the default of 6 months.
      expect(
        find.descendant(
          of: find.byKey(const Key('repertoire-stale')),
          matching: find.text('Ballad'),
        ),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('repertoire-threshold')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('stale-after-3')));
      await tester.pumpAndSettle();

      expect(app.backend.bands['b1']!.staleAfterMonths, 3);
      // ignore: avoid_print
      print(
        await tester.runAsync(
          () async => [
            for (final l in await app.db.select(app.db.setlists).get())
              (l.bandId, l.deleted, l.gigDate),
            for (final i in await app.db.select(app.db.setItems).get())
              (i.setId, i.songId),
            for (final s in await app.db.select(app.db.songs).get())
              (s.id, s.libraryId, s.deleted),
          ],
        ),
      );
      expect(find.text('Last played more than 3 months ago'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('repertoire-stale')),
          matching: find.text('Ballad'),
        ),
        findsOneWidget,
      );
      await app.dispose(tester);
    },
  );

  testWidgets('played songs by year, by a range and least played first', (
    tester,
  ) async {
    final app = await local(tester);
    await tester.pumpWidget(app.build(home: const SetsScreen()));
    await tester.pumpAndSettle();
    await openRepertoire(tester);
    await tester.pumpAndSettle();
    // The local library has no other bands.
    expect(find.byKey(const Key('repertoire-scope')), findsNothing);

    List<(String, int)> tiles() => playedTiles(tester);
    expect(tiles(), [('Hit', 2)]);
    await choose(tester, 'period', 'All time');
    expect(tiles(), [('Hit', 3), ('Oldie', 1)]);
    await choose(tester, 'sort', 'Least played');
    expect(tiles(), [('Oldie', 1), ('Hit', 3)]);

    // The year of the gig with both songs; the other gigs may be in it too.
    final year = daysAgo(370).year;
    await choose(tester, 'period', '$year');
    expect(
      tiles(),
      unorderedEquals([
        ('Oldie', 1),
        ('Hit', [3, 30, 370].where((d) => daysAgo(d).year == year).length),
      ]),
    );

    // A range of days, typed into the date range picker.
    await choose(tester, 'period', 'Choose period…');
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    String typed(DateTime d) => DateFormat.yMd('en').format(d);
    await tester.enterText(find.byType(TextField).first, typed(daysAgo(370)));
    await tester.enterText(find.byType(TextField).last, typed(daysAgo(30)));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(tiles(), [('Oldie', 1), ('Hit', 2)]);
    expect(
      find.text('${date(daysAgo(370))} – ${date(daysAgo(30))}'),
      findsOneWidget,
    );
    // The chips fit on a narrow phone with large text: no overflow.
    tester.view.physicalSize =
        const Size(320, 640) * tester.view.devicePixelRatio;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await app.dispose(tester);
  });

  testWidgets('more than ten played songs are shown on demand', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      final ids = [
        for (var i = 0; i < 12; i++)
          await app.songs.createSong(source: '{title: Song $i}'),
      ];
      await gig(app, 'A', daysAgo(3), ids);
    });
    await tester.pumpWidget(app.build(home: const SetsScreen()));
    await tester.pumpAndSettle();
    await openRepertoire(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('repertoire-show-all')), findsOneWidget);
    expect(find.text('Show all 12'), findsOneWidget);
    await tester.tap(find.byKey(const Key('repertoire-show-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('repertoire-show-all')), findsNothing);
    await app.dispose(tester);
  });

  group('the other bands of the organization (#1802)', () {
    /// Ann, a member of Rock: Rock played Ballad (its own set), Jazz Ballad
    /// and Tune; nobody played Lonely.
    Future<TestApp> org(
      WidgetTester tester, {
      bool dates = true,
      int tuneDaysAgo = 400,
    }) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': 'en',
          'currentBandId': 'b1',
          'currentLibraryId': 'o1',
        },
        user: _ann,
      );
      app.backend.addBand('b1', 'Rock', admin: _bob, organizationId: 'o1');
      app.backend.addMember('b1', _ann, BandRole.member);
      await tester.runAsync(() async {
        await app.db
            .into(app.db.organizations)
            .insert(OrganizationsCompanion.insert(id: 'o1', name: 'Org'));
        await app.db
            .into(app.db.bands)
            .insert(
              BandsCompanion.insert(
                id: 'b1',
                name: 'Rock',
                organizationId: const Value('o1'),
              ),
            );
        final songs = TestApp.songsIn(app, 'o1');
        final ballad = await songs.createSong(source: '{title: Ballad}');
        final tune = await songs.createSong(source: '{title: Tune}');
        await songs.createSong(source: '{title: Lonely}');
        await gig(app, 'Spring', daysAgo(10), [ballad], bandId: 'b1');
        for (final (band, name, song, days) in [
          ('b1', 'Rock', ballad, [10]),
          ('b2', 'Jazz', ballad, [10, 20]),
          ('b2', 'Jazz', tune, [tuneDaysAgo]),
        ]) {
          await app.db
              .into(app.db.orgPlays)
              .insert(
                OrgPlaysCompanion.insert(
                  organizationId: 'o1',
                  songId: song,
                  bandId: band,
                  bandName: name,
                  playCount: days.length,
                  lastPlayed: daysAgo(days.first),
                  playDates: Value(
                    dates ? [for (final d in days) daysAgo(d)] : null,
                  ),
                ),
              );
        }
        await app.db
            .into(app.db.syncCursors)
            .insert(
              SyncCursorsCompanion.insert(
                scope: 'o1',
                collection: SyncCollection.orgPlays,
                revision: Value(
                  DateTime(2026, 11, 19).millisecondsSinceEpoch ~/ 1000,
                ),
              ),
            );
      });
      await tester.pumpWidget(app.build(home: const SetsScreen()));
      await tester.pumpAndSettle();
      await openRepertoire(tester);
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('a member sees another band and all bands together', (
      tester,
    ) async {
      final app = await org(tester);
      expect(find.text('Repertoire of Rock'), findsOneWidget);
      expect(playedTiles(tester), [('Ballad', 1)]);
      expect(find.text('As of Nov 19, 2026'), findsNothing);

      await choose(tester, 'scope', 'Jazz');
      expect(find.text('Repertoire of Jazz'), findsOneWidget);
      expect(find.text('As of Nov 19, 2026'), findsOneWidget);
      expect(playedTiles(tester), [('Ballad', 2)]);

      await choose(tester, 'scope', 'Whole organization');
      expect(playedTiles(tester), [('Ballad', 3)]);
      await choose(tester, 'period', 'All time');
      expect(playedTiles(tester), [('Ballad', 3), ('Tune', 1)]);
      expect(find.text('Never played (1)'), findsOneWidget);
      expect(
        find.text('Songs of the library that were in no past set of any band'),
        findsOneWidget,
      );
      await app.dispose(tester);
    });

    testWidgets('a year long ago stays chosen for a band that did not play '
        'then, also in the date range picker', (tester) async {
      final app = await org(tester, tuneDaysAgo: 12 * 366);
      final year = daysAgo(12 * 366).year;
      await choose(tester, 'scope', 'Jazz');
      await choose(tester, 'period', '$year');
      expect(playedTiles(tester), [('Tune', 1)]);
      await choose(tester, 'scope', 'Rock');
      expect(playedTiles(tester), isEmpty);
      await choose(tester, 'period', 'Choose period…');
      expect(find.byType(DateRangePickerDialog), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await app.dispose(tester);
    });

    testWidgets('without dates from the server a hint asks for a sync', (
      tester,
    ) async {
      final app = await org(tester, dates: false);
      await choose(tester, 'scope', 'Whole organization');
      expect(find.byKey(const Key('repertoire-not-loaded')), findsOneWidget);
      expect(playedTiles(tester), isEmpty);
      // The own band needs no server.
      await choose(tester, 'scope', 'Rock');
      expect(playedTiles(tester), [('Ballad', 1)]);
      await app.dispose(tester);
    });
  });

  testWidgets('the song list sorts and filters by the band\'s plays', (
    tester,
  ) async {
    final app = await local(tester);
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    await tester.pumpAndSettle();

    List<String> titles() => [
      for (final tile in tester.widgetList<SongTile>(find.byType(SongTile)))
        tile.song.title,
    ];
    expect(titles(), ['Fresh', 'Hit', 'Oldie']);

    await tester.tap(find.byKey(const Key('songs-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last played').last);
    await tester.pumpAndSettle();
    expect(titles(), ['Hit', 'Oldie', 'Fresh']);
    expect(find.text('Last played on ${date(daysAgo(3))}'), findsOneWidget);
    expect(find.text('Never played'), findsWidgets);

    // One menu for the plays (#816), the last of the filters.
    final played = find.byKey(const Key('songs-played'));
    Future<void> choose(String filter) async {
      await tester.tap(played);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('songs-played-$filter')));
      await tester.pumpAndSettle();
    }

    expect(
      find.descendant(of: played, matching: find.text('Played')),
      findsOne,
    );
    await choose('never');
    expect(titles(), ['Fresh']);
    expect(
      find.descendant(of: played, matching: find.text('Never played')),
      findsOne,
    );
    await choose('stale');
    expect(titles(), ['Oldie']);
    await choose('all');
    expect(titles(), ['Hit', 'Oldie', 'Fresh']);
    expect(BandView.local.staleAfterMonths, 6);
    await app.dispose(tester);
  });
}
