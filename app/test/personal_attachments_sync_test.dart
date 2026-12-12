import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/account_cleanup.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';

/// Personal PDFs on the owner's devices (ADR-0083, #1721): stored in the
/// local attachments with their owner, pulled and pushed through their own
/// server collection, downloaded only for their owner, and gone when the
/// person leaves the organization or removes their data.
const _leo = AuthUser(id: 'leo', email: 'leo@example.test', name: 'Leo');
const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

final _pdf = Uint8List.fromList('%PDF-1.4 personal'.codeUnits);

void main() {
  late AppDatabase db;
  late Directory dir;
  late FileAttachmentStorage storage;
  late FakeSyncBackend server;
  late BandService bands;
  late SyncEngine engine;
  late SongRepository songs;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('setding_personal_pdfs');
    storage = FileAttachmentStorage(dir);
    server = FakeSyncBackend(user: _ann);
    server.addBand('b1', 'Rock', admin: _leo, organizationId: 'o1');
    server.addMember('b1', _ann, BandRole.member);
    server.putSong(
      const RemoteSong(
        id: 's1',
        organizationId: 'o1',
        title: 'Amazing',
        chordpro: '{title: Amazing}',
      ),
    );
    bands = BandService(db, server, storage: storage);
    engine = SyncEngine(
      db,
      server,
      bands,
      copies: BandCopyService(db, storage),
      storage: storage,
    );
    songs = SongRepository(db, storage, libraryId: 'o1');
    db.outboxUser = _ann.id;
    await engine.sync();
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<List<AttachmentEntry>> rows() => db.select(db.attachments).get();

  RemoteAttachment remote(
    String id, {
    String? owner = 'ann',
    String name = 'My part',
  }) => RemoteAttachment(
    id: id,
    organizationId: 'o1',
    songId: 's1',
    name: name,
    file: '${id}_abc.pdf',
    sizeBytes: _pdf.length,
    ownerId: owner,
  );

  test('a member uploads a personal PDF to its own collection', () async {
    final id = await songs.addAttachment(
      's1',
      name: 'My part',
      bytes: _pdf,
      ownerId: _ann.id,
    );
    final report = await engine.sync();
    expect(report.error, isNull);
    final stored = server.attachments[id]!;
    expect(stored.ownerId, _ann.id);
    expect(stored.collection, 'personal_attachments');
    expect(await db.select(db.syncOutbox).get(), isEmpty);
    // Not an attachment of the band.
    expect(await server.pullAttachments('o1', 0), isEmpty);
    expect((await rows()).single.revision, stored.revision);
  });

  test('the owner\'s other devices pull and download it; renames and '
      'deletions travel both ways', () async {
    server.putAttachment(remote('p1'), bytes: _pdf, by: _ann.id);
    await engine.sync();
    final row = (await rows()).single;
    expect((row.ownerId, row.name), (_ann.id, 'My part'));
    expect(await storage.exists(row.fileName), isTrue);

    await songs.renameAttachment('p1', 'Horns');
    await engine.sync();
    expect(server.attachments['p1']!.name, 'Horns');

    server.putAttachment(
      RemoteAttachment(
        id: 'p1',
        organizationId: 'o1',
        songId: 's1',
        name: 'Horns',
        ownerId: _ann.id,
        deleted: true,
      ),
      by: _ann.id,
    );
    await engine.sync();
    expect((await rows()).single.deleted, isTrue);
  });

  test('the server never sends somebody else\'s personal PDF', () async {
    server.putAttachment(remote('p-leo', owner: 'leo'), bytes: _pdf);
    server.putAttachment(
      const RemoteAttachment(
        id: 'band',
        organizationId: 'o1',
        songId: 's1',
        name: 'Score',
      ),
      bytes: _pdf,
    );
    await engine.sync();
    expect([for (final a in await rows()) a.id], ['band']);
  });

  test(
    'an upload over the person\'s storage stays on the device, marked',
    () async {
      server.personalStorageLimitBytes = 4;
      final id = await songs.addAttachment(
        's1',
        name: 'Too much',
        bytes: _pdf,
        ownerId: _ann.id,
      );
      final report = await engine.sync();
      expect(
        report.refusedUploads.single.reason,
        UploadRefusal.personalStorageFull,
      );
      expect(server.attachments, isNot(contains(id)));
      final row = (await rows()).single;
      expect(row.uploadRefused, UploadRefusal.personalStorageFull);
      // Not sent again with every sync (#1225).
      final uploads = server.attachmentUploads;
      await engine.sync();
      expect(server.attachmentUploads, uploads);
    },
  );

  test('on a shared device, another account neither sees, pushes nor '
      'downloads them', () async {
    server.putAttachment(remote('p1'), bytes: _pdf, by: _ann.id);
    await engine.sync();
    final annRows = await rows();

    // Bob signs in on the same device, before Ann's next PDF is sent.
    server.addMember('b1', _bob, BandRole.member);
    server.user = _bob;
    db.outboxUser = _bob.id;
    db.outboxUser = _ann.id;
    final waiting = await songs.addAttachment(
      's1',
      name: 'Not sent yet',
      bytes: _pdf,
      ownerId: _ann.id,
    );
    db.outboxUser = _bob.id;
    final mine = await songs.addAttachment(
      's1',
      name: 'Bob\'s part',
      bytes: _pdf,
      ownerId: _bob.id,
    );
    final downloads = server.downloads;
    await engine.sync();
    // Ann's waits for her sync; her files are not fetched for Bob.
    expect(server.attachments, isNot(contains(waiting)));
    expect(server.downloads, downloads);
    expect(annRows.single.ownerId, _ann.id);
    expect([for (final a in await songs.getAttachments('s1')) a.id], [mine]);
    expect(await songs.watchAttachmentCounts().first, {'s1': 1});
    expect(server.attachments[mine]!.ownerId, _bob.id);
  });

  test('leaving the organization removes them from the device; coming '
      'back brings them again', () async {
    server.putAttachment(remote('p1'), bytes: _pdf, by: _ann.id);
    await engine.sync();
    final file = (await rows()).single.fileName;
    expect(await storage.exists(file), isTrue);

    final m = server.orgMembers.singleWhere(
      (m) => m.scopeId == 'o1' && m.user.id == _ann.id,
    );
    server.orgMembers.remove(m);
    server.members.removeWhere((b) => b.user.id == _ann.id);
    await engine.sync();
    expect(await db.select(db.attachments).get(), isEmpty);
    expect(await storage.exists(file), isFalse);

    server.addMember('b1', _ann, BandRole.member);
    await engine.sync();
    expect([for (final a in await rows()) a.id], ['p1']);
  });

  test(
    'removing the account\'s data removes its personal PDFs and files',
    () async {
      server.putAttachment(remote('p1'), bytes: _pdf, by: _ann.id);
      await engine.sync();
      final file = (await rows()).single.fileName;
      await removePersonalData(db, _ann.id, storage: storage);
      expect(await rows(), isEmpty);
      expect(await storage.exists(file), isFalse);
      final cursors = await db.select(db.syncCursors).get();
      expect(
        cursors.where(
          (c) => c.collection == personalAttachmentsCursor(_ann.id),
        ),
        isEmpty,
      );
      // The next sync loads them again.
      await engine.sync();
      expect([for (final a in await rows()) a.id], ['p1']);
    },
  );

  // Found by the convergence test: the undo lowered the cursor of the
  // band's attachments, so the server's version never came back.
  test('a refused change of a personal PDF is undone with the server\'s '
      'version', () async {
    server.putAttachment(remote('p1'), bytes: _pdf, by: _ann.id);
    await engine.sync();
    server.attachmentUpdateError = const BackendException(
      BackendErrorKind.notAllowed,
    );
    await songs.renameAttachment('p1', 'Mine now');
    final report = await engine.sync();
    expect(report.undoneChanges.single.id, 'p1');
    expect((await rows()).single.name, 'My part');
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  // Regression test for #1781: only the band's attachment cursor was set
  // back, so the personal PDF stayed deleted here for good.
  test('a song deletion the server refuses brings back the personal PDF '
      'deleted with it', () async {
    server.putAttachment(remote('p1'), bytes: _pdf, by: _ann.id);
    await engine.sync();
    // The server refuses the deletion of the song.
    server.songPushError = const BackendException(BackendErrorKind.notAllowed);
    await songs.deleteSong('s1');
    expect((await rows()).single.deleted, isTrue);
    final report = await engine.sync();
    expect(report.error, isNull);
    expect(report.undoneChanges.single.id, 's1');
    expect(server.songs['s1']!.deleted, isFalse);
    expect((await songs.getSong('s1'))!.deleted, isFalse);
    final row = (await rows()).single;
    expect(row.deleted, isFalse);
    expect(row.revision, server.attachments['p1']!.revision);
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  test('personal PDFs are PDFs', () async {
    expect(
      () => songs.addAttachment(
        's1',
        name: 'Picture',
        bytes: _pdf,
        extension: 'png',
        ownerId: _ann.id,
      ),
      throwsArgumentError,
    );
  });
}
