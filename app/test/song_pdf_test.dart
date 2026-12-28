import 'dart:math' as math;
import 'dart:async';
import 'dart:convert' show latin1, utf8;
import 'dart:io';

import 'package:chordpro/chordpro.dart'
    show
        DelegateType,
        GridBar,
        GridChords,
        GridLine,
        GridMark,
        GridStrum,
        Line,
        LyricLine,
        SectionRole,
        StackedLine,
        splitGridRow;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/pdf/page_setup.dart';
import 'package:setding/ui/pdf/pdf_branding.dart';
import 'package:setding/ui/pdf/song_pdf.dart';
import 'package:setding/ui/pdf/song_pdf_export.dart';
import 'package:setding/ui/render/line_pieces.dart' show stackedChordMark;
import 'package:setding/ui/render/song_grid.dart' show GridGeometry;

/// Song sheets as PDF (ADR-0074, #1359).
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const settings = AppSettings();

  SongEntry entry(String source, {String title = 'Song'}) => SongEntry(
    id: title,
    libraryId: 'l',
    chordproSource: source,
    title: title,
    chordproProblems: 0,
    chordproConversions: 0,
    revision: 0,
    updatedAt: DateTime(2026),
    deleted: false,
    purged: false,
  );

  SongPdfSong prepared(
    String source, {
    BandArrangement? arrangement,
    int setTranspose = 0,
    String? setSequence,
    SongOverlay? overlay,
    AppSettings settings = settings,
  }) => songPdfSong(
    SongPdfSource(
      entry(source),
      arrangement: arrangement,
      setTranspose: setTranspose,
      setSequence: setSequence,
    ),
    l10n: l10n,
    settings: settings,
    overlay: overlay,
  );

  final texts = SongPdfTexts(
    madeWith: l10n.pdfMadeWith,
    delegatePlaceholder: (t) =>
        l10n.pdfNotationPlaceholder(t == DelegateType.abc ? 'ABC' : 'LilyPond'),
    imagePlaceholder: l10n.pdfImageMissing,
  );

  /// Renders [songs]; fails on characters the fonts cannot draw.
  Future<SongsPdf> render(
    WidgetTester tester,
    List<SongPdfSong> songs, {
    PdfPageSetup? setup,
  }) async {
    final missing = <String>[];
    final pdf = (await tester.runAsync(
      () => runZoned(
        () async =>
            songsPdf(songs, await PdfAssets.load(), setup: setup, texts: texts),
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            if (line.contains('Unable to find a font')) missing.add(line);
          },
        ),
      ),
    ))!;
    expect(missing, isEmpty);
    return pdf;
  }

  /// The drawing commands of all compressed streams that hold some.
  String pageContent(List<int> bytes) {
    final raw = latin1.decode(bytes);
    final out = StringBuffer();
    for (final m in RegExp(r'stream\r?\n').allMatches(raw)) {
      if (raw.startsWith('end', math.max(0, m.start - 3))) continue;
      final end = raw.indexOf('endstream', m.end);
      try {
        final text = latin1.decode(zlib.decode(bytes.sublist(m.end, end)));
        if (text.contains(' Tf')) out.writeln(text);
      } on FormatException {
        // Not a compressed stream.
      }
    }
    return out.toString();
  }

  List<(int, int)> pageSizes(List<int> bytes) => [
    for (final m in RegExp(
      r'/MediaBox\s*\[\s*0 0 ([\d.]+) ([\d.]+)\s*\]',
    ).allMatches(String.fromCharCodes(bytes)))
      (double.parse(m[1]!).round(), double.parse(m[2]!).round()),
  ];

  const song = '''
{title: Morning Light}
{key: D}
{tempo: 96}
{copyright: 2020 Someone}
{x_ccli: 1234567}
{start_of_verse: Verse 1}
[D]Morning light on the [G]hill
{end_of_verse}
{start_of_chorus}
[G]Sing it [D]out
{end_of_chorus}
{start_of_verse: Verse 2}
[D]Coffee on the [G]sill
{end_of_verse}
{start_of_chorus}
[G]Sing it [D]out
{end_of_chorus}
{chorus}
''';

  group('prepared song', () {
    test('every part once, the order in the derived sequence (§11)', () {
      final s = prepared(song);
      final sections = [
        for (final b in s.blocks)
          if (b.section != null) b.label,
      ];
      expect(sections, ['Verse 1', 'Chorus', 'Verse 2']);
      // The recall is a label, not the lines again.
      expect(s.blocks.last.isRecallLabel, isTrue);
      expect(s.sequence, 'V1, C, V2, C, C');
    });

    test('the sequence of the set, the band or the song wins', () {
      expect(prepared('$song{x_sequence: V1, C}').sequence, 'V1, C');
      final band = BandArrangement(
        bandId: 'b',
        songId: 'Song',
        transpose: 0,
        sequence: 'V2, C',
        revision: 0,
        deleted: false,
      );
      expect(prepared(song, arrangement: band).sequence, 'V2, C');
      expect(
        prepared(song, arrangement: band, setSequence: 'C, C').sequence,
        'C, C',
      );
    });

    test('band and set transposition, without personal adjustments', () {
      final band = BandArrangement(
        bandId: 'b',
        songId: 'Song',
        transpose: 2,
        tempo: 120,
        revision: 0,
        deleted: false,
      );
      final s = prepared(song, arrangement: band, setTranspose: 1);
      expect(s.info, 'Key: F   120 BPM');
      expect(s.copyright, '2020 Someone · CCLI 1234567');
      final overlay = SongRepository.defaultOverlay('Song')
          .copyWith(transpose: 5, notes: const Value('Watch the drums'));
      // Adjustments only when given (the export option, §3).
      final own = prepared(song, overlay: overlay);
      expect(own.info, 'Key: G   96 BPM');
      expect(own.blocks.first.text, 'Watch the drums');
      expect(prepared(song).blocks.first.text, isNull);
      // With the band's key the personal key is ignored (#1406).
      expect(
        prepared(song, arrangement: band, overlay: overlay).info,
        'Key: E   120 BPM',
      );
    });
  });

  test('verses and choruses follow the settings of the device, a choice of '
      'the song only with the adjustments (ADR-0074 §3, #1493)', () {
    const song =
        '{title: Song}\n{start_of_verse: Verse 1}\n[G]One\n{end_of_verse}\n'
        '{start_of_verse: Verse 2}\n[Em]Two\n{end_of_verse}';
    int chords(SongPdfSong s) => [
      for (final b in s.blocks)
        for (final line in b.lines.whereType<LyricLine>())
          ...line.segments.where((seg) => seg.chord != null),
    ].length;
    const first = AppSettings(verseChords: VerseChords.first);
    expect(chords(prepared(song)), 2);
    expect(chords(prepared(song, settings: first)), 1);
    final all = SongRepository.defaultOverlay('Song')
        .copyWith(verseChords: const Value(VerseChords.all));
    expect(chords(prepared(song, settings: first, overlay: all)), 2);
  });

  test('one section style for everyone: no background, a bar at the '
      'chorus only (ADR-0074 §5)', () {
    for (final role in SectionRole.values) {
      final style = pdfSectionStyle(role);
      expect(style.tint, isFalse, reason: role.name);
      expect(style.bar, role == SectionRole.chorus, reason: role.name);
    }
  });

  group('grid width (#1425)', () {
    List<Line> lines(String grid) => [
      for (final b in prepared(
        '{title: Grid}\n{start_of_grid: Intro}\n$grid\n{end_of_grid}',
      ).blocks)
        ...b.lines.whereType<GridLine>(),
    ];
    final formatter = prepared('{title: x}').formatter;
    // About the advance widths of Noto Sans Bold chords and grid text.
    double measure(String text, {bool chord = false}) =>
        text.length * (chord ? 0.62 : 0.54);
    String text(Line line) => [
      for (final t in (line as GridLine).row.tokens)
        switch (t) {
          GridBar(:final symbol) => symbol,
          GridChords(:final chords) => chords.map(formatter.format).join(),
          GridMark() => '.',
          GridStrum(:final symbol) => symbol,
        },
    ].join(' ');
    double widest(
      ({List<Line> lines, GridGeometry geometry, double scale}) l,
    ) => [
      for (final line in l.lines.cast<GridLine>())
        l.geometry.rowWidth(line.row, formatter, measure),
    ].reduce(math.max);

    // One of two columns of portrait A4 at 12 pt, in units of the font.
    final column = columnWidthFor(595 - 30 * 2.835, 2, 12) / 12;

    // The intro of the reported song: eight bars of four beats.
    const intro =
        '| Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . '
        '| Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . |';

    test(
      'eight bars too wide for a column print as two rows of four (#1425)',
      () {
        final layout = pdfGridLayout(lines(intro), formatter, measure, column);
        expect(layout.lines.map(text), [
          for (var i = 0; i < 2; i++)
            '| Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . |',
        ]);
        expect(layout.scale, greaterThanOrEqualTo(pdfGridMinScale));
        expect(widest(layout) * layout.scale, lessThanOrEqualTo(column + 1e-9));
      },
    );

    test('a row that fits stays whole', () {
      final layout = pdfGridLayout(lines(intro), formatter, measure, 60);
      expect(layout.lines, hasLength(1));
      expect(layout.scale, 1);
    });

    test('odd bars split longer part first, margins and repeats kept', () {
      final rows = splitGridRow(
        (lines('A |: C . | D . | E . | F . | G . | A . | B . :| x2').single
                as GridLine)
            .row,
        2,
      );
      expect(rows.map((r) => r.leftMargin), ['A', null]);
      expect(rows.map((r) => r.rightMargin), [null, 'x2']);
      expect(rows.map((r) => text(GridLine(r))), [
        '|: C . | D . | E . | F . |',
        '| G . | A . | B . :|',
      ]);
    });

    test('a strum row splits with its chord row', () {
      final layout = pdfGridLayout(
        lines(
          '| G . . . | C . . . | D . . . | G . . . |\n'
          '| s dn . up . | dn . up . | dn . up . | dn . up . |',
        ),
        formatter,
        measure,
        12,
      );
      expect(layout.lines.map((l) => (l as GridLine).row.strum), [
        false,
        true,
        false,
        true,
      ]);
    });

    test('rows of two bars still too wide are scaled down to fit', () {
      final layout = pdfGridLayout(lines(intro), formatter, measure, 6);
      expect(layout.lines, hasLength(4));
      expect(layout.scale, lessThan(1));
      expect(widest(layout) * layout.scale, closeTo(6, 1e-9));
    });
  });

  group('PDF', () {
    testWidgets('a short song fits one page in the largest size', (
      tester,
    ) async {
      final pdf = await render(tester, [prepared(song)]);
      expect(pdf.pages, 1);
      expect(pdf.layouts.single, (
        fontSize: songPdfMaxFontSize,
        columns: 1,
        onePage: true,
      ));
      // Portrait A4 by default (ADR-0074 §4), the song as a bookmark.
      expect(pageSizes(pdf.bytes), [(595, 842)]);
      expect(String.fromCharCodes(pdf.bytes), contains('/Outlines'));
    });

    testWidgets('stacked verses with words split by a chord (#1547)', (
      tester,
    ) async {
      // A hyphen joins the syllables; its room counts towards the column.
      final stacked = prepared(
        '{title: Song}\n'
        '{start_of_verse}\nA[G]mazing [D]grace, how [Cmaj7]sweet\n'
        '{end_of_verse}\n'
        '{start_of_verse}\nThrough many [G]dangers [D]here I [Cmaj7]am\n'
        '{end_of_verse}\n'
        '{start_of_verse}\nAl[G]le[D]lu[Cmaj7]ja\n{end_of_verse}',
        settings: const AppSettings(verseChords: VerseChords.stacked),
      );
      final rows = stacked.blocks
          .expand((b) => b.lines)
          .whereType<StackedLine>()
          .single
          .rows;
      expect(rows.first.splitsWord(0), isTrue);
      expect(
        [for (var i = 0; i < 3; i++) rows.last.splitsWord(i)],
        [true, true, true],
      );
      final pdf = await render(tester, [stacked]);
      expect(pdf.pages, 1);
    });

    testWidgets('stacked choruses that differ a little (#1913)', (
      tester,
    ) async {
      // A chord only chorus 2 has, marked, and a line only chorus 2 has.
      final stacked = prepared(
        '{title: Song}\n'
        '{soc: Chorus 1}\nUnd de Himmel [D2]singt, Hei [F#m7]-[E]lig.\n'
        '{eoc}\n'
        '{sov}\n[A]Verse\n{eov}\n'
        '{soc: Chorus 2}\nUnd dis [A/C#]Volk singt [D2]dir, Hei [F#m7]-[E]lig.\n'
        '[Bm7]Ja, du bisch\n{eoc}',
        settings: const AppSettings(stackedChoruses: true),
      );
      final lines = stacked.blocks
          .expand((b) => b.lines)
          .whereType<StackedLine>()
          .toList();
      expect(lines.first.only[1], [2]);
      expect(stackedChordMark(lines.first, 1), '2.');
      expect([for (final r in lines.last.rows) r.verse], [2]);
      final pdf = await render(tester, [stacked]);
      expect(pdf.pages, 1);
    });

    testWidgets('two columns when they print larger', (tester) async {
      final lines = [
        for (var i = 1; i <= 24; i++)
          '{start_of_verse: Verse $i}\n[G]Line $i\n{end_of_verse}',
      ].join('\n');
      final pdf = await render(tester, [prepared('{title: Long}\n$lines')]);
      final layout = pdf.layouts.single;
      expect(layout.columns, 2);
      expect(layout.onePage, isTrue);
      expect(layout.fontSize, greaterThanOrEqualTo(songPdfMinFontSize));
    });

    testWidgets('a song too long for a page continues in one column', (
      tester,
    ) async {
      final lines = [
        for (var i = 1; i <= 90; i++)
          '{start_of_verse: Verse $i}\n[G]Line $i with [C]some more '
              'words\n[D]and a second [G]line\n{end_of_verse}',
      ].join('\n');
      final pdf = await render(tester, [prepared('{title: Epic}\n$lines')]);
      expect(pdf.layouts.single, (
        fontSize: songPdfLongFontSize,
        columns: 1,
        onePage: false,
      ));
      expect(pdf.pages, greaterThan(1));
    });

    testWidgets('several songs, each on a new page, on the chosen paper', (
      tester,
    ) async {
      final pdf = await render(
        tester,
        [prepared(song), prepared(song)],
        setup: const PdfPageSetup(
          paper: PaperSize.a5,
          orientation: PaperOrientation.landscape,
        ),
      );
      expect(pdf.pages, 2);
      expect(pageSizes(pdf.bytes), [(595, 420), (595, 420)]);
    });

    // Regression test for #1988: `|.` was printed as the characters.
    testWidgets('the closing bar line of a grid is one thick line (#1988)', (
      tester,
    ) async {
      // The texts and filled rectangles drawn for a grid ending with [bar].
      Future<({int texts, int boxes})> drawn(String bar) async {
        final pdf = await render(tester, [
          prepared('{title: Grid}\n{sog}\n| G . | C . $bar\n{eog}'),
        ]);
        final content = pageContent(pdf.bytes);
        return (
          texts: RegExp(r'\bT[jJ]\b').allMatches(content).length,
          boxes: RegExp(r'\bre\s+(?:[\d.]+\s+){3}rg\s+f\b')
              .allMatches(content)
              .length,
        );
      }

      final plain = await drawn('|');
      final closing = await drawn('|.');
      expect(plain.texts, greaterThan(0));
      expect(closing.texts, plain.texts - 1);
      expect(closing.boxes, plain.boxes + 1);
    });

    testWidgets('prints every feature of the showcase (ADR-0074 §2)', (
      tester,
    ) async {
      final showcase = File('../docs/examples/feature-showcase.cho')
          .readAsStringSync();
      final s = songPdfSong(
        SongPdfSource(entry(showcase, title: 'Showcase')),
        l10n: l10n,
        settings: settings.copyWith(diagrams: DiagramsPosition.bottom),
      );
      final pdf = await render(tester, [s]);
      expect(pdf.pages, greaterThan(0));
      expect(String.fromCharCodes(pdf.bytes), contains('/Outlines'));
    });

    test('the personal choice shows and hides the diagrams (#1501)', () {
      final song = entry('{title: Choice}\n[D]one [Em7]two\n');
      SongPdfSong printed(DiagramsPosition setting, bool? choice) =>
          songPdfSong(
            SongPdfSource(song),
            l10n: l10n,
            settings: settings.copyWith(
              diagrams: setting,
              instrument: 'guitar',
              displayMode: DisplayMode.lyricsAndChords,
            ),
            overlay: SongRepository.defaultOverlay(song.id)
                .copyWith(diagrams: Value(choice)),
          );
      // The position of the diagrams block, -1 without one.
      int at(SongPdfSong s) => s.blocks.indexWhere((b) => b.diagrams != null);
      expect(at(printed(DiagramsPosition.off, null)), -1);
      // Shown for this song: at the top, as no position is set.
      final shown = printed(DiagramsPosition.off, true);
      expect(at(shown), 0);
      expect(shown.blocks.first.diagrams, hasLength(2));
      expect(at(printed(DiagramsPosition.bottom, null)), greaterThan(0));
      expect(at(printed(DiagramsPosition.bottom, false)), -1);
    });

    testWidgets('prints the chord tones with the diagrams (#1497)', (
      tester,
    ) async {
      for (final instrument in ['guitar', 'keyboard', 'vocals', 'violin']) {
        final s = songPdfSong(
          SongPdfSource(entry('{title: Tones}\n[D]one [Em7]two\n')),
          l10n: l10n,
          settings: settings.copyWith(
            diagrams: DiagramsPosition.bottom,
            chordTones: true,
            instrument: instrument,
            displayMode: DisplayMode.lyricsAndChords,
          ),
        );
        expect(s.resolver!.allChords().map((d) => d.tonesText), [
          'D F# A',
          'E G B D',
        ], reason: instrument);
        final pdf = await render(tester, [s]);
        expect(pdf.pages, 1, reason: instrument);
      }
    });

    testWidgets('prints the fretless violin diagrams (#1499)', (tester) async {
      for (final choice in ViolinChords.values) {
        final s = songPdfSong(
          SongPdfSource(
            entry(
              '{title: Violin}\n'
              '{define: Bb base-fret 3 frets 3 3 1 1 fingers 3 4 1 1}\n'
              '[G]one [D7]two [Bb]three\n',
            ),
          ),
          l10n: l10n,
          settings: settings.copyWith(
            diagrams: DiagramsPosition.bottom,
            instrument: 'violin',
            violinChords: choice,
          ),
        );
        final diagrams = s.resolver!.allChords();
        expect(diagrams.every((d) => d.fretless), isTrue);
        expect(
          diagrams.first.shape!.frets,
          choice == ViolinChords.doubleStop ? [null, null, 2, 3] : [0, 0, 2, 3],
        );
        final pdf = await render(tester, [s]);
        expect(pdf.pages, 1, reason: '$choice');
      }
    });

    // Regression test for #1959: a block a little too high for the room
    // between header and footer made the `pdf` package add pages forever in
    // release builds; its guard is an assert, which here ends the test.
    testWidgets('fits songs of every length on every page (#1959)', (
      tester,
    ) async {
      final songs = [
        for (var n = 10; n <= 90; n += 4)
          prepared(
            '{title: $n lines}\n${[for (var i = 1; i <= n; i++) '[G]Line $i with [C]words'].join('\n')}',
          ),
      ];
      for (final paper in PaperSize.values) {
        for (final orientation in PaperOrientation.values) {
          final pdf = await render(
            tester,
            songs,
            setup: PdfPageSetup(paper: paper, orientation: orientation),
          );
          expect(pdf.layouts, hasLength(songs.length));
        }
      }
    });

    testWidgets('a tall image is scaled down to the page (#1959)', (
      tester,
    ) async {
      final image = SongPdfImage(
        utf8.encode(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 30">'
          '<rect width="10" height="30"/></svg>',
        ),
        svg: true,
        aspect: 1 / 3,
        widthFraction: 1,
      );
      final s = songPdfSong(
        SongPdfSource(entry('{title: Tall}\n{image: a.png}\n[D]La la')),
        l10n: l10n,
        settings: settings,
        images: {'a.png': image},
      );
      for (final orientation in PaperOrientation.values) {
        final pdf = await render(tester, [
          s,
        ], setup: PdfPageSetup(orientation: orientation));
        expect(pdf.pages, 1, reason: '$orientation');
      }
    });

    testWidgets('a tall SVG section is scaled down to the page (#1959)', (
      tester,
    ) async {
      final pdf = await render(tester, [
        prepared(
          '{title: Tall}\n{start_of_svg}\n'
          '<svg xmlns="http://www.w3.org/2000/svg" width="100" height="3000" '
          'viewBox="0 0 100 3000"><rect width="100" height="3000"/></svg>\n'
          '{end_of_svg}\n[D]La la',
        ),
      ]);
      expect(pdf.pages, 1);
    });

    testWidgets('long notes continue on the next page (#1959)', (tester) async {
      final s = prepared(
        '{title: Notes}\n[D]La la',
        overlay: SongRepository.defaultOverlay('Song').copyWith(
          notes: Value([for (var i = 1; i <= 160; i++) 'Note $i'].join('\n')),
        ),
      );
      for (final orientation in PaperOrientation.values) {
        final pdf = await render(tester, [
          s,
        ], setup: PdfPageSetup(orientation: orientation));
        expect(pdf.pages, greaterThan(1), reason: '$orientation');
      }
    });

    testWidgets('a paragraph longer than a page is scaled down (#1959)', (
      tester,
    ) async {
      final pdf = await render(tester, [
        prepared('{title: Long}\n{comment: ${'word ' * 6000}}'),
      ]);
      expect(pdf.layouts.single.onePage, isFalse);
    });
  });
}
