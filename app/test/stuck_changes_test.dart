// Changes the server keeps failing on (#2060): counted, set aside, listed,
// sent again or discarded.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/annotation_repository.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/stuck_changes.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';
import 'package:setding/ui/account/stuck_changes_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_backend.dart';
import 'sync_ui_test.dart' show syncNow;
import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _error = BackendException(BackendErrorKind.server, null, 500);

void main() {
  group('sync', () {
    late AppDatabase db;
    late Directory dir;
    late FakeSyncBackend server;
    late SyncEngine engine;
    late SongRepository songs;
    late SetRepository sets;
    late StuckChanges stuck;

    setUp(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      dir = Directory.systemTemp.createTempSync('setding_stuck');
      final storage = FileAttachmentStorage(dir);
      server = FakeSyncBackend(user: _ann);
      server.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      final bands = BandService(db, server);
      await bands.refresh();
      final settings = await UserSettingsStore.open(
        db,
        await SharedPreferences.getInstance(),
      );
      engine = SyncEngine(
        db,
        server,
        bands,
        copies: BandCopyService(db, storage),
      );
      songs = SongRepository(db, storage, libraryId: 'o1', userId: 'ann');
      sets = SetRepository(db, storage, bandId: 'b1');
      stuck = StuckChanges(db, settings);
    });
    tearDown(() async {
      await db.close();
      dir.deleteSync(recursive: true);
    });

    Future<List<StuckChange>> list() => stuck.watch('ann').first;
    Future<void> syncs(int n) async {
      for (var i = 0; i < n; i++) {
        await engine.sync();
      }
    }

    Future<String> edited(String title) async {
      final id = await songs.createSong(source: '{title: $title}');
      await engine.sync();
      await songs.updateSource(id, '{title: $title edited}');
      server.songPushErrors[id] = _error;
      return id;
    }

    test('a change is listed after five failed attempts, with its record and '
        'the last error', () async {
      final id = await edited('Bad');
      await syncs(4);
      expect(await list(), isEmpty);
      await syncs(1);
      final c = (await list()).single;
      expect(c.entry.recordId, id);
      expect(
        (c.kind, c.name, c.isNew, c.error, c.entry.failures),
        (StuckRecord.song, 'Bad edited', false, BackendErrorKind.server, 5),
      );
      // Still sent with every sync: once the server takes it, it is gone.
      server.songPushErrors.clear();
      await syncs(1);
      expect(await list(), isEmpty);
      expect(server.songs[id]!.title, 'Bad edited');
    });

    test('many stuck changes do not keep the others from being '
        'sent', () async {
      final bad = [for (var i = 0; i < 5; i++) await edited('Bad $i')];
      // The run ends after three failures, so they get stuck in turn.
      await syncs(12);
      expect((await list()).map((c) => c.entry.recordId).toSet(), {...bad});
      final good = await songs.createSong(source: '{title: Good}');
      await syncs(1);
      expect(server.songs.keys, contains(good));
    });

    test('what needs a stuck song waits, also a set', () async {
      final bad = await songs.createSong(source: '{title: Bad}');
      server.songPushErrors[bad] = _error;
      await syncs(5);
      final setId = await sets.createSet(name: 'Gig');
      await sets.addSongs(setId, [bad]);
      final report = await engine.sync();
      expect(server.sets, isEmpty);
      expect(report.undoneChanges, isEmpty);
      server.songPushErrors.clear();
      await syncs(2);
      expect(server.sets.keys, [setId]);
    });

    test('sent again, a change that fails is back in the list at '
        'once', () async {
      await edited('Bad');
      await syncs(5);
      await stuck.sendAgain((await list()).single.entry);
      expect(await list(), isEmpty);
      await syncs(1);
      expect((await list()).single.entry.failures, 5);
    });

    test('a discarded change brings the server\'s version back, without '
        'sending or telling anything', () async {
      final id = await edited('Bad');
      await syncs(5);
      await stuck.discard((await list()).single.entry);
      expect(await list(), isEmpty);
      final pushes = server.pushCount;
      final report = await engine.sync();
      expect(server.pushCount, pushes);
      expect(report.undoneChanges, isEmpty);
      expect((await songs.getSong(id))!.title, 'Bad');
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    });

    test('a discarded change is undone although other records fail', () async {
      final id = await edited('Bad');
      await syncs(5);
      await stuck.discard((await list()).single.entry);
      for (var i = 0; i < 4; i++) {
        await edited('Other $i');
      }
      await engine.sync();
      expect((await songs.getSong(id))!.title, 'Bad');
    });

    test('a new change of a discarded one is sent', () async {
      final id = await edited('Bad');
      await syncs(5);
      await stuck.discard((await list()).single.entry);
      await songs.updateSource(id, '{title: Better}');
      server.songPushErrors.clear();
      await syncs(1);
      expect(server.songs[id]!.title, 'Better');
    });

    test('a new song that is discarded stays in the local library', () async {
      final id = await songs.createSong(source: '{title: New}');
      server.songPushErrors[id] = _error;
      await syncs(5);
      expect((await list()).single.isNew, isTrue);
      await stuck.discard((await list()).single.entry);
      await syncs(1);
      expect(server.songs, isEmpty);
      final all = await db.select(db.songs).get();
      expect(all.where((s) => !s.deleted).map((s) => (s.title, s.libraryId)), [
        ('New', localBandId),
      ]);
    });

    /// Marks the only pending change as stuck, as after five failures.
    Future<void> discardPending() async {
      await db.customStatement('UPDATE sync_outbox SET failures = 5');
      final c = (await list()).single;
      await stuck.discard(c.entry);
      await syncs(1);
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    }

    test('a set', () async {
      final id = await sets.createSet(name: 'Gig');
      await syncs(1);
      await sets.updateSet(id, name: 'Other');
      await discardPending();
      final set = await (db.select(db.setlists)).getSingle();
      expect(set.name, 'Gig');
      expect(server.sets[id]!.name, 'Gig');
    });

    test('a new set is removed and does not come back', () async {
      await sets.createSet(name: 'Gig');
      await discardPending();
      await syncs(2);
      expect(server.sets, isEmpty);
      final left = await db.select(db.setlists).get();
      expect(left.where((s) => !s.deleted), isEmpty);
    });

    test('a personal adjustment', () async {
      final id = await songs.createSong(source: '{title: Song}');
      await songs.saveOverlay(
        (await songs.getOverlay(id)).copyWith(transpose: 2),
      );
      await syncs(1);
      await songs.saveOverlay(
        (await songs.getOverlay(id)).copyWith(transpose: 5),
      );
      await discardPending();
      expect((await songs.getOverlay(id)).transpose, 2);
    });

    test('a new attachment stays on this device only', () async {
      final id = await songs.createSong(source: '{title: Song}');
      await syncs(1);
      await songs.addAttachment(
        id,
        name: 'Score',
        bytes: Uint8List.fromList('%PDF-1.4 test'.codeUnits),
      );
      await discardPending();
      await syncs(1);
      expect(server.attachments, isEmpty);
      final a = await db.select(db.attachments).getSingle();
      expect((a.deleted, a.uploadRefused != null), (false, true));
    });

    test('annotations: erased strokes are back, new ones gone', () async {
      final id = await songs.createSong(source: '{title: Song}');
      final notes = AnnotationRepository(db, userId: 'ann');
      AnnotationStroke stroke(String sid) => AnnotationStroke(
        id: sid,
        tool: AnnotationTool.pen,
        width: 2,
        points: const [0.1, 0.1, 0.2, 0.2],
      );
      await notes.apply(id, put: [stroke('s1')]);
      await syncs(1);
      await notes.apply(id, put: [stroke('s2')], remove: ['s1']);
      await discardPending();
      final left = await db.select(db.annotations).get();
      expect(left.map((a) => (a.id, a.stroke != null, a.pending)), [
        ('s1', true, 0),
      ]);
    });
  });

  testWidgets('the list shows the record; send again and discard', (
    tester,
  ) async {
    final app = await TestApp.create(
      prefs: {'currentBandId': 'b1'},
      user: _ann,
    );
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    await tester.pumpWidget(
      app.build(
        home: const Scaffold(
          body: SingleChildScrollView(child: StuckChangesList()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await syncNow(tester);
    final id = (await tester.runAsync(
      () => TestApp.songsIn(app, 'o1').createSong(source: '{title: Bad}'),
    ))!;
    await syncNow(tester);
    await tester.runAsync(
      () => TestApp.songsIn(app, 'o1').updateSource(id, '{title: Bad 2}'),
    );
    app.backend.songPushErrors[id] = _error;
    expect(find.text('Changes not sent'), findsNothing);
    for (var i = 0; i < stuckAfterFailures; i++) {
      await syncNow(tester);
    }
    expect(find.text('Changes not sent'), findsOneWidget);
    expect(find.text('Bad 2'), findsOneWidget);
    expect(find.textContaining('5 attempts'), findsOneWidget);

    Future<void> choose(String key) async {
      await tester.tap(find.byKey(ValueKey('stuck-menu-songs-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    await choose('stuck-send-again');
    await syncNow(tester);
    expect(find.text('Bad 2'), findsOneWidget);

    await choose('stuck-discard');
    expect(find.textContaining('Your change will be lost'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    await syncNow(tester);
    expect(find.text('Changes not sent'), findsNothing);
    final song = await tester.runAsync(
      () => TestApp.songsIn(app, 'o1').getSong(id),
    );
    expect(song!.title, 'Bad');
    await app.dispose(tester);
  });
}
