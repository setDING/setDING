import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

/// The whole page: nothing is cut off.
const wholePage = Rect.fromLTWH(0, 0, 1, 1);

/// Width in pixels a page is rendered at to look for its content: enough
/// for the small grey page number of a footer to count.
const _scanWidth = 400;

/// A pixel darker than this (0–255, on every colour channel at once) is
/// ink; the light grey of a scan is paper.
const _inkBelow = 216;

/// Kept around the content, as a share of the page.
const _padding = 0.015;

/// A crop that keeps more than this share of the width and of the height is
/// not worth it: the whole page is shown.
const _worthBelow = 0.97;

/// Where the content of a page image is, as shares (0…1) of its width and
/// height; null for an empty page.
///
/// [pixels] holds [width] × [height] pixels of four bytes, the alpha last
/// (BGRA or RGBA). A row or column counts only with a few ink pixels, so
/// the specks of a scan at the edge do not keep the margin.
Rect? inkBounds(Uint8List pixels, int width, int height) {
  if (width <= 0 || height <= 0 || pixels.length < width * height * 4) {
    return null;
  }
  final rows = Uint32List(height);
  final columns = Uint32List(width);
  var i = 0;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++, i += 4) {
      if (pixels[i] < _inkBelow ||
          pixels[i + 1] < _inkBelow ||
          pixels[i + 2] < _inkBelow) {
        rows[y]++;
        columns[x]++;
      }
    }
  }
  // Two pixels at this size are a thin line across half a percent of the
  // page: page numbers and single notes still count.
  (int, int)? range(Uint32List counts) {
    final first = counts.indexWhere((c) => c >= 2);
    if (first < 0) return null;
    return (first, counts.lastIndexWhere((c) => c >= 2) + 1);
  }

  final x = range(columns);
  final y = range(rows);
  if (x == null || y == null) return null;
  return Rect.fromLTRB(
    x.$1 / width,
    y.$1 / height,
    x.$2 / width,
    y.$2 / height,
  );
}

/// One crop for all pages of a document from the content of each page
/// ([inkBounds]; null for an empty page): their union with a little room
/// around it, so the size does not jump between pages. [wholePage] when
/// little or nothing would be cut off.
Rect documentCrop(Iterable<Rect?> pages) {
  Rect? union;
  for (final page in pages) {
    if (page == null) continue;
    union = union?.expandToInclude(page) ?? page;
  }
  if (union == null) return wholePage;
  final crop = union.inflate(_padding).intersect(wholePage);
  return crop.width > _worthBelow && crop.height > _worthBelow
      ? wholePage
      : crop;
}

final _crops = Expando<Future<Rect>>('pdf crop');

/// The part of the pages of [document] that holds their content, as shares
/// of the page ([documentCrop]). The pages are rendered small once; the
/// result is kept with the document, so page turns do not wait for it.
/// A page that cannot be rendered keeps the whole page.
Future<Rect> pdfContentCrop(PdfDocument document) =>
    _crops[document] ??= _scan(document);

Future<Rect> _scan(PdfDocument document) async {
  final bounds = <Rect?>[];
  for (final page in document.pages) {
    if (page.width <= 0 || page.height <= 0) return wholePage;
    final height = math.max(1, (_scanWidth * page.height / page.width).round());
    final PdfImage? image;
    try {
      image = await page.render(
        fullWidth: _scanWidth.toDouble(),
        fullHeight: height.toDouble(),
      );
    } on Object {
      return wholePage;
    }
    if (image == null) return wholePage;
    try {
      bounds.add(inkBounds(image.pixels, image.width, image.height));
    } finally {
      image.dispose();
    }
  }
  return documentCrop(bounds);
}

/// Where a page of [aspect] (width / height) is drawn in [box] when its part
/// [crop] (shares of the page) is fitted (contained) and aligned with
/// [alignment]. With a crop the page is larger than its part and may reach
/// out of the box.
Rect croppedPageRect(Size box, double aspect, Alignment alignment, Rect crop) {
  final partAspect = aspect * crop.width / crop.height;
  final size = box.width / box.height > partAspect
      ? Size(box.height * partAspect, box.height)
      : Size(box.width, box.width / partAspect);
  final part = alignment.inscribe(size, Offset.zero & box);
  final width = part.width / crop.width;
  final height = part.height / crop.height;
  return Rect.fromLTWH(
    part.left - crop.left * width,
    part.top - crop.top * height,
    width,
    height,
  );
}
