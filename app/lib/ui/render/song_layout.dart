import 'dart:developer' show Timeline;
import 'dart:math' as math;

import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

import 'chord_diagram.dart';
import 'abc_view.dart';
import 'song_blocks.dart';
import 'song_delegates.dart';
import 'song_image.dart';
import 'song_grid.dart';
import 'song_style.dart';
import '../../settings/display_options.dart';
import '../../settings/song_display.dart';
export '../../settings/display_options.dart' show ChorusRepeat;

// Layout measurement ----------------------------------------------------------
//
// Mirrors the widgets in song_view.dart. Sizes are stored per unit of font
// size; text widths are measured once with TextPainter at a reference size
// using the same styles (song_style.dart). Lines without chords (plain
// lyrics, comments, notes) may wrap; chord lines, tabs, grids and labels
// must fit the column width.

const _referenceFontSize = 20.0;

/// Share of the computed font size that [fitSong] uses: room for what the
/// measurement does not model exactly, e.g. text lines rounded up to whole
/// pixels (about 1 %).
const fitSafety = 0.98;

/// Height of the space for notes below the sequence in live mode
/// (ADR-0082): [lines] lyrics line heights at [fontSize].
double noteSpaceHeight(int lines, double fontSize, TextScaler textScaler) =>
    lines <= 0
    ? 0
    : lines * SongTextStyles.lineHeightFactor * textScaler.scale(fontSize);

/// Size information of a [SongBlock], independent of the font size.
class BlockMetrics {
  const BlockMetrics({
    required this.fixedHeight,
    required this.wrapping,
    required this.minWidth,
    this.indent = 0,
    this.images = const [],
    this.custom = const [],
  });

  /// Height of everything that never wraps, per unit of font size.
  final double fixedHeight;

  /// Lines that may wrap: text width, line height and horizontal padding,
  /// each per unit of font size.
  final List<({double width, double lineHeight, double padding})> wrapping;

  /// Widest content that must not wrap, per unit of font size.
  final double minWidth;

  /// Left indent (chorus border), per unit of font size.
  final double indent;

  /// Images that shrink to the column width.
  final List<ImageBox> images;

  /// Content with its own layout: height in pixels for (font size, column
  /// width), e.g. ABC notation that breaks at bar lines.
  final List<double Function(double fontSize, double columnWidth)> custom;

  /// Height at [fontSize] in a column of [columnWidth] logical pixels.
  double height(double fontSize, double columnWidth) {
    final f = fontSize;
    var h = fixedHeight * f;
    for (final line in wrapping) {
      final available = columnWidth - (indent + line.padding) * f;
      final count = available <= 0
          ? 1
          : math.max(1, (line.width * f * 1.05 / available).ceil());
      h += count * line.lineHeight * f;
    }
    final available = columnWidth - indent * f;
    for (final image in images) {
      h += image.height(f, available) + 2 * SongSpacing.lineItemPadding * f;
    }
    for (final part in custom) {
      h += part(f, available);
    }
    return h;
  }
}

/// Height in pixels of [diagrams] wrapped in rows in a column of
/// [available] pixels at [fontSize], as the Wrap of song_view.dart lays
/// them out.
double diagramRowsHeight(
  List<DiagramData> diagrams,
  double fontSize,
  double available,
) {
  // Wrap's tolerance for rounding errors.
  const tolerance = 1e-10;
  final spacing = diagramSpacing * fontSize;
  var height = 0.0;
  var rows = 0;
  var x = 0.0;
  var rowHeight = 0.0;
  for (final d in diagrams) {
    final w = d.widthUnits * fontSize;
    final h = d.heightUnits * fontSize;
    if (rows > 0 && x + spacing + w <= available + tolerance) {
      x += spacing + w;
      rowHeight = math.max(rowHeight, h);
    } else {
      height += rowHeight;
      rows++;
      x = w;
      rowHeight = h;
    }
  }
  height += rowHeight;
  return rows == 0 ? 0 : height + (rows - 1) * diagramRunSpacing * fontSize;
}

/// Number of lines of [paragraphs] wrapped word by word in [available]
/// (all in the same unit): a word goes on the next line when its [width]
/// (without the space after it) does not fit; a word wider than a line
/// breaks over several lines. Every paragraph has at least one line.
int wrappedLines(
  List<List<({double width, double advance})>> paragraphs,
  double available,
) {
  // Text layout rounds; a little tolerance keeps exact fits on one line.
  const tolerance = 0.01;
  var lines = 0;
  for (final words in paragraphs) {
    lines++;
    var x = 0.0;
    for (final w in words) {
      if (x > 0 && x + w.width > available + tolerance) {
        lines++;
        x = 0;
      }
      if (x == 0 && w.width > available + tolerance && available > 0) {
        // A word wider than the line breaks inside it.
        final extra = (w.width / available).ceil() - 1;
        lines += extra;
        x = w.advance - extra * available;
      } else {
        x += w.advance;
      }
    }
  }
  return lines;
}

/// Number of [measureBlocks] calls, for tests of the render caches.
int debugMeasureBlocksCalls = 0;

