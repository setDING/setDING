import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Fonts and the setDING mark embedded in the PDF exports (ADR-0013,
/// ADR-0074): the standard PDF fonts only cover Latin-1.
class PdfAssets {
  const PdfAssets(
    this.regular,
    this.bold,
    this.music,
    this.notes,
    this.arrows,
    this.mark,
  );

  final pw.Font regular;
  final pw.Font bold;

  /// The fallback for ♭ ♮ ♯ 𝄫 𝄪, which Noto Sans lacks (#1366): Noto Music
  /// cut down to these signs, with the line metrics of Noto Sans
  /// (`tool/pdf_fallback_fonts.py`).
  final pw.Font music;

  /// The fallback for ♩ ♪ in a tempo (#1961), cut down like [music].
  final pw.Font notes;

  /// The fallback for arrows such as the strum arrows ↑ ↓ ⇡ ⇣ of grids:
  /// Noto Sans Math cut down to them, with the metrics of Noto Sans.
  final pw.Font arrows;

  /// The theme of a PDF export: Noto Sans with [music], [notes] and [arrows] as the
  /// fallbacks.
  pw.ThemeData get theme => pw.ThemeData.withFont(
    base: regular,
    bold: bold,
    fontFallback: [music, notes, arrows],
  );

  /// The setDING mark as a single-coloured SVG (the imprint stamp: tile
  /// filled, bell and list cut out; `docs/development/branding.md`).
  final String mark;

  static Future<PdfAssets> load() async => PdfAssets(
    pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Regular.ttf')),
    pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Bold.ttf')),
    pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoMusic-Accidentals.ttf'),
    ),
    pw.Font.ttf(await rootBundle.load('assets/fonts/NotoMusic-Notes.ttf')),
    pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSansMath-Arrows.ttf')),
    // Read like the fonts, without the asset cache of loadString.
    utf8.decode(
      (await rootBundle.load('branding/imprint/imprint-stamp.svg')).buffer
          .asUint8List(),
    ),
  );
}

/// The website the footer and the QR code of the local library point to.
const setdingWebsite = 'https://setding.app';

/// Texts of the setDING footer, in the exporting person's language.
class PdfFooterTexts {
  const PdfFooterTexts({required this.madeWith, this.left});

  /// "Made with setDING".
  final String madeWith;

  /// Left of the footer: the export date on a set list, the song's
  /// copyright on a song page; null for none.
  final String? left;
}

/// Grey of the footer and other secondary text.
const pdfMuted = PdfColor.fromInt(0xff555555);

/// Hairlines.
const pdfLine = PdfColor.fromInt(0xffbbbbbb);

/// Font size of the footer, in points.
const pdfFooterFontSize = 7.5;

/// The setDING footer of every page of a PDF export (ADR-0074 §10): a
/// hairline, then [PdfFooterTexts.left] on the left, the mark and
/// "Made with setDING · setding.app" (a link) in the middle and the page
/// number *n / m* on the right, grey and small, inside the page margin.
pw.Widget pdfFooter(
  pw.Context context,
  PdfAssets assets,
  PdfFooterTexts texts,
) {
  const style = pw.TextStyle(fontSize: pdfFooterFontSize, color: pdfMuted);
  return pw.Container(
    padding: const pw.EdgeInsets.only(top: 4),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: pdfLine, width: 0.5)),
    ),
    child: pw.Row(
      children: [
        pw.Expanded(
          child: pw.Text(texts.left ?? '', style: style, maxLines: 1),
        ),
        pw.UrlLink(
          destination: setdingWebsite,
          child: pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.SvgImage(
                svg: assets.mark,
                height: pdfFooterFontSize * 1.2,
                colorFilter: pdfMuted,
              ),
              pw.SizedBox(width: 4),
              pw.Text('${texts.madeWith} · setding.app', style: style),
            ],
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: style,
            textAlign: pw.TextAlign.right,
          ),
        ),
      ],
    ),
  );
}

/// A QR code to [link] with [label] below it (ADR-0074 §10), about 15 mm.
pw.Widget pdfQrCode(String link, String label) => pw.UrlLink(
  destination: link,
  child: pw.Column(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      pw.BarcodeWidget(
        barcode: pw.Barcode.qrCode(),
        data: link,
        width: 15 * PdfPageFormat.mm,
        height: 15 * PdfPageFormat.mm,
        drawText: false,
      ),
      pw.SizedBox(height: 2),
      pw.Text(
        label,
        style: const pw.TextStyle(fontSize: pdfFooterFontSize, color: pdfMuted),
      ),
    ],
  ),
);
