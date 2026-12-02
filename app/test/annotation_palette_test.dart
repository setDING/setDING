import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/annotation.dart';
import 'package:setding/ui/annotations/annotation_paint.dart';

void main() {
  for (final brightness in Brightness.values) {
    test('every palette entry has its own colour ($brightness)', () {
      final colors = {
        for (var i = 0; i < annotationColorCount; i++)
          annotationColor(i, brightness),
      };
      expect(colors, hasLength(annotationColorCount));
    });

    test('the palette has a yellow ($brightness)', () {
      // Issue #1400: yellow, the usual highlighter colour, was missing.
      final yellow = annotationColor(6, brightness);
      final hsl = HSLColor.fromColor(yellow);
      expect(hsl.hue, inInclusiveRange(40, 60));
      expect(hsl.saturation, greaterThan(0.8));
    });
  }

  test('the stored indices of the existing colours keep their colour', () {
    // A stroke stores the index: new colours are appended, never inserted.
    expect(annotationColor(0, Brightness.light), const Color(0xFFD32F2F));
    expect(annotationColor(5, Brightness.light), const Color(0xFF212121));
    expect(annotationColor(5, Brightness.dark), const Color(0xFFF5F5F5));
  });
}