/// Measures [blocks] for layout.
///
/// [baseStyle] must be the default text style the song is rendered with
/// (`DefaultTextStyle.of(context).style`), so the same font is measured.
List<BlockMetrics> measureBlocks(
  List<SongBlock> blocks, {
  required ChordFormatter formatter,
  required bool lyricsOnly,
  required TextScaler textScaler,
  TextStyle? baseStyle,
  DiagramResolver? diagramResolver,
  ImageLookup? imageLookup,
  SongDisplay? display,
}) {
  debugMeasureBlocksCalls++;
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  );
  final styles = SongTextStyles.fromBase(
    baseStyle ?? const TextStyle(),
    _referenceFontSize,
    display: display,
  );
  try {
    return [
      for (final b in blocks)
        _measure(
          b,
          formatter,
          lyricsOnly,
          painter,
          styles,
          diagramResolver,
          imageLookup,
        ),
    ];
  } finally {
    painter.dispose();
  }
}

BlockMetrics _measure(
  SongBlock block,
  ChordFormatter formatter,
  bool lyricsOnly,
  TextPainter painter,
  SongTextStyles styles,
  DiagramResolver? diagramResolver,
  ImageLookup? imageLookup,
) {
  const f = _referenceFontSize;
  const lh = SongTextStyles.lineHeightFactor;

  /// Width of a span in units of [f].
  double spanWidth(InlineSpan span) {
    painter.text = span;
    painter.layout();
    return painter.width / f;
  }

  double width(String text, TextStyle style) =>
      spanWidth(TextSpan(text: text, style: style));

  /// Height factor (per unit of f) of a style's line.
  double lineUnits(TextStyle style) => (style.fontSize ?? f) * lh / f;

  final delegate = block.delegate;
  if (delegate != null) {
    return _measureDelegate(
      delegate,
      block,
      styles,
      width,
      spanWidth,
      lineUnits,
      formatter.transpose + formatter.leadingTranspose,
    );
  }

  final diagrams = block.diagrams;
  if (diagrams != null) {
    // Diagrams wrap in rows exactly like the Wrap of song_view.dart: the
    // spacing only between diagrams, each row as high as its tallest.
    return BlockMetrics(
      fixedHeight: SongSpacing.diagramsBlockGap,
      wrapping: const [],
      minWidth: diagrams.fold<double>(0, (w, d) => math.max(w, d.widthUnits)),
      custom: [(f, available) => diagramRowsHeight(diagrams, f, available)],
    );
  }

  if (block.text != null) {
    // Notes card: margin, padding; the text wraps next to the icon.
    final noteStyle = styles.lyrics.copyWith(
      fontSize: f * SongSpacing.smallText,
    );
    // Wrapped word by word like the Text of song_view.dart.
    final words = [
      for (final paragraph in block.text!.split('\n'))
        [
          for (final m in RegExp(r'\S+\s*').allMatches(paragraph))
            (
              width: width(m.group(0)!.trimRight(), noteStyle),
              advance: width(m.group(0)!, noteStyle),
            ),
        ],
    ];
    const padding =
        2 * SongSpacing.notesPadding +
        SongSpacing.notesIcon +
        SongSpacing.notesIconGap;
    return BlockMetrics(
      fixedHeight: SongSpacing.blockGap + 2 * SongSpacing.notesPadding,
      wrapping: const [],
      minWidth: 0,
      custom: [
        (fontSize, available) =>
            wrappedLines(words, available / fontSize - padding) *
            SongSpacing.smallText *
            lh *
            fontSize,
      ],
    );
  }

  final format = block.startFormat.copy();
  final role = block.role;
  final section = styles.sectionStyle(role);
  final labelStyle = styles.labelFor(format, role: role);
  if (block.isRecallLabel) {
    return BlockMetrics(
      fixedHeight:
          SongSpacing.blockGap +
          math.max(
            _labelLines(block.label!) * lineUnits(labelStyle),
            SongSpacing.recallIcon,
          ),
      wrapping: const [],
      minWidth:
          SongSpacing.recallIcon +
          SongSpacing.iconGap +
          _labelWidth(block.label!, labelStyle, spanWidth),
    );
  }

  final chorus = block.isChorus;
  // Bar, indent and tint of the section style (ADR-0033).
  final indent =
      SongSpacing.sectionLeft(section) + SongSpacing.sectionRight(section);
  var fixed = SongSpacing.blockGap + SongSpacing.sectionVertical(section);
  var minWidth = 0.0;
  final wrapping = <({double width, double lineHeight, double padding})>[];
  if (block.label != null && section.showLabel) {
    fixed += _labelLines(block.label!) * lineUnits(labelStyle);
    minWidth = _labelWidth(block.label!, labelStyle, spanWidth);
  }

  GridGeometry? grid;
  final images = <ImageBox>[];
  for (final line in block.lines) {
    switch (line) {
      case final FormatLine l:
        format.apply(l);
      case final LyricLine l when !lyricsOnly && l.hasChords:
        final lyric = styles.lyricsFor(format, inChorus: chorus, role: role);
        final chord = styles.chordFor(format, role: role);
        final pieces = chordLinePieces(l, formatter);
        var lineWidth = 0.0;
        var tallestLyric = lineUnits(lyric);
        for (final p in pieces) {
          var w = p.runs.isEmpty
              ? width(' ', lyric)
              : spanWidth(
                  TextSpan(
                    children: [
                      for (final r in p.runs) runSpan(r, lyric, (s) => s, true),
                    ],
                  ),
                );
          if (p.root != null) {
            // The word starts behind the root of the chord (#1379).
            w += math.max(
              width(p.root!, applyMarkupStyle(chord, p.chordMarkup)),
              width(p.leadText, lyric),
            );
          }
          for (final r in p.runs) {
            final size = applyMarkupStyle(lyric, r.style).fontSize ?? f;
            tallestLyric = math.max(tallestLyric, size * lh / f);
          }
          if (p.chordParts != null) {
            w = math.max(
              w,
              chordPartsWidth(
                    p.chordParts!,
                    applyMarkupStyle(chord, p.chordMarkup),
                    width,
                  ) +
                  SongSpacing.chordGap * (lyric.fontSize ?? f) / f,
            );
          }
          lineWidth += w;
        }
        fixed +=
            SongSpacing.chordLineTop * (lyric.fontSize ?? f) / f +
            lineUnits(chord) +
            tallestLyric;
        minWidth = math.max(minWidth, lineWidth);
      case final StackedLine l:
        // Stacked verses (#521), as song_view.dart draws them: a column of
        // verse numbers, the chords once with a row per verse with chords
        // in columns under them, then verses without chords in one piece.
        final lyric = styles.lyricsFor(format, inChorus: chorus, role: role);
        final chord = styles.chordFor(format, role: role);
        final size = (lyric.fontSize ?? f) / f;
        final label =
            (SongSpacing.stackedLabel + SongSpacing.stackedLabelGap) * size;
        void plainRow(StackedRow row) => wrapping.add((
          width: spanWidth(
            markupSpan(row.line.text, lyric, forMeasuring: true),
          ),
          lineHeight: lineUnits(lyric) * markupSizeFactor(row.line.text),
          padding: label,
        ));
        if (lyricsOnly) {
          l.rows.forEach(plainRow);
          continue;
        }
        final chorded = [
          for (final row in l.rows)
            if (row.cells != null) row,
        ];
        var lineWidth = label;
        for (final i in stackedColumns(l)) {
          final token = l.chords[i];
          final chordStyle = token == null
              ? chord
              : applyMarkupStyle(chord, chordMarkupStyle(token));
          final mark = stackedChordMark(l, i);
          var w = token == null
              ? 0.0
              : chordPartsWidth(
                      stackedChordParts(l, i, formatter),
                      chordStyle,
                      width,
                    ) +
                    // The verses of a chord only some of them have (#1913).
                    (mark == null
                        ? 0
                        : width(mark, stackedMarkStyle(chordStyle, null))) +
                    SongSpacing.chordGap * size;
          for (final row in chorded) {
            final cell = row.cells![i];
            w = math.max(
              w,
              (cell.isEmpty
                      ? width(' ', lyric)
                      : spanWidth(
                          markupSpan(cell, lyric, forMeasuring: true),
                        )) +
                  // The hyphen of a split word (#532).
                  (row.splitsWord(i)
                      ? width('-', lyric) +
                            2 * SongSpacing.stackedHyphenPadding * size
                      : 0),
            );
          }
          lineWidth += w;
        }
        fixed +=
            SongSpacing.chordLineTop * size +
            lineUnits(chord) +
            chorded.length * lineUnits(lyric);
        minWidth = math.max(minWidth, lineWidth);
        for (final row in l.rows) {
          if (row.cells == null) plainRow(row);
        }
      case final LyricLine l:
        final lyric = styles.lyricsFor(format, inChorus: chorus, role: role);
        wrapping.add((
          width: spanWidth(markupSpan(l.text, lyric, forMeasuring: true)),
          lineHeight: lineUnits(lyric) * markupSizeFactor(l.text),
          padding: 0,
        ));
      case final CommentLine c:
        // The comment's spacing scales with its text size (song_view.dart).
        final base = (styles.lyricsFor(format).fontSize ?? f) / f;
        final style = styles
            .lyricsFor(format)
            .copyWith(
              fontSize: base * f * SongSpacing.smallText,
              fontStyle: c.style == CommentStyle.italic
                  ? FontStyle.italic
                  : null,
            );
        fixed +=
            base *
            2 *
            (SongSpacing.commentMargin + SongSpacing.commentPaddingVertical);
        wrapping.add((
          width: spanWidth(markupSpan(c.text, style, forMeasuring: true)),
          lineHeight: lineUnits(style) * markupSizeFactor(c.text),
          padding: base * 2 * SongSpacing.commentPaddingHorizontal,
        ));
      case final RawLine r:
        final style = styles.tabFor(format);
        fixed += lineUnits(style);
        minWidth = math.max(minWidth, width(r.text, style));
      case final GridLine g:
        final text = styles.gridFor(format);
        final chordStyle = styles.gridChordFor(format, role: role);
        final size = text.fontSize ?? f;
        double gridWidth(String s, {bool chord = false}) =>
            width(s, chord ? chordStyle : text) * f / size;
        grid ??= GridGeometry.of(block.lines, formatter, gridWidth);
        fixed += GridGeometry.rowHeight * size / f;
        minWidth = math.max(
          minWidth,
          grid.rowWidth(g.row, formatter, gridWidth) * size / f,
        );
      case final ImageLine i when resolveImage(i, imageLookup) != null:
        images.add(resolveImage(i, imageLookup)!.$2);
      case final ChordDiagramLine c
          when diagramResolver?.forDefinition(c.definition) != null:
        final data = diagramResolver!.forDefinition(c.definition)!;
        fixed += data.heightUnits + 2 * SongSpacing.lineItemPadding;
        minWidth = math.max(minWidth, data.widthUnits);
      case ImageLine() || ChordDiagramLine():
        // Placeholder: icon (one unit) or label, whichever is taller.
        fixed +=
            2 * SongSpacing.lineItemPadding +
            math.max(lineUnits(styles.labelFor(format)), 1.0);
      case BreakLine():
        break;
      case EmptyLine():
        fixed += SongSpacing.emptyLine;
    }
  }
  return BlockMetrics(
    fixedHeight: fixed,
    wrapping: wrapping,
    minWidth: minWidth + indent,
    indent: indent,
    images: images,
  );
}

