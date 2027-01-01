import 'dart:io';

import 'package:chordpro/chordpro.dart' show PartAnchor;
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

typedef _Device = ({AppDatabase db, SyncEngine engine, SongRepository songs});

/// Personal adjustments of one song changed on two devices of a person
/// (#2028): the whole adjustment of one overwrote the other's.
void main() {
  late FakeSyncBackend server;
  late Directory dir;
  late _Device tablet;
  late _Device phone;
  final id = SyncEngine.overlayServerId('ann', 's1');

  Future<_Device> device() async {
    final db = AppDatabase(NativeDatabase.memory());
    final storage = FileAttachmentStorage(dir);
    final bands = BandService(db, server);
    await bands.refresh();
    return (
      db: db,
      engine: SyncEngine(
        db,
        server,
        bands,
        copies: BandCopyService(db, storage),
      ),
      songs: SongRepository(db, storage, libraryId: 'o1', userId: 'ann'),
    );
  }

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = Directory.systemTemp.createTempSync('setding_sync');
    server = FakeSyncBackend(user: _ann);
    server.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    server.putSong(
      const RemoteSong(
        id: 's1',
        organizationId: 'o1',
        title: 'Song',
        chordpro: '{title: Song}',
      ),
    );
    tablet = await device();
    phone = await device();
    for (final d in [tablet, phone]) {
      await d.engine.sync();
    }
  });
  tearDown(() async {
    await tablet.db.close();
    await phone.db.close();
    dir.deleteSync(recursive: true);
  });

  Future<void> change(_Device d, SongOverlay Function(SongOverlay) f) =>
      d.songs.updateOverlay('s1', f);

  /// Both devices and the server agree on the adjustment.
  Future<SongOverlay> settled() async {
    for (final d in [tablet, phone, tablet]) {
      await d.engine.sync();
      expect(await d.db.select(d.db.syncOutbox).get(), isEmpty);
    }
    final a = await tablet.songs.getOverlay('s1');
    final b = await phone.songs.getOverlay('s1');
    expect(SyncEngine.overlayData(a), SyncEngine.overlayData(b));
    expect(a.midi, b.midi);
    return a;
  }

  for (final existing in [true, false]) {
    test('different fields changed on two devices are both kept '
        '(${existing ? 'known to both' : 'new on both'})', () async {
      if (existing) {
        await change(tablet, (o) => o.copyWith(transpose: 1));
        await settled();
      }
      await change(phone, (o) => o.copyWith(fontScale: 1.5));
      await change(
        tablet,
        (o) => o.copyWith(notes: const Value('Solo'), midi: const Value(null)),
      );
      final o = await settled();
      expect((o.notes, o.fontScale), ('Solo', 1.5));
      expect(o.transpose, existing ? 1 : 0);
    });
  }

  test('a field that was reset stays reset', () async {
    await change(
      tablet,
      (o) => o.copyWith(
        transpose: 3,
        notes: const Value('Old'),
        stackedChoruses: const Value(false),
      ),
    );
    await settled();
    await change(phone, (o) => o.copyWith(fontScale: 2));
    await change(
      tablet,
      (o) => o.copyWith(
        transpose: 0,
        notes: const Value(null),
        stackedChoruses: const Value(null),
      ),
    );
    final o = await settled();
    expect((o.transpose, o.notes, o.stackedChoruses), (0, null, null));
    expect(o.fontScale, 2);
  });

  test('for the same field the last one sent wins', () async {
    await change(tablet, (o) => o.copyWith(transpose: 1));
    await settled();
    await change(tablet, (o) => o.copyWith(transpose: 2));
    await change(phone, (o) => o.copyWith(transpose: 7));
    expect((await settled()).transpose, 7);
  });

  test('the keyboard program and the notes are kept apart', () async {
    await change(tablet, (o) => o.copyWith(transpose: 1));
    await settled();
    await change(
      phone,
      (o) => o.copyWith(midi: const Value(MidiProgram(program: 5))),
    );
    await change(tablet, (o) => o.copyWith(notes: const Value('Solo')));
    final o = await settled();
    expect(o.midi, const MidiProgram(program: 5));
    expect(o.notes, 'Solo');
  });

  group('notes on song parts (ADR-0091)', () {
    PartAnchor at(String key) => PartAnchor.parse(key)!;
    Future<void> note(_Device d, String key, String text) => change(
      d,
      (o) => o.copyWith(
        partNotes: Value((o.partNotes ?? const PartNotes()).put(at(key), text)),
      ),
    );

    for (final existing in [true, false]) {
      test('notes written on two devices are both kept '
          '(${existing ? 'known to both' : 'new on both'})', () async {
        if (existing) {
          await note(tablet, 'bridge', 'Toms');
          await settled();
        }
        await note(tablet, 'chorus||2', 'Break');
        await note(phone, 'verse|1|1', 'Hi-hat');
        final o = await settled();
        expect(
          o.partNotes,
          PartNotes({
            if (existing) 'bridge': 'Toms',
            'chorus||2': 'Break',
            'verse|1|1': 'Hi-hat',
          }),
        );
      });
    }

    test('a deleted note stays deleted beside a new one', () async {
      await note(tablet, 'chorus||2', 'Break');
      await settled();
      await note(tablet, 'chorus||2', '');
      await note(phone, 'chorus', 'Ride');
      expect((await settled()).partNotes, const PartNotes({'chorus': 'Ride'}));
      expect(
        server.overlays[id]!.data.keys.where((k) => k.startsWith('part_note')),
        ['part_note:chorus'],
      );
    });

    for (final pending in [false, true]) {
      // The state the upgrade to schema 69 leaves (migration_test.dart).
      test('a device that is updated later gets the notes of the other one'
          '${pending ? ', also with a change to send' : ''}', () async {
        await note(tablet, 'chorus||2', 'Break');
        await settled();
        await phone.db.customStatement(
          'UPDATE personal_overlays SET revision = -1, part_notes = NULL, '
          "synced_data = json_remove(synced_data, '\$.\"part_note:chorus||2\"')",
        );
        await phone.db.customStatement(
          "DELETE FROM sync_cursors WHERE collection = 'overlays'",
        );
        if (pending) await change(phone, (o) => o.copyWith(transpose: 3));
        final o = await settled();
        expect(o.partNotes, const PartNotes({'chorus||2': 'Break'}));
        expect(o.transpose, pending ? 3 : 0);
      });
    }

    test('for the same note the last one sent wins', () async {
      await note(tablet, 'chorus', 'Ride');
      await settled();
      await note(tablet, 'chorus', 'Crash');
      await note(phone, 'chorus', 'Hi-hat');
      expect((await settled()).partNotes![at('chorus')], 'Hi-hat');
    });
  });

  test('fields of a newer app stay', () async {
    await change(tablet, (o) => o.copyWith(transpose: 1));
    await settled();
    server.putOverlay(
      RemoteOverlay(
        id: id,
        userId: 'ann',
        songId: 's1',
        data: {
          ...server.overlays[id]!.data,
          'from_the_future': 1,
          'note_space': 'enormous',
        },
      ),
    );
    await change(tablet, (o) => o.copyWith(transpose: 2));
    await settled();
    expect(server.overlays[id]!.data['from_the_future'], 1);
    expect(server.overlays[id]!.data['note_space'], 'enormous');
    expect(server.overlays[id]!.data['transpose'], 2);
  });

  test('a change made while the last one is sent stays', () async {
    await change(tablet, (o) => o.copyWith(transpose: 1));
    await settled();
    await change(tablet, (o) => o.copyWith(transpose: 2));
    server.beforePushOverlay = () async {
      server.beforePushOverlay = null;
      await change(tablet, (o) => o.copyWith(notes: const Value('Late')));
    };
    await tablet.engine.sync();
    final o = await settled();
    expect((o.transpose, o.notes), (2, 'Late'));
  });
}
