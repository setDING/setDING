import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/pdf_crop.dart';

/// A white image of [width] × [height] pixels with [ink] rectangles (in
/// pixels) in the grey [shade].
Uint8List _image(
  int width,
  int height, [
  List<Rect> ink = const [],
  int shade = 0,
]) {
  final pixels = Uint8List(width * height * 4)
    ..fillRange(0, width * height * 4, 255);
  for (final r in ink) {
    for (var y = r.top.toInt(); y < r.bottom; y++) {
      for (var x = r.left.toInt(); x < r.right; x++) {
        pixels.fillRange((y * width + x) * 4, (y * width + x) * 4 + 3, shade);
      }
    }
  }
  return pixels;
}

/// Finding the content of PDF pages to cut off their white margin (#1578).
void main() {
  group('inkBounds', () {
    test('an empty page has no content', () {
      expect(inkBounds(_image(100, 200), 100, 200), isNull);
      expect(inkBounds(Uint8List(0), 0, 0), isNull);
    });

    test('finds the content as shares of the page', () {
      final pixels = _image(100, 200, const [
        Rect.fromLTRB(20, 40, 50, 60),
        Rect.fromLTRB(40, 100, 90, 150),
      ]);
      expect(
        inkBounds(pixels, 100, 200),
        const Rect.fromLTRB(0.2, 0.2, 0.9, 0.75),
      );
    });

    test('a speck at the edge does not keep the margin', () {
      final pixels = _image(100, 200, const [
        Rect.fromLTRB(2, 3, 3, 4),
        Rect.fromLTRB(30, 50, 70, 150),
      ]);
      expect(
        inkBounds(pixels, 100, 200),
        const Rect.fromLTRB(0.3, 0.25, 0.7, 0.75),
      );
    });

    test('the light grey of a scan is paper', () {
      final pixels = _image(100, 200, const [
        Rect.fromLTRB(0, 0, 100, 200),
      ], 235);
      expect(inkBounds(pixels, 100, 200), isNull);
    });
  });

  group('documentCrop', () {
    test('is the union of the pages with a little room', () {
      final crop = documentCrop(const [
        Rect.fromLTRB(0.2, 0.1, 0.8, 0.5),
        null,
        Rect.fromLTRB(0.25, 0.2, 0.85, 0.9),
      ]);
      expect(crop.left, closeTo(0.185, 1e-9));
      expect(crop.top, closeTo(0.085, 1e-9));
      expect(crop.right, closeTo(0.865, 1e-9));
      expect(crop.bottom, closeTo(0.915, 1e-9));
    });

    test('never reaches out of the page', () {
      final crop = documentCrop(const [Rect.fromLTRB(0, 0.3, 0.6, 1)]);
      expect(crop, const Rect.fromLTRB(0, 0.285, 0.615, 1));
    });

    test('keeps the whole page when there is nothing to cut off', () {
      expect(documentCrop(const []), wholePage);
      expect(documentCrop(const [null, null]), wholePage);
      expect(
        documentCrop(const [Rect.fromLTRB(0.01, 0.02, 0.99, 0.98)]),
        wholePage,
      );
    });
  });

  group('croppedPageRect', () {
    const box = Size(400, 300);

    test('the whole page is fitted and aligned', () {
      expect(
        croppedPageRect(box, 0.5, Alignment.centerRight, wholePage),
        const Rect.fromLTWH(250, 0, 150, 300),
      );
    });

    test('the cropped part is fitted, the page reaches out of the box', () {
      // The middle half of a square page, twice as wide as high.
      const crop = Rect.fromLTRB(0, 0.25, 1, 0.75);
      final page = croppedPageRect(box, 1, Alignment.center, crop);
      expect(page, const Rect.fromLTWH(0, -50, 400, 400));
      // The part itself: the full width, centered.
      expect(page.top + crop.top * page.height, 50);
      expect(page.top + crop.bottom * page.height, 250);
    });
  });
}