BlockMetrics _measureDelegate(
  DelegateSection d,
  SongBlock block,
  SongTextStyles styles,
  double Function(String, TextStyle) width,
  double Function(InlineSpan) spanWidth,
  double Function(TextStyle) lineUnits,
  int transpose,
) {
  const f = _referenceFontSize;
  final format = block.startFormat;
  final tune = notationTuneOf(d, transpose);
  final title = d.label ?? tune?.title;
  final labelStyle = styles.labelFor(format);
  var fixed = SongSpacing.blockGap;
  var minWidth = 0.0;
  if (title != null) {
    fixed += _labelLines(title) * lineUnits(labelStyle);
    minWidth = _labelWidth(title, labelStyle, spanWidth);
  }
  if (tune != null) {
    // Lines break at bar lines exactly as when rendering.
    return BlockMetrics(
      fixedHeight: fixed,
      wrapping: const [],
      minWidth: minWidth,
      custom: [(f, width) => abcHeight(tune, f, width)],
    );
  }
  switch (d.type) {
    case DelegateType.svg:
      return BlockMetrics(
        fixedHeight: fixed,
        wrapping: const [],
        minWidth: minWidth,
        images: [svgDelegateBox(d)],
      );
    case DelegateType.textblock:
      final block = TextBlockStyle.of(d.attributes);
      final lyric = styles.lyricsFor(format);
      final text = lyric.copyWith(
        fontSize: (lyric.fontSize ?? f) * block.sizeFactor,
      );
      return BlockMetrics(
        fixedHeight: fixed + 2 * block.paddingUnits,
        wrapping: [
          for (final line in d.lines)
            (
              width: spanWidth(markupSpan(line, text, forMeasuring: true)),
              lineHeight: lineUnits(text) * markupSizeFactor(line),
              padding: 2 * block.paddingUnits,
            ),
        ],
        minWidth: minWidth,
      );
    case DelegateType.abc || DelegateType.ly:
      final mono = styles.tabFor(format);
      // Same style as the notice in song_delegates.dart.
      final notice = styles
          .lyricsFor(format)
          .copyWith(fontSize: mono.fontSize, fontStyle: FontStyle.italic);
      final monoSize = (mono.fontSize ?? f) / f;
      var widest = 0.0;
      for (final line in d.lines) {
        final w = width(line, mono);
        if (w > widest) widest = w;
      }
      return BlockMetrics(
        fixedHeight:
            fixed + monoSize * (1.0 + 0.4) + d.lines.length * lineUnits(mono),
        wrapping: [
          (
            width: width(
              'This Lilypond notation uses features setDING cannot draw. '
              'Source:',
              notice,
            ),
            lineHeight: lineUnits(notice),
            padding: monoSize + 2 / f,
          ),
        ],
        minWidth: [
          minWidth,
          widest + monoSize + 2 / f,
        ].reduce((a, b) => a > b ? a : b),
      );
  }
}

