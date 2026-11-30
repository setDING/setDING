import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/marker_icons.dart';
import '../pdf/page_setup.dart';
import '../pdf/pdf_branding.dart';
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
});

/// The QR code of a set list (ADR-0074 §10): the set's share link, or the
/// website for a set of the local library, and the label below it.
typedef SetListQr = ({String link, String label});

/// Printable set list (ADR-0013): black on white on the page of [setup]
/// (landscape A4 by default, ADR-0074 §4), one row per song with number,
/// title, key and sequence. The font shrinks from [setListMaxFontSize] down
/// to [setListMinFontSize] so that the set fits on one page. In landscape
/// the songs fill two columns side by side; a set too long for two columns
/// at the smallest size, and a long set in portrait, continue in one column
/// on further pages. Every page has the setDING [footer], the first page the
/// [qr] code bottom right (ADR-0074 §10).
Future<SetListPdf> setListPdf(
  SetList list,
  PdfAssets assets, {
  PdfPageSetup? setup,
  PdfFooterTexts footer = const PdfFooterTexts(madeWith: 'Made with setDING'),
  SetListQr? qr,
}) async {
  final page = setup ?? PdfKind.setList.defaultSetup;
  if (page.orientation == PaperOrientation.landscape) {
    for (var size = setListMaxFontSize; size >= setListMinFontSize; size--) {
      try {
        final doc = _build(list, assets, size, page, footer, qr, columns: 2);
        final bytes = await doc.save();
        if (doc.document.pdfPageList.pages.length == 1) {
          return (bytes: bytes, fontSize: size, pages: 1, columns: 2);
        }
      } on PdfException {
        // The two columns are taller than the page: try a smaller size.
      }
    }
  }
  for (var size = setListMaxFontSize; ; size--) {
    final doc = _build(list, assets, size, page, footer, qr, columns: 1);
    final bytes = await doc.save();
    final pages = doc.document.pdfPageList.pages.length;
    if (pages == 1 || size <= setListMinFontSize) {
      return (bytes: bytes, fontSize: size, pages: pages, columns: 1);
    }
  }
}

const _muted = pdfMuted;
const _line = pdfLine;

pw.Document _build(
  SetList list,
  PdfAssets assets,
  double size,
  PdfPageSetup setup,
  PdfFooterTexts footer,
  SetListQr? qr, {
  required int columns,
}) {
  final doc = pw.Document(
    title: list.name,
    creator: 'setDING',
    theme: pw.ThemeData.withFont(base: assets.regular, bold: assets.bold),
  );
  final regular = pw.TextStyle(fontSize: size);
  final bold = pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold);
  final muted = pw.TextStyle(fontSize: size * 0.8, color: _muted);
  final cellPadding = pw.EdgeInsets.symmetric(vertical: size * 0.3);

  pw.Widget songTable(List<SetListSong> songs) => pw.Table(
    columnWidths: {
      0: pw.FixedColumnWidth(size * 2),
      1: const pw.FlexColumnWidth(5),
      2: pw.FixedColumnWidth(size * 3),
      3: const pw.FlexColumnWidth(4),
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
            pw.Padding(
              padding: cellPadding,
              child: pw.Text(song.sequence ?? '', style: regular),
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
        pw.Text(
          list.name,
          style: pw.TextStyle(
            fontSize: size * 1.6,
            fontWeight: pw.FontWeight.bold,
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
  return doc;
}

/// [text] shortened with an ellipsis to the longest marker text
/// ([MarkerIcons.maxTextLength]); notes of older apps may be longer.
String shortenMarkerText(String text) {
  final chars = text.characters;
  return chars.length <= MarkerIcons.maxTextLength
      ? text
      : '${chars.take(MarkerIcons.maxTextLength - 1).toString().trimRight()}…';
}
