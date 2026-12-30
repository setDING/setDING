import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chordpro/chordpro.dart';
import 'package:flutter/widgets.dart' show Matrix4;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../settings/song_display.dart';
import '../render/diagram_data.dart';
import '../render/line_pieces.dart';
import '../render/song_blocks.dart';
import '../render/song_grid.dart';
import '../render/song_spacing.dart';
import 'page_setup.dart';
import 'pdf_branding.dart';

/// Largest and smallest font size of the lyrics of a song PDF, in points
/// (ADR-0074 §5): the largest size at which the song fits on one page.
const songPdfMaxFontSize = 14.0;
const songPdfMinFontSize = 9.0;

/// Font size of a song too long for one page even at [songPdfMinFontSize]:
/// it continues in one column on further pages.
const songPdfLongFontSize = 11.0;

/// An image of `{image}` in a song PDF: its bytes and its placement.
class SongPdfImage {
  const SongPdfImage(
    this.bytes, {
    required this.svg,
    required this.aspect,
    this.widthUnits,
    this.widthFraction,
  });

  final Uint8List bytes;
  final bool svg;

  /// Width / height.
  final double aspect;

  /// Width in units of the font size, or null if [widthFraction] is used.
  final double? widthUnits;

  /// Width as a fraction of the column width.
  final double? widthFraction;
}

/// One song of a song PDF, prepared by the caller: the blocks of the song as
/// it is printed (every part once, ADR-0074 §11) and the texts of its
/// header and footer, in the exporting person's language.
class SongPdfSong {
  const SongPdfSong({
    required this.title,
    required this.blocks,
    required this.formatter,
    this.subtitle,
    this.info,
    this.sequence,
    this.copyright,
    this.lyricsOnly = false,
    this.resolver,
    this.images = const {},
  });

  final String title;

  /// Artist and subtitle.
  final String? subtitle;

  /// Key, capo, tempo and time, e.g. "Key: E   120 BPM   4/4".
  final String? info;

  /// The order of the parts, e.g. "I, V1, C, V2, C, O".
  final String? sequence;

  /// Left of the footer: `{copyright}` and the CCLI number.
  final String? copyright;

  final List<SongBlock> blocks;
  final ChordFormatter formatter;

  final bool lyricsOnly;

  /// Diagrams for `{chord}` lines.
  final DiagramResolver? resolver;

  /// Images of `{image}` by their `src`.
  final Map<String, SongPdfImage> images;
}

/// The style of a section of [role] in every song PDF (ADR-0074 §5): the
/// classic style for everyone, whatever display the exporting person uses
/// (ADR-0033), so a PDF looks the same whoever exports it: no background,
/// a vertical bar at the chorus only.
SectionStyle pdfSectionStyle(SectionRole role) =>
    SongDisplay.classic.styleOf(role);

/// Texts of a song PDF that do not belong to one song.
class SongPdfTexts {
  const SongPdfTexts({
    required this.madeWith,
    required this.delegatePlaceholder,
    required this.imagePlaceholder,
  });

  /// "Made with setDING" in the footer.
  final String madeWith;

  /// The line printed for ABC or LilyPond notation, e.g. "[ABC notation]".
  final String Function(DelegateType type) delegatePlaceholder;

  /// The line printed for an image that is not available.
  final String Function(String src) imagePlaceholder;
}

/// How one song of a song PDF is laid out.
typedef SongPdfLayout = ({double fontSize, int columns, bool onePage});

/// A rendered song PDF and the layout of each song.
typedef SongsPdf = ({Uint8List bytes, List<SongPdfLayout> layouts, int pages});

/// Song sheets as one PDF (ADR-0074): every song starts on a new page of
/// [setup] (portrait A4 by default), with its header, its blocks in one or
/// two columns at the largest size from [songPdfMaxFontSize] down to
/// [songPdfMinFontSize] at which it fits on one page, and the setDING
/// footer with its copyright (ADR-0074 §10). A song that does not fit
/// continues in one column at [songPdfLongFontSize], its title repeated on
/// the further pages. Each song is a bookmark of the PDF.
Future<SongsPdf> songsPdf(
  List<SongPdfSong> songs,
  PdfAssets assets, {
  PdfPageSetup? setup,
  required SongPdfTexts texts,
}) async {
  final page = setup ?? PdfKind.songs.defaultSetup;
  final layouts = await songPdfLayouts(songs, assets, page, texts);
  final doc = _document(assets, songs.length == 1 ? songs.single.title : null);
  addSongPages(doc, songs, layouts, assets, page, texts);
  final bytes = await doc.save();
  return (
    bytes: bytes,
    layouts: layouts,
    pages: doc.document.pdfPageList.pages.length,
  );
}

/// The layout of each of [songs] on [setup] (see [songsPdf]).
Future<List<SongPdfLayout>> songPdfLayouts(
  List<SongPdfSong> songs,
  PdfAssets assets,
  PdfPageSetup setup,
  SongPdfTexts texts,
) async => [for (final song in songs) await _fit(song, assets, setup, texts)];

/// Adds [songs] in their [layouts] to [doc], each starting on a new page
/// (see [songsPdf]); returns the number of the first page of each song in
/// [doc].
List<int> addSongPages(
  pw.Document doc,
  List<SongPdfSong> songs,
  List<SongPdfLayout> layouts,
  PdfAssets assets,
  PdfPageSetup setup,
  SongPdfTexts texts,
) {
  final firstPages = <int>[];
  for (final (i, song) in songs.indexed) {
    firstPages.add(doc.document.pdfPageList.pages.length + 1);
    _addSong(doc, song, i, assets, setup, texts, layouts[i]);
  }
  return firstPages;
}

pw.Document _document(PdfAssets assets, String? title) =>
    pw.Document(title: title, creator: 'setDING', theme: assets.theme);

