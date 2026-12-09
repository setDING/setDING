import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/other_band_sets.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_repository.dart';

/// Copying a set of another band as a new set of the own band (ADR-0081 §6,
/// #1679).
void main() {
  late AppDatabase db;
  late Directory dir;
  late SetRepository sets;
  late String song;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('setding_copy_other');
    final storage = FileAttachmentStorage(dir);
    song = await SongRepository(
      db,
      storage,
    ).createSong(source: '{title: Amazing}\n{key: G}');
    sets = SetRepository(db, storage);
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('the copy takes the name, the songs and markers in order and the '
      'sequences; no date, no transposition, no frozen values', () async {
    final source = OtherBandSet(
      id: 'sunday',
      bandId: 'praise',
      name: ' Sunday service ',
      gigDate: DateTime(2026, 12, 13),
      venue: 'Church',
      items: [
        const OtherBandSetItem(
          id: 'm1',
          type: SetItemType.marker,
          icon: 'announcement',
          note: 'Welcome',
        ),
        OtherBandSetItem(
          id: 'i1',
          type: SetItemType.song,
          songId: song,
          transpose: -2,
          sequence: 'V C V C',
          played: const PlayedValues(key: 'F', tempo: 70),
        ),
        // A song this device does not have (yet) keeps its ID.
        const OtherBandSetItem(
          id: 'i2',
          type: SetItemType.song,
          songId: 'elsewhere',
          transpose: 3,
        ),
      ],
    );
    final id = await sets.copyFromOtherBand(source);

    final copy = (await sets.getSet(id))!;
    expect(copy.id, isNot('sunday'));
    expect(copy.name, 'Sunday service');
    expect(copy.gigDate, isNull);
    expect(copy.venue, isNull);
    expect(copy.origin, 'sunday');
    expect(copy.bandId, localBandId);
    expect(copy.lineupCustom, isFalse);

    final items =
        await (db.select(db.setItems)..where((i) => i.setId.equals(id))).get()
          ..sort((a, b) => a.position.compareTo(b.position));
    expect(
      [for (final i in items) i.type],
      [SetItemType.marker, SetItemType.song, SetItemType.song],
    );
    expect((items[0].icon, items[0].note), ('announcement', 'Welcome'));
    expect(
      (items[1].songId, items[1].transpose, items[1].sequence, items[1].played),
      (song, 0, 'V C V C', null),
    );
    expect(
      (items[2].songId, items[2].missingSongId, items[2].transpose),
      (null, 'elsewhere', 0),
    );
    // The items are new ones, not those of the other band.
    expect(items.map((i) => i.id), isNot(contains('i1')));
  });
}
