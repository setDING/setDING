import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chordpro/chordpro.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../settings/song_display.dart';
import '../render/diagram_data.dart';
import '../render/line_pieces.dart';
import '../render/song_blocks.dart';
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
    } on PdfException {
      // Taller than the page.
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
  final renderer = _SongRenderer(song, f, columnWidth, texts);
  final blocks = [for (final b in song.blocks) renderer.block(b)];
  // The song starts on the page after those already in the document.
  final firstPage = doc.document.pdfPageList.pages.length + 1;
  doc.addPage(
    pw.MultiPage(
      pageFormat: format,
      margin: _margin,
      maxPages: 200,
      header: (context) => context.pageNumber > firstPage
          ? pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Text(
                song.title,
                style: const pw.TextStyle(fontSize: 9, color: pdfMuted),
              ),
            )
          : pw.SizedBox(),
      footer: (context) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6),
        child: pdfFooter(
          context,
          assets,
          PdfFooterTexts(madeWith: texts.madeWith, left: song.copyright),
        ),
      ),
      build: (context) {
        final header = _header(song, index);
        if (layout.columns == 1) {
          // Lines of a block may go to the next page.
          return [header, for (final b in blocks) ...b];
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
        ];
      },
    ),
  );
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
class _SongRenderer {
  _SongRenderer(this.song, this.f, this.columnWidth, this.texts);

  final SongPdfSong song;
  final double f;
  final double columnWidth;
  final SongPdfTexts texts;

  ChordFormatter get formatter => song.formatter;

