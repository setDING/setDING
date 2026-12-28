import 'dart:io';

import 'package:chordpro/chordpro.dart' as cp;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/play_history.dart';
import 'package:setding/data/set_dates.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_repository.dart';

void main() {
  late AppDatabase db;
  late Directory dir;
  late SongRepository songs;
  late SetRepository sets;
  late ArrangementRepository arrangements;
  late PlayHistoryRepository history;
  final today = DateTime(2026, 11, 20, 15);
  DateTime daysAgo(int days) =>
      DateTime(today.year, today.month, today.day - days);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    dir = await Directory.systemTemp.createTemp('setding_history');
    final storage = FileAttachmentStorage(dir);
    songs = SongRepository(db, storage);
    sets = SetRepository(db, storage);
    arrangements = ArrangementRepository(db);
    history = PlayHistoryRepository(db);
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  /// A set of [bandId] on [date] with [songIds] in this order, as the sync
  /// stores it: without frozen values.
  Future<String> gig(
    String name,
    DateTime? date,
    List<String> songIds, {
    String bandId = localBandId,
  }) async {
    final id = await SetRepository(
      db,
      FileAttachmentStorage(dir),
      bandId: bandId,
    ).createSet(name: name, gigDate: date);
    for (final (position, songId) in songIds.indexed) {
      await db
          .into(db.setItems)
          .insert(
            SetItemsCompanion.insert(
              id: '$id-$position',
              setId: id,
              songId: Value(songId),
              position: position,
              type: SetItemType.song,
            ),
          );
    }
    return id;
  }

  Future<SongPlays> plays(String songId) =>
      history.watchSongPlays(localBandId, songId, today: today).first;

  test('resolves key, tempo and sequence from song, band and set item', () {
    final song = SongEntry(
      id: 's',
      libraryId: localBandId,
      chordproSource: '',
      title: 'S',
      songKey: 'D',
      tempo: 90,
      sequence: 'V C',
      chordproProblems: 0,
      chordproConversions: 0,
      revision: 0,
      updatedAt: today,
      deleted: false,
      purged: false,
    );
    const arrangement = BandArrangement(
      bandId: localBandId,
      songId: 's',
      transpose: 2,
      tempo: 100,
      revision: 0,
      deleted: false,
    );
    const item = SetItemEntry(
      id: 'i',
      setId: 'set',
      songId: 's',
      position: 0,
      transpose: -1,
      type: SetItemType.song,
    );
    expect(
      resolvePlayed(song: song, arrangement: arrangement, item: item),
      const PlayedValues(key: 'Eb', tempo: 100, sequence: 'V C'),
    );
    expect(
      resolvePlayed(song: song, arrangement: null, item: item),
      const PlayedValues(key: 'Db', tempo: 90, sequence: 'V C'),
    );
  });

  test(
    'counts each past set once, newest first, derived until frozen',
    () async {
      final song = await songs.createSong(
        source: '{title: S}\n{key: G}\n{tempo: 80}',
      );
      final other = await songs.createSong(source: '{title: Other}');
      await gig('Twice', daysAgo(30), [song, other, song]);
      await gig('Old', daysAgo(400), [song]);
      await gig('Today', daysAgo(0), [song]);
      await gig('Undated', null, [song]);
      final deleted = await gig('Deleted', daysAgo(10), [song]);
      await sets.deleteSet(deleted);
      await gig('Without the song', daysAgo(5), [other]);

      final result = await plays(song);
      expect(result.plays.map((p) => p.setName), ['Twice', 'Old']);
      expect(result.total, 2);
      expect(result.lastYear, 1);
      expect(result.last!.date, daysAgo(30));
      expect(result.first!.setName, 'Old');
      // Nothing frozen: derived from today's song and arrangement.
      expect(result.plays.every((p) => p.approximate), isTrue);
      expect(result.last!.values, const PlayedValues(key: 'G', tempo: 80));
      // 'Without the song' has only the other one.
      expect((await plays(other)).total, 2);
    },
  );

  test('a gig today with a time counts two hours after its start, one '
      'without a time the next day (#1902)', () async {
    final song = await songs.createSong(source: '{title: S}');
    final at = DateTime(today.year, today.month, today.day);
    await gig('Morning', at.add(const Duration(hours: 12, minutes: 30)), [
      song,
    ]);
    await gig('Exactly', at.add(const Duration(hours: 13)), [song]);
    await gig('Still on', at.add(const Duration(hours: 13, minutes: 1)), [
      song,
    ]);
    await gig('No time', at, [song]);

    expect((await plays(song)).plays.map((p) => p.setName), [
      'Exactly',
      'Morning',
    ]);
    expect(
      (await history.watchLastPlayed(localBandId, today: today).first)[song],
      at.add(const Duration(hours: 13)),
    );
    final r = await history
        .watchRepertoire(localBandId, localBandId, today: today)
        .first;
    expect(r.songs.single.total, 2);

    // The next day, every date of today is played.
    final tomorrow = at.add(const Duration(days: 1));
    expect(
      (await history.watchSongPlays(localBandId, song, today: tomorrow).first)
          .total,
      4,
    );
  });

  test('a further date with a time counts two hours after its start '
      '(#1902)', () async {
    final at = DateTime(today.year, today.month, today.day);
    final id = await sets.createSet(
      name: 'Services',
      gigDate: at.add(const Duration(hours: 9)),
      extraDates: [at.add(const Duration(hours: 14))],
    );
    final set = (await sets.getSet(id))!;
    expect(set.playedDates(today), [at.add(const Duration(hours: 9))]);
    expect(set.playedDates(at.add(const Duration(hours: 16))), set.dates);
  });

  test('plays of other bands count by the same rule on this device '
      '(#1902)', () async {
    final song = await songs.createSong(source: '{title: S}');
    final unplayed = await songs.createSong(source: '{title: Soon}');
    final at = DateTime(today.year, today.month, today.day);
    Future<void> orgPlay(String songId, String band, List<DateTime> dates) => db
        .into(db.orgPlays)
        .insert(
          OrgPlaysCompanion.insert(
            organizationId: localBandId,
            songId: songId,
            bandId: band,
            bandName: band,
            playCount: dates.length,
            lastPlayed: dates.reduce((a, b) => b.isAfter(a) ? b : a),
            playDates: Value(dates),
          ),
        );
    // The server sends every date that has started.
    await orgPlay(song, 'b1', [
      daysAgo(3),
      at.add(const Duration(hours: 10)),
      at.add(const Duration(hours: 14)),
    ]);
    await orgPlay(song, 'b2', [at]);
    await orgPlay(unplayed, 'b1', [at.add(const Duration(hours: 14))]);

    final org = await history
        .watchOrgRepertoire(localBandId, today: today)
        .first;
    final byTitle = {for (final s in org.songs) s.title: s};
    expect(byTitle['S']!.total, 2);
    expect(byTitle['S']!.last, at.add(const Duration(hours: 10)));
    expect(byTitle['Soon']!.total, 0);

    final others = await history.watchOtherBands(song, today: today).first;
    expect(
      [for (final p in others) (p.bandId, p.playCount, p.lastPlayed)],
      [('b1', 2, at.add(const Duration(hours: 10)))],
    );

    final usage = await history
        .watchLibraryUsage(localBandId, today: today)
        .first;
    expect([for (final s in usage.unplayed) s.title], ['Soon']);
  });

  test('freezes the sets whose gig day has come, within the window', () async {
    final song = await songs.createSong(source: '{title: S}\n{key: D}');
    await arrangements.save(localBandId, song, transpose: 2);
    final todaySet = await gig('Today', daysAgo(0), [song]);
    await gig('Last week', daysAgo(7), [song]);
    await gig('Long ago', daysAgo(30), [song]);
    await gig('Tomorrow', daysAgo(-1), [song]);

    expect(await history.freeze(localBandId, today: today), 2);
    // A second run finds nothing left.
    expect(await history.freeze(localBandId, today: today), 0);

    Future<PlayedValues?> played(String name) async {
      final set = (await sets.watchSets().first).firstWhere(
        (s) => s.set.name == name,
      );
      return (await sets.getItems(set.set.id)).single.item.played;
    }

    expect(await played('Today'), const PlayedValues(key: 'E'));
    expect(await played('Last week'), const PlayedValues(key: 'E'));
    expect(await played('Long ago'), isNull);
    expect(await played('Tomorrow'), isNull);

    // A later change of the band's key changes only what is not frozen.
    await arrangements.save(localBandId, song, transpose: 0);
    final result = await plays(song);
    expect(
      {for (final p in result.plays) p.setName: (p.values.key, p.approximate)},
      {'Last week': ('E', false), 'Long ago': ('D', true)},
    );
    // The gig of today counts from tomorrow on.
    expect(result.plays.any((p) => p.setId == todaySet), isFalse);
  });

  test(
    'changing a song of a past set by hand updates what was played',
    () async {
      final song = await songs.createSong(source: '{title: S}\n{key: A}');
      final past = await gig('Past', daysAgo(60), [song]);
      // Upcoming by the real clock, which refreshItems() compares with
      // (#954: three days after the fixed [today] was the real today).
      final upcoming = await gig(
        'Upcoming',
        DateTime.now().add(const Duration(days: 3)),
        [song],
      );
      final pastItem = (await sets.getItems(past)).single.item;
      final upcomingItem = (await sets.getItems(upcoming)).single.item;

      await sets.setItemTranspose(pastItem.id, 2);
      await sets.setItemSequence(pastItem.id, 'V C V');
      await sets.setItemTranspose(upcomingItem.id, 2);

      final items = await db.select(db.setItems).get();
      final byId = {for (final i in items) i.id: i};
      expect(
        byId[pastItem.id]!.played,
        const PlayedValues(key: 'B', sequence: 'V C V'),
      );
      expect(byId[upcomingItem.id]!.played, isNull);
      expect((await plays(song)).last!.approximate, isFalse);
    },
  );

  test('a band changing its sets marks them for the sync', () async {
    await db
        .into(db.bands)
        .insert(BandsCompanion.insert(id: 'b1', name: 'Rock'));
    final song = await songs.createSong(source: '{title: S}');
    final id = await gig('Gig', daysAgo(1), [song], bandId: 'b1');
    await db.delete(db.syncOutbox).go();

    expect(await history.freeze('b1', today: today), 1);
    final outbox = await db.select(db.syncOutbox).get();
    expect(outbox.map((e) => e.recordId), [id]);
  });

  test(
    'knows when each song was last played and the most played key',
    () async {
      final a = await songs.createSong(source: '{title: A}\n{key: C}');
      final b = await songs.createSong(source: '{title: B}');
      final newest = await gig('Newest', daysAgo(3), [a]);
      await gig('Middle', daysAgo(20), [a, b]);
      await gig('Oldest', daysAgo(50), [a]);
      await gig('Next', daysAgo(-5), [a, b]);
      final newestItem = (await sets.getItems(newest)).single.item;
      await sets.setItemTranspose(newestItem.id, 2);

      expect(await history.watchLastPlayed(localBandId, today: today).first, {
        a: daysAgo(3),
        b: daysAgo(20),
      });
      final most = (await plays(a)).mostPlayedKey!;
      expect(
        (most.key.format(cp.ChordNotation.international), most.count),
        ('C', 2),
      );
    },
  );

  test('a tie of keys goes to the more recent one', () async {
    final a = await songs.createSong(source: '{title: A}\n{key: C}');
    final recent = await gig('Recent', daysAgo(3), [a]);
    await gig('Older', daysAgo(20), [a]);
    await sets.setItemTranspose(
      (await sets.getItems(recent)).single.item.id,
      7,
    );
    final most = (await plays(a)).mostPlayedKey!;
    expect(
      (most.key.format(cp.ChordNotation.international), most.count),
      ('G', 1),
    );
  });

  test('a song added to a past set is frozen as it is now', () async {
    final song = await songs.createSong(source: '{title: S}\n{key: F}');
    final past = await sets.createSet(name: 'Past', gigDate: daysAgo(40));
    // Adding a song compares with the real clock, not with [today].
    final upcoming = await sets.createSet(
      name: 'Next',
      gigDate: DateTime.now().add(const Duration(days: 2)),
    );
    await sets.addSongs(past, [song]);
    await sets.addSongs(upcoming, [song]);
    expect(
      (await sets.getItems(past)).single.item.played,
      const PlayedValues(key: 'F'),
    );
    expect((await sets.getItems(upcoming)).single.item.played, isNull);
  });

  group('repertoire', () {
    Future<Repertoire> repertoire() =>
        history.watchRepertoire(localBandId, localBandId, today: today).first;

    test('counts the plays of every song of the library', () async {
      final hit = await songs.createSong(source: '{title: Hit}');
      final old = await songs.createSong(source: '{title: Oldie}');
      final dusty = await songs.createSong(source: '{title: Dusty}');
      final fresh = await songs.createSong(source: '{title: Fresh}');
      final gone = await songs.createSong(source: '{title: Gone}');
      await songs.deleteSong(gone);
      await gig('A', daysAgo(5), [hit, hit]);
      await gig('B', daysAgo(40), [hit, dusty]);
      await gig('C', daysAgo(400), [old, old]);
      await gig('D', daysAgo(500), [old]);
      await gig('Next', daysAgo(-3), [fresh]);
      final deleted = await gig('Deleted', daysAgo(10), [fresh]);
      await sets.deleteSet(deleted);
      await db
          .into(db.bands)
          .insert(BandsCompanion.insert(id: 'other', name: 'Other'));
      await gig('Other band', daysAgo(2), [fresh], bandId: 'other');

      final r = await repertoire();
      final lastYear = PlayPeriod.lastYear(today);
      final byTitle = {for (final s in r.songs) s.title: s};
      expect(byTitle.keys, unorderedEquals(['Hit', 'Oldie', 'Dusty', 'Fresh']));
      expect(
        (
          byTitle['Hit']!.total,
          byTitle['Hit']!.playsIn(lastYear),
          byTitle['Hit']!.last,
        ),
        (2, 2, daysAgo(5)),
      );
      expect(
        (byTitle['Oldie']!.total, byTitle['Oldie']!.playsIn(lastYear)),
        (2, 0),
      );
      expect(byTitle['Fresh']!.last, isNull);

      expect(
        [for (final s in r.played(lastYear)) s.song.title],
        ['Hit', 'Dusty'],
      );
      // A tie goes to the song played more recently.
      expect(
        [for (final s in r.played(PlayPeriod.all)) s.song.title],
        ['Hit', 'Oldie', 'Dusty'],
      );
      expect(
        [
          for (final s in r.played(PlayPeriod.all, ascending: true))
            (s.song.title, s.count),
        ],
        [('Dusty', 1), ('Hit', 2), ('Oldie', 2)],
      );
      // A range includes its first and last day.
      expect(
        [
          for (final s in r.played(PlayPeriod.range(daysAgo(40), daysAgo(5))))
            (s.song.title, s.count),
        ],
        [('Hit', 2), ('Dusty', 1)],
      );
      expect([
        for (final s in r.played(PlayPeriod.range(daysAgo(39), daysAgo(6))))
          s.song.title,
      ], isEmpty);
      expect(
        r.years,
        {
          for (final d in [5, 40, 400, 500]) daysAgo(d).year,
        }.toList(),
      );
      expect([for (final s in r.notPlayedFor(6)) s.song.title], ['Oldie']);
      expect(
        [for (final s in r.notPlayedFor(1)) s.song.title],
        ['Oldie', 'Dusty'],
      );
      expect([for (final s in r.neverPlayed) s.song.title], ['Fresh']);
      expect(staleBefore(DateTime(2026, 3, 31), 1), DateTime(2026, 2, 31));
    });

    test('sums up the versions of a song (#1974)', () async {
      final e = await songs.createSong(source: '{title: Holy}');
      final ch = await songs.createSong(source: '{title: Heilig}');
      final short = await songs.createSong(source: '{title: Holy short}');
      final hit = await songs.createSong(source: '{title: Hit}');
      final gone = await songs.createSong(source: '{title: Gone}');
      final lost = await songs.createSong(source: '{title: Lost}');
      final lost2 = await songs.createSong(source: '{title: Also lost}');
      final trashed = await songs.createSong(source: '{title: Trashed}');
      await songs.linkLanguageVersions(e, ch);
      await songs.linkLanguageVersions(e, short);
      await songs.linkLanguageVersions(lost, lost2);
      await songs.linkLanguageVersions(gone, trashed);
      // Both versions in one set are two plays.
      await gig('A', daysAgo(5), [e, ch, hit]);
      await gig('B', daysAgo(12), [ch, hit]);
      await gig('C', daysAgo(400), [e, gone]);
      await gig('D', daysAgo(410), [e]);
      await songs.deleteSong(trashed);

      final r = await repertoire();
      List<(String, int, List<(String, int)>)> rows(List<WorkPlayStats> l) => [
        for (final w in l)
          (
            w.song.title,
            w.count,
            [
              if (w.hasVersions)
                for (final v in w.versions) (v.song.title, v.count),
            ],
          ),
      ];
      // The most played version of the period names the song.
      final lastYear = PlayPeriod.lastYear(today);
      final inYear = rows(r.played(lastYear));
      expect(inYear, hasLength(2));
      expect((inYear[0].$1, inYear[0].$2), ('Heilig', 3));
      expect(inYear[0].$3, [('Heilig', 2), ('Holy', 1), ('Holy short', 0)]);
      expect((inYear[1].$1, inYear[1].$2), ('Hit', 2));
      expect(inYear[1].$3, isEmpty);
      final all = rows(r.played(PlayPeriod.all));
      expect(
        [for (final w in all) (w.$1, w.$2)],
        [('Holy', 5), ('Hit', 2), ('Gone', 1)],
      );
      expect(all[0].$3, [('Holy', 3), ('Heilig', 2), ('Holy short', 0)]);
      expect(
        [for (final w in r.played(PlayPeriod.all, ascending: true)) w.count],
        [1, 2, 5],
      );
      // A version nobody played is not listed while another one is played.
      expect([for (final w in r.neverPlayed) w.song.title], ['Also lost']);
      expect(r.neverPlayed.single.versions, hasLength(2));
      // The last play of any version counts.
      final stale = r.notPlayedFor(6).single;
      expect(
        (stale.song.title, stale.hasVersions, stale.last),
        ('Gone', false, daysAgo(400)),
      );
    });

    test('a year includes its first and last day', () {
      final year = PlayPeriod.year(2025);
      expect(year.contains(DateTime(2024, 12, 31)), isFalse);
      expect(year.contains(DateTime(2025)), isTrue);
      expect(year.contains(DateTime(2025, 12, 31)), isTrue);
      expect(year.contains(DateTime(2026)), isFalse);
      expect(year, PlayPeriod.year(2025));
      expect(year, isNot(PlayPeriod.range(year.from!, year.to!)));
    });
  });
}
