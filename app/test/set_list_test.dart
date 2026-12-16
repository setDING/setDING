import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:setding/data/marker_icons.dart';
import 'package:setding/ui/pdf/page_setup.dart';
import 'package:setding/ui/pdf/pdf_branding.dart';
import 'package:setding/ui/sets/set_list_pdf.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:setding/data/database.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/pdf/song_pdf_export.dart';
import 'package:setding/ui/sets/set_list.dart';
import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';

import 'set_list_lines.dart';
import 'test_app.dart';

void main() {
  Future<(TestApp, String)> createSet(WidgetTester tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    final setId = await tester.runAsync(() async {
      final a = await app.songs.createSong(
        source: '{title: Late Train}\n{key: G}\n{x_sequence: V1, C, V2, C}',
      );
      final b = await app.songs.createSong(source: '{title: Blues}\n{key: Bb}');
      final c = await app.songs.createSong(source: '{title: No Key}');
      final h = await app.songs.createSong(source: '{title: Hm}\n{key: Bm}');
      final setId = await app.sets.createSet(
        name: 'Summer Festival',
        venue: 'Bern',
        gigDate: DateTime(2027, 6, 21),
      );
      await app.sets.addSongs(setId, [a, b]);
      // Its notes are never in the set list (ADR-0087).
      await app.sets.addMarker(
        setId,
        MarkerIcons.breakIcon,
        'Break',
        details: 'Psalm 23',
      );
      await app.sets.addSongs(setId, [c, h]);
      final items = await app.sets.getItems(setId);
      // Set-specific key and sequence for the first song, +2 for "No Key".
      await app.sets.setItemTranspose(items[0].item.id, 2);
      await app.sets.setItemSequence(items[0].item.id, 'I, V1, C x2');
      await app.sets.setItemTranspose(items[3].item.id, 2);
      return setId;
    });
    return (app, setId!);
  }

  testWidgets('one line per song with title, set key and sequence', (
    tester,
  ) async {
    final (app, setId) = await createSet(tester);
    final data = await tester.runAsync(
      () async => (
        (await (app.db.select(
          app.db.setlists,
        )..where((s) => s.id.equals(setId))).getSingle()),
        await app.sets.getItems(setId),
      ),
    );
    String text(cp.ChordNotation notation) => describeSetList(
      buildSetList(
        data!.$1,
        data.$2,
        notation: notation,
        formatDate: (d) => '${d.day}.${d.month}.${d.year}',
        untitled: 'Untitled',
        songMissing: 'Missing',
        markerName: (_) => 'Break',
        formatTempo: (t) => '$t BPM',
      ),
    );
    expect(
      text(cp.ChordNotation.international),
      'Summer Festival\n'
      '21.6.2027 · Bern\n'
      '\n'
      '1. Late Train – A – I, V1, C x2\n'
      '2. Blues – Bb\n'
      '— Break —\n'
      '3. No Key – +2\n'
      '4. Hm – Bm\n',
    );
    // The original song is not changed by the set.
    final song = await tester.runAsync(
      () async => (await app.songs.getSong(data!.$2.first.song!.id))!,
    );
    expect(song!.chordproSource, contains('{x_sequence: V1, C, V2, C}'));
    expect(text(cp.ChordNotation.german), contains('4. Hm – Hm\n'));
    await app.dispose(tester);
  });

  testWidgets('every marker is a divider, also one without a text of its '
      'own (ADR-0047)', (tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    final data = await tester.runAsync(() async {
      final song = await app.songs.createSong(source: '{title: Song}');
      final setId = await app.sets.createSet(name: 'Gig');
      await app.sets.addMarker(setId, MarkerIcons.announcement, 'Hello Bern');
      await app.sets.addSongs(setId, [song]);
      await app.sets.addMarker(setId, MarkerIcons.encore, '');
      await app.sets.addMarker(setId, MarkerIcons.light, '');
      return ((await app.sets.getSet(setId))!, await app.sets.getItems(setId));
    });
    final list = buildSetList(
      data!.$1,
      data.$2,
      notation: cp.ChordNotation.international,
      formatDate: (d) => '',
      untitled: 'Untitled',
      songMissing: 'Missing',
      markerName: (icon) => 'name of $icon',
      formatTempo: (t) => '$t BPM',
    );
    expect(
      describeSetList(list),
      'Gig\n'
      '\n'
      '— Hello Bern —\n'
      '1. Song\n'
      '— name of encore —\n'
      '— name of light —\n',
    );
    expect(
      [
        for (final row in list.rows)
          if (row is SetListMarker) row.icon,
      ],
      [MarkerIcons.announcement, MarkerIcons.encore, MarkerIcons.light],
    );
    await app.dispose(tester);
  });

  testWidgets('a song shows its tempo, the band\'s before the song\'s '
      '(#1571)', (tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    final list = await tester.runAsync(() async {
      final a = await app.songs.createSong(
        source: '{title: Late Train}\n{key: G}\n{tempo: 96}',
      );
      final b = await app.songs.createSong(
        source: '{title: Blues}\n{tempo: 120}\n{x_sequence: V1, C}',
      );
      final c = await app.songs.createSong(source: '{title: Free}');
      final setId = await app.sets.createSet(name: 'Gig');
      await app.sets.addSongs(setId, [a, b, c]);
      final set = (await app.sets.getSet(setId))!;
      return buildSetList(
        set,
        await app.sets.getItems(setId),
        arrangements: {
          a: BandArrangement(
            bandId: set.bandId,
            songId: a,
            transpose: 0,
            tempo: 104,
            revision: 0,
            deleted: false,
          ),
        },
        notation: cp.ChordNotation.international,
        formatDate: (d) => '',
        untitled: 'Untitled',
        songMissing: 'Missing',
        markerName: (_) => 'Break',
        formatTempo: (t) => '$t BPM',
      );
    });
    expect(
      describeSetList(list!),
      'Gig\n'
      '\n'
      '1. Late Train – G – 104 BPM\n'
      '2. Blues – 120 BPM – V1, C\n'
      '3. Free\n',
    );
    await app.dispose(tester);
  });

  test('a long marker text of an older app is shortened in the PDF', () {
    expect(shortenMarkerText('Zugabe'), 'Zugabe');
    expect(shortenMarkerText('x' * MarkerIcons.maxTextLength), hasLength(24));
    expect(
      shortenMarkerText('Announcement of the next tour dates'),
      'Announcement of the nex…',
    );
  });

  group('PDF', () {
    SetList list(
      int songs, {
      String sequence = 'I, V1, C, V2, PC, C x2, B, O',
      String? Function(int number)? tempo,
    }) => SetList('Summer Festival', '21.6.2027 · Bern', [
      for (var i = 1; i <= songs; i++) ...[
        SetListSong(
          i,
          'Song number $i – Ünïcödé',
          key: 'B♭',
          tempo: tempo?.call(i),
          sequence: sequence,
        ),
        if (i == 3) const SetListMarker('Pause', icon: MarkerIcons.breakIcon),
      ],
    ]);

    const portrait = PdfPageSetup();

    /// The page sizes of [bytes] in points, from the pages' `/MediaBox`.
    List<(int, int)> pageSizes(List<int> bytes) => [
      for (final m in RegExp(
        r'/MediaBox\s*\[\s*0 0 ([\d.]+) ([\d.]+)\s*\]',
      ).allMatches(String.fromCharCodes(bytes)))
        (double.parse(m[1]!).round(), double.parse(m[2]!).round()),
    ];

    testWidgets('fits a typical set on one page in large type', (tester) async {
      final pdf = (await tester.runAsync(() async {
        final fonts = await PdfAssets.load();
        return setListPdf(
          list(12, sequence: 'V1, C, V2, C'),
          fonts,
          setup: portrait,
        );
      }))!;
      expect(String.fromCharCodes(pdf.bytes.take(5)), '%PDF-');
      expect(pdf.pages, 1);
      expect(pdf.fontSize, setListMaxFontSize);
    });

    testWidgets('shrinks the font for longer sets', (tester) async {
      final pdf = (await tester.runAsync(() async {
        final fonts = await PdfAssets.load();
        return setListPdf(list(28), fonts, setup: portrait);
      }))!;
      expect(pdf.pages, 1);
      expect(pdf.fontSize, lessThan(setListMaxFontSize));
      expect(pdf.fontSize, greaterThanOrEqualTo(setListMinFontSize));
    });

    testWidgets('continues on more pages at the minimum size', (tester) async {
      final pdf = (await tester.runAsync(() async {
        final fonts = await PdfAssets.load();
        return setListPdf(list(80), fonts, setup: portrait);
      }))!;
      expect(pdf.fontSize, setListMinFontSize);
      expect(pdf.pages, greaterThan(1));
    });

    testWidgets('is landscape A4 by default (#1650)', (tester) async {
      final pdf = (await tester.runAsync(() async {
        return setListPdf(list(12), await PdfAssets.load());
      }))!;
      expect(pageSizes(pdf.bytes), [(842, 595)]);
    });

    testWidgets('uses the chosen paper size and orientation', (tester) async {
      final sizes = (await tester.runAsync(() async {
        final assets = await PdfAssets.load();
        return {
          for (final paper in PaperSize.values)
            for (final orientation in PaperOrientation.values)
              (paper, orientation): pageSizes(
                (await setListPdf(
                  list(5),
                  assets,
                  setup: PdfPageSetup(paper: paper, orientation: orientation),
                )).bytes,
              ).single,
        };
      }))!;
      expect(sizes, {
        (PaperSize.a4, PaperOrientation.portrait): (595, 842),
        (PaperSize.a4, PaperOrientation.landscape): (842, 595),
        (PaperSize.a5, PaperOrientation.portrait): (420, 595),
        (PaperSize.a5, PaperOrientation.landscape): (595, 420),
        (PaperSize.letter, PaperOrientation.portrait): (612, 792),
        (PaperSize.letter, PaperOrientation.landscape): (792, 612),
      });
    });

    const landscape = PdfPageSetup(orientation: PaperOrientation.landscape);

    /// How many times [sequence] stands on one line of the first page of
    /// [bytes]: a wrapped sequence is broken by a line end.
    Future<int> unbroken(Uint8List bytes, String sequence) async {
      final doc = await PdfDocument.openData(bytes);
      final text = (await doc.pages.first.loadText())!.fullText;
      await doc.dispose();
      return sequence.allMatches(text).length;
    }

    testWidgets('prints every sequence on one line, also in landscape '
        '(#1648)', (tester) async {
      final cache = Directory.systemTemp.createTempSync('setding_pdfrx');
      addTearDown(() => cache.deleteSync(recursive: true));
      Pdfrx.cacheDirectoryPath = cache.path;
      const sequence = 'I, V1, C, V2, PC, C x2, B, O';
      Future<int> count(PdfPageSetup setup) async => (await tester.runAsync(
        () async => unbroken(
          (await setListPdf(
            list(6, sequence: sequence),
            await PdfAssets.load(),
            setup: setup,
          )).bytes,
          sequence,
        ),
      ))!;
      expect(await count(portrait), 6);
      expect(await count(landscape), 6);
      // The check sees a wrapped sequence: A5 is too narrow for these rows
      // even at the smallest size.
      expect(await count(const PdfPageSetup(paper: PaperSize.a5)), 0);
    });

    testWidgets('shrinks the font until no sequence wraps (#1648)', (
      tester,
    ) async {
      final (short, long, wide) = (await tester.runAsync(() async {
        final assets = await PdfAssets.load();
        return (
          await setListPdf(list(6, sequence: 'V1, C'), assets, setup: portrait),
          await setListPdf(list(6), assets, setup: portrait),
          await setListPdf(list(6), assets, setup: landscape),
        );
      }))!;
      // Six songs fit at any size: only the width of the rows decides.
      expect(short.fontSize, setListMaxFontSize);
      expect(long.fontSize, lessThan(setListMaxFontSize));
      expect(long.fontSize, greaterThanOrEqualTo(setListMinFontSize));
      // The wider page has room for the same rows in larger type.
      expect(wide.fontSize, greaterThan(long.fontSize));
    });

    testWidgets('prints the tempos in a column of their own (#1571)', (
      tester,
    ) async {
      final (plain, tempos) = (await tester.runAsync(() async {
        final assets = await PdfAssets.load();
        return (
          // In portrait, where the width of the rows decides the type size.
          await setListPdf(list(12), assets, setup: portrait),
          // Not every song has a tempo.
          await setListPdf(
            list(12, tempo: (n) => n.isEven ? null : '${90 + n} BPM'),
            assets,
            setup: portrait,
          ),
        );
      }))!;
      expect(tempos.pages, 1);
      // The column takes room from the title and the sequence, so the type
      // gets smaller to keep them on one line; without a tempo there is no
      // column.
      expect(tempos.fontSize, lessThan(plain.fontSize));
    });

    testWidgets('continues a long landscape set on further pages', (
      tester,
    ) async {
      final pdf = (await tester.runAsync(() async {
        return setListPdf(list(80), await PdfAssets.load(), setup: landscape);
      }))!;
      expect(pdf.fontSize, setListMinFontSize);
      expect(pdf.pages, greaterThan(1));
      expect(pageSizes(pdf.bytes).toSet(), {(842, 595)});
    });

    testWidgets('links the footer to the website and the QR code to the set', (
      tester,
    ) async {
      const link = 'https://app.setding.app/sets/abc123def456ghi';
      final (withQr, without) = (await tester.runAsync(() async {
        final assets = await PdfAssets.load();
        return (
          await setListPdf(
            list(5),
            assets,
            qr: (link: link, label: 'Open the set in setDING'),
          ),
          await setListPdf(list(5), assets),
        );
      }))!;
      final text = String.fromCharCodes(withQr.bytes);
      expect(text, contains('($setdingWebsite)'));
      expect(text, contains('($link)'));
      final plain = String.fromCharCodes(without.bytes);
      expect(plain, contains('($setdingWebsite)'));
      expect(plain, isNot(contains(link)));
    });

    testWidgets('prints ♭, ♮ and ♯ with the fallback font (#1366)', (
      tester,
    ) async {
      final missing = <String>[];
      final pdf = (await tester.runAsync(
        () => runZoned(
          () async => setListPdf(
            SetList('B♭ night ♯1', 'F♯ · E♭ · G♮', [
              const SetListSong(1, 'Song in B♭', key: 'B♭', sequence: 'V1 ♯'),
              const SetListMarker('♭ break ♯', icon: MarkerIcons.breakIcon),
            ]),
            await PdfAssets.load(),
          ),
          zoneSpecification: ZoneSpecification(
            print: (self, parent, zone, line) {
              if (line.contains('Unable to find a font')) missing.add(line);
            },
          ),
        ),
      ))!;
      expect(missing, isEmpty);
      expect(String.fromCharCodes(pdf.bytes), contains('NotoMusic'));
    });

    group('with the songs attached (ADR-0074 §7)', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      SongEntry song(String title, String source) => SongEntry(
        id: title,
        libraryId: 'l',
        chordproSource: '{title: $title}\n$source',
        title: title,
        chordproProblems: 0,
        chordproConversions: 0,
        revision: 0,
        updatedAt: DateTime(2026),
        deleted: false,
        purged: false,
      );
      SetItemView item(SongEntry? s, {int transpose = 0, String? sequence}) =>
          SetItemView(
            SetItemEntry(
              id: s?.id ?? 'x',
              setId: 'set',
              songId: s?.id,
              position: 0,
              transpose: transpose,
              sequence: sequence,
              type: SetItemType.song,
            ),
            s,
          );
      final long = [
        for (var i = 1; i <= 90; i++)
          '{start_of_verse: Verse $i}\n[G]Line $i with [C]some more words\n'
              '{end_of_verse}',
      ].join('\n');

      test('the songs keep their numbers in the set list', () {
        final a = song('Alpha', '[C]x');
        final sources = setListSongSources([
          item(a, transpose: 2, sequence: 'V, C'),
          const SetItemView(
            SetItemEntry(
              id: 'm',
              setId: 'set',
              position: 1,
              transpose: 0,
              type: SetItemType.marker,
            ),
            null,
          ),
          item(null),
          item(song('Sheet only', '').copyWith(chordproSource: '')),
          item(song('Beta', '[G]y')),
        ]);
        expect(
          [for (final (n, s) in sources) (n, s.song.title)],
          [(1, 'Alpha'), (4, 'Beta')],
        );
        expect(sources.first.$2.setTranspose, 2);
        expect(sources.first.$2.setSequence, 'V, C');
      });

      testWidgets('the songs follow on their own pages, named in the list', (
        tester,
      ) async {
        final pdf = (await tester.runAsync(() async {
          final songs = [
            (1, song('Alpha', '[C]Short')),
            (3, song('Epic', long)),
            (4, song('Beta', '[G]Short too')),
          ];
          return setListPdf(
            list(5),
            await PdfAssets.load(),
            songs: SetListSongs(
              [
                for (final (n, s) in songs)
                  (
                    n,
                    songPdfSong(
                      SongPdfSource(s),
                      l10n: l10n,
                      settings: const AppSettings(),
                    ),
                  ),
              ],
              texts: songPdfTexts(l10n),
              pageLabel: l10n.pdfPageRef,
            ),
          );
        }))!;
        // The set list on page 1, Alpha on 2, the long song from 3 over
        // several pages, then Beta.
        expect(pdf.songPages[1], 2);
        expect(pdf.songPages[3], 3);
        expect(pdf.songPages[4], greaterThan(4));
        expect(pdf.pages, pdf.songPages[4]);
        // The set list landscape, the songs portrait, one paper (§4).
        expect(pageSizes(pdf.bytes).first, (842, 595));
        expect(pageSizes(pdf.bytes).skip(1).toSet(), {(595, 842)});
        expect(String.fromCharCodes(pdf.bytes), contains('/Outlines'));
      });

      testWidgets('without songs to attach, the set list alone', (
        tester,
      ) async {
        final pdf = (await tester.runAsync(() async {
          return setListPdf(
            list(5),
            await PdfAssets.load(),
            songs: SetListSongs(
              const [],
              texts: songPdfTexts(l10n),
              pageLabel: l10n.pdfPageRef,
            ),
          );
        }))!;
        expect(pdf.pages, 1);
        expect(pdf.songPages, isEmpty);
      });
    });
  });
}
