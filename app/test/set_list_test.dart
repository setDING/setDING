import 'dart:async';

import 'package:setding/data/marker_icons.dart';
import 'package:setding/ui/pdf/page_setup.dart';
import 'package:setding/ui/pdf/pdf_branding.dart';
import 'package:setding/ui/sets/set_list_pdf.dart';
import 'package:setding/ui/sets/set_list.dart';
import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_test/flutter_test.dart';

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
      await app.sets.addMarker(setId, MarkerIcons.breakIcon, 'Break');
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
    }) => SetList('Summer Festival', '21.6.2027 · Bern', [
      for (var i = 1; i <= songs; i++) ...[
        SetListSong(
          i,
          'Song number $i – Ünïcödé',
          key: 'B♭',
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

    testWidgets('is landscape A4 by default', (tester) async {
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

    testWidgets('fills two columns in landscape', (tester) async {
      final pdf = (await tester.runAsync(() async {
        return setListPdf(
          list(20, sequence: 'V1, C, V2, C'),
          await PdfAssets.load(),
        );
      }))!;
      expect(pdf.columns, 2);
      expect(pdf.pages, 1);
      expect(pdf.fontSize, greaterThan(setListMinFontSize));
    });

    testWidgets('continues a long landscape set in one column', (tester) async {
      final pdf = (await tester.runAsync(() async {
        return setListPdf(list(80), await PdfAssets.load());
      }))!;
      expect(pdf.columns, 1);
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
  });
}
