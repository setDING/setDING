import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

/// Loses the answer of the next set push after the server stored it.
class _LossyBackend extends FakeSyncBackend {
  _LossyBackend() : super(user: _ann);

  bool loseAnswer = false;

  @override
  Future<RemoteSet> pushSet(RemoteSet set, {required bool create}) async {
    final stored = await super.pushSet(set, create: create);
    if (!loseAnswer) return stored;
    loseAnswer = false;
    throw const BackendException(BackendErrorKind.network);
  }
}

class _Device {
  _Device(this.db, this.dir, this.engine, this.songs, this.sets);

  final AppDatabase db;
  final Directory dir;
  final SyncEngine engine;
  final SongRepository songs;
  final SetRepository sets;

  Future<SetlistEntry> set(String id) =>
      (db.select(db.setlists)..where((s) => s.id.equals(id))).getSingle();

  Future<List<String>> items(String id) async => [
    for (final i in await sets.getItems(id)) i.item.id,
  ];
}

/// Changes of one set on two devices (#2029): sets were "last writer wins",
/// so a device that had been offline overwrote a newer version.
void main() {
  late _LossyBackend server;
  final devices = <_Device>[];

  Future<_Device> device() async {
    final db = AppDatabase(NativeDatabase.memory());
    final dir = Directory.systemTemp.createTempSync('setding_sync');
    final storage = FileAttachmentStorage(dir);
    final bands = BandService(db, server);
    await bands.refresh();
    final d = _Device(
      db,
      dir,
      SyncEngine(db, server, bands, copies: BandCopyService(db, storage)),
      SongRepository(db, storage, libraryId: 'o1', userId: 'ann'),
      SetRepository(db, storage, bandId: 'b1'),
    );
    devices.add(d);
    return d;
  }

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    server = _LossyBackend();
    server.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
  });
  tearDown(() async {
    for (final d in devices) {
      await d.db.close();
      d.dir.deleteSync(recursive: true);
    }
    devices.clear();
  });

  /// A set of two songs on both devices.
  Future<(_Device, _Device, String)> shared({DateTime? gigDate}) async {
    final a = await device();
    final songs = [
      for (final t in ['One', 'Two'])
        await a.songs.createSong(source: '{title: $t}\n{key: C}'),
    ];
    final set = await a.sets.createSet(name: 'Gig', gigDate: gigDate);
    await a.sets.addSongs(set, songs);
    await a.engine.sync();
    final b = await device();
    await b.engine.sync();
    return (a, b, set);
  }

  test('what a device froze by itself does not undo a newer order', () async {
    final (a, b, set) = await shared();
    final today = DateTime.now();
    // The gig day has come: B freezes the set, but cannot send it.
    server.sets[set] = server.putSet(
      RemoteSet(
        id: set,
        bandId: 'b1',
        name: 'Gig',
        gigDate: today,
        items: server.sets[set]!.items,
      ),
    );
    server.setPushError = const BackendException(BackendErrorKind.network);
    await b.engine.sync();
    expect((await b.sets.getItems(set)).first.item.played, isNotNull);
    server.setPushError = null;

    await a.engine.sync();
    final reordered = (await a.items(set)).reversed.toList();
    await a.sets.reorder(set, reordered);
    await a.engine.sync();

    final report = await b.engine.sync();
    await a.engine.sync();
    expect([for (final i in server.sets[set]!.items) i.id], reordered);
    expect(await b.items(set), reordered);
    expect(await a.items(set), reordered);
    // Nobody did anything wrong, so nothing is told; the plays are frozen.
    expect(report.undoneChanges, isEmpty);
    expect(server.sets[set]!.items.every((i) => i.played != null), isTrue);
    expect(await b.db.select(b.db.syncOutbox).get(), isEmpty);
  });

  // Regression test for #2136: B was in live mode while A's app froze the
  // plays, then the person at B changed the order.
  test('what another app froze does not undo a change by hand', () async {
    final (a, b, set) = await shared();
    final items = server.sets[set]!.items;
    // The gig day has come; nobody has frozen the set yet.
    server.putSet(
      RemoteSet(
        id: set,
        bandId: 'b1',
        name: 'Gig',
        gigDate: DateTime.now(),
        items: items,
      ),
    );
    server.setPushError = const BackendException(BackendErrorKind.network);
    await b.engine.sync();
    server.setPushError = null;
    await a.engine.sync();
    expect(server.sets[set]!.items.first.played, isNotNull);

    final reordered = (await b.items(set)).reversed.toList();
    await b.sets.reorder(set, reordered);
    final report = await b.engine.sync();
    await a.engine.sync();
    expect(report.undoneChanges, isEmpty);
    expect([for (final i in server.sets[set]!.items) i.id], reordered);
    expect(await a.items(set), reordered);
    expect(await b.items(set), reordered);
    expect(server.sets[set]!.items.every((i) => i.played != null), isTrue);
  });

  test('a change by hand of an older version is undone and told', () async {
    final (a, b, set) = await shared();
    final reordered = (await a.items(set)).reversed.toList();
    await a.sets.reorder(set, reordered);
    await a.engine.sync();
    await b.sets.updateSet(set, name: 'Old name');

    final report = await b.engine.sync();
    expect(report.undoneChanges.single.kind, RefusedRecord.outdatedSet);
    expect(report.undoneChanges.single.name, 'Old name');
    expect(server.sets[set]!.name, 'Gig');
    expect((await b.set(set)).name, 'Gig');
    expect(await b.items(set), reordered);
    expect((await b.engine.sync()).undoneChanges, isEmpty);

    // Based on the newer version, the change goes through.
    await b.sets.updateSet(set, name: 'New name');
    expect((await b.engine.sync()).undoneChanges, isEmpty);
    expect(server.sets[set]!.name, 'New name');
  });

  test('a change by hand on top of a frozen set counts as by hand', () async {
    final (a, b, set) = await shared(gigDate: DateTime.now());
    server.setPushError = const BackendException(BackendErrorKind.network);
    // Another song: B freezes it when it syncs and cannot send it.
    final song = await b.songs.createSong(source: '{title: Three}');
    await b.sets.addSongs(set, [song]);
    await b.engine.sync();
    server.setPushError = null;
    await a.sets.updateSet(set, name: 'Newer');
    await a.engine.sync();
    final report = await b.engine.sync();
    expect(report.undoneChanges.single.kind, RefusedRecord.outdatedSet);
    expect((await b.set(set)).name, 'Newer');
  });

  test('changes made after a lost answer are kept', () async {
    final (a, b, set) = await shared();
    server.loseAnswer = true;
    await a.sets.updateSet(set, name: 'First');
    expect((await a.engine.sync()).error, BackendErrorKind.network);
    expect(server.sets[set]!.name, 'First');
    await a.sets.updateSet(set, name: 'Second');

    final report = await a.engine.sync();
    expect(report.undoneChanges, isEmpty);
    expect(server.sets[set]!.name, 'Second');
    await b.engine.sync();
    expect((await b.set(set)).name, 'Second');
  });

  test('of two changes sent at once the later one is undone', () async {
    final (a, b, set) = await shared();
    await b.sets.updateSet(set, name: 'B');
    // A's change reaches the server after B has pulled.
    final remote = server.sets[set]!;
    server.beforePushSet = () {
      server.beforePushSet = null;
      server.putSet(
        RemoteSet(id: set, bandId: 'b1', name: 'A', items: remote.items),
      );
    };
    final report = await b.engine.sync();
    expect(report.undoneChanges.single.kind, RefusedRecord.outdatedSet);
    expect((await b.set(set)).name, 'A');
    await a.engine.sync();
    expect((await a.set(set)).name, 'A');
  });

  test('the same change on both devices is no conflict', () async {
    final (a, b, set) = await shared();
    await b.sets.updateSet(set, name: 'Same');
    await a.sets.updateSet(set, name: 'Same');
    await a.engine.sync();
    expect((await b.engine.sync()).undoneChanges, isEmpty);
    expect((await b.set(set)).name, 'Same');
    expect(await b.db.select(b.db.syncOutbox).get(), isEmpty);
  });
}