int _labelLines(String label) => '\n'.allMatches(label).length + 1;

double _labelWidth(
  String label,
  TextStyle style,
  double Function(InlineSpan) spanWidth,
) {
  var widest = 0.0;
  for (final line in label.split('\n')) {
    widest = math.max(
      widest,
      spanWidth(
        markupSpan(
          line,
          style,
          transform: (s) => s.toUpperCase(),
          forMeasuring: true,
        ),
      ),
    );
  }
  return widest;
}

/// The blocks of [song] with their measurements, as [SongBody] would build
/// and measure them for the same options (to cache them, see
/// `SongRenderOptions.layout`).
SongLayout layoutSong(
  Song song, {
  required ChordFormatter formatter,
  required bool lyricsOnly,
  required SectionLabeler labeler,
  String? notes,
  bool collapseRecalls = false,
  DiagramResolver? diagramResolver,
  DiagramsPosition diagramsPosition = DiagramsPosition.off,
  required TextScaler textScaler,
  TextStyle? baseStyle,
  ImageLookup? imageLookup,
  SongDisplay? display,
}) {
  final blocks = buildSongBlocks(
    song,
    lyricsOnly: lyricsOnly,
    labeler: labeler,
    notes: notes,
    collapseRecalls: collapseRecalls,
    diagrams:
        diagramsPosition == DiagramsPosition.off || diagramResolver == null
        ? const []
        : diagramResolver.allChords(),
    diagramsOnTop: diagramsPosition == DiagramsPosition.top,
  );
  return (
    blocks: blocks,
    metrics: measureBlocks(
      blocks,
      formatter: formatter,
      lyricsOnly: lyricsOnly,
      textScaler: textScaler,
      baseStyle: baseStyle,
      diagramResolver: diagramResolver,
      imageLookup: imageLookup,
      display: display,
    ),
  );
}

/// Result of [fitSong].
class SongFit {
  const SongFit({
    required this.fontSize,
    required this.columns,
    this.collapseRecalls = false,
    this.fits = true,
    this.pages = 1,
    this.layout,
  });

