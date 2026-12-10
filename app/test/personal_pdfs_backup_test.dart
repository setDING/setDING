import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/backup.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/set_archive.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_archive.dart';
import 'package:setding/data/song_repository.dart';

final _band = Uint8List.fromList(utf8.encode('%PDF-1.4 band'));
final _mine = Uint8List.fromList(utf8.encode('%PDF-1.4 ann'));
final _bobs = Uint8List.fromList(utf8.encode('%PDF-1.4 bob'));

/// Personal PDFs (ADR-0083, #1723) in backups and archives: the person's
/// own in the full backup, restored on request; never in the backup of an
/// organization; in set and song archives only when chosen.
void main() {
  late AppDatabase db;
  late Directory dir;
  late FileAttachmentStorage storage;
  late String song;

  Future<AppDatabase> device() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = AppDatabase(NativeDatabase.memory());
    await db
        .into(db.organizations)
        .insert(OrganizationsCompanion.insert(id: 'o1', name: 'Org'));
    await db
        .into(db.bands)
        .insert(
          BandsCompanion.insert(
            id: 'b1',
            name: 'Rock',
            organizationId: const Value('o1'),
          ),
        );
    return db;
  }

  setUp(() async {
    db = await device();
    dir = Directory.systemTemp.createTempSync('setding_personal_backup');
    storage = FileAttachmentStorage(dir);
    final songs = SongRepository(db, storage, libraryId: 'o1', userId: 'ann');
    song = await songs.createSong(source: '{title: Amazing}');
    await songs.addAttachment(song, name: 'Score', bytes: _band);
    await songs.addAttachment(
      song,
      name: 'My part',
      bytes: _mine,
      pages: 2,
      ownerId: 'ann',
    );
    // Another account on the device.
    await songs.addAttachment(
      song,
      name: 'Bob\'s part',
      bytes: _bobs,
      ownerId: 'bob',
    );
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  BackupService backups(AppDatabase db, String? user) =>
      BackupService(db, storage, userId: user);

  List<String> names(BackupContents contents) => [
    for (final s in contents.songs)
      for (final a in BackupService.attachmentsOf(s)) a['name'] as String,
  ];

  test('the backup of an organization never holds personal PDFs', () async {
    final zip = await backups(db, 'ann').export('o1', libraryName: 'Org');
    expect(names(await BackupService.read(zip)), ['Score']);
  });

  test('a full backup holds the person\'s own and restores them on '
      'request', () async {
    final zip = await backups(
      db,
      'ann',
    ).exportAll(libraries: [(id: 'o1', name: 'Org')]);
    final backup = await BackupService.readFull(zip);
    expect(names(backup.libraries.single), ['Score']);
    final pdfs = backup.personalPdfs;
    expect([for (final p in pdfs) p.name], ['My part']);
    expect(pdfs.single.bytes, _mine);
    expect((pdfs.single.songId, pdfs.single.pages), (song, 2));

    // A new device with the organization's song, after its sync.
    final other = await device();
    addTearDown(other.close);
    await SongRepository(
      other,
      storage,
      libraryId: 'o1',
      userId: 'ann',
    ).createSong(id: song, source: '{title: Amazing}');
    final restore = backups(other, 'ann');
    expect(await restore.restorePersonalPdfs(pdfs), 1);
    final row = (await other.select(other.attachments).get()).single;
    expect((row.name, row.ownerId, row.pages), ('My part', 'ann', 2));
    expect(await storage.file(row.fileName).readAsBytes(), _mine);
    // Synced like a new one.
    expect(await other.select(other.syncOutbox).get(), isNotEmpty);
    // Not twice.
    expect(await restore.restorePersonalPdfs(pdfs), 0);
    // Without an account, nothing.
    expect(await backups(other, null).restorePersonalPdfs(pdfs), 0);
  });

  test('older full backups without the part stay readable', () async {
    final zip = await backups(
      db,
      null,
    ).exportAll(libraries: [(id: 'o1', name: 'Org')]);
    final backup = await BackupService.readFull(zip);
    expect(backup.manifest.containsKey('personalPdfs'), isFalse);
    expect(backup.personalPdfs, isEmpty);
  });

  test('a song archive holds the own PDFs only when chosen', () async {
    final archives = SongArchiveService(backups(db, 'ann'));
    Future<List<String>> exported(SongArchiveOptions options) async {
      final zip = await archives.export([song], options: options);
      return names((await SongArchiveService.read(zip))!.contents);
    }

    expect(await exported(const SongArchiveOptions()), ['Score']);
    expect(await exported(const SongArchiveOptions(myPdfs: true)), [
      'My part',
      'Score',
    ]);
    // Not without the attachments.
    expect(
      await exported(
        const SongArchiveOptions(attachments: false, myPdfs: true),
      ),
      isEmpty,
    );
  });

  test('a set archive holds the own PDFs only when chosen', () async {
    final sets = SetRepository(db, storage, bandId: 'b1', userId: 'ann');
    final set = await sets.createSet(name: 'Gig');
    await sets.addSongs(set, [song]);
    final archives = SetArchiveService(backups(db, 'ann'));
    Future<List<String>> exported(SetArchiveOptions options) async {
      final zip = await archives.export(set, options: options);
      return names((await SetArchiveService.read(zip))!.contents);
    }

    expect(await exported(const SetArchiveOptions()), ['Score']);
    expect(await exported(const SetArchiveOptions(myPdfs: true)), [
      'My part',
      'Score',
    ]);
  });
}
