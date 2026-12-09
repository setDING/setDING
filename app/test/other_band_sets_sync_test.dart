import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/account_cleanup.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/other_band_sets.dart';
import 'package:setding/data/other_band_sets_providers.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';

/// The sets of the other bands of the organization on the device
/// (ADR-0081, #1678).
const _leo = AuthUser(id: 'leo', email: 'leo@example.test', name: 'Leo');
const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

void main() {
  late AppDatabase db;
  late Directory dir;
  late FakeSyncBackend server;
  late SyncEngine engine;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('setding_other_sets');
    server = FakeSyncBackend(user: _ann);
    server.addBand('b1', 'Rock', admin: _leo, organizationId: 'o1');
    server.addBand('b2', 'Worship', admin: _leo, organizationId: 'o1');
    engine = SyncEngine(
      db,
      server,
      BandService(db, server),
      copies: BandCopyService(db, FileAttachmentStorage(dir)),
    );
    server.putSong(
      const RemoteSong(
        id: 's1',
        organizationId: 'o1',
        title: 'Amazing',
        chordpro: '{title: Amazing}\n{key: G}',
      ),
    );
    server.putArrangement(
      const RemoteArrangement(
        id: 'a1',
        bandId: 'b2',
        songId: 's1',
        transpose: 2,
        tempo: 72,
      ),
      by: 'leo',
    );
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  void putSet(String id, {String band = 'b2', DateTime? gig}) => server.putSet(
    RemoteSet(
      id: id,
      bandId: band,
      name: id,
      gigDate: gig,
      venue: 'Church',
      items: [
        const RemoteSetItem(
          id: 'm1',
          type: SetItemType.marker,
          icon: 'announcement',
          note: 'Welcome',
        ),
        RemoteSetItem(
          id: '$id-s1',
          type: SetItemType.song,
          songId: 's1',
          note: 'Start a cappella',
          transpose: 1,
        ),
      ],
      lineup: const ['leo'],
      lineupCustom: true,
    ),
    by: 'leo',
  );

  Future<OtherBandSets> stored() =>
      watchOtherBandSets(db, 'ann').first.then((s) => s.ofOrganization('o1'));

  test('a set planner gets the other bands\' sets of the past 12 months and '
      'the upcoming ones, without notes of song items', () async {
    server.addMember('b1', _ann, BandRole.planner);
    putSet('next', gig: today.add(const Duration(days: 7)));
    putSet('last', gig: today.subtract(const Duration(days: 30)));
    putSet('old', gig: DateTime(today.year - 2, today.month, today.day));
    putSet('draft');
    putSet('own', band: 'b1', gig: today.add(const Duration(days: 1)));
    await engine.sync();

    final data = await stored();
    expect(data.fetchedAt, isNotNull);
    expect([for (final s in data.sets) s.id]..sort(), ['last', 'next']);
    expect(data.bands.single.name, 'Worship');
    final next = data.set('next')!;
    expect(next.venue, 'Church');
    expect(next.items.first.isSong, isFalse);
    expect(next.items.first.note, 'Welcome');
    final item = next.items.last;
    expect((item.songId, item.transpose, item.note), ('s1', 1, null));
    // Not frozen: derived from the song (G), the band (+2) and the set
    // item (+1), so approximate.
    final song = await (db.select(
      db.songs,
    )..where((s) => s.id.equals('s1'))).getSingle();
    final values = data.valuesOf(next, item, song)!;
    expect(values.approximate, isTrue);
    expect((values.values.key, values.values.tempo), ('Bb', 72));
    // The sets of other bands are no sets of the device: no own band's set
    // list, no repertoire.
    expect(
      await (db.select(db.setlists)..where((s) => s.bandId.equals('b2'))).get(),
      isEmpty,
    );
  });

  test('frozen values are taken as they are', () async {
    server.addMember('b1', _ann, BandRole.admin);
    server.putSet(
      RemoteSet(
        id: 'played',
        bandId: 'b2',
        name: 'played',
        gigDate: today.subtract(const Duration(days: 3)),
        items: const [
          RemoteSetItem(
            id: 'i1',
            type: SetItemType.song,
            songId: 's1',
            played: PlayedValues(key: 'D', tempo: 90, sequence: 'V C'),
          ),
        ],
      ),
      by: 'leo',
    );
    await engine.sync();
    final data = await stored();
    final set = data.set('played')!;
    final values = data.valuesOf(set, set.items.single, null)!;
    expect(values.approximate, isFalse);
    expect(
      (values.values.key, values.values.tempo, values.values.sequence),
      ('D', 90, 'V C'),
    );
  });

  test('band members get nothing', () async {
    server.addMember('b1', _ann, BandRole.member);
    putSet('next', gig: today);
    await engine.sync();
    expect((await stored()).sets, isEmpty);
  });

  test(
    'every sync replaces the stored sets; a failed fetch keeps them',
    () async {
      final membership = server.addMember('b1', _ann, BandRole.planner);
      putSet('next', gig: today);
      await engine.sync();
      expect((await stored()).sets, hasLength(1));

      server.otherBandSetsFail = true;
      server.members.remove(membership);
      await engine.sync();
      expect((await stored()).sets, hasLength(1));

      server.otherBandSetsFail = false;
      await engine.sync();
      expect((await stored()).sets, isEmpty);
    },
  );

  test(
    'removing the account\'s data forgets its sets of other bands',
    () async {
      server.addMember('b1', _ann, BandRole.planner);
      putSet('next', gig: today);
      await engine.sync();
      expect((await stored()).sets, isNotEmpty);
      await removeAccountData(db, 'ann');
      expect(await db.select(db.otherBandSetsCache).get(), isEmpty);
    },
  );

  test('a song names the sets of other bands within four weeks, the '
      'nearest first (#1680)', () {
    OtherBandSet at(String id, String band, int days, List<String> songs) =>
        OtherBandSet(
          id: id,
          bandId: band,
          name: id,
          gigDate: today.add(Duration(days: days)),
          items: [
            for (final (i, s) in songs.indexed)
              OtherBandSetItem(id: '$id$i', type: SetItemType.song, songId: s),
          ],
        );
    final data = OtherBandSets(
      bands: const [
        (id: 'b2', name: 'Worship', organizationId: 'o1'),
        (id: 'b3', name: 'Youth', organizationId: 'o1'),
      ],
      sets: [
        at('far', 'b2', 29, ['s1']),
        at('past', 'b2', -10, ['s1']),
        at('soon', 'b3', 10, ['s1', 's1', 's2']),
        at('edge', 'b3', -28, ['s2']),
      ],
    );
    final gigs = data.gigsAround(today);
    // Ten days back and ahead are equally near: the upcoming one first.
    expect([for (final g in gigs['s1']!) g.setName], ['soon', 'past']);
    expect(gigs['s1']!.first.bandName, 'Youth');
    expect([for (final g in gigs['s2']!) g.setName], ['soon', 'edge']);
    expect(gigs.containsKey('s3'), isFalse);
  });

  test('a stored value that cannot be read is empty', () {
    expect(OtherBandSets.decode('not json').sets, isEmpty);
  });
}
