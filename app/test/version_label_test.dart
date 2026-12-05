import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/band_copy.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';

import 'fake_backend.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

/// The version label of a song (ADR-0077, #1510): stored, trimmed and
/// synced as a link field, last writer wins, never as a conflict of the
/// song.
void main() {
  late AppDatabase db;
  late Directory dir;
  late FakeSyncBackend server;
  late SyncEngine engine;
  late SongRepository songs;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('setding_version_label');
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
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<SongEntry> local(String id) =>
      (db.select(db.songs)..where((s) => s.id.equals(id))).getSingle();
  Future<List<OutboxEntry>> outbox() => db.select(db.syncOutbox).get();
  Future<List<SongConflict>> conflicts() => db.select(db.songConflicts).get();
  Future<List<OutboxEntry>> links() async => [
    for (final e in await outbox())
      if (e.collection == SyncCollection.songLinks) e,
  ];

  Future<String> synced(String title) async {
    final id = await songs.createSong(source: '{title: $title}\n[G]La');
    await engine.sync();
    return id;
  }

  group('repository', () {
    test('a new song has no label', () async {
      final a = await songs.createSong(source: '{title: A}');
      expect((await local(a)).versionLabel, isNull);
    });

    test('the label is trimmed and queued as its own link field', () async {
      final a = await synced('A');
      final before = await local(a);
      await songs.setVersionLabel(a, '  Akustik ');
      final after = await local(a);
      expect(after.versionLabel, 'Akustik');
      // Not a change of the song: text, revision and last editor stay.
      expect(after.chordproSource, before.chordproSource);
      expect(after.revision, before.revision);
      expect(after.updatedBy, before.updatedBy);
      expect((await links()).single.recordId, '$a:version_label');
      expect(
        (await outbox()).where((e) => e.collection == SyncCollection.songs),
        isEmpty,
      );
    });

    test('null or blanks remove the label', () async {
      final a = await songs.createSong(source: '{title: A}');
      await songs.setVersionLabel(a, 'Live');
      await songs.setVersionLabel(a, '   ');
      expect((await local(a)).versionLabel, isNull);
      await songs.setVersionLabel(a, 'Live');
      await songs.setVersionLabel(a, null);
      expect((await local(a)).versionLabel, isNull);
    });

    test('the same label again queues nothing', () async {
      final a = await synced('A');
      await songs.setVersionLabel(a, 'Short');
      await engine.sync();
      await songs.setVersionLabel(a, ' Short ');
      expect(await outbox(), isEmpty);
    });

    test('40 characters are stored, a longer label is refused', () async {
      final a = await songs.createSong(source: '{title: A}');
      final longest = 'ä' * songVersionLabelMaxLength;
      await songs.setVersionLabel(a, longest);
      expect((await local(a)).versionLabel, longest);
      await expectLater(
        songs.setVersionLabel(a, '${longest}x'),
        throwsArgumentError,
      );
      expect((await local(a)).versionLabel, longest);
    });

    test('a label with a line break or a tab is refused', () async {
      final a = await songs.createSong(source: '{title: A}');
      for (final label in ['Two\nlines', 'A\tB']) {
        await expectLater(songs.setVersionLabel(a, label), throwsArgumentError);
      }
      expect((await local(a)).versionLabel, isNull);
    });

    test('the versions of a work carry their labels, and the label stays '
        'when the song leaves the group', () async {
      final a = await songs.createSong(source: '{title: A}');
      final b = await songs.createSong(source: '{title: B}');
      await songs.linkLanguageVersions(a, b);
      await songs.setVersionLabel(b, 'Acoustic');
      expect((await songs.languageVersions(a)).single.versionLabel, 'Acoustic');
      await songs.unlinkLanguageVersion(b);
      expect((await local(b)).versionLabel, 'Acoustic');
    });

    test('a new version copies the text and the language into a labelled '
        'song of the same work (#1516)', () async {
      final a = await songs.createSong(source: '{title: A}\n[G]La');
      await songs.setLanguage(a, 'gsw');
      await songs.addAttachment(
        a,
        name: 'Score',
        bytes: Uint8List.fromList('%PDF-1.4'.codeUnits),
      );
      final b = (await songs.createVersion(a, label: ' Acoustic '))!;
      final (first, second) = (await local(a), await local(b));
      expect(second.chordproSource, first.chordproSource);
      expect((second.title, second.language), ('A', 'gsw'));
      expect(second.versionLabel, 'Acoustic');
      expect(first.workId, isNotNull);
      expect(second.workId, first.workId);
      // Attachments stay with the original.
      expect(await songs.getAttachments(b), isEmpty);
      expect(first.versionLabel, isNull);

      // Another one joins the same group, without a label.
      final c = (await songs.createVersion(b, label: ''))!;
      expect((await local(c)).workId, first.workId);
      expect((await local(c)).versionLabel, isNull);
      expect((await local(a)).workId, first.workId);
      expect(await songs.createVersion('gone'), isNull);
    });

    test('a label that is too long creates nothing', () async {
      final a = await songs.createSong(source: '{title: A}');
      await expectLater(
        songs.createVersion(a, label: 'x' * 41),
        throwsArgumentError,
      );
      expect(await db.select(db.songs).get(), hasLength(1));
      expect((await local(a)).workId, isNull);
    });

    test('the search finds a song by its label, with other words of the '
        'song (#1512)', () async {
      final a = await songs.createSong(source: '{title: River}\nla la');
      final b = await songs.createSong(source: '{title: River}\nla la');
      await songs.createSong(source: '{title: Mountain}\nla la');
      await songs.setVersionLabel(b, 'Akustik');
      Future<List<String>> found(String query) async => [
        for (final s in await songs.watchSongList(query: query).first) s.id,
      ];
      expect(await found('akus'), [b]);
      expect(await found('river akustik'), [b]);
      expect(await found('mountain akustik'), isEmpty);
      expect((await found('river')).toSet(), {a, b});
      // The hits still mark title and lyrics.
      expect(
        (await songs.watchSearchHits('river akus').first)[b]!.title,
        '${hitStart}River$hitEnd',
      );
      await songs.setVersionLabel(b, 'Live');
      expect(await found('akus'), isEmpty);
      expect(await found('live'), [b]);
      await songs.setVersionLabel(b, null);
      expect(await found('live'), isEmpty);
    });

    test('a song of the local library queues nothing', () async {
      final own = SongRepository(db, FileAttachmentStorage(dir));
      final a = await own.createSong(source: '{title: A}');
      await own.setVersionLabel(a, 'Live');
      expect((await local(a)).versionLabel, 'Live');
      await engine.sync();
      expect(await links(), isEmpty);
      expect(server.songLinkPushes, isEmpty);
    });
  });

  group('sync', () {
    test('a new song is created with its label', () async {
      final a = await songs.createSong(source: '{title: A}');
      await songs.setVersionLabel(a, 'Acoustic');
      await engine.sync();
      expect(server.songs[a]!.versionLabel, 'Acoustic');
      expect(await outbox(), isEmpty);
    });

    test('a new version reaches the server linked and labelled '
        '(#1516)', () async {
      final a = await synced('A');
      final b = (await songs.createVersion(a, label: 'Live'))!;
      await engine.sync();
      expect(server.songs[b]!.versionLabel, 'Live');
      expect(server.songs[b]!.workId, isNotNull);
      expect(server.songs[a]!.workId, server.songs[b]!.workId);
      expect(server.songs[b]!.chordpro, server.songs[a]!.chordpro);
      expect(await outbox(), isEmpty);
    });

    test('the label of a synced song pushes only the label', () async {
      final a = await synced('A');
      final content = server.songs[a]!.contentRevision;
      await songs.setVersionLabel(a, 'Short');
      await engine.sync();
      expect(server.songs[a]!.versionLabel, 'Short');
      expect(server.songs[a]!.contentRevision, content);
      expect(server.songLinkPushes, [(a, SongLinkField.versionLabel, 'Short')]);
      // The new revision is the base of the next change: no conflict.
      expect((await local(a)).revision, server.songs[a]!.revision);
      await songs.updateSource(a, '{title: A}\n[C]Changed');
      await engine.sync();
      expect(await conflicts(), isEmpty);
      expect(server.songs[a]!.versionLabel, 'Short');
    });

    test('removing the label is pushed', () async {
      final a = await synced('A');
      await songs.setVersionLabel(a, 'Short');
      await engine.sync();
      await songs.setVersionLabel(a, null);
      await engine.sync();
      expect(server.songs[a]!.versionLabel, isNull);
      expect(server.songLinkPushes.last, (a, SongLinkField.versionLabel, null));
    });

    test('a label by someone else is pulled, without a conflict with a '
        'local text change', () async {
      final a = await synced('A');
      await songs.updateSource(a, '{title: A}\n[C]Mine');
      server.putSongLink(a, SongLinkField.versionLabel, 'Live');
      await engine.sync();
      expect(await conflicts(), isEmpty);
      expect((await local(a)).versionLabel, 'Live');
      expect((await local(a)).chordproSource, contains('Mine'));
      expect(server.songs[a]!.chordpro, contains('Mine'));
      expect(server.songs[a]!.versionLabel, 'Live');
    });

    test('a local label survives a text change by someone else', () async {
      final a = await synced('A');
      await songs.setVersionLabel(a, 'Acoustic');
      server.putSong(
        RemoteSong(
          id: a,
          organizationId: 'o1',
          title: 'A',
          chordpro: '{title: A}\n[D]Theirs',
        ),
        by: 'bob',
      );
      await engine.sync();
      expect(await conflicts(), isEmpty);
      expect((await local(a)).chordproSource, contains('Theirs'));
      expect((await local(a)).versionLabel, 'Acoustic');
      expect(server.songs[a]!.versionLabel, 'Acoustic');
    });

    test('the last writer of the label wins, other link fields are taken '
        'meanwhile', () async {
      final a = await synced('A');
      server.putSongLink(a, SongLinkField.versionLabel, 'Theirs');
      server.putSongLink(a, SongLinkField.language, 'fr');
      await songs.setVersionLabel(a, 'Mine');
      await engine.sync();
      expect(server.songs[a]!.versionLabel, 'Mine');
      expect((await local(a)).versionLabel, 'Mine');
      expect((await local(a)).language, 'fr');
    });

    test('a label the server refuses is undone', () async {
      final a = await synced('A');
      server.songs.remove(a);
      await songs.setVersionLabel(a, 'Live');
      final report = await engine.sync();
      expect(report.undoneChanges.single.id, a);
      expect(await links(), isEmpty);
    });
  });
}
