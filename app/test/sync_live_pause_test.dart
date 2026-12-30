import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_controller.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';
import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

RemoteSong _song(String id) => RemoteSong(
  id: id,
  organizationId: 'o1',
  title: id,
  chordpro: '{title: $id}',
);

const _gig = RemoteSet(
  id: 'g1',
  bandId: 'b1',
  name: 'Gig',
  items: [RemoteSetItem(id: 'i1', type: SetItemType.song, songId: 's1')],
);

/// Regression tests for #2025: a sync that was already running when live
/// mode opened went on writing on stage.
void main() {
  group('engine', () {
    late AppDatabase db;
    late Directory dir;
    late FakeSyncBackend server;
    late SyncEngine engine;
    late SongRepository songs;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      dir = Directory.systemTemp.createTempSync('setding_sync');
      final storage = FileAttachmentStorage(dir);
      server = FakeSyncBackend(user: _ann)
        ..addBand('b1', 'Rock', admin: _ann, organizationId: 'o1')
        ..putSong(_song('s1'))
        ..putSet(_gig);
      final bands = BandService(db, server);
      await bands.refresh();
      engine = SyncEngine(db, server, bands, storage: storage);
      songs = SongRepository(db, storage, libraryId: 'o1', userId: 'ann');
    });
    tearDown(() async {
      await db.close();
      dir.deleteSync(recursive: true);
    });

    Future<int> count(String table) async =>
        (await db.customSelect('SELECT count(*) AS n FROM $table').getSingle())
            .read<int>('n');

    test('what was read when live mode opened is not stored', () async {
      server.afterPullSongs = () => engine.paused = true;
      final report = await engine.sync();
      expect(report.stopped, isTrue);
      expect(report.error, isNull);
      expect(await count('songs'), 0);
      expect(await count('sync_cursors'), 0);

      server.afterPullSongs = null;
      engine.paused = false;
      final after = await engine.sync();
      expect(after.stopped, isFalse);
      expect(await count('songs'), 1);
      expect(await count('setlists'), 1);
    });

    test('the run ends between two collections', () async {
      server.onPullSets = () => engine.paused = true;
      expect((await engine.sync()).stopped, isTrue);
      expect(await count('songs'), 1);
      expect(await count('setlists'), 0);
    });

    test('a sync that waits for the running one does nothing', () async {
      server.afterPullSongs = () => engine.paused = true;
      final first = engine.sync();
      final second = engine.sync();
      expect((await first).stopped, isTrue);
      expect((await second).stopped, isTrue);
      expect(await count('songs'), 0);
    });

    test('changes not sent yet stay in the outbox', () async {
      await engine.sync();
      await songs.createSong(source: '{title: A}');
      await songs.createSong(source: '{title: B}');
      final before = server.songs.length;
      server.onPushSong = () => engine.paused = true;
      expect((await engine.sync()).stopped, isTrue);
      expect(server.songs, hasLength(before + 1));
      expect(await count('sync_outbox'), 1);

      server.onPushSong = null;
      engine.paused = false;
      await engine.sync();
      expect(server.songs, hasLength(before + 2));
      expect(await count('sync_outbox'), 0);
    });

    test('no file is downloaded', () async {
      final bytes = Uint8List.fromList('%PDF-1.4 test'.codeUnits);
      for (final id in ['a1', 'a2']) {
        server.putAttachment(
          RemoteAttachment(
            id: id,
            organizationId: 'o1',
            songId: 's1',
            name: id,
            file: '$id.pdf',
            sizeBytes: bytes.length,
          ),
          bytes: bytes,
        );
      }
      server.onFetchOtherBandSets = () => engine.paused = true;
      final report = await engine.sync();
      expect(report.stopped, isTrue);
      expect(dir.listSync(), isEmpty);

      server.onFetchOtherBandSets = null;
      engine.paused = false;
      expect((await engine.sync()).downloaded, 2);
    });
  });

  testWidgets('the rest is synced after live mode', (tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend
      ..addBand('b1', 'Rock', admin: _ann, organizationId: 'o1')
      ..putSong(_song('s1'))
      ..putSet(_gig);
    await tester.pumpWidget(app.build(home: const SizedBox()));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SizedBox)),
    );
    final controller = container.read(syncControllerProvider.notifier);
    Future<List<SetlistEntry>> sets() => app.db.select(app.db.setlists).get();

    app.backend.onPullSets = controller.pause;
    final stopped = await tester.runAsync(controller.syncNow);
    expect(stopped!.stopped, isTrue);
    app.backend.onPullSets = null;
    final status = container.read(syncControllerProvider);
    expect(status.running, isFalse);
    // Not a completed sync, and nothing is told on stage.
    expect(status.lastSync, isNull);
    expect(status.lastReport, isNull);
    expect(await tester.runAsync(sets), isEmpty);

    await tester.runAsync(() async {
      controller.resume();
      await Future<void>.delayed(
        SyncController.remoteDelay + const Duration(milliseconds: 500),
      );
    });
    expect(await tester.runAsync(sets), hasLength(1));
    final caughtUp = container.read(syncControllerProvider);
    expect(caughtUp.lastSync, isNotNull);
    expect(caughtUp.afterLive, isTrue);
    // Both runs together: the song before live mode, the set after it.
    expect(caughtUp.lastReport!.pulled, 2);
    await app.dispose(tester);
  });
}
