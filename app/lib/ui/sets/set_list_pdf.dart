import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/marker_icons.dart';
import '../pdf/page_setup.dart';
import '../pdf/pdf_branding.dart';
import '../pdf/song_pdf.dart';
import 'set_list.dart';

/// Largest and smallest font size of the song rows, in points.
const setListMaxFontSize = 18.0;
const setListMinFontSize = 12.0;

/// A rendered set list PDF and the font size of its song rows.
typedef SetListPdf = ({
  Uint8List bytes,
  double fontSize,
  int pages,

  /// The page each attached song starts on, by its number in the set list.
  Map<int, int> songPages,
});

/// The QR code of a set list (ADR-0074 §10): the set's share link, or the
/// website for a set of the local library, and the label below it.
typedef SetListQr = ({String link, String label});

/// Songs attached to a set list PDF (ADR-0074 §7).
class SetListSongs {
  const SetListSongs(
    this.songs, {
    required this.texts,
    required this.pageLabel,
    this.orientation = PaperOrientation.portrait,
  });

  /// Each printed song with its number in the set list, in set order.
  final List<(int, SongPdfSong)> songs;

  /// Orientation of the song pages; the paper is that of the set list.
  final PaperOrientation orientation;
  final SongPdfTexts texts;

  /// The page reference of a song in the set list, e.g. "p. 4".
  final String Function(int page) pageLabel;
}

/// Printable set list (ADR-0013): black on white on the page of [setup]
/// (landscape A4 by default, ADR-0074 §4), one row per song with number,
/// title, key, tempo and sequence; the tempo column is left out when no song
/// has a tempo. The songs stand below each other in one column in every
/// orientation, so a row has the whole page width and its sequence reads on
/// one line (#1648): the title column is as wide as the longest title, the
/// sequence gets the rest. The font shrinks from [setListMaxFontSize] down
/// to [setListMinFontSize] so that the set fits on one page and, where a
/// size allows it, no title or sequence wraps; a set too long for one page
/// at the smallest size continues on further pages. Every page has the
/// setDING [footer], the first page the [qr] code bottom right
/// (ADR-0074 §10).
///
/// With [songs], the song sheets follow the set list in the same file
/// (ADR-0074 §7), each on a new page in its own orientation, and every song
/// row of the set list names the page its song starts on. The set list and
/// each song are bookmarks.
Future<SetListPdf> setListPdf(
  SetList list,
  PdfAssets assets, {
  PdfPageSetup? setup,
  PdfFooterTexts footer = const PdfFooterTexts(madeWith: 'Made with setDING'),
  SetListQr? qr,
  SetListSongs? songs,
}) async {
  final page = setup ?? PdfKind.setList.defaultSetup;
  final attached = songs != null && songs.songs.isNotEmpty ? songs : null;
  final measure = PdfGridMeasure(assets);
  // Room for the page references while fitting: wider than any real one.
  final fit = await _fit(
    list,
    assets,
    measure,
    page,
    footer,
    qr,
    attached == null
        ? null
        : (
            pages: {for (final (n, _) in attached.songs) n: 9999},
            label: attached.pageLabel,
          ),
  );
  if (attached == null) return fit;

  final songSetup = PdfPageSetup(
    paper: page.paper,
    orientation: attached.orientation,
  );
  final printed = [for (final (_, song) in attached.songs) song];
  final layouts = await songPdfLayouts(
    printed,
    assets,
    songSetup,
    attached.texts,
  );
  // Where each song starts, counted after the pages of the set list.
  final starts = addSongPages(
    pw.Document(theme: assets.theme),
    printed,
    layouts,
    assets,
    songSetup,
    attached.texts,
  );
  final songPages = {
    for (final (i, (n, _)) in attached.songs.indexed) n: fit.pages + starts[i],
  };
  final doc = _document(list, assets);
  _addSetList(
    doc,
    list,
    assets,
    measure,
    fit.fontSize,
    page,
    footer,
    qr,
    pages: (pages: songPages, label: attached.pageLabel),
  );
  addSongPages(doc, printed, layouts, assets, songSetup, attached.texts);
  return (
    bytes: await doc.save(),
    fontSize: fit.fontSize,
    pages: doc.document.pdfPageList.pages.length,
    songPages: songPages,
  );
}

/// The page each song starts on, by its number, and how it is written.
typedef _SongPages = ({Map<int, int> pages, String Function(int) label});