  final double fontSize;

  /// Columns per page.
  final int columns;

  /// Number of pages the song is split into (see [songPages]).
  final int pages;
  final bool collapseRecalls;

  /// Blocks and measurements of the chosen arrangement, so that rendering
  /// does not build and measure them again (see `SongRenderOptions.layout`);
  /// null when the song does not fit.
  final SongLayout? layout;

  /// Whether the whole song fits on the screen without scrolling.
  final bool fits;
}

/// Score factor per additional page in [fitSong]: another page must give a
/// clearly larger font (turning pages on stage is a cost).
const pagePenalty = 0.8;

/// Blocks of a song with their measurements.
typedef SongLayout = ({List<SongBlock> blocks, List<BlockMetrics> metrics});

/// Columns of a song: the blocks end at [ends] (the last one is the number
/// of blocks), each column is as wide as [widths] says, and the tallest one
/// is [height] tall. All in logical pixels.
typedef ColumnArrangement = ({
  List<int> ends,
  List<double> widths,
  double height,
});

/// Narrowest column text that may wrap is put into, in logical pixels.
const minTextColumnWidth = 220.0;

/// Arranges the blocks of [layout] at [fontSize] in up to [columns] columns
/// within [width]. Columns may have different widths, so one long chord line
/// does not take the room of the others (#2181).
///
/// Columns of equal width are kept when their chord lines fit and they are
/// not taller than [height], or when others would hardly be shorter;
/// otherwise the tallest column is made as short as possible.
///
/// Chord lines that do not fit next to each other mean fewer
/// columns, in the end one of the whole width. Breaks in the song decide the
/// columns themselves, equal ones when their chord lines do not fit.
ColumnArrangement arrangeColumns(
  SongLayout layout, {
  required int columns,
  required double fontSize,
  required double width,
  double? height,
}) {
  final arranger = _ColumnArranger(layout, columns, fontSize, width);
  final equal = arranger.equal();
  if (equal != null && height != null && equal.height <= height) return equal;
  // Nothing is taller than all blocks in the narrowest columns.
  final first = equal ?? arranger.within(double.maxFinite);
  if (first == null) return arranger.equal(force: true)!;
  var best = first;
  var low = 0.0;
  for (var i = 0; i < 16 && best.height - low > 0.5; i++) {
    final middle = (low + best.height) / 2;
    final shorter = arranger.within(middle);
    if (shorter == null) {
      low = middle;
    } else {
      best = shorter;
    }
  }
  // Not worth another look of a song that scrolls anyway.
  if (equal != null &&
      (height == null || best.height > height) &&
      best.height > equal.height * 0.95) {
    return equal;
  }
  return best;
}

/// Names the blocks in the columns of [pages] when not all columns of a page
/// have the same width, else empty: part of the layout freehand annotations
/// were drawn on (ADR-0032).
String unevenColumns(List<ColumnArrangement> pages) {
  bool even(ColumnArrangement page) =>
      page.widths.every((w) => (w - page.widths.first).abs() < 0.5);
  return pages.every(even) ? '' : pages.map((p) => p.ends.join(',')).join('/');
}

/// Whether [arrangeColumns] finds columns not taller than [height]; with
/// [exact] only when they are as many as asked for.
bool _columnsFit(
  SongLayout layout, {
  required int columns,
  required double fontSize,
  required double width,
  required double height,
  bool exact = false,
  bool equalOnly = false,
}) {
  final arranger = _ColumnArranger(layout, columns, fontSize, width);
  final equal = arranger.equal();
  if (equal != null && equal.height <= height) return true;
  if (equalOnly) return false;
  final found = arranger.within(height);
  return found != null && (!exact || found.ends.length == arranger.columns);
}

/// Room for a chord line beyond its measured width when there are several
/// columns: drawn text is rounded to whole pixels, and a line that is a
/// little too wide would wrap.
const _chordLineMargin = 1.01;

class _ColumnArranger {
  _ColumnArranger(this.layout, int columns, this.fontSize, this.width)
    : forced = forcedColumns(layout.blocks) != null && columns > 1,
      columns = math.max(
        1,
        columns > 1
            ? forcedColumns(layout.blocks) ??
                  math.min(columns, layout.blocks.length)
            : 1,
      );

  final SongLayout layout;

  /// Most columns: as asked for, or as the breaks in the song decide.
  final int columns;
  final bool forced;
  final double fontSize;
  final double width;

  List<BlockMetrics> get _metrics => layout.metrics;
  int get _count => _metrics.length;

  double _room(int columns) => width - columnGap * fontSize * (columns - 1);

  /// Height of the blocks from [start] to [end] in a column of [width].
  double _height(int start, int end, double width) {
    var height = 0.0;
    for (var i = start; i < end; i++) {
      height += _metrics[i].height(fontSize, width);
    }
    return height;
  }

  ColumnArrangement _arrangement(List<int> ends, List<double> widths) {
    var tallest = 0.0;
    var start = 0;
    for (final (column, end) in ends.indexed) {
      tallest = math.max(tallest, _height(start, end, widths[column]));
      start = end;
    }
    return (ends: ends, widths: widths, height: tallest);
  }