/// The largest size and the columns at which [song] fits on one page; one
/// column at [songPdfLongFontSize] when it does not fit.
Future<SongPdfLayout> _fit(
  SongPdfSong song,
  PdfAssets assets,
  PdfPageSetup setup,
  SongPdfTexts texts,
) async {
  // Sizes in half points, largest first.
  final sizes = [
    for (var s = songPdfMaxFontSize; s >= songPdfMinFontSize - 0.01; s -= 0.5)
      s,
  ];
  Future<bool> fits(double size, int columns) async {
    final layout = (fontSize: size, columns: columns, onePage: true);
    try {
      final doc = _document(assets, null);
      _addSong(doc, song, 0, assets, setup, texts, layout);
      await doc.save();
      return doc.document.pdfPageList.pages.length == 1;
    } on _DoesNotFit {
      return false;
    }
  }

  // The largest fitting size per column count: a binary search, as fitting
  // gets easier with every smaller size.
  Future<double?> largest(int columns) async {
    if (!await fits(sizes.last, columns)) return null;
    var lo = 0, hi = sizes.length - 1; // sizes[hi] fits
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (await fits(sizes[mid], columns)) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    return sizes[hi];
  }

  final one = await largest(1);
  // Two columns only when they print larger than one (ADR-0074 §5).
  final two = one == songPdfMaxFontSize ? null : await largest(2);
  if (two != null && (one == null || two > one)) {
    return (fontSize: two, columns: 2, onePage: true);
  }
  if (one != null) return (fontSize: one, columns: 1, onePage: true);
  return (fontSize: songPdfLongFontSize, columns: 1, onePage: false);
}

/// Margins of a song page; the footer sits in the lower one.
const _margin = pw.EdgeInsets.fromLTRB(
  15 * PdfPageFormat.mm,
  12 * PdfPageFormat.mm,
  15 * PdfPageFormat.mm,
  8 * PdfPageFormat.mm,
);

/// Heights of the setDING footer and of the title repeated on the further
/// pages, with their distance to the song. Fixed, so that [_pageRoom] is
/// known before the page is laid out.
const _footerHeight = 20.25;
const _runningTitleHeight = 19.0;

/// The height every page of [setup] has for the song, also one with the
/// title repeated; half a point less, so that a rounding does not matter.
double _pageRoom(PdfPageSetup setup) =>
    setup.format.height -
    _margin.vertical -
    _footerHeight -
    _runningTitleHeight -
    0.5;