  /// The widgets of [block], one per line so that a long block may continue
  /// on the next page.
  List<pw.Widget> block(SongBlock block) {
    final gap = pw.SizedBox(height: f * 0.8);
    if (block.text case final text?) {
      return [_notes(text), gap];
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
    final rows = <pw.Widget>[
      if (block.label != null && style.showLabel) _label(block.label!, style),
      for (final line in block.lines) ?_line(line, style),
    ];
    if (rows.isEmpty) return const [];
    return [for (final r in rows) _frame(style, r), gap];
  }

  /// Bar and indent of the section style (ADR-0033); a tint becomes a light
  /// grey background.
  pw.Widget _frame(SectionStyle style, pw.Widget child) {
    final bar = style.bar ? math.max(1.0, style.barWidth.units * f) : 0.0;
    final left = (style.leftUnits + (style.tint ? 0.3 : 0)) * f - bar;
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

  pw.Widget? _line(Line line, SectionStyle style) => switch (line) {
    LyricLine l when !song.lyricsOnly && l.hasChords => _chordLine(l, style),
    LyricLine l => pw.RichText(text: _markup(l.text, _lyrics(style))),
    StackedLine l => _stacked(l, style),
    CommentLine c => _comment(c),
    RawLine r => pw.Text(
      r.text,
      style: pw.TextStyle(font: pw.Font.courier(), fontSize: f * 0.9),
      softWrap: false,
    ),
    GridLine g => _grid(g.row, style),
    EmptyLine() => pw.SizedBox(height: f * 0.6),
    ImageLine i => _image(i),
    ChordDiagramLine c => switch (song.resolver?.forDefinition(c.definition)) {
      final data? => pw.Padding(
        padding: pw.EdgeInsets.symmetric(vertical: f * 0.15),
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
      padding: pw.EdgeInsets.only(top: f * 0.1),
      child: pw.Wrap(
        crossAxisAlignment: pw.WrapCrossAlignment.end,
        children: [
          for (final piece in chordLinePieces(line, formatter))
            pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Padding(
                  padding: pw.EdgeInsets.only(
                    right: piece.chord == null ? 0 : f * 0.35,
                  ),
                  child: pw.Text(piece.chord ?? ' ', style: chord),
                ),
                pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    // A chord over a space: the word starts behind the
                    // root (#1379).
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
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// Stacked verses (#521): the chords once, then a row per verse.
  pw.Widget _stacked(StackedLine line, SectionStyle style) {
    final lyrics = _lyrics(style);
    final columns = stackedColumns(line);
    final small = pw.TextStyle(fontSize: f * 0.75, color: pdfMuted);
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: f * 0.1),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Table(
            defaultColumnWidth: const pw.IntrinsicColumnWidth(),
            children: [
              pw.TableRow(
                children: [
                  pw.SizedBox(width: f * 1.6),
                  for (final c in columns)
                    pw.Padding(
                      padding: pw.EdgeInsets.only(right: f * 0.35),
                      child: pw.Text(switch (line.chords[c]) {
                        final t? => formatter.format(t),
                        null => '',
                      }, style: _chord(style)),
                    ),
                ],
              ),
              for (final row in line.rows)
                if (row.cells case final cells?)
                  pw.TableRow(
                    children: [
                      pw.Text('${row.verse}.', style: small),
                      for (final c in columns)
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
                    width: f * 1.6,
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

  pw.Widget _comment(CommentLine comment) => pw.Container(
    margin: pw.EdgeInsets.symmetric(vertical: f * 0.15),
    padding: pw.EdgeInsets.symmetric(horizontal: f * 0.4, vertical: f * 0.1),
    decoration: pw.BoxDecoration(
      color: comment.style == CommentStyle.box ? null : _lightGrey,
      border: comment.style == CommentStyle.box
          ? pw.Border.all(color: PdfColors.grey600, width: 0.5)
          : null,
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
    ),
    child: pw.RichText(
      text: _markup(comment.text, pw.TextStyle(fontSize: f * 0.85)),
    ),
  );

  /// A grid row (ADR-0012): bars and cells of equal width.
  pw.Widget _grid(GridRow row, SectionStyle style) {
    final chord = _chord(style);
    final text = pw.TextStyle(fontSize: f * 0.9);
    final cell = f * 2.4;
    pw.Widget fixed(double width, pw.Widget child) =>
        pw.SizedBox(width: width, child: child);
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: f * 0.1),
      child: pw.Row(
        children: [
          if (row.leftMargin case final m? when m.isNotEmpty)
            pw.Padding(
              padding: pw.EdgeInsets.only(right: f * 0.4),
              child: pw.Text(m, style: text),
            ),
          for (final token in row.tokens)
            switch (token) {
              GridBar(:final symbol) => fixed(
                f * (symbol.length * 0.45 + 0.4),
                pw.Text(row.hideBars ? '' : symbol, style: text),
              ),
              GridChords(:final chords) => fixed(
                cell,
                pw.Text(
                  chords.map(formatter.format).join(' '),
                  style: chord,
                  softWrap: false,
                ),
              ),
              GridMark(:final symbol) => fixed(
                cell,
                pw.Text(switch (symbol) {
                  GridSymbol.empty => '·',
                  GridSymbol.slash => '/',
                  GridSymbol.repeat1 => '%',
                  GridSymbol.repeat2 => '%%',
                }, style: text),
              ),
              GridStrum s => fixed(cell, pw.Text(s.symbol, style: text)),
            },
          if (row.rightMargin case final m? when m.isNotEmpty)
            pw.Padding(
              padding: pw.EdgeInsets.only(left: f * 0.4),
              child: pw.Text(m, style: text),
            ),
        ],
      ),
    );
  }

  pw.Widget _image(ImageLine line) {
    final image = song.images[line.src];
    if (image == null) return _muted(texts.imagePlaceholder(line.src ?? ''));
    var width = image.widthUnits != null
        ? image.widthUnits! * f
        : (image.widthFraction ?? 1) * columnWidth;
    width = math.min(width, columnWidth);
    final height = width / image.aspect;
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: f * 0.15),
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
    DelegateType.svg => pw.SvgImage(
      svg: d.content,
      width: columnWidth,
      fit: pw.BoxFit.scaleDown,
      alignment: pw.Alignment.centerLeft,
    ),
    DelegateType.textblock => pw.RichText(
      text: _markup(d.content, pw.TextStyle(fontSize: f)),
    ),
    DelegateType.abc || DelegateType.ly => _muted(
      [?d.label, texts.delegatePlaceholder(d.type)].join(' · '),
    ),
  };

  pw.Widget _notes(String text) => pw.Container(
    padding: pw.EdgeInsets.all(f * 0.5),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.grey600, width: 0.5),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
    ),
    child: pw.Text(text, style: pw.TextStyle(fontSize: f * 0.85)),
  );

  pw.Widget _muted(String text) => pw.Padding(
    padding: pw.EdgeInsets.symmetric(vertical: f * 0.15),
    child: pw.Text(
      text,
      style: pw.TextStyle(fontSize: f * 0.85, color: pdfMuted),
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
        ? _strings(data.shape!, u, width)
        : _keyboard(data.keys!, u, width);
    return pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        name,
        pw.SizedBox(height: u * 0.15),
        drawing,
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

/// As wide as the widest of [children], without height and not painted:
/// the indent of a word behind the root of a chord over a space (#1379).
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
