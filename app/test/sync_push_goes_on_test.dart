import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/data/trash.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

const _serverError = BackendException(BackendErrorKind.server, null, 500);

/// A record the server keeps failing on (#2032).
void main() {
  late AppDatabase db;
  late Directory dir;
  late FakeSyncBackend server;
  late SyncEngine engine;
  late SongRepository songs;
  late SetRepository sets;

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
    );
    songs = SongRepository(db, storage, libraryId: 'o1', userId: 'ann');
    sets = SetRepository(db, storage, bandId: 'b1');
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<Set<String>> pending() async => {
    for (final o in await db.select(db.syncOutbox).get())
      '${o.collection}/${o.recordId}',
  };

  // Regression test for #2032: the run ended at the first record the
  // server failed on, so nothing sorted after it was ever pushed.
  test('a record the server fails on does not stop the changes after '
      'it', () async {
    final bad = await songs.createSong(source: '{title: Bad}');
    final good = await songs.createSong(source: '{title: Good}');
    final setId = await sets.createSet(name: 'Gig');
    await sets.addSongs(setId, [good]);
    server.songPushErrors[bad] = _serverError;

    final report = await engine.sync();
    expect(server.songs.keys, [good]);
    expect(server.sets.keys, [setId]);
    expect(report.pushed, 2);
    // The person still learns that something was not sent.
    expect(report.error, BackendErrorKind.server);
    expect(await pending(), {'${SyncCollection.songs}/$bad'});
    // Nothing was undone or lost: it is sent again as it is.
    expect(report.undoneChanges, isEmpty);
    expect((await songs.getSong(bad))!.title, 'Bad');

    server.songPushErrors.clear();
    final again = await engine.sync();
    expect(again.error, isNull);
    expect(server.songs.keys, containsAll([bad, good]));
    expect(await pending(), isEmpty);
  });

  test('a block page of a proxy for one record does not stop the '
      'others', () async {
    final bad = await songs.createSong(source: '{title: Bad}');
    final good = await songs.createSong(source: '{title: Good}');
    server.songPushErrors[bad] = const BackendException(
      BackendErrorKind.foreignResponse,
      null,
      403,
    );
    final report = await engine.sync();
    expect(server.songs.keys, [good]);
    expect(report.error, BackendErrorKind.foreignResponse);
    expect(await pending(), {'${SyncCollection.songs}/$bad'});
  });

  test('what belongs to a song that was not sent waits with it', () async {
    // Sent without its song, the server would refuse it for good, and the
    // refusal would undo it on this device.
    final bad = await songs.createSong(source: '{title: Bad}');
    final setId = await sets.createSet(name: 'Gig');
    await sets.addSongs(setId, [bad]);
    await songs.addAttachment(
      bad,
      name: 'Score',
      bytes: Uint8List.fromList('%PDF-1.4 test'.codeUnits),
    );
    await songs.saveOverlay(
      (await songs.getOverlay(bad)).copyWith(transpose: 2),
    );
    server.songPushErrors[bad] = _serverError;

    final report = await engine.sync();
    expect(report.pushed, 0);
    expect(report.undoneChanges, isEmpty);
    expect(report.refusedUploads, isEmpty);
    expect(server.sets, isEmpty);
    expect(server.attachments, isEmpty);
    expect(server.overlays, isEmpty);
    expect(await pending(), hasLength(4));

    server.songPushErrors.clear();
    final again = await engine.sync();
    expect(again.error, isNull);
    expect(again.pushed, 4);
    expect(await pending(), isEmpty);
  });

  group('a song deleted before its first sync (#2094)', () {
    late String id;

    setUp(() async {
      id = await songs.createSong(source: '{title: New}');
      await songs.addAttachment(
        id,
        name: 'Score',
        bytes: Uint8List.fromList('%PDF-1.4 test'.codeUnits),
      );
      await songs.saveOverlay(
        (await songs.getOverlay(id)).copyWith(transpose: 2),
      );
      await ArrangementRepository(db).save('b1', id, transpose: 1);
    });

    // Regression test for #2094: the attachment waited for its song for
    // ever, as after "keep both" of a conflict with a deleted song.
    test('leaves nothing pending, also when its attachment is not '
        'deleted', () async {
      await (db.update(db.songs)..where((s) => s.id.equals(id))).write(
        const SongsCompanion(deleted: Value(true)),
      );
      await engine.sync();
      expect(await pending(), isEmpty);
      expect(server.songs, isEmpty);
    });

    // Regression test for #2094: "keep both" of a conflict whose local
    // version is deleted.
    test('copied, has its attachments in the trash with it', () async {
      final song = (await songs.getSong(id))!;
      await (db.update(db.songs)..where((s) => s.id.equals(id))).write(
        SongsCompanion(
          deleted: const Value(true),
          deletedAt: Value(DateTime(2026)),
        ),
      );
      final storage = FileAttachmentStorage(dir);
      final copy = (await BandCopyService(
        db,
        storage,
      ).copySongs([id], song.libraryId)).single;
      Future<AttachmentEntry> attachment() => (db.select(
        db.attachments,
      )..where((a) => a.songId.equals(copy))).getSingle();
      expect((await attachment()).deleted, isTrue);
      await engine.sync();
      expect(await pending(), isEmpty);

      await TrashRepository(db, storage).restoreSong(copy);
      expect((await attachment()).deleted, isFalse);
      await engine.sync();
      expect(server.songs.keys, [copy]);
      expect(server.attachments, hasLength(1));
    });

    test('is sent with everything when it is restored after a '
        'sync', () async {
      final deleted = await songs.deleteSong(id);
      await engine.sync();
      expect(await pending(), isEmpty);

      await songs.restoreSong(deleted);
      await engine.sync();
      await engine.sync();
      expect(server.songs.keys, [id]);
      expect(server.attachments, hasLength(1));
      expect(server.overlays, hasLength(1));
      expect(server.arrangements, hasLength(1));
      expect(await pending(), isEmpty);
    });
  });

  test('several records failing look like the server: the run '
      'ends', () async {
    final ids = [
      for (var i = 0; i < 5; i++)
        await songs.createSong(source: '{title: Song $i}'),
    ];
    for (final id in ids) {
      server.songPushErrors[id] = _serverError;
    }
    final before = server.pushCount;
    final report = await engine.sync();
    expect(report.error, BackendErrorKind.server);
    expect(server.pushCount - before, SyncEngine.maxPushFailures);
    expect(await pending(), hasLength(5));
  });

  test('without a connection the run ends at once', () async {
    final first = await songs.createSong(source: '{title: A}');
    await songs.createSong(source: '{title: B}');
    server.songPushError = const BackendException(BackendErrorKind.network);
    final before = server.pushCount;
    final report = await engine.sync();
    expect(report.error, BackendErrorKind.network);
    expect(server.pushCount - before, 1);
    expect(await pending(), hasLength(2));
    expect(first, isNotEmpty);
  });

  test('an upload a proxy refuses as too large is marked, not sent '
      'again', () async {
    final id = await songs.createSong(source: '{title: A}');
    await engine.sync();
    final attachment = await songs.addAttachment(
      id,
      name: 'Score',
      bytes: Uint8List.fromList('%PDF-1.4 test'.codeUnits),
    );
    // HTTP 413 without PocketBase's error body, e.g. from nginx.
    server.attachmentUploadError = const BackendException(
      BackendErrorKind.foreignResponse,
      null,
      413,
    );
    final report = await engine.sync();
    expect(report.refusedUploads.single.reason, UploadRefusal.tooLarge);
    expect(report.error, isNull);
    expect(await pending(), isEmpty);
    final row = await (db.select(
      db.attachments,
    )..where((a) => a.id.equals(attachment))).getSingle();
    expect(row.uploadRefused, UploadRefusal.tooLarge);
  });
}