void _addSong(
  pw.Document doc,
  SongPdfSong song,
  int index,
  PdfAssets assets,
  PdfPageSetup setup,
  SongPdfTexts texts,
  SongPdfLayout layout,
) {
  final f = layout.fontSize;
  final format = setup.format;
  final contentWidth = format.width - _margin.horizontal;
  final columnWidth = layout.columns == 1
      ? contentWidth
      : columnWidthFor(contentWidth, layout.columns, f);
  final room = _pageRoom(setup);
  final renderer = _SongRenderer(
    song,
    f,
    columnWidth,
    texts,
    PdfGridMeasure(assets),
    maxHeight: room,
    splitNotes: !layout.onePage,
  );
  pw.Widget whole(pw.Widget child) =>
      _WithinPage(child, maxHeight: room, shrink: !layout.onePage);
  final blocks = [for (final b in song.blocks) renderer.block(b)];
  // The song starts on the page after those already in the document.
  final firstPage = doc.document.pdfPageList.pages.length + 1;
  doc.addPage(
    pw.MultiPage(
      pageFormat: format,
      margin: _margin,
      maxPages: 200,
      header: (context) => context.pageNumber > firstPage
          ? pw.SizedBox(
              height: _runningTitleHeight,
              child: pw.Text(
                song.title,
                style: const pw.TextStyle(fontSize: 9, color: pdfMuted),
                maxLines: 1,
              ),
            )
          : pw.SizedBox(),
      footer: (context) => pw.SizedBox(
        height: _footerHeight,
        child: pw.Padding(
          padding: const pw.EdgeInsets.only(top: 6),
          child: pdfFooter(
            context,
            assets,
            PdfFooterTexts(madeWith: texts.madeWith, left: song.copyright),
          ),
        ),
      ),
      build: (context) {
        final header = whole(_header(song, index));
        if (layout.columns == 1) {
          // Lines of a block may go to the next page, and so may the rows of
          // the chord diagrams.
          return [
            header,
            for (final b in blocks)
              for (final w in b) w is pw.Wrap ? w : whole(w),
          ];
        }
        final breaks = columnBreaks(song.blocks, [
          for (final b in song.blocks) _estimatedHeight(b),
        ], layout.columns);
        final columns = <List<pw.Widget>>[];
        var start = 0;
        for (final end in [...breaks, blocks.length]) {
          columns.add([for (var i = start; i < end; i++) ...blocks[i]]);
          start = end;
        }
        return [
          header,
          whole(
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (final (i, column) in columns.indexed) ...[
                  if (i > 0) pw.SizedBox(width: columnGap * f),
                  pw.SizedBox(
                    width: columnWidth,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: column,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ];
      },
    ),
  );
}

/// Size of the grid text (bars, marks, margins), relative to the lyrics.
const _gridTextSize = 0.9;

/// Measures grid text with the advance widths of the PDF fonts, in units
/// of the lyrics font size (#1425): before the page is laid out no font
/// object of the document is at hand. A character the fonts lack (a
/// fallback such as ♭) counts as 0.7.
class PdfGridMeasure {
  PdfGridMeasure(PdfAssets assets)
    : _regular = _parser(assets.regular),
      _bold = _parser(assets.bold);

  final TtfParser? _regular;
  final TtfParser? _bold;

  static TtfParser? _parser(pw.Font font) =>
      font is pw.TtfFont ? TtfParser(font.data) : null;

  static final _cache = Expando<Map<int, double>>();

  double _width(TtfParser? font, String text) {
    if (font == null) return text.length * 0.6;
    final cache = _cache[font] ??= {};
    var w = 0.0;
    for (final rune in text.runes) {
      w += cache[rune] ??= switch (font.charToGlyphIndexMap[rune]) {
        final glyph? => font.glyphInfoMap[glyph]?.advanceWidth ?? 0.7,
        null => 0.7,
      };
    }
    return w;
  }

  /// The width of [text] in the regular or the [bold] font, in units of its
  /// font size: the set list sizes its columns with it (#1648).
  double textWidth(String text, {bool bold = false}) =>
      _width(bold ? _bold : _regular, text);

  /// The [GridTextWidth] of a section printed in [style].
  GridTextWidth widthFor(SectionStyle style) =>
      (text, {chord = false}) => chord
      ? _width(style.chordBold ? _bold : _regular, text) *
            style.chordSize.factor
      : _width(_regular, text) * _gridTextSize;
}

/// Geometry of the grid lines in [lines] in units of the lyrics font size:
/// the same table as on screen (ADR-0012, #484), `.` cells narrow.
GridGeometry pdfGridGeometry(
  Iterable<Line> lines,
  ChordFormatter formatter,
  GridTextWidth width,
) => GridGeometry.of(lines, formatter, width);

/// The smallest scale at which a grid prints before its rows are split: four
/// bars a row slightly smaller read better than two at full size (#1425).
const pdfGridMinScale = 0.7;

int _measures(GridRow row) =>
    math.max(0, row.tokens.whereType<GridBar>().length - 1);

/// The lines of a grid section as printed in [available] units of the font
/// size (#1425): rows that fit only below [pdfGridMinScale] are split at bar
/// lines into halves, then quarters, down to two measures a row; what is
/// still too wide
/// is scaled down as a whole, so the rows stay aligned. A strum row splits
/// with the chord row above it when both have as many measures.
({List<Line> lines, GridGeometry geometry, double scale}) pdfGridLayout(
  List<Line> lines,
  ChordFormatter formatter,
  GridTextWidth measure,
  double available,
) {
  // Each chord row with the strum rows below it.
  final groups = <List<GridRow>>[];
  for (final line in lines) {
    if (line is! GridLine) continue;
    if (line.row.strum && groups.isNotEmpty) {
      groups.last.add(line.row);
    } else {
      groups.add([line.row]);
    }
  }
  List<Line> split(int maxMeasures) {
    final out = <Line>[];
    var group = 0;
    for (final line in lines) {
      if (line is! GridLine) {
        out.add(line);
        continue;
      }
      if (line.row.strum && group > 0) {
        continue; // Printed with its chord row.
      }
      final rows = groups[group++];
      final measures = _measures(rows.first);
      final parts = (measures / maxMeasures).ceil();
      if (parts <= 1 || rows.any((r) => _measures(r) != measures)) {
        out.addAll(rows.map(GridLine.new));
        continue;
      }
      final pieces = [for (final r in rows) splitGridRow(r, parts)];
      for (var p = 0; p < pieces.first.length; p++) {
        for (final piece in pieces) {
          out.add(GridLine(piece[p]));
        }
      }
    }
    return out;
  }

  double widest(List<Line> lines, GridGeometry geometry) {
    var w = 0.0;
    for (final line in lines) {
      if (line is GridLine) {
        w = math.max(w, geometry.rowWidth(line.row, formatter, measure));
      }
    }
    return w;
  }

  final most = groups.fold(0, (m, g) => math.max(m, _measures(g.first)));
  var result = lines;
  var geometry = pdfGridGeometry(lines, formatter, measure);
  var width = widest(lines, geometry);
  // Halving keeps the rows regular: 8 bars into 4 + 4, then 2 + 2 + 2 + 2.
  for (
    var m = (most / 2).ceil();
    width * pdfGridMinScale > available && most > 2;
    m = (m / 2).ceil()
  ) {
    result = split(m);
    geometry = pdfGridGeometry(result, formatter, measure);
    width = widest(result, geometry);
    if (m <= 2) break;
  }
  final scale = width <= available || width == 0
      ? 1.0
      : math.max(0, available) / width;
  return (lines: result, geometry: geometry, scale: scale);
}

/// Width of one of [columns] columns in [width] at font size [f].
double columnWidthFor(double width, int columns, double f) =>
    columnWidth(width, columns, f);

/// A rough height of [block] in lines, to balance the columns.
double _estimatedHeight(SongBlock block) {
  if (block.isRecallLabel) return 1.6;
  if (block.text != null) return 2.0 + block.text!.split('\n').length;
  if (block.diagrams != null) return 6.0;
  if (block.delegate != null) return 2.0;
  var h = block.label == null ? 0.8 : 1.8;
  for (final line in block.lines) {
    h += switch (line) {
      LyricLine(:final hasChords) => hasChords ? 2.1 : 1.3,
      StackedLine(:final rows) => 1.0 + 1.3 * rows.length,
      EmptyLine() => 0.6,
      ChordDiagramLine() => 5.0,
      ImageLine() => 6.0,
      FormatLine() || BreakLine() => 0,
      _ => 1.4,
    };
  }
  return h;
}

pw.Widget _header(SongPdfSong song, int index) {
  const muted = pw.TextStyle(fontSize: 10, color: pdfMuted);
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 10),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Outline(
          name: 'song-$index',
          title: song.title,
          child: pw.Text(
            song.title,
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
        ),
        if (song.subtitle case final s? when s.isNotEmpty)
          pw.Text(s, style: muted),
        if (song.info case final s? when s.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(
              s,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
          ),
        if (song.sequence case final s? when s.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(s, style: const pw.TextStyle(fontSize: 10)),
          ),
      ],
    ),
  );
}

const _lightGrey = PdfColor.fromInt(0xffeeeeee);
const _dark = PdfColor.fromInt(0xff222222);

/// Draws the blocks of a song with the `pdf` package (ADR-0074 §2): the
/// same blocks as the song widgets, black on white.
/// The table of a grid section and the scale it prints at.
typedef _PdfGrid = ({GridGeometry geometry, double scale, GridTextWidth width});

class _SongRenderer {
  _SongRenderer(
    this.song,
    this.f,
    this.columnWidth,
    this.texts,
    this.measure, {
    required this.maxHeight,
    required this.splitNotes,
  });

  /// The height a page has for the song ([_pageRoom]).
  final double maxHeight;

  /// Whether long notes may continue on the next page.
  final bool splitNotes;

  /// Tallest image: the song's header still fits above it.
  double get _maxImageHeight => maxHeight * 0.8;

  final PdfGridMeasure measure;

  final SongPdfSong song;
  final double f;
  final double columnWidth;
  final SongPdfTexts texts;

  ChordFormatter get formatter => song.formatter;

  /// The widgets of [block], one per line so that a long block may continue
  /// on the next page.
  List<pw.Widget> block(SongBlock block) {
    final gap = pw.SizedBox(height: f * SongSpacing.blockGap);
    if (block.text case final text?) {
      return [
        ...splitNotes ? _noteLines(text) : [_notes(text)],
        gap,
      ];
    }
    if (block.diagrams case final diagrams?) {
      return [
        pw.Wrap(
          spacing: f * diagramSpacing,
          runSpacing: f * diagramRunSpacing,
          children: [for (final d in diagrams) _diagram(d)],
        ),
        gap,
      ];
    }
    if (block.delegate case final d?) {
      return [_delegate(d), gap];
    }
    final style = pdfSectionStyle(block.role);
    if (block.isRecallLabel) {
      return [
        _frame(style, _label(block.label ?? '', style, recall: true)),
        gap,
      ];
    }
    // A grid wider than the column is split at bar lines, then scaled
    // down (#1425).
    final width = measure.widthFor(style);
    final layout = pdfGridLayout(
      block.lines,
      formatter,
      width,
      columnWidth / f - _frameUnits(style),
    );
    final grid = (geometry: layout.geometry, scale: layout.scale, width: width);
    final rows = <pw.Widget>[
      if (block.label != null && style.showLabel) _label(block.label!, style),
      for (final line in layout.lines) ?_line(line, style, grid),
    ];
    if (rows.isEmpty) return const [];
    return [for (final r in rows) _frame(style, r), gap];
  }

  /// Width that [_frame] takes from the left of a line, in units of the
  /// font size.
  double _frameUnits(SectionStyle style) {
    final bar = style.bar ? math.max(1.0, style.barWidth.units * f) : 0.0;
    final left = SongSpacing.sectionLeft(style) * f - bar;
    return (bar + math.max(0, left)) / f;
  }

  /// Bar and indent of the section style (ADR-0033); a tint becomes a light
  /// grey background.
  pw.Widget _frame(SectionStyle style, pw.Widget child) {
    final bar = style.bar ? math.max(1.0, style.barWidth.units * f) : 0.0;
    final left = SongSpacing.sectionLeft(style) * f - bar;
    if (bar == 0 && left <= 0 && !style.tint) return child;
    return pw.Container(
      padding: pw.EdgeInsets.only(left: math.max(0, left)),
      decoration: pw.BoxDecoration(
        color: style.tint ? _lightGrey : null,
        border: bar == 0
            ? null
            : pw.Border(
                left: pw.BorderSide(color: PdfColors.grey600, width: bar),
              ),
      ),
      child: child,
    );
  }

  pw.TextStyle _lyrics(SectionStyle style) => pw.TextStyle(
    fontSize: f,
    fontWeight: style.textBold ? pw.FontWeight.bold : null,
  );

  pw.TextStyle _chord(SectionStyle style) => pw.TextStyle(
    fontSize: f * style.chordSize.factor,
    fontWeight: style.chordBold ? pw.FontWeight.bold : null,
    color: _dark,
  );

  pw.Widget _label(String text, SectionStyle style, {bool recall = false}) =>
      pw.Padding(
        padding: pw.EdgeInsets.only(bottom: f * 0.15),
        child: pw.Text(
          recall ? '$text ↺' : text,
          style: pw.TextStyle(
            fontSize: f * style.labelSize.factor,
            fontWeight: style.labelBold ? pw.FontWeight.bold : null,
            color: pdfMuted,
          ),
        ),
      );

  pw.Widget? _line(
    Line line,
    SectionStyle style,
    _PdfGrid grid,
  ) => switch (line) {
    LyricLine l when !song.lyricsOnly && l.hasChords => _chordLine(l, style),
    LyricLine l => pw.RichText(text: _markup(l.text, _lyrics(style))),
    StackedLine l => _stacked(l, style),
    CommentLine c => _comment(c),
    RawLine r => pw.Text(
      r.text,
      style: pw.TextStyle(font: pw.Font.courier(), fontSize: f * 0.9),
      softWrap: false,
    ),
    GridLine g => _grid(g.row, style, grid),
    EmptyLine() => pw.SizedBox(height: f * SongSpacing.emptyLine),
    ImageLine i => _image(i),
    ChordDiagramLine c => switch (song.resolver?.forDefinition(c.definition)) {
      final data? => pw.Padding(
        padding: pw.EdgeInsets.symmetric(
          vertical: f * SongSpacing.lineItemPadding,
        ),
        child: _diagram(data),
      ),
      null => _muted(c.definition.display ?? c.definition.name),
    },
    BreakLine() || FormatLine() => null,
  };

  /// Chords above the words they start on; the line wraps between words.
  pw.Widget _chordLine(LyricLine line, SectionStyle style) {
    final lyrics = _lyrics(style);
    final chord = _chord(style);
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: f * SongSpacing.chordLineTop),
      child: pw.Wrap(
        crossAxisAlignment: pw.WrapCrossAlignment.end,
        children: [
          for (final piece in chordLinePieces(line, formatter))
            _piece(piece, lyrics, chord),
        ],
      ),
    );
  }

  /// A word with its chord above. Where the chord pulls the word apart
  /// from its next syllable, a hyphen joins them (#1542).
  pw.Widget _piece(LinePiece piece, pw.TextStyle lyrics, pw.TextStyle chord) {
    pw.Widget word() => pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        // A chord over a space: the word starts behind the root (#1379).
        if (piece.root case final root?)
          _WidthOf([
            pw.Text(root, style: chord),
            pw.Text(piece.leadText, style: lyrics),
          ]),
        pw.RichText(
          text: pw.TextSpan(
            style: lyrics,
            children: piece.runs.isEmpty
                ? [const pw.TextSpan(text: ' ')]
                : [for (final r in piece.runs) _run(r, lyrics)],
          ),
        ),
      ],
    );
    final column = pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Padding(
          padding: pw.EdgeInsets.only(
            right: piece.chord == null ? 0 : f * SongSpacing.chordGap,
          ),
          child: pw.Text(piece.chord ?? ' ', style: chord),
        ),
        word(),
      ],
    );
    if (!piece.joinsNext || piece.chord == null) return column;
    // The syllable is the last row of the piece: the hyphen sits on it.
    return pw.Stack(
      children: [
        column,
        pw.Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _GapHyphen(
            syllable: word(),
            hyphen: pw.Text('-', style: lyrics),
            padding: f * SongSpacing.hyphenMinPadding,
          ),
        ),
      ],
    );
  }

  /// Stacked verses (#521): the chords once, then a row per verse.
  pw.Widget _stacked(StackedLine line, SectionStyle style) {
    final lyrics = _lyrics(style);
    final columns = stackedColumns(line);
    final small = pw.TextStyle(fontSize: f * 0.75, color: pdfMuted);
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: f * SongSpacing.chordLineTop),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Table(
            defaultColumnWidth: const pw.IntrinsicColumnWidth(),
            children: [
              pw.TableRow(
                children: [
                  pw.SizedBox(width: f * SongSpacing.stackedLabel),
                  for (final c in columns)
                    pw.Padding(
                      padding: pw.EdgeInsets.only(
                        right: f * SongSpacing.chordGap,
                      ),
                      child: _stackedChord(line, c, style, small),
                    ),
                ],
              ),
              for (final row in line.rows)
                if (row.cells case final cells?)
                  pw.TableRow(
                    children: [
                      pw.Text('${row.verse}.', style: small),
                      for (final c in columns)
                        if (row.splitsWord(c))
                          _syllable(cells[c], lyrics)
                        else
                          pw.Padding(
                            padding: pw.EdgeInsets.only(right: f * 0.1),
                            child: pw.RichText(text: _markup(cells[c], lyrics)),
                          ),
                    ],
                  ),
            ],
          ),
          for (final row in line.rows)
            if (row.cells == null)
              pw.Row(
                children: [
                  pw.SizedBox(
                    width: f * SongSpacing.stackedLabel,
                    child: pw.Text('${row.verse}.', style: small),
                  ),
                  pw.Expanded(
                    child: pw.RichText(text: _markup(row.line.text, lyrics)),
                  ),
                ],
              ),
        ],
      ),
    );
  }

  /// The chord of column [c] of a stacked line; one only some verses have
  /// in parentheses with their numbers below it, `(A/C#)₂.` (#1913).
  pw.Widget _stackedChord(
    StackedLine line,
    int c,
    SectionStyle style,
    pw.TextStyle label,
  ) {
    final chord = line.chords[c];
    if (chord == null) return pw.Text('', style: _chord(style));
    final text = pw.Text(
      chordPartsText(stackedChordParts(line, c, formatter)),
      style: _chord(style),
    );
    final mark = stackedChordMark(line, c);
    if (mark == null) return text;
    // Aligned at the bottom, the smaller numbers sit below the baseline.
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        text,
        pw.Text(
          mark,
          style: label.copyWith(
            fontSize: (_chord(style).fontSize ?? f) * stackedMarkScale,
          ),
        ),
      ],
    );
  }

  /// A syllable of a stacked row whose word goes on in the next column: a
  /// hyphen centred in the rest of the column joins the two, directly
  /// after the syllable when the column is just as wide (#532, #1547).
  pw.Widget _syllable(String cell, pw.TextStyle lyrics) {
    final padding = f * SongSpacing.stackedHyphenPadding;
    pw.Widget text() => pw.RichText(text: _markup(cell, lyrics));
    pw.Widget hyphen() => pw.Text('-', style: lyrics);
    return pw.Stack(
      children: [
        pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            text(),
            // Room for the hyphen, so it counts towards the column width.
            _WidthOf([
              pw.Padding(
                padding: pw.EdgeInsets.symmetric(horizontal: padding),
                child: hyphen(),
              ),
            ]),
          ],
        ),
        pw.Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _GapHyphen(
            syllable: text(),
            hyphen: hyphen(),
            padding: padding,
          ),
        ),
      ],
    );
  }

  pw.Widget _comment(CommentLine comment) => pw.Container(
    margin: pw.EdgeInsets.symmetric(vertical: f * SongSpacing.commentMargin),
    padding: pw.EdgeInsets.symmetric(
      horizontal: f * SongSpacing.commentPaddingHorizontal,
      vertical: f * SongSpacing.commentPaddingVertical,
    ),
    decoration: pw.BoxDecoration(
      color: comment.style == CommentStyle.box ? null : _lightGrey,
      border: comment.style == CommentStyle.box
          ? pw.Border.all(color: PdfColors.grey600, width: 0.5)
          : null,
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
    ),
    child: pw.RichText(
      text: _markup(
        comment.text,
        pw.TextStyle(fontSize: f * SongSpacing.smallText),
      ),
    ),
  );

  /// A grid row (ADR-0012): the n-th bar or cell of every row in column n
  /// of the section's table, all scaled to fit the column (#1425).
  pw.Widget _grid(GridRow row, SectionStyle style, _PdfGrid grid) {
    final (:geometry, :scale, :width) = grid;
    final g = f * scale;
    final base = _chord(style);
    final chord = base.copyWith(fontSize: base.fontSize! * scale);
    final text = pw.TextStyle(fontSize: g * _gridTextSize);
    pw.Widget fixed(double width, pw.Widget child) =>
        pw.SizedBox(width: width * g, child: child);
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: f * 0.1),
      child: pw.Row(
        children: [
          if (row.leftMargin != null || geometry.left > 0)
            fixed(
              geometry.left,
              pw.Text(row.leftMargin ?? '', style: text, softWrap: false),
            ),
          for (final (i, token) in row.tokens.indexed)
            fixed(
              geometry.columnWidth(i, token, formatter, width),
              switch (token) {
                GridBar(symbol: finalBarSymbol) when !row.hideBars => _finalBar(
                  g * _gridTextSize,
                ),
                GridBar(:final symbol) => pw.Text(
                  row.hideBars ? '' : symbol,
                  style: text,
                  softWrap: false,
                ),
                GridChords(:final chords) => pw.Text(
                  chords.map(formatter.format).join(' '),
                  style: chord,
                  softWrap: false,
                ),
                GridMark(:final symbol) => pw.Text(switch (symbol) {
                  GridSymbol.empty => '·',
                  GridSymbol.slash => '/',
                  GridSymbol.repeat1 => '%',
                  GridSymbol.repeat2 => '%%',
                }, style: text),
                GridStrum s => pw.Text(s.symbol, style: chord),
              },
            ),
          if (row.rightMargin case final m?)
            pw.Padding(
              padding: pw.EdgeInsets.only(left: 0.5 * g),
              child: pw.Text(m, style: text, softWrap: false),
            ),
        ],
      ),
    );
  }

  /// The closing bar line `|.` as one thick line (#1988), where the `|` of
  /// the other rows is; the glyph sits a little below the middle of the line.
  pw.Widget _finalBar(double size) => pw.Align(
    alignment: pw.Alignment.centerLeft,
    heightFactor: 1,
    child: pw.Padding(
      padding: pw.EdgeInsets.only(left: 0.18 * size, top: 0.23 * size),
      child: pw.Container(
        width: finalBarThickness * size,
        height: finalBarHeight * size,
        color: PdfColors.black,
      ),
    ),
  );

  pw.Widget _image(ImageLine line) {
    final image = song.images[line.src];
    if (image == null) return _muted(texts.imagePlaceholder(line.src ?? ''));
    var width = image.widthUnits != null
        ? image.widthUnits! * f
        : (image.widthFraction ?? 1) * columnWidth;
    width = math.min(
      math.min(width, columnWidth),
      _maxImageHeight * image.aspect,
    );
    final height = width / image.aspect;
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(
        vertical: f * SongSpacing.lineItemPadding,
      ),
      child: image.svg
          ? pw.SvgImage(
              svg: String.fromCharCodes(image.bytes),
              width: width,
              height: height,
            )
          : pw.Image(pw.MemoryImage(image.bytes), width: width, height: height),
    );
  }

  pw.Widget _delegate(DelegateSection d) => switch (d.type) {
    DelegateType.svg => pw.ConstrainedBox(
      constraints: pw.BoxConstraints(maxHeight: _maxImageHeight),
      child: pw.SvgImage(
        svg: d.content,
        width: columnWidth,
        fit: pw.BoxFit.scaleDown,
        alignment: pw.Alignment.centerLeft,
      ),
    ),
    DelegateType.textblock => pw.RichText(
      text: _markup(d.content, pw.TextStyle(fontSize: f)),
    ),
    DelegateType.abc || DelegateType.ly => _muted(
      [?d.label, texts.delegatePlaceholder(d.type)].join(' · '),
    ),
  };

  pw.Widget _notes(String text) => pw.Container(
    padding: pw.EdgeInsets.all(f * SongSpacing.notesPadding),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey600, width: 0.5),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
    ),
    child: pw.Text(
      text,
      style: pw.TextStyle(fontSize: f * SongSpacing.smallText),
    ),
  );

  /// The box of [_notes] as one widget per line, so that it may continue on
  /// the next page (#1959).
  List<pw.Widget> _noteLines(String text) {
    const side = pw.BorderSide(color: PdfColors.grey600, width: 0.5);
    final padding = f * SongSpacing.notesPadding;
    final lines = text.split('\n');
    return [
      for (final (i, line) in lines.indexed)
        pw.Container(
          width: columnWidth,
          padding: pw.EdgeInsets.fromLTRB(
            padding,
            i == 0 ? padding : 0,
            padding,
            i == lines.length - 1 ? padding : 0,
          ),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              left: side,
              right: side,
              top: i == 0 ? side : pw.BorderSide.none,
              bottom: i == lines.length - 1 ? side : pw.BorderSide.none,
            ),
          ),
          child: pw.Text(
            line.isEmpty ? ' ' : line,
            style: pw.TextStyle(fontSize: f * SongSpacing.smallText),
          ),
        ),
    ];
  }

  pw.Widget _muted(String text) => pw.Padding(
    padding: pw.EdgeInsets.symmetric(vertical: f * SongSpacing.lineItemPadding),
    child: pw.Text(
      text,
      style: pw.TextStyle(fontSize: f * SongSpacing.smallText, color: pdfMuted),
    ),
  );

  pw.InlineSpan _markup(String raw, pw.TextStyle style) {
    if (!mayContainMarkup(raw)) return pw.TextSpan(text: raw, style: style);
    return pw.TextSpan(
      style: style,
      children: [for (final r in parseMarkup(raw).runs) _run(r, style)],
    );
  }

  pw.InlineSpan _run(MarkupRun run, pw.TextStyle base) => pw.TextSpan(
    text: run.text,
    style: pw.TextStyle(
      fontWeight: run.style.bold == true ? pw.FontWeight.bold : null,
      fontSize: switch (run.style.size) {
        MarkupSize(:final points?) => points * f / 12,
        MarkupSize(:final factor?) => (base.fontSize ?? f) * factor,
        _ => null,
      },
    ),
  );

  /// A chord diagram (ADR-0012), drawn like the app's but in grey.
  pw.Widget _diagram(DiagramData data) {
    final u = f * 0.8;
    final name = pw.Text(
      data.name,
      style: pw.TextStyle(fontSize: u, fontWeight: pw.FontWeight.bold),
    );
    final width = data.widthUnits * u;
    final drawing = data.shape != null
        ? (data.fretless
              ? _fingerboard(data, u, width)
              : _strings(data.shape!, u, width))
        : data.keys != null
        ? _keyboard(data.keys!, u, width)
        : null;
    return pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        name,
        // The tones of the chord as note names (#1497).
        if (data.tones.isNotEmpty)
          pw.Text(
            data.tonesText,
            style: pw.TextStyle(fontSize: u * 0.7, color: _dark),
          ),
        if (drawing != null) ...[pw.SizedBox(height: u * 0.15), drawing],
      ],
    );
  }

  pw.Widget _strings(ChordDefinition shape, double u, double width) {
    final frets = shape.frets ?? const <int?>[];
    final strings = frets.length;
    final gap = DiagramData.stringGap * u;
    final fretH = DiagramData.fretHeight * u;
    final top = 0.6 * u;
    final height = top + DiagramData.frets * fretH + 0.2 * u;
    return pw.Stack(
      children: [
        pw.CustomPaint(
          size: PdfPoint(width, height),
          painter: (canvas, size) {
            if (strings == 0) return;
            final left = (size.x - (strings - 1) * gap) / 2;
            double y(double down) => size.y - down;
            canvas
              ..setStrokeColor(_dark)
              ..setFillColor(_dark)
              ..setLineWidth(math.max(0.4, u * 0.05));
            for (var s = 0; s < strings; s++) {
              final x = left + s * gap;
              canvas
                ..moveTo(x, y(top))
                ..lineTo(x, y(top + DiagramData.frets * fretH));
            }
            for (var i = 0; i <= DiagramData.frets; i++) {
              canvas
                ..moveTo(left, y(top + i * fretH))
                ..lineTo(left + (strings - 1) * gap, y(top + i * fretH));
            }
            canvas.strokePath();
            if (shape.baseFret <= 1) {
              canvas
                ..setLineWidth(math.max(1.2, u * 0.16))
                ..moveTo(left, y(top))
                ..lineTo(left + (strings - 1) * gap, y(top))
                ..strokePath();
            }
            final radius = gap * 0.36;
            canvas.setLineWidth(math.max(0.4, u * 0.06));
            for (var s = 0; s < strings; s++) {
              final x = left + s * gap;
              final fret = frets[s];
              final above = y(top - u * 0.32);
              if (fret == null) {
                final d = radius * 0.8;
                canvas
                  ..moveTo(x - d, above - d)
                  ..lineTo(x + d, above + d)
                  ..moveTo(x - d, above + d)
                  ..lineTo(x + d, above - d)
                  ..strokePath();
              } else if (fret == 0) {
                canvas
                  ..drawEllipse(x, above, radius * 0.8, radius * 0.8)
                  ..strokePath();
              } else if (fret <= DiagramData.frets) {
                canvas
                  ..drawEllipse(
                    x,
                    y(top + (fret - 0.5) * fretH),
                    radius,
                    radius,
                  )
                  ..fillPath();
              }
            }
          },
        ),
        if (shape.baseFret > 1)
          pw.Positioned(
            left: 0,
            top: top,
            child: pw.Text(
              '${shape.baseFret}',
              style: pw.TextStyle(fontSize: u * 0.5),
            ),
          ),
      ],
    );
  }

  /// The fingerboard of an instrument without frets (violin, #1499), as
  /// the app draws it: guide lines of first position, a dot where a finger
  /// stops a string, the finger numbers below, unplayed strings in grey.
  pw.Widget _fingerboard(DiagramData data, double u, double width) {
    final shape = data.shape!;
    final frets = shape.frets ?? const <int?>[];
    final strings = frets.length;
    final gap = DiagramData.stringGap * u;
    final length = DiagramData.frets * DiagramData.fretHeight * u;
    final top = 0.6 * u;
    final rowTop = top + length + 0.2 * u;
    final height = rowTop + DiagramData.fingerRowHeight * u;
    final left = (width - (strings - 1) * gap) / 2;
    final fingers = data.fingers;
    return pw.Stack(
      children: [
        pw.CustomPaint(
          size: PdfPoint(width, height),
          painter: (canvas, size) {
            if (strings == 0) return;
            double y(double down) => size.y - down;
            final right = left + (strings - 1) * gap;
            final thin = math.max(0.4, u * 0.05);
            canvas.setLineWidth(thin);
            if (data.firstPosition) {
              canvas.setStrokeColor(PdfColors.grey300);
              for (final semitones in DiagramData.fretlessGuides) {
                final down =
                    top + length * semitones / DiagramData.fretlessSemitones;
                canvas
                  ..moveTo(left - gap * 0.2, y(down))
                  ..lineTo(right + gap * 0.2, y(down));
              }
              canvas.strokePath();
            }
            for (var s = 0; s < strings; s++) {
              final x = left + s * gap;
              canvas
                ..setStrokeColor(frets[s] == null ? PdfColors.grey500 : _dark)
                ..setLineWidth(frets[s] == null ? thin : thin * 1.6)
                ..moveTo(x, y(top))
                ..lineTo(x, y(top + length))
                ..strokePath();
            }
            canvas
              ..setStrokeColor(_dark)
              ..setFillColor(_dark);
            if (data.firstPosition) {
              canvas
                ..setLineWidth(math.max(1.2, u * 0.16))
                ..moveTo(left, y(top))
                ..lineTo(right, y(top))
                ..strokePath();
            }
            final radius = gap * 0.32;
            canvas.setLineWidth(math.max(0.4, u * 0.06));
            for (var s = 0; s < strings; s++) {
              final x = left + s * gap;
              final fret = frets[s];
              if (fret == null) continue;
              if (fret == 0) {
                canvas
                  ..drawEllipse(
                    x,
                    y(top - u * 0.32),
                    radius * 0.8,
                    radius * 0.8,
                  )
                  ..strokePath();
                continue;
              }
              final stop = data.fretlessStop(fret);
              if (stop > 1) continue;
              canvas
                ..drawEllipse(x, y(top + length * stop), radius, radius)
                ..fillPath();
            }
          },
        ),
        if (!data.firstPosition)
          pw.Positioned(
            left: 0,
            top: top,
            child: pw.Text(
              '${shape.baseFret}',
              style: pw.TextStyle(fontSize: u * 0.5),
            ),
          ),
        for (final (s, finger) in fingers.indexed)
          if (finger != null)
            pw.Positioned(
              left: left + s * gap - u * 0.14,
              top: rowTop,
              child: pw.Text('$finger', style: pw.TextStyle(fontSize: u * 0.5)),
            ),
      ],
    );
  }

  pw.Widget _keyboard(List<int> keys, double u, double width) {
    final whites = whiteKeys(keys);
    final keyW = 0.42 * u;
    final height = 2.0 * u;
    return pw.CustomPaint(
      size: PdfPoint(width, height),
      painter: (canvas, size) {
        final left = (size.x - whites.length * keyW) / 2;
        canvas.setLineWidth(0.5);
        for (final (i, note) in whites.indexed) {
          final x = left + i * keyW;
          canvas
            ..setFillColor(
              keys.contains(note) ? PdfColors.grey500 : PdfColors.white,
            )
            ..setStrokeColor(_dark)
            ..drawRect(x, 0, keyW, size.y)
            ..fillAndStrokePath();
        }
        for (final (i, note) in whites.indexed) {
          final black = note + 1;
          if (!isBlackKey(black) || i == whites.length - 1) continue;
          final x = left + (i + 1) * keyW - keyW * 0.3;
          canvas
            ..setFillColor(keys.contains(black) ? PdfColors.grey500 : _dark)
            ..drawRect(x, size.y * 0.4, keyW * 0.6, size.y * 0.6)
            ..fillPath();
        }
      },
    );
  }
}