  /// Columns of equal width and similar height; null when a chord line is
  /// wider than its column, unless [force]. A single column takes what
  /// there is.
  ColumnArrangement? equal({bool force = false}) {
    final width = columnWidth(this.width, columns, fontSize);
    if (!force &&
        columns > 1 &&
        _metrics.any((m) => m.minWidth * fontSize * _chordLineMargin > width)) {
      return null;
    }
    final ends = columns == 1
        ? [_count]
        : [
            ...columnBreaks(layout.blocks, [
              for (final m in _metrics) m.height(fontSize, width),
            ], columns),
            _count,
          ];
    return _arrangement(ends, List.filled(ends.length, width));
  }

  /// Narrowest width in which the blocks from [start] to [end] are at most
  /// [height] tall; infinite when there is none within [room].
  double _narrowest(int start, int end, double height, double room) {
    final equalWidth = columnWidth(width, columns, fontSize);
    var low = 0.0;
    var wraps = false;
    for (var i = start; i < end; i++) {
      final m = _metrics[i];
      low = math.max(low, m.minWidth * fontSize * _chordLineMargin);
      // Images shrink and notation breaks with the width: they keep the
      // width of equal columns.
      if (m.images.isNotEmpty || m.custom.isNotEmpty) {
        low = math.max(low, equalWidth);
      }
      for (final line in m.wrapping) {
        wraps = true;
        final whole = (line.width * 1.05 + line.padding + m.indent) * fontSize;
        low = math.max(
          low,
          math.min(whole, math.min(minTextColumnWidth, equalWidth)),
        );
      }
    }
    if (low > room) return double.infinity;
    if (_height(start, end, low) <= height) return low;
    if (!wraps || _height(start, end, room) > height) return double.infinity;
    var high = room;
    for (var i = 0; i < 10; i++) {
      final middle = (low + high) / 2;
      if (_height(start, end, middle) <= height) {
        high = middle;
      } else {
        low = middle;
      }
    }
    return high;
  }

  /// Columns at most [height] tall that are together as narrow as possible,
  /// widened to the whole width; null when there are none.
  ColumnArrangement? within(double height) {
    if (_count == 0) return null;
    // A single column may be too narrow for its chord lines: nothing wider
    // is possible.
    ColumnArrangement? single() {
      final one = _arrangement([_count], [width]);
      return one.height <= height ? one : null;
    }

    if (columns == 1) return single();
    final breaks = forced ? columnBreaks(layout.blocks, const [], 0) : null;
    final room = _room(2);
    // cost[j][i]: least width of the first i blocks in j columns.
    final cost = List.generate(
      columns + 1,
      (_) => List.filled(_count + 1, double.infinity),
    );
    final cut = List.generate(columns + 1, (_) => List.filled(_count + 1, 0));
    final narrowest = <(int, int), double>{};
    double narrow(int start, int end) =>
        narrowest[(start, end)] ??= _narrowest(start, end, height, room);
    cost[0][0] = 0;
    for (var j = 1; j <= columns; j++) {
      for (var i = j; i <= _count; i++) {
        if (breaks != null && i != (j == columns ? _count : breaks[j - 1])) {
          continue;
        }
        for (var start = i - 1; start >= j - 1; start--) {
          if (cost[j - 1][start].isInfinite) continue;
          final column = narrow(start, i);
          // More blocks would only be taller and wider.
          if (column.isInfinite) break;
          final total = cost[j - 1][start] + column;
          if (total < cost[j][i]) {
            cost[j][i] = total;
            cut[j][i] = start;
          }
        }
      }
    }
    for (var j = columns; j > 1; j--) {
      if (cost[j][_count] > _room(j)) continue;
      final ends = <int>[];
      final widths = <double>[];
      var end = _count;
      for (var column = j; column > 0; column--) {
        final start = cut[column][end];
        ends.insert(0, end);
        widths.insert(0, narrow(start, end));
        end = start;
      }
      final wide = _arrangement(ends, _widen(widths, _room(j)));
      // An image grows with its column.
      return wide.height <= height ? wide : _arrangement(ends, widths);
    }
    return forced ? null : single();
  }

  /// Shares out what [widths] leave of [room]: first a margin for every
  /// column, as the measurement is not exact ([fitSafety]), then to the
  /// narrowest columns, so they get as similar as possible.
  static List<double> _widen(List<double> widths, double room) {
    final total = widths.fold(0.0, (sum, w) => sum + w);
    if (total <= 0) {
      return List.filled(widths.length, room / widths.length);
    }
    final factor = math.min(1 / fitSafety, room / total);
    final wide = [for (final w in widths) w * factor];
    final sorted = [...wide]..sort();
    var rest = room;
    for (var i = sorted.length - 1; i >= 0; i--) {
      final level = rest / (i + 1);
      if (sorted[i] <= level) {
        return [for (final w in wide) math.max(w, level)];
      }
      rest -= sorted[i];
    }
    return wide;
  }
}

/// Splits a song into pages of up to [columns] columns (see
/// [arrangeColumns]) within [size], with as few pages as possible (at most
/// [maxPages]).
///
/// Pages are filled in order, each with as many blocks as fit its columns;
/// pages of equal columns are kept when others would not be fewer.
/// Returns the end index of every page (the last one is the number of
/// blocks), or null when the song does not fit: a single block is taller
/// than a page, or more than [maxPages] pages would be needed.
List<int>? songPages(
  SongLayout layout, {
  required int columns,
  required double fontSize,
  required Size size,
  int maxPages = 8,
}) {
  List<int>? fill({required bool equalOnly}) => _fillPages(
    layout,
    columns: columns,
    fontSize: fontSize,
    size: size,
    maxPages: maxPages,
    equalOnly: equalOnly,
  );
  final equal = fill(equalOnly: true);
  if (equal != null && equal.length == 1) return equal;
  final any = fill(equalOnly: false);
  return equal != null && (any == null || any.length >= equal.length)
      ? equal
      : any;
}

