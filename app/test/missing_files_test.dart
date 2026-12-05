import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/data/storage_providers.dart';
import 'package:setding/platform/web_client.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_controller.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

/// The number of attachments "still being loaded" on the sync tile
/// ([missingFilesProvider]) counts what the sync downloads, no more (#1573).
void main() {
  late AppDatabase db;
  late Directory dir;
  late FileAttachmentStorage storage;
  late FakeSyncBackend server;
  late SyncEngine engine;
  late ProviderContainer container;
  final pdf = Uint8List.fromList('%PDF-1.4 test'.codeUnits);

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('setding_missing');
    storage = FileAttachmentStorage(dir);
    server = FakeSyncBackend(user: _ann);
    server.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    final bands = BandService(db, server);
    await bands.refresh();
    engine = SyncEngine(
      db,
      server,
      bands,
      copies: BandCopyService(db, storage),
      storage: storage,
    );
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        attachmentStorageProvider.overrideWithValue(storage),
        webClientProvider.overrideWithValue(false),
      ],
    );
    container.listen(missingFilesProvider, (_, _) {});
  });
  tearDown(() async {
    container.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  /// The count once the stream has caught up with the database.
  Future<int?> missing() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return container.read(missingFilesProvider).value;
  }

  void putSong(String id, {bool deleted = false}) {
    server.putSong(
      RemoteSong(
        id: id,
        organizationId: 'o1',
        title: 'Song $id',
        chordpro: '{title: Song $id}',
        deleted: deleted,
      ),
    );
    server.putAttachment(
      RemoteAttachment(
        id: 'a$id',
        organizationId: 'o1',
        songId: id,
        name: 'Lead sheet',
        sizeBytes: pdf.length,
      ),
      bytes: pdf,
    );
  }

  test('downloaded files are no longer counted', () async {
    expect(await missing(), 0);
    putSong('s1');
    putSong('s2');
    final report = await engine.sync();
    expect(report.downloaded, 2);
    expect(await missing(), 0);
  });

  test('a file the sync could not download stays counted', () async {
    putSong('s1');
    putSong('s2');
    server.files.remove(server.attachments['as2']!.file);
    await engine.sync();
    expect(await missing(), 1);
  });

  test('attachments of songs in the trash are not counted: the sync does '
      'not download them', () async {
    putSong('s1', deleted: true);
    final report = await engine.sync();
    expect(report.downloaded, 0);
    expect(await missing(), 0);
  });

  test('a song moved to the trash and restored changes the count', () async {
    putSong('s1');
    await engine.sync();
    final songs = SongRepository(db, storage, libraryId: 'o1');
    await storage.delete((await songs.getAttachments('s1')).single.fileName);
    // Any change of the attachments counts again.
    await songs.renameAttachment('as1', 'Score');
    expect(await missing(), 1);

    // A deletion on another device: the song only, as the server sends it.
    Future<void> setDeleted(bool deleted) =>
        (db.update(db.songs)..where((s) => s.id.equals('s1'))).write(
          SongsCompanion(deleted: Value(deleted)),
        );
    await setDeleted(true);
    expect(await missing(), 0);

    await setDeleted(false);
    expect(await missing(), 1);
  });
}