/// A part of a song is higher than a page while its size is searched.
class _DoesNotFit implements Exception {
  const _DoesNotFit();
}

/// [child] in one piece and never higher than [maxHeight], the room every
/// page has: a higher one is scaled down with [shrink], otherwise it throws
/// [_DoesNotFit]. `pw.MultiPage` must not get anything higher: between its
/// header and footer it adds pages forever in release builds, where the
/// assert that stops it is missing, and above the page height it throws
/// (#1959).
class _WithinPage extends pw.SingleChildWidget {
  _WithinPage(pw.Widget child, {required this.maxHeight, required this.shrink})
    : super(child: child);

  final double maxHeight;
  final bool shrink;
  double _scale = 1;

  @override
  bool get canSpan => false;

  @override
  bool get hasMoreWidgets => false;

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    child!.layout(
      context,
      pw.BoxConstraints(maxWidth: constraints.maxWidth),
      parentUsesSize: true,
    );
    final size = child!.box!.size;
    if (size.y > maxHeight && !shrink) throw const _DoesNotFit();
    _scale = size.y > maxHeight ? maxHeight / size.y : 1;
    box = PdfRect(0, 0, size.x * _scale, size.y * _scale);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    if (_scale == 1) return paintChild(context);
    context.canvas
      ..saveContext()
      ..setTransform(
        Matrix4.translationValues(box!.left, box!.bottom, 0)
          ..scaleByDouble(_scale, _scale, 1, 1),
      );
    child!.paint(context);
    context.canvas.restoreContext();
  }
}