List<int>? _fillPages(
  SongLayout layout, {
  required int columns,
  required double fontSize,
  required Size size,
  required int maxPages,
  required bool equalOnly,
}) {
  final count = layout.blocks.length;
  final ends = <int>[];
  var start = 0;
  while (start < count) {
    if (ends.length == maxPages) return null;
    var end = start;
    while (end < count &&
        _columnsFit(
          layoutPart(layout, start, end + 1),
          columns: columns,
          fontSize: fontSize,
          width: size.width,
          height: size.height,
          equalOnly: equalOnly,
        )) {
      end++;
    }
    if (end == start) return null;
    ends.add(end);
    start = end;
  }
  return ends.isEmpty ? [0] : ends;
}

/// The blocks of [layout] from [start] to [end].
SongLayout layoutPart(SongLayout layout, int start, int end) => (
  blocks: layout.blocks.sublist(start, end),
  metrics: layout.metrics.sublist(start, end),
);

/// Columns for a song shown at a fixed [fontSize] in [size] that may scroll
/// (the song screen, ADR-0007): the fewest columns, up to [maxColumns], with
/// which the whole song fits the height of [size]; when none does, the most
/// columns that still hold every chord line and are at least
/// [minColumnWidth] wide, so the song scrolls as little as possible.
/// Breaks in the song (`{column_break}`) decide the columns themselves when
/// they are wide enough, otherwise the song is shown in one column.
int scrollColumns(
  SongLayout layout, {
  required double fontSize,
  required Size size,
  int maxColumns = 4,
  double minColumnWidth = minTextColumnWidth,
}) {
  final blocks = layout.blocks;
  if (blocks.isEmpty) return 1;
  // The height of k columns, or null when they are too narrow.
  double? heightOf(int k) {
    if (k > 1 && columnWidth(size.width, k, fontSize) < minColumnWidth) {
      return null;
    }
    final arranger = _ColumnArranger(layout, k, fontSize, size.width);
    final found = arranger.equal() ?? arranger.within(double.maxFinite);
    if (found == null || found.ends.length < k) return null;
    return arrangeColumns(
      layout,
      columns: k,
      fontSize: fontSize,
      width: size.width,
      height: size.height,
    ).height;
  }

  final forced = forcedColumns(blocks);
  if (forced != null) return heightOf(forced) != null ? forced : 1;
  var columns = 1;
  for (var k = 1; k <= math.min(maxColumns, blocks.length); k++) {
    final height = heightOf(k);
    if (height == null) break;
    columns = k;
    if (height <= size.height) break;
  }
  return columns;
}

/// Largest font up to [maxFontSize] with which [layout] fits [pages] pages
/// of [columns] columns of different widths; null when none is clearly
/// larger than [from] (the font of equal columns, null if they do not fit),
/// so a song that gains next to nothing keeps its layout and with it the
/// place of the freehand annotations (ADR-0032).
double? _largerFont(
  SongLayout layout, {
  required int columns,
  required int pages,
  required double? from,
  required double minFontSize,
  required double maxFontSize,
  required Size size,
  required double Function(double font) noteSpace,
}) {
  if (columns == 1 && pages == 1) return null;
  bool fits(double font) {
    final height = size.height - noteSpace(font);
    if (pages == 1) {
      return _columnsFit(
        layout,
        columns: columns,
        fontSize: font,
        width: size.width,
        height: height,
        exact: true,
      );
    }
    return songPages(
          layout,
          columns: columns,
          fontSize: font,
          size: Size(size.width, height),
          maxPages: pages,
        ) !=
        null;
  }

  var low = from == null ? minFontSize : from * 1.05;
  if (low > maxFontSize || !fits(low)) return null;
  if (fits(maxFontSize)) return maxFontSize;
  var high = maxFontSize;
  while (high - low > 0.05) {
    final middle = (low + high) / 2;
    if (fits(middle)) {
      low = middle;
    } else {
      high = middle;
    }
  }
  return low;
}

