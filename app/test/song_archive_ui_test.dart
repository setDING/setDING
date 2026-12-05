import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/backup.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/import_export.dart';
import 'package:setding/data/song_archive.dart';
import 'package:setding/data/song_attachments.dart';
import 'package:setding/ui/pdf/page_setup.dart';
import 'package:setding/ui/songs/import_dialog.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:setding/ui/songs/songs_screen.dart';
import 'package:setding/ui/widgets/export_file.dart';

import 'test_app.dart';

/// Song archive of ADR-0043 §1c (#792) in the UI.
void main() {
  final pdf = Uint8List.fromList('%PDF-1.4 score'.codeUnits);

  /// The export and import run outside the fake clock (database, isolates):
  /// waits for [done] in real time.
  Future<void> waitFor(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(done(), isTrue);
    await tester.pumpAndSettle();
  }

  bool shown(Key key) => find.byKey(key).evaluate().isNotEmpty;

  Override saveTo(List<(String, Uint8List)> saved) =>
      saveFileProvider.overrideWithValue((name, bytes, {mimeType = ''}) async {
        saved.add((name, bytes));
        return true;
      });

  testWidgets('a song is exported with its attachments from its menu', (
    tester,
  ) async {
    useTabletSize(tester);
    final saved = <(String, Uint8List)>[];
    final app = await TestApp.create(prefs: {'language': 'en'});
    final songId = (await tester.runAsync(() async {
      final song = await app.songs.createSong(source: '{title: Hello}\n[C]x');
      await app.songs.addAttachment(song, name: 'Score', bytes: pdf);
      return song;
    }))!;
    await tester.pumpWidget(
      app.build(
        home: SongScreen(songId: songId),
        extra: [saveTo(saved)],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('Export …'), findsOneWidget);
    await tester.tap(find.byKey(const Key('song-export-menu')));
    await tester.pumpAndSettle();

    expect(find.text('Export song'), findsOneWidget);
    // The ChordPro file is preselected; the archive options show only for
    // the archive (#870).
    expect(find.byKey(const Key('song-export-attachments')), findsNothing);
    await tester.tap(find.byKey(const Key('export-format-archive')));
    await tester.pumpAndSettle();
    // Attachments on, the own adjustments off by default; the local band's
    // arrangements may be added.
    bool checked(String key) => tester
        .widget<CheckboxListTile>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(CheckboxListTile),
          ),
        )
        .value!;
    expect(checked('song-export-attachments'), isTrue);
    expect(checked('song-export-arrangements'), isFalse);
    expect(checked('song-export-personal'), isFalse);
    await tester.tap(find.byKey(const Key('song-export-start')));
    await waitFor(tester, () => saved.isNotEmpty);

    expect(saved.single.$1, 'Hello.setDING.zip');
    final archive = (await tester.runAsync(
      () => SongArchiveService.read(saved.single.$2),
    ))!;
    expect(archive.titles, ['Hello']);
    expect(
      BackupService.attachmentsOf(archive.contents.songs.single).single['name'],
      'Score',
    );
    await app.dispose(tester);
  });

  testWidgets('a song is exported as a ChordPro file from the same dialog, '
      'which remembers the format', (tester) async {
    useTabletSize(tester);
    final saved = <(String, Uint8List)>[];
    final app = await TestApp.create(prefs: {'language': 'en'});
    final songId = (await tester.runAsync(
      () => app.songs.createSong(source: '{title: Hello}\n[C]x'),
    ))!;
    await tester.pumpWidget(
      app.build(
        home: SongScreen(songId: songId),
        extra: [saveTo(saved)],
      ),
    );
    await tester.pumpAndSettle();
    Future<void> openExport() async {
      await tester.tap(find.byType(PopupMenuButton<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('song-export-menu')));
      await tester.pumpAndSettle();
    }

    await openExport();
    expect(find.text('Format'), findsOneWidget);
    expect(
      find.text(
        'The ChordPro file holds the lyrics and chords of the song and '
        'opens in any app that knows ChordPro.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('song-export-start')));
    await waitFor(tester, () => saved.isNotEmpty);
    expect(saved.single.$1, endsWith('.cho'));
    expect(utf8.decode(saved.single.$2), contains('{title: Hello}'));

    // The archive chosen once is preselected the next time.
    await openExport();
    await tester.tap(find.byKey(const Key('export-format-archive')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await openExport();
    expect(find.byKey(const Key('song-export-attachments')), findsNothing);
    await tester.tap(find.byKey(const Key('export-format-archive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('song-export-start')));
    await waitFor(tester, () => saved.length == 2);
    expect(saved.last.$1, 'Hello.setDING.zip');
    await openExport();
    expect(find.byKey(const Key('song-export-attachments')), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('songs are exported as song sheets in one PDF (ADR-0074)', (
    tester,
  ) async {
    useTabletSize(tester);
    final saved = <(String, Uint8List)>[];
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      await app.songs.createSong(source: '{title: Alpha}\n[C]x');
      await app.songs.createSong(source: '{title: Beta}\n[G]y');
    });
    await tester.pumpWidget(
      app.build(home: const SongsScreen(), extra: [saveTo(saved)]),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.select_all));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-export-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('export-format-songPdf')));
    await tester.pumpAndSettle();
    // Portrait A4 and no personal adjustments by default (ADR-0074 §3, §4).
    expect(find.text('Page'), findsOneWidget);
    bool selected<T>(String key, T value) => tester
        .widget<SegmentedButton<T>>(find.byKey(Key(key)))
        .selected
        .contains(value);
    expect(selected('pdf-paper', PaperSize.a4), isTrue);
    expect(selected('pdf-orientation', PaperOrientation.portrait), isTrue);
    expect(
      tester
          .widget<CheckboxListTile>(
            find.descendant(
              of: find.byKey(const Key('song-export-pdf-adjustments')),
              matching: find.byType(CheckboxListTile),
            ),
          )
          .value,
      isFalse,
    );
    expect(find.byKey(const Key('song-export-attachments')), findsNothing);
    await tester.tap(find.byKey(const Key('song-export-start')));
    await waitFor(tester, () => saved.isNotEmpty);

    expect(saved.single.$1, allOf(startsWith('Songs '), endsWith('.pdf')));
    final text = String.fromCharCodes(saved.single.$2);
    expect(text, startsWith('%PDF-'));
    // One page per song, the chosen page remembered on the device.
    expect(RegExp('/MediaBox').allMatches(text), hasLength(2));
    expect(app.prefs.getString('pdfPageSetup.songs'), 'a4-portrait');
    await app.dispose(tester);
  });

  testWidgets('selected songs are exported together from the song list', (
    tester,
  ) async {
    useTabletSize(tester);
    final saved = <(String, Uint8List)>[];
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      await app.songs.createSong(source: '{title: Alpha}\n[C]x');
      await app.songs.createSong(source: '{title: Beta}\n[C]x');
    });
    await tester.pumpWidget(
      app.build(home: const SongsScreen(), extra: [saveTo(saved)]),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.select_all));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-export-selected')));
    await tester.pumpAndSettle();
    expect(find.text('Export 2 songs'), findsOneWidget);
    // Several songs: song sheets as PDF or the archive, no ChordPro file
    // (#870, ADR-0074).
    expect(find.byKey(const Key('export-format-chordPro')), findsNothing);
    expect(find.byKey(const Key('export-format-songPdf')), findsOneWidget);
    await tester.tap(find.byKey(const Key('export-format-archive')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('song-export-attachments')), findsOneWidget);
    await tester.tap(find.byKey(const Key('song-export-start')));
    await waitFor(tester, () => saved.isNotEmpty);

    expect(saved.single.$1, startsWith('Songs '));
    final archive = (await tester.runAsync(
      () => SongArchiveService.read(saved.single.$2),
    ))!;
    expect(archive.titles.toSet(), {'Alpha', 'Beta'});
    await app.dispose(tester);
  });

  // ADR-0070 (#1226): a PDF over 1 MB is skipped, the summary names it with
  // its song, its size and the limit.
  testWidgets('the summary names the PDFs skipped for their size', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final zip = (await tester.runAsync(() async {
      final song = await app.songs.createSong(source: '{title: Big}\n[C]x');
      final big = Uint8List(2 * 1024 * 1024)..setAll(0, pdf);
      await app.storage.write('big.pdf', big);
      await app.db
          .into(app.db.attachments)
          .insert(
            AttachmentsCompanion.insert(
              id: 'big',
              songId: song,
              name: 'Full score',
              fileName: 'big.pdf',
              sizeBytes: big.length,
              updatedAt: DateTime.now(),
            ),
          );
      final zip = await SongArchiveService(BackupService(app.db, app.storage))
          .export([song]);
      await app.songs.deleteSong(song);
      return zip;
    }))!;
    await tester.pumpWidget(
      app.build(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showImportDialog(
                context,
                pick: ({extensions}) async => [ImportFile('Songs.zip', zip)],
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose files'));
    await waitFor(tester, () => shown(const Key('song-import-start')));
    await tester.tap(find.byKey(const Key('song-import-start')));
    await waitFor(tester, () => shown(const Key('song-import-result')));
    expect(
      find.text('1 attachment was not imported because it is too large:'),
      findsOneWidget,
    );
    expect(find.text('Full score'), findsOneWidget);
    expect(find.text('“Big” · 2.0 MB (at most 1 MB)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('song-import-close')));
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });

  // #1543: a song archive with one song (and its PDF) opens the song like
  // a single ChordPro file does (#1027).
  Future<TestApp> importArchive(
    WidgetTester tester, {
    required List<String> sources,
    Map<String, Object> prefs = const {},
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    final zip = (await tester.runAsync(() async {
      final ids = <String>[];
      for (final source in sources) {
        final song = await app.songs.createSong(source: source);
        await app.songs.addAttachment(song, name: 'Score', bytes: pdf);
        ids.add(song);
      }
      final zip = await SongArchiveService(BackupService(app.db, app.storage))
          .export(ids);
      for (final id in ids) {
        await app.songs.deleteSong(id);
      }
      return zip;
    }))!;
    await tester.pumpWidget(
      app.build(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showImportDialog(
                context,
                pick: ({extensions}) async => [
                  ImportFile('Hello.setDING.zip', zip),
                ],
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose files'));
    await waitFor(tester, () => shown(const Key('song-import-start')));
    await tester.tap(find.byKey(const Key('song-import-start')));
    await waitFor(tester, () => shown(const Key('song-import-result')));
    expect(find.byType(SongScreen), findsNothing);
    await tester.tap(find.byKey(const Key('song-import-close')));
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('the song of an archive with one song and its PDF opens after '
      'the import', (tester) async {
    final app = await importArchive(tester, sources: ['{title: Hello}\n[C]x']);
    await waitFor(tester, () => find.byType(SongScreen).evaluate().isNotEmpty);
    expect(find.byType(SongScreen), findsOneWidget);
    expect(find.text('Hello'), findsWidgets);
    await app.dispose(tester);
  });

  testWidgets('an archive with several songs opens none', (tester) async {
    final app = await importArchive(
      tester,
      sources: ['{title: Hello}\n[C]x', '{title: Bye}\n[G]y'],
    );
    expect(find.byType(SongScreen), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('with "Open after import" unticked the song of an archive does '
      'not open', (tester) async {
    final app = await importArchive(
      tester,
      sources: ['{title: Hello}\n[C]x'],
      prefs: {'openAfterImport': false},
    );
    expect(find.byType(SongScreen), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the import dialog recognises exported songs, shows a preview '
      'and completes the attachments of a song already here', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final (existing, zip) = (await tester.runAsync(() async {
      final hello = await app.songs.createSong(source: '{title: Hello}\n[C]x');
      await app.songs.addAttachment(hello, name: 'Score', bytes: pdf);
      final bye = await app.songs.createSong(source: '{title: Bye}\n[G]y');
      final zip = await SongArchiveService(BackupService(app.db, app.storage))
          .export([hello, bye]);
      // Here "Hello" lost its attachment and "Bye" is gone.
      for (final a in await app.songs.getAttachments(hello)) {
        await app.songs.deleteAttachment(a);
      }
      await app.songs.deleteSong(bye);
      return (hello, zip);
    }))!;

    await tester.pumpWidget(
      app.build(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showImportDialog(
                context,
                pick: ({extensions}) async => [ImportFile('Songs.zip', zip)],
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose files'));
    await waitFor(tester, () => shown(const Key('song-import-start')));
    await waitFor(
      tester,
      () => find.text('1 new, added to the library').evaluate().isNotEmpty,
    );

    expect(find.text('Import songs'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Bye'), findsOneWidget);
    expect(find.text('1 already here with the same text'), findsOneWidget);
    expect(
      find.text('1 attachment added to songs that are already here'),
      findsOneWidget,
    );
    expect(find.text('Attachments (PDFs, images)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('song-import-start')));
    await waitFor(tester, () => shown(const Key('song-import-result')));
    expect(find.text('Songs imported'), findsOneWidget);
    expect(
      find.textContaining('1 attachment added to existing songs'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('song-import-close')));
    await tester.pumpAndSettle();

    final attachments = (await tester.runAsync(
      () => app.songs.getAttachments(existing),
    ))!;
    expect([for (final a in attachments) a.name], ['Score']);
    final songs = (await tester.runAsync(
      () => (app.db.select(
        app.db.songs,
      )..where((s) => s.deleted.equals(false))).get(),
    ))!;
    expect({for (final s in songs) s.title}, {'Hello', 'Bye'});
    await app.dispose(tester);
  });
}
