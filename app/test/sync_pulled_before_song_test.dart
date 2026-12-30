import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/engine/annotation_sync.dart';
import 'package:setding/sync/engine/arrangement_sync.dart';
import 'package:setding/sync/engine/sync_store.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

/// Records that belong to a song and are pulled before it (#2030).
void main() {
  late AppDatabase db;
  late Directory dir;
  late FakeSyncBackend server;
  late SyncEngine engine;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('setding_sync');
    final storage = FileAttachmentStorage(dir);
    server = FakeSyncBackend(user: _ann);
    server.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    final bands = BandService(db, server);
    await bands.refresh();
    engine = SyncEngine(
      db,
      server,
      bands,
      copies: BandCopyService(db, storage),
      preloadAttachments: false,
    );
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  RemoteSong song(String id) => RemoteSong(
    id: id,
    organizationId: 'o1',
    title: id,
    chordpro: '{title: $id}',
  );

  /// What another device saves for the song [id] and after it.
  void putChildren(String id) {
    server.putAttachment(
      RemoteAttachment(
        id: 'a-$id',
        organizationId: 'o1',
        songId: id,
        name: 'Score',
      ),
      bytes: '%PDF-1.4 test'.codeUnits,
    );
    server.putArrangement(
      RemoteArrangement(
        id: ArrangementSync.serverId('b1', id),
        bandId: 'b1',
        songId: id,
        transpose: 2,
      ),
    );
    server.putOverlay(
      RemoteOverlay(
        id: SyncEngine.overlayServerId('ann', id),
        userId: 'ann',
        songId: id,
        data: const {'transpose': 3},
      ),
    );
    server.putAnnotations(
      RemoteAnnotations(
        id: AnnotationSync.serverId('ann', id, ''),
        userId: 'ann',
        songId: id,
        data: {
          'stroke-$id': const {'t': 1, 'points': <num>[]},
        },
      ),
    );
  }

  Future<List<int>> counts(String id) async => [
    (await (db.select(
      db.attachments,
    )..where((a) => a.songId.equals(id))).get()).length,
    (await (db.select(
      db.bandArrangements,
    )..where((a) => a.songId.equals(id))).get()).length,
    (await (db.select(
      db.personalOverlays,
    )..where((o) => o.songId.equals(id))).get()).length,
    (await (db.select(
      db.annotations,
    )..where((a) => a.songId.equals(id))).get()).length,
  ];

  // Regression test for #2030: the cursors moved past the records, which
  // never came again.
  test('an attachment, arrangement, adjustment and annotation pulled '
      'before their song arrive with it', () async {
    server.putSong(song('s0'));
    putChildren('s0');
    await engine.sync();
    expect(await counts('s0'), [1, 1, 1, 1]);

    // Another device saves a song and what belongs to it while this one
    // syncs: after its songs were pulled, before the rest.
    server.afterPullSongs = () {
      server.afterPullSongs = null;
      server.putSong(song('s1'));
      putChildren('s1');
    };
    await engine.sync();
    expect(await db.select(db.songs).get(), hasLength(1));
    expect(await counts('s1'), [0, 0, 0, 0]);

    await engine.sync();
    expect(await db.select(db.songs).get(), hasLength(2));
    expect(await counts('s1'), [1, 1, 1, 1]);
    // What was here already stays as it is.
    expect(await counts('s0'), [1, 1, 1, 1]);

    // Nothing is pulled again once it has arrived.
    final report = await engine.sync();
    expect(report.pulled, 0);
  });

  // Regression test for #2090: it was missing in the trash of this device.
  test('a deleted attachment pulled before its song arrives with '
      'it', () async {
    await engine.sync();
    server.afterPullSongs = () {
      server.afterPullSongs = null;
      server.putSong(song('s1'));
      server.putAttachment(
        const RemoteAttachment(
          id: 'a1',
          organizationId: 'o1',
          songId: 's1',
          name: 'Score',
          deleted: true,
        ),
      );
    };
    await engine.sync();
    expect(await db.select(db.attachments).get(), isEmpty);
    await engine.sync();
    final a = await db.select(db.attachments).getSingle();
    expect((a.id, a.deleted), ('a1', true));
    expect((await engine.sync()).pulled, 0);
  });

  test('records of a song that never arrives are not pulled again with '
      'every sync', () async {
    await engine.sync();
    putChildren('gone');
    final first = await engine.sync();
    expect(first.pulled, greaterThan(0));
    expect((await engine.sync()).pulled, 0);
    // Another song arrives: they are looked at once more, and that is it.
    server.putSong(song('s1'));
    await engine.sync();
    expect(await counts('gone'), [0, 0, 0, 0]);
    expect((await engine.sync()).pulled, 0);
  });

  test('after songs were removed from this device, a song that arrives '
      'pulls what belongs to songs from the start', () async {
    final store = SyncStore(db);
    await store.setCursor('o1', SyncCollection.songs, 40);
    await store.setCursor('o1', SyncCollection.attachments, 41);
    await store.setCursor('o1', personalAttachmentsCursor('ann'), 42);
    await store.setCursor('b1', SyncCollection.arrangements, 43);
    await store.setCursor('ann', SyncCollection.overlays, 44);
    await store.setCursor('ann', SyncCollection.annotations, 45);
    await store.setCursor('b1', SyncCollection.setlists, 46);
    // A record left out at revision 30 of the arrangements.
    await store.skipped('b2', SyncCollection.arrangements, 30);
    await store.setCursor('b2', SyncCollection.arrangements, 50);

    await store.skippedAll();
    // Nothing moves until a song arrives.
    expect(await store.cursor('o1', SyncCollection.attachments), 41);
    await store.retrySkipped();

    expect(await store.cursor('o1', SyncCollection.attachments), 0);
    expect(await store.cursor('o1', personalAttachmentsCursor('ann')), 0);
    expect(await store.cursor('b1', SyncCollection.arrangements), 0);
    expect(await store.cursor('b2', SyncCollection.arrangements), 0);
    expect(await store.cursor('ann', SyncCollection.overlays), 0);
    expect(await store.cursor('ann', SyncCollection.annotations), 0);
    // Songs and sets are not pulled again.
    expect(await store.cursor('o1', SyncCollection.songs), 40);
    expect(await store.cursor('b1', SyncCollection.setlists), 46);
    expect([
      for (final c in await db.select(db.syncCursors).get()) c.collection,
    ], isNot(contains(endsWith('#skipped'))));
  });

  test('a record left out sets the cursor back to just before it, and '
      'only its own', () async {
    final store = SyncStore(db);
    await store.setCursor('ann', SyncCollection.overlays, 60);
    await store.setCursor('ann', SyncCollection.annotations, 61);
    await store.skipped('ann', SyncCollection.overlays, 55);
    await store.skipped('ann', SyncCollection.overlays, 58);
    await store.retrySkipped();
    expect(await store.cursor('ann', SyncCollection.overlays), 54);
    expect(await store.cursor('ann', SyncCollection.annotations), 61);
  });
}