/// Chooses font size, number of columns and chorus display for live mode so
/// that the whole song fits into [size] without scrolling.
///
/// Sections are kept whole and distributed over [minColumns] to
/// [maxColumns] columns in reading order; `{column_break}` and `{new_page}`
/// in the song decide the columns themselves. Every column is as wide as its
/// chord lines need (see [arrangeColumns]); lines without chords may wrap. The arrangement with the
/// largest font wins; more columns are only used when they give a clearly
/// larger font, and repeated choruses are only collapsed to a label when
/// that gives a clearly larger font.
///
/// With [maxPages] above 1, the song may be split into up to [maxPages]
/// pages of the same columns (see [songPages]), but only when that gives a
/// clearly larger font than fewer pages; a font above [baseFontSize] is no
/// reason for another page. If nothing fits at [minFontSize], one
/// scrollable column is returned.
///
/// [noteLines] lyrics line heights at the chosen font are kept free above
/// the song on every page (the space for notes, ADR-0082).
SongFit fitSong(
  Song song, {
  required ChordFormatter formatter,
  required bool lyricsOnly,
  required SectionLabeler labeler,
  String? notes,
  required double baseFontSize,
  required double maxFontSize,
  required double minFontSize,
  required Size size,
  required TextScaler textScaler,
  TextStyle? baseStyle,
  ImageLookup? imageLookup,
  int minColumns = 1,
  int maxColumns = 4,
  double minColumnWidth = minTextColumnWidth,
  ChorusRepeat chorusRepeat = ChorusRepeat.auto,
  DiagramResolver? diagramResolver,
  DiagramsPosition diagramsPosition = DiagramsPosition.off,
  int maxPages = 1,
  SongDisplay? display,
  int noteLines = 0,
}) {
  // Timeline marker for profiling on devices (docs/development/performance.md).
  Timeline.startSync('fitSong');
  try {
    final diagrams =
        diagramsPosition == DiagramsPosition.off || diagramResolver == null
        ? const <DiagramData>[]
        : diagramResolver.allChords();
    SongFit? best;
    double bestScore = 0;
    double? singleColumnFont;

    final collapseOptions = switch (chorusRepeat) {
      ChorusRepeat.auto => const [false, true],
      ChorusRepeat.full => const [false],
      ChorusRepeat.label => const [true],
    };
    for (final collapse in collapseOptions) {
      final blocks = buildSongBlocks(
        song,
        lyricsOnly: lyricsOnly,
        labeler: labeler,
        notes: notes,
        collapseRecalls: collapse,
        diagrams: diagrams,
        diagramsOnTop: diagramsPosition == DiagramsPosition.top,
      );
      if (blocks.isEmpty) return SongFit(fontSize: baseFontSize, columns: 1);
      final metrics = Timeline.timeSync(
        'measureBlocks',
        () => measureBlocks(
          blocks,
          formatter: formatter,
          lyricsOnly: lyricsOnly,
          textScaler: textScaler,
          baseStyle: baseStyle,
          diagramResolver: diagramResolver,
          imageLookup: imageLookup,
          display: display,
        ),
      );
      final widest = metrics.fold<double>(0, (w, m) => math.max(w, m.minWidth));
      singleColumnFont ??= widest <= 0 ? maxFontSize : size.width / widest;

      final forced = forcedColumns(blocks);
      final lowest = forced ?? math.min(minColumns, blocks.length);
      final highest = forced ?? math.min(maxColumns, blocks.length);
      for (var k = lowest; k <= highest; k++) {
        if (forced == null &&
            k > 1 &&
            columnWidth(size.width, k, baseFontSize) < minColumnWidth) {
          continue;
        }
        // Breaks in the song decide the columns: no further pages.
        final pageCount = forced == null ? maxPages : 1;
        for (var p = 1; p <= pageCount; p++) {
          // Every page gets at least one block.
          if (p > 1 && (p - 1) * k >= blocks.length) break;
          // Start with the largest font the width allows, then shrink until
          // the tallest column fits (wrapping changes with the font size).
          var font = widest <= 0
              ? maxFontSize
              : size.width / (k * widest + columnGap * (k - 1));
          font = math.min(font, maxFontSize);
          var fits = false;
          for (var i = 0; i < 12 && font >= minFontSize; i++) {
            final width = columnWidth(size.width, k, font);
            final heights = [for (final m in metrics) m.height(font, width)];
            // Pages continue the columns: p pages of k columns are p * k
            // columns in reading order.
            final tallest = tallestColumn(
              heights,
              columnBreaks(blocks, heights, p * k),
            );
            // The space for notes grows with the font, too (ADR-0082).
            final needed =
                tallest + noteSpaceHeight(noteLines, font, textScaler);
            if (needed <= size.height) {
              fits = true;
              break;
            }
            font *= size.height / needed * 0.99;
          }
          // Columns as wide as their content allow a larger font when a
          // long chord line takes more than its equal share (#2181).
          final larger = _largerFont(
            (blocks: blocks, metrics: metrics),
            columns: k,
            pages: p,
            from: fits ? font : null,
            minFontSize: minFontSize,
            maxFontSize: widest <= 0
                ? maxFontSize
                : math.min(maxFontSize, size.width / widest),
            size: size,
            noteSpace: (font) => noteSpaceHeight(noteLines, font, textScaler),
          );
          if (larger != null) {
            font = larger;
          } else if (!fits) {
            continue;
          }
          font *= fitSafety;
          // Prefer fewer columns, full choruses and fewer pages unless
          // clearly better; more pages only for up to the base font size.
          final penalty = collapse && chorusRepeat == ChorusRepeat.auto
              ? 0.85
              : 1.0;
          final readable = p == 1
              ? font
              : math.min(font, baseFontSize) * math.pow(pagePenalty, p - 1);
          final score = readable * penalty * (1 - 0.03 * (k - 1));
          if (score > bestScore) {
            bestScore = score;
            best = SongFit(
              fontSize: font,
              columns: k,
              pages: p,
              collapseRecalls: collapse,
              layout: (blocks: blocks, metrics: metrics),
            );
          }
        }
      }
    }

    if (best != null) return best;
    // Does not fit: one column, as large as the width allows, scrollable.
    return SongFit(
      fontSize: (singleColumnFont ?? baseFontSize).clamp(
        minFontSize,
        maxFontSize,
      ),
      columns: 1,
      collapseRecalls: chorusRepeat == ChorusRepeat.label,
      fits: false,
    );
  } finally {
    Timeline.finishSync();
  }
}