/// The set list alone: at the largest size at which it fits on one page
/// without a wrapped title or sequence, else at the largest size at which
/// it fits on one page, else at the smallest size on several pages.
Future<SetListPdf> _fit(
  SetList list,
  PdfAssets assets,
  PdfGridMeasure measure,
  PdfPageSetup page,
  PdfFooterTexts footer,
  SetListQr? qr,
  _SongPages? pages,
) async {
  final built = <double, SetListPdf>{};
  Future<SetListPdf> build(double size) async {
    if (built[size] case final pdf?) return pdf;
    final doc = _document(list, assets);
    _addSetList(
      doc,
      list,
      assets,
      measure,
      size,
      page,
      footer,
      qr,
      pages: pages,
    );
    final bytes = await doc.save();
    return built[size] = (
      bytes: bytes,
      fontSize: size,
      pages: doc.document.pdfPageList.pages.length,
      songPages: const <int, int>{},
    );
  }

  final sizes = [
    for (var s = setListMaxFontSize; s >= setListMinFontSize; s--) s,
  ];
  for (final size in sizes) {
    if (_columns(list, measure, size, page, pages).wraps) continue;
    final pdf = await build(size);
    if (pdf.pages == 1) return pdf;
  }
  for (final size in sizes) {
    final pdf = await build(size);
    if (pdf.pages == 1) return pdf;
  }
  return build(setListMinFontSize);
}

/// Margins of a set list page; the footer sits in the lower one
/// (ADR-0074 §10).
const _margin = pw.EdgeInsets.fromLTRB(
  15 * PdfPageFormat.mm,
  15 * PdfPageFormat.mm,
  15 * PdfPageFormat.mm,
  8 * PdfPageFormat.mm,
);

/// The columns of the song rows at font size [size]: the width of the title
/// column in points, the longest tempo in characters (0 without any tempo)
/// and whether a title or a sequence wraps.
///
/// The title column is as wide as the longest title and the sequence gets
/// the rest of the row. When both do not fit, the shorter of the two keeps
/// its line and the other one wraps; the title never gets less than 5/9 of
/// their room unless it is shorter.
({double title, int tempoLength, bool wraps}) _columns(
  SetList list,
  PdfGridMeasure measure,
  double size,
  PdfPageSetup setup,
  _SongPages? pages,
) {
  final songs = list.rows.whereType<SetListSong>();
  double widest(Iterable<double> widths) =>
      widths.fold(0, (a, b) => a > b ? a : b);
  // The tempo column is as wide as the longest tempo; without any tempo
  // there is none.
  final tempoLength = widest([
    for (final song in songs)
      if (song.tempo case final tempo?) tempo.characters.length.toDouble(),
  ]).toInt();
  final room =
      setup.format.width -
      _margin.horizontal -
      size * _numberWidth -
      size * _keyWidth -
      (tempoLength > 0 ? size * _tempoWidth(tempoLength) : 0) -
      (pages != null ? size * _pageWidth : 0);
  // A little wider than measured, so a rounding does not wrap a line; the
  // title also has its padding to the key.
  final title =
      widest([
            for (final song in songs)
              measure.textWidth(song.title, bold: true) * size,
          ]) *
          1.02 +
      size * _titleGap;
  final sequence =
      widest([
        for (final song in songs)
          if (song.sequence case final s?) measure.textWidth(s) * size,
      ]) *
      1.02;
  final least = room - sequence > room * 5 / 9 ? room - sequence : room * 5 / 9;
  return (
    title: title < least ? title : least,
    tempoLength: tempoLength,
    wraps: title + sequence > room,
  );
}

/// Widths of the fixed columns and the gap after the title, in units of the
/// font size.
const _numberWidth = 2.0;
const _keyWidth = 3.0;
const _pageWidth = 2.8;
const _titleGap = 0.5;
double _tempoWidth(int length) => 0.5 * length + 0.5;

pw.Document _document(SetList list, PdfAssets assets) =>
    pw.Document(title: list.name, creator: 'setDING', theme: assets.theme);

const _muted = pdfMuted;
const _line = pdfLine;

