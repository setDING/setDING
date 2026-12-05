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
  int columns,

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
/// has a tempo. The font shrinks from [setListMaxFontSize] down
/// to [setListMinFontSize] so that the set fits on one page. In landscape
/// the songs fill two columns side by side; a set too long for two columns
/// at the smallest size, and a long set in portrait, continue in one column
/// on further pages. Every page has the setDING [footer], the first page the
/// [qr] code bottom right (ADR-0074 §10).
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
  // Room for the page references while fitting: wider than any real one.
  final fit = await _fit(
    list,
    assets,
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
    fit.fontSize,
    page,
    footer,
    qr,
    columns: fit.columns,
    pages: (pages: songPages, label: attached.pageLabel),
  );
  addSongPages(doc, printed, layouts, assets, songSetup, attached.texts);
  return (
    bytes: await doc.save(),
    fontSize: fit.fontSize,
    pages: doc.document.pdfPageList.pages.length,
    columns: fit.columns,
    songPages: songPages,
  );
}

/// The page each song starts on, by its number, and how it is written.
typedef _SongPages = ({Map<int, int> pages, String Function(int) label});

/// The set list alone, at the largest size that fits one page.
Future<SetListPdf> _fit(
  SetList list,
  PdfAssets assets,
  PdfPageSetup page,
  PdfFooterTexts footer,
  SetListQr? qr,
  _SongPages? pages,
) async {
  pw.Document build(double size, int columns) {
    final doc = _document(list, assets);
    _addSetList(
      doc,
      list,
      assets,
      size,
      page,
      footer,
      qr,
      columns: columns,
      pages: pages,
    );
    return doc;
  }

  if (page.orientation == PaperOrientation.landscape) {
    for (var size = setListMaxFontSize; size >= setListMinFontSize; size--) {
      try {
        final doc = build(size, 2);
        final bytes = await doc.save();
        if (doc.document.pdfPageList.pages.length == 1) {
          return (
            bytes: bytes,
            fontSize: size,
            pages: 1,
            columns: 2,
            songPages: const <int, int>{},
          );
        }
      } on PdfException {
        // The two columns are taller than the page: try a smaller size.
      }
    }
  }
  for (var size = setListMaxFontSize; ; size--) {
    final doc = build(size, 1);
    final bytes = await doc.save();
    final count = doc.document.pdfPageList.pages.length;
    if (count == 1 || size <= setListMinFontSize) {
      return (
        bytes: bytes,
        fontSize: size,
        pages: count,
        columns: 1,
        songPages: const <int, int>{},
      );
    }
  }
}

pw.Document _document(SetList list, PdfAssets assets) =>
    pw.Document(title: list.name, creator: 'setDING', theme: assets.theme);

const _muted = pdfMuted;
const _line = pdfLine;

void _addSetList(
  pw.Document doc,
  SetList list,
  PdfAssets assets,
  double size,
  PdfPageSetup setup,
  PdfFooterTexts footer,
  SetListQr? qr, {
  required int columns,
  _SongPages? pages,
}) {
  final regular = pw.TextStyle(fontSize: size);
  final bold = pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold);
  final muted = pw.TextStyle(fontSize: size * 0.8, color: _muted);
  final small = pw.TextStyle(fontSize: size * 0.8);
  final cellPadding = pw.EdgeInsets.symmetric(vertical: size * 0.3);
  // The tempo column is as wide as the longest tempo, and the same in every
  // table of the list; without any tempo there is none.
  final tempoLength = [
    for (final row in list.rows)
      if (row case SetListSong(:final tempo?)) tempo.characters.length,
  ].fold(0, (a, b) => a > b ? a : b);
  final tempos = tempoLength > 0;

  pw.Widget songTable(List<SetListSong> songs) => pw.Table(
    columnWidths: {
      for (final (i, width) in <pw.TableColumnWidth>[
        pw.FixedColumnWidth(size * 2),
        const pw.FlexColumnWidth(5),
        pw.FixedColumnWidth(size * 3),
        if (tempos) pw.FixedColumnWidth(size * (0.5 * tempoLength + 0.5)),
        const pw.FlexColumnWidth(4),
        if (pages != null) pw.FixedColumnWidth(size * 2.8),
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
              padding: cellPadding.copyWith(right: size * 0.5),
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

  // Two columns (landscape): the first half of the rows on the left, the
  // rest on the right, on one page.
  final half = (list.rows.length + 1) ~/ 2;
  final body = columns == 1
      ? rows(list.rows)
      : [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(children: rows(list.rows.take(half))),
              ),
              pw.SizedBox(width: size * 1.5),
              pw.Expanded(
                child: pw.Column(children: rows(list.rows.skip(half))),
              ),
            ],
          ),
        ];

  doc.addPage(
    pw.MultiPage(
      pageFormat: setup.format,
      // The footer sits in the lower margin (ADR-0074 §10).
      margin: const pw.EdgeInsets.fromLTRB(
        15 * PdfPageFormat.mm,
        15 * PdfPageFormat.mm,
        15 * PdfPageFormat.mm,
        8 * PdfPageFormat.mm,
      ),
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