/// As wide as the widest of [children], without height and not painted:
/// the indent of a word behind the root of a chord over a space (#1379).
/// The [hyphen] of a piece, in the gap behind its [syllable], which is
/// laid out only to measure it. As wide as the piece (the given width);
/// empty when the gap is too small ([hyphenOffset], #1542).
class _GapHyphen extends pw.SingleChildWidget {
  _GapHyphen({
    required this.syllable,
    required pw.Widget hyphen,
    required this.padding,
  }) : super(child: hyphen);

  final pw.Widget syllable;
  final double padding;
  bool _shown = false;

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    const loose = pw.BoxConstraints();
    syllable.layout(context, loose, parentUsesSize: true);
    child!.layout(context, loose, parentUsesSize: true);
    final size = child!.box!.size;
    final offset = hyphenOffset(
      pieceWidth: constraints.maxWidth,
      textWidth: syllable.box!.width,
      hyphenWidth: size.x,
      padding: padding,
    );
    _shown = offset != null;
    child!.box = PdfRect.fromPoints(PdfPoint(offset ?? 0, 0), size);
    box = PdfRect(0, 0, constraints.maxWidth, size.y);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    if (_shown) paintChild(context);
  }
}

class _WidthOf extends pw.Widget {
  _WidthOf(this.children);

  final List<pw.Widget> children;

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    var width = 0.0;
    for (final child in children) {
      child.layout(context, const pw.BoxConstraints(), parentUsesSize: true);
      width = math.max(width, child.box!.width);
    }
    box = PdfRect(0, 0, width, 0);
  }
}
