import 'package:setding/data/demo_song.dart';
import 'package:setding/ui/render/song_view.dart';
import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

String? _labeler(SectionKind kind) => switch (kind) {
  SectionKind.verse => 'Verse',
  SectionKind.chorus => 'Chorus',
  SectionKind.bridge => 'Bridge',
  _ => null,
};

void main() {
  group('partitionColumns', () {
    test('keeps order and balances heights', () {
      expect(partitionColumns([1, 1, 1, 1], 2), [2]);
      expect(partitionColumns([3, 1, 1, 1], 2), [1]);
      expect(partitionColumns([1, 2, 3, 4, 5], 3), [3, 4]);
      expect(partitionHeight([1, 2, 3, 4, 5], 3), 6);
    });

    test('never creates more columns than blocks', () {
      expect(partitionColumns([5], 3), isEmpty);
      expect(partitionColumns([1, 1], 4), [1]);
    });
  });

  /// Blocks with the given heights and chord line widths, per unit of font
  /// size.
  SongLayout layoutOf(List<double> heights, [List<double>? widths]) => (
    blocks: [for (final _ in heights) SongBlock.notes('x')],
    metrics: [
      for (final (i, h) in heights.indexed)
        BlockMetrics(
          fixedHeight: h,
          wrapping: const [],
          minWidth: widths?[i] ?? 1,
        ),
    ],
  );

  group('songPages', () {
    List<int>? pages(
      List<double> heights,
      int columns,
      double height, {
      List<double>? widths,
      double width = 100,
      int maxPages = 8,
    }) => songPages(
      layoutOf(heights, widths),
      columns: columns,
      fontSize: 1,
      size: Size(width, height),
      maxPages: maxPages,
    );

    test('uses as few pages as possible', () {
      expect(pages([1, 1, 1, 1], 1, 4), [4]);
      expect(pages([1, 1, 1, 1], 1, 2), [2, 4]);
      expect(pages([1, 1, 1, 1, 1], 1, 2), [2, 4, 5]);
    });

    test('pages continue the columns', () {
      // Two columns per page: blocks 0-1 and 2-3 on the first page.
      expect(pages([1, 1, 1, 1, 1, 1], 2, 2), [4, 6]);
    });

    test('does not fit when a block is taller than the page', () {
      expect(pages([1, 3, 1], 1, 2), isNull);
      expect(pages([1, 1, 1, 1], 1, 1, maxPages: 3), isNull);
    });

    test('a wide and a narrow column share a page (#2181)', () {
      expect(pages([2, 2], 2, 2, widths: [70, 20]), [2]);
      // Together too wide: one column per page.
      expect(pages([2, 2], 2, 2, widths: [70, 40]), [1, 2]);
    });
  });

  group('arrangeColumns (#2181)', () {
    ColumnArrangement arrange(
      SongLayout layout,
      int columns, {
      double width = 100,
      double? height,
    }) => arrangeColumns(
      layout,
      columns: columns,
      fontSize: 1,
      width: width,
      height: height,
    );

    test('keeps equal columns when they fit', () {
      final result = arrange(
        layoutOf([2, 2, 2, 2], [40, 40, 10, 10]),
        2,
        height: 5,
      );
      expect(result.ends, [2, 4]);
      expect(result.widths, [49.25, 49.25]);
      expect(unevenColumns([result]), isEmpty);
    });

    test('gives a long chord line the room others do not need', () {
      final result = arrange(
        layoutOf([2, 2, 2, 2], [70, 30, 20, 25]),
        2,
        height: 5,
      );
      expect(result.ends, [2, 4]);
      expect(result.widths.first, greaterThanOrEqualTo(70));
      expect(result.widths.last, greaterThanOrEqualTo(25));
      // The whole width is used, without running over it.
      expect(result.widths.first + result.widths.last, closeTo(98.5, 0.01));
      expect(unevenColumns([result]), '2,4');
    });

    test('chooses the breaks with which the widths fit', () {
      // Balanced heights would put the wide blocks in different columns.
      final result = arrange(
        layoutOf([2, 2, 2, 2], [20, 70, 70, 20]),
        2,
        height: 6,
      );
      expect(result.ends, anyOf(equals([3, 4]), equals([1, 4])));
      expect(result.height, 6);
    });

    test('uses fewer columns when the chord lines do not fit', () {
      final wide = layoutOf([2, 2], [70, 70]);
      expect(arrange(wide, 2).ends, [2]);
      expect(arrange(wide, 2).widths, [100]);
    });

    test('text that wraps gets a wider column when that makes it fit', () {
      const text = BlockMetrics(
        fixedHeight: 0,
        wrapping: [(width: 600, lineHeight: 1, padding: 0)],
        minWidth: 0,
      );
      final layout = (
        blocks: [SongBlock.notes('a'), SongBlock.notes('b')],
        metrics: [
          layoutOf([1], [100]).metrics.single,
          text,
        ],
      );
      final equal = arrange(layout, 2, width: 1000, height: 2);
      expect(equal.height, 2);
      final result = arrange(layout, 2, width: 1000, height: 1);
      expect(result.height, 1);
      expect(result.widths.last, greaterThanOrEqualTo(630));
    });
  });

  group('buildSongBlocks', () {
    final song = parseChordPro(demoSongSource);

    test('repeats the chorus in full by default', () {
      final blocks = buildSongBlocks(
        song,
        lyricsOnly: false,
        labeler: _labeler,
      );
      expect(blocks.where((b) => b.isRecallLabel), isEmpty);
      expect(
        blocks.where((b) => b.section?.kind == SectionKind.chorus),
        hasLength(3),
      );
    });

    test('collapses repeated choruses to labels', () {
      final blocks = buildSongBlocks(
        song,
        lyricsOnly: false,
        labeler: _labeler,
        collapseRecalls: true,
      );
      expect(blocks.where((b) => b.isRecallLabel), hasLength(2));
    });

    test('notes come first', () {
      final blocks = buildSongBlocks(
        song,
        lyricsOnly: false,
        labeler: _labeler,
        notes: 'Hi',
      );
      expect(blocks.first.text, 'Hi');
    });
  });

  group('fitSong', () {
    final song = parseChordPro(demoSongSource);
    final formatter = ChordFormatter.forSong(song);

    SongFit fit(
      Size size, {
      int maxColumns = 4,
      ChorusRepeat chorus = ChorusRepeat.auto,
      int maxPages = 1,
      int noteLines = 0,
    }) => fitSong(
      song,
      formatter: formatter,
      lyricsOnly: false,
      labeler: _labeler,
      baseFontSize: 20,
      maxFontSize: 40,
      minFontSize: 12,
      size: size,
      textScaler: TextScaler.noScaling,
      maxColumns: maxColumns,
      chorusRepeat: chorus,
      maxPages: maxPages,
      noteLines: noteLines,
    );

    test('keeps the space for notes free above the song (ADR-0082)', () {
      // Low enough that the height, not the width, limits the font.
      const size = Size(1240, 420);
      final plain = fit(size);
      for (final lines in [2, 4]) {
        final result = fit(size, noteLines: lines);
        expect(result.fits, isTrue);
        expect(result.fontSize, lessThan(plain.fontSize), reason: '$lines');
        final width = columnWidth(size.width, result.columns, result.fontSize);
        final heights = [
          for (final m in result.layout!.metrics)
            m.height(result.fontSize, width),
        ];
        final gap = noteSpaceHeight(
          lines,
          result.fontSize,
          TextScaler.noScaling,
        );
        expect(gap, lines * 1.25 * result.fontSize);
        expect(
          partitionHeight(heights, result.columns) + gap,
          lessThanOrEqualTo(size.height),
          reason: '$lines',
        );
      }
      expect(noteSpaceHeight(0, 20, TextScaler.noScaling), 0);
    });

    test('fits a long song on a landscape tablet using columns', () {
      final result = fit(const Size(1240, 680));
      expect(result.fits, isTrue);
      expect(result.columns, greaterThan(1));
    });

    test('result fits within the screen height', () {
      const size = Size(1240, 680);
      final result = fit(size);
      final blocks = buildSongBlocks(
        song,
        lyricsOnly: false,
        labeler: _labeler,
        collapseRecalls: result.collapseRecalls,
      );
      final metrics = measureBlocks(
        blocks,
        formatter: formatter,
        lyricsOnly: false,
        textScaler: TextScaler.noScaling,
      );
      final width = columnWidth(size.width, result.columns, result.fontSize);
      final heights = [
        for (final m in metrics) m.height(result.fontSize, width),
      ];
      expect(
        partitionHeight(heights, result.columns),
        lessThanOrEqualTo(size.height),
      );
    });

    /// [verses] verses of short chord lines: the height limits the font.
    SongFit fitVerses(int verses, {required int maxPages}) {
      final long = parseChordPro(
        '{title: Long}\n${List.generate(verses, (_) => '{start_of_verse}\n${List.filled(4, '[C]La la [G]la').join('\n')}\n{end_of_verse}').join('\n')}',
      );
      return fitSong(
        long,
        formatter: ChordFormatter.forSong(long),
        lyricsOnly: false,
        labeler: _labeler,
        baseFontSize: 20,
        maxFontSize: 40,
        minFontSize: 12,
        size: const Size(1240, 680),
        textScaler: TextScaler.noScaling,
        maxPages: maxPages,
      );
    }

    // Regression test for #2181: the long line of the verse limited the font
    // of the whole song, and a third of the page stayed empty.
    test('a long line only widens its own column', () {
      final song = parseChordPro(
        '{sov}\n'
        '[D]One very long line of the [G/D]verse that goes [A]on and on\n'
        '[D]Second\n[G]Third\n[A]Fourth\n{eov}\n'
        '{soc}\n[D]Short\n[G]Short\n[A]Short\n[D]Short\n{eoc}\n'
        '{sob}\n[Bm]Short\n[G]Short\n[A]Short\n[D]Short\n{eob}\n'
        '{sov}\n[Bm]Short\n[G]Short\n[A]Short\n[D]Short\n{eov}\n',
      );
      const size = Size(1240, 640);
      final result = fitSong(
        song,
        formatter: ChordFormatter.forSong(song),
        lyricsOnly: false,
        labeler: _labeler,
        baseFontSize: 20,
        maxFontSize: 40,
        minFontSize: 8,
        size: size,
        textScaler: TextScaler.noScaling,
      );
      final layout = result.layout!;
      final widest = [for (final m in layout.metrics) m.minWidth]
          .reduce((a, b) => a > b ? a : b);
      final arranged = arrangeColumns(
        layout,
        columns: result.columns,
        fontSize: result.fontSize,
        width: size.width,
        height: size.height,
      );
      expect(result.columns, 2);
      expect(arranged.height, lessThanOrEqualTo(size.height));
      // The best font of two equal columns.
      final equal = size.width / (2 * widest + columnGap);
      expect(result.fontSize, greaterThan(equal * 1.15));
    });

    test('splits a long song into pages for a clearly larger font', () {
      final one = fitVerses(16, maxPages: 1);
      final paged = fitVerses(16, maxPages: 4);
      expect(one.pages, 1);
      expect(paged.fits, isTrue);
      expect(paged.pages, 2);
      expect(paged.fontSize, greaterThan(one.fontSize / pagePenalty));
    });

    test('another page only when clearly better', () {
      final one = fitVerses(12, maxPages: 1);
      expect(one.fontSize, lessThan(20));
      final paged = fitVerses(12, maxPages: 4);
      expect(paged.pages, 1);
      expect(paged.fontSize, one.fontSize);
    });

    test('a song limited by its line width stays on one page', () {
      final paged = fit(const Size(1240, 680), maxPages: 4);
      expect(paged.pages, 1);
      expect(paged.fontSize, fit(const Size(1240, 680)).fontSize);
    });

    test('respects the maximum number of columns', () {
      expect(fit(const Size(1240, 680), maxColumns: 1).columns, 1);
      expect(
        fit(const Size(1240, 680), maxColumns: 2).columns,
        lessThanOrEqualTo(2),
      );
    });

    test('chorus setting full never collapses, label always does', () {
      expect(
        fit(const Size(400, 300), chorus: ChorusRepeat.full).collapseRecalls,
        isFalse,
      );
      expect(
        fit(const Size(1240, 680), chorus: ChorusRepeat.label).collapseRecalls,
        isTrue,
      );
    });

    test('long lines without chords wrap instead of shrinking the font', () {
      final withFooter = parseChordPro(
        '$demoSongSource\n\n${'Copyright notice with a very long text. ' * 8}',
      );
      final result = fitSong(
        withFooter,
        formatter: ChordFormatter.forSong(withFooter),
        lyricsOnly: false,
        labeler: _labeler,
        baseFontSize: 20,
        maxFontSize: 40,
        minFontSize: 12,
        size: const Size(1240, 680),
        textScaler: TextScaler.noScaling,
      );
      expect(result.fits, isTrue);
      expect(result.columns, greaterThan(1));
      expect(result.fontSize, greaterThan(14));
    });

    test('falls back to scrolling when nothing fits', () {
      final result = fit(const Size(300, 120));
      expect(result.fits, isFalse);
      expect(result.columns, 1);
      expect(result.fontSize, greaterThanOrEqualTo(12));
    });
  });

  group('scrollColumns', () {
    BlockMetrics block(double height, {double minWidth = 5}) => BlockMetrics(
      fixedHeight: height,
      wrapping: const [],
      minWidth: minWidth,
    );
    SongLayout layout(List<BlockMetrics> metrics) => (
      blocks: [for (final _ in metrics) SongBlock.notes('x')],
      metrics: metrics,
    );

    test('uses the fewest columns with which the song fits', () {
      // Four blocks of 200 px at 20 px.
      final song = layout(List.filled(4, block(10)));
      int columns(double height) =>
          scrollColumns(song, fontSize: 20, size: Size(1200, height));
      expect(columns(800), 1);
      expect(columns(400), 2);
      expect(columns(200), 4);
    });

    test('scrolls with as many columns as the width allows', () {
      final song = layout(List.filled(8, block(10)));
      const short = Size(1200, 100);
      expect(scrollColumns(song, fontSize: 20, size: short), 4);
      expect(scrollColumns(song, fontSize: 20, size: short, maxColumns: 2), 2);
      // Columns narrower than the minimum width: one column.
      expect(scrollColumns(song, fontSize: 20, size: const Size(400, 100)), 1);
      // Chord lines of 500 px fit two columns of 1200 px, not three.
      final wide = layout(List.filled(8, block(10, minWidth: 25)));
      expect(scrollColumns(wide, fontSize: 20, size: short), 2);
    });

    test('breaks in the song decide the columns when they fit', () {
      final blocks = buildSongBlocks(
        parseChordPro(
          '{start_of_verse}\n[C]One\n{end_of_verse}\n{column_break}\n'
          '{start_of_verse}\n[G]Two\n{end_of_verse}',
        ),
        lyricsOnly: false,
        labeler: _labeler,
      );
      final song = (
        blocks: blocks,
        metrics: [for (final _ in blocks) block(10)],
      );
      expect(scrollColumns(song, fontSize: 20, size: const Size(1200, 50)), 2);
      expect(scrollColumns(song, fontSize: 20, size: const Size(400, 50)), 1);
    });
  });

  group('wrappedLines', () {
    List<({double width, double advance})> words(List<double> widths) => [
      for (final w in widths) (width: w, advance: w + 1),
    ];

    test('puts whole words on a line', () {
      // 4 + 1 + 4 = 9 fits in 10; the third word does not.
      expect(
        wrappedLines([
          words([4, 4, 4]),
        ], 10),
        2,
      );
      // A word fits without the space after it.
      expect(
        wrappedLines([
          words([4, 5]),
        ], 10),
        1,
      );
    });

    test('breaks a word wider than the line', () {
      expect(
        wrappedLines([
          words([25]),
        ], 10),
        3,
      );
      expect(
        wrappedLines([
          words([2, 25]),
        ], 10),
        4,
      );
    });

    test('every paragraph has a line', () {
      expect(
        wrappedLines([
          words([4]),
          [],
          words([4]),
        ], 10),
        3,
      );
    });
  });
}