void _addSetList(
  pw.Document doc,
  SetList list,
  PdfAssets assets,
  PdfGridMeasure measure,
  double size,
  PdfPageSetup setup,
  PdfFooterTexts footer,
  SetListQr? qr, {
  _SongPages? pages,
}) {
  final regular = pw.TextStyle(fontSize: size);
  final bold = pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold);
  final muted = pw.TextStyle(fontSize: size * 0.8, color: _muted);
  final small = pw.TextStyle(fontSize: size * 0.8);
  final cellPadding = pw.EdgeInsets.symmetric(vertical: size * 0.3);
  // The same columns in every table of the list.
  final columns = _columns(list, measure, size, setup, pages);
  final tempos = columns.tempoLength > 0;

  pw.Widget songTable(List<SetListSong> songs) => pw.Table(
    columnWidths: {
      for (final (i, width) in <pw.TableColumnWidth>[
        pw.FixedColumnWidth(size * _numberWidth),
        pw.FixedColumnWidth(columns.title),
        pw.FixedColumnWidth(size * _keyWidth),
        if (tempos)
          pw.FixedColumnWidth(size * _tempoWidth(columns.tempoLength)),
        const pw.FlexColumnWidth(),
        if (pages != null) pw.FixedColumnWidth(size * _pageWidth),
      ].indexed)
        i: width,
    },
    border: const pw.TableBorder(
      horizontalInside: pw.BorderSide(color: _line, width: 0.5),
      bottom: pw.BorderSide(color: _line, width: 0.5),
    ),
    children: [
      for (final song in songs)
        pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.top,
          children: [
            pw.Padding(
              padding: cellPadding,
              child: pw.Text(
                '${song.number}',
                style: regular.copyWith(color: _muted),
              ),
            ),
            pw.Padding(
              padding: cellPadding.copyWith(right: size * _titleGap),
              child: pw.Text(song.title, style: bold),
            ),
            pw.Padding(
              padding: cellPadding,
              child: pw.Text(song.key ?? '', style: bold),
            ),
            if (tempos)
              pw.Padding(
                padding: cellPadding,
                child: pw.Text(song.tempo ?? '', style: small),
              ),
            pw.Padding(
              padding: cellPadding,
              child: pw.Text(song.sequence ?? '', style: regular),
            ),
            if (pages != null)
              pw.Padding(
                padding: cellPadding,
                child: pw.Text(
                  switch (pages.pages[song.number]) {
                    final p? => pages.label(p),
                    null => '',
                  },
                  style: muted,
                  textAlign: pw.TextAlign.right,
                ),
              ),
          ],
        ),
    ],
  );

  // Every marker is a divider with its title in the middle (ADR-0047). A
  // longer text of an older app is shortened so the line stays visible.
  pw.Widget marker(SetListMarker marker) => pw.Padding(
    padding: pw.EdgeInsets.symmetric(vertical: size * 0.4),
    child: pw.Row(
      children: [
        pw.Expanded(child: pw.Divider(color: _muted, thickness: 1)),
        pw.Padding(
          padding: pw.EdgeInsets.symmetric(horizontal: size * 0.5),
          child: pw.Text(shortenMarkerText(marker.text), style: muted),
        ),
        pw.Expanded(child: pw.Divider(color: _muted, thickness: 1)),
      ],
    ),
  );

  // Consecutive songs form one table; markers sit between the tables.
  List<pw.Widget> rows(Iterable<SetListRow> rows) {
    final body = <pw.Widget>[];
    var songs = <SetListSong>[];
    void flush() {
      if (songs.isNotEmpty) body.add(songTable(songs));
      songs = [];
    }

    for (final row in rows) {
      switch (row) {
        case SetListSong():
          songs.add(row);
        case SetListMarker():
          flush();
          body.add(marker(row));
      }
    }
    flush();
    return body;
  }

  final body = rows(list.rows);

  doc.addPage(
    pw.MultiPage(
      pageFormat: setup.format,
      margin: _margin,
      header: (context) => context.pageNumber > 1
          ? pw.Padding(
              padding: pw.EdgeInsets.only(bottom: size * 0.5),
              child: pw.Text(list.name, style: muted),
            )
          : pw.SizedBox(),
      footer: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          if (qr != null && context.pageNumber == 1)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 6, bottom: 4),
              child: pdfQrCode(qr.link, qr.label),
            ),
          pdfFooter(context, assets, footer),
        ],
      ),
      build: (context) => [
        pw.Outline(
          name: 'set-list',
          title: list.name,
          child: pw.Text(
            list.name,
            style: pw.TextStyle(
              fontSize: size * 1.6,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        if (list.details case final details?)
          pw.Padding(
            padding: pw.EdgeInsets.only(top: size * 0.2),
            child: pw.Text(details, style: muted),
          ),
        if (list.lineup case final lineup?)
          pw.Padding(
            padding: pw.EdgeInsets.only(top: size * 0.2),
            child: pw.Text(lineup, style: muted),
          ),
        pw.SizedBox(height: size),
        ...body,
      ],
    ),
  );
}

/// [text] shortened with an ellipsis to the longest marker text
/// ([MarkerIcons.maxTextLength]); notes of older apps may be longer.
String shortenMarkerText(String text) {
  final chars = text.characters;
  return chars.length <= MarkerIcons.maxTextLength
      ? text
      : '${chars.take(MarkerIcons.maxTextLength - 1).toString().trimRight()}…';
}
