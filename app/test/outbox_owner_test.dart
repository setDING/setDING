import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_controller.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';
import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// Pending changes belong to the account that made them (ADR-0078, #1588):
/// two people share one device and one database.
void main() {
  late AppDatabase db;
  late Directory dir;
  late FakeSyncBackend server;
  late SyncEngine engine;
  late SongRepository songs;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('setding_outbox_owner');
    final storage = FileAttachmentStorage(dir);
    server = FakeSyncBackend(user: _ann);
    server.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    // Both edit the library, also each other's songs (ADR-0023).
    server.addOrgMember('o1', _bob, OrgRole.librarian);
    server.addMember('b1', _bob, BandRole.admin);
    final bands = BandService(db, server);
    await bands.refresh();
    engine = SyncEngine(
      db,
      server,
      bands,
      copies: BandCopyService(db, storage),
    );
    songs = SongRepository(db, storage, libraryId: 'o1');
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  /// What the sign-in state does when the account changes.
  void signIn(AuthUser? user) {
    server.user = user;
    db.outboxUser = user?.id ?? '';
  }

  Future<List<(String, String)>> outbox() async => [
    for (final e in await db.select(db.syncOutbox).get())
      (e.recordId, e.userId),
  ];

  test('a change made offline is not pushed by the next person on the device '
      'but by the one who made it', () async {
    signIn(_ann);
    final id = await songs.createSong(source: '{title: Shared}\n[C]x');
    await engine.sync();
    await songs.updateSource(id, '{title: Shared}\n[D]by Ann');
    expect(await outbox(), [(id, 'ann')]);
    expect(await hasPendingChanges(db, 'ann'), isTrue);
    expect(await hasPendingChanges(db, 'bob'), isFalse);

    signIn(_bob);
    final report = await engine.sync();
    expect(report.error, isNull);
    expect(report.pushed, 0);
    expect(server.songs[id]!.chordpro, contains('[C]x'));
    expect(await outbox(), [(id, 'ann')]);
    expect(
      (await songs.getSong(id))!.chordproSource,
      contains('by Ann'),
      reason: 'the pull keeps the pending change',
    );

    signIn(_ann);
    expect((await engine.sync()).pushed, 1);
    expect(server.songs[id]!.chordpro, contains('by Ann'));
    expect(await outbox(), isEmpty);
  });

  test('a song created offline is not sent by the next person', () async {
    signIn(_ann);
    final id = await songs.createSong(source: '{title: New}');

    signIn(_bob);
    expect((await engine.sync()).pushed, 0);
    expect(server.songs, isEmpty);
    expect(await outbox(), [(id, 'ann')]);

    signIn(_ann);
    await engine.sync();
    expect(server.songs.keys, [id]);
  });

  test('two people change the same song offline: who syncs first sends both '
      'changes, and no entry is left', () async {
    signIn(_ann);
    final id = await songs.createSong(source: '{title: Shared}\n[C]x');
    await engine.sync();
    await songs.updateSource(id, '{title: Shared}\n[D]by Ann');

    signIn(_bob);
    await songs.updateSource(id, '{title: Shared}\n[D]by Ann\n[E]by Bob');
    expect(await outbox(), unorderedEquals([(id, 'ann'), (id, 'bob')]));

    expect((await engine.sync()).pushed, 1);
    expect(server.songs[id]!.chordpro, contains('by Bob'));
    expect(server.songs[id]!.chordpro, contains('by Ann'));
    expect(await outbox(), isEmpty);

    signIn(_ann);
    final revision = server.songs[id]!.revision;
    expect((await engine.sync()).pushed, 0);
    expect(server.songs[id]!.revision, revision);
  });

  test('a change made signed out is pushed by the next person who syncs, and '
      'a further change of that person makes no second entry', () async {
    signIn(_ann);
    final id = await songs.createSong(source: '{title: Shared}\n[C]x');
    await engine.sync();

    signIn(null);
    await songs.updateSource(id, '{title: Shared}\n[D]signed out');
    expect(await outbox(), [(id, '')]);

    signIn(_bob);
    await songs.updateSource(id, '{title: Shared}\n[E]by Bob');
    expect(await outbox(), [(id, '')]);
    expect((await engine.sync()).pushed, 1);
    expect(server.songs[id]!.chordpro, contains('by Bob'));
    expect(await outbox(), isEmpty);
  });

  test('the sign-in state records changes for the signed-in account and the '
      'pending changes count only its own', () async {
    final app = await TestApp.create(user: _ann);
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(() async {
      container.dispose();
      await app.db.close();
      app.dir.deleteSync(recursive: true);
    });
    final org = SongRepository(app.db, app.storage, libraryId: 'o1');
    container.read(authProvider);
    final pending = container.listen(pendingChangesProvider, (_, _) {});
    expect(app.db.outboxUser, 'ann');
    await org.createSong(source: '{title: One}');
    await pumpEventQueue(times: 20);
    expect(pending.read().value, 1);

    await container.read(authProvider.notifier).signOut();
    await pumpEventQueue(times: 20);
    expect(app.db.outboxUser, '');
    expect(pending.read().value, 0, reason: 'the entry is Ann\'s');
  });
}
