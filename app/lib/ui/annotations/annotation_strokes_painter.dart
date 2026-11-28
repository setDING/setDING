import 'package:material_ui/material_ui.dart';

import 'annotation_paint.dart';
import 'annotation_placement.dart';

/// Paints the placed strokes of an annotation layer, the selection, the
/// lasso and a highlighter being drawn.
class AnnotationStrokesPainter extends CustomPainter {
  AnnotationStrokesPainter(
    this.strokes, {
    required this.brightness,
    required this.highlighters,
    required this.selected,
    required this.offset,
    this.lasso,
    this.previewHighlighter,
  });

  final List<PlacedStroke> strokes;
  final Brightness brightness;
  final bool highlighters;
  final Set<String> selected;
  final Offset offset;
  final List<Offset>? lasso;

  /// A highlighter being drawn: shown above the text until it is stored.
  final PlacedStroke? previewHighlighter;

  @override
  void paint(Canvas canvas, Size size) {
    paintStrokes(
      canvas,
      strokes,
      brightness: brightness,
      highlighters: highlighters,
      selected: selected,
      selectionOffset: offset,
    );
    if (previewHighlighter case final p?) {
      paintStroke(
        canvas,
        p,
        annotationColor(
          p.stroke.color,
          brightness,
        ).withValues(alpha: highlighterOpacity),
      );
    }
    final lasso = this.lasso;
    if (lasso != null && lasso.length > 1) {
      final path = Path()..addPolygon(lasso, true);
      canvas.drawPath(
        path,
        Paint()
          ..color =
              (brightness == Brightness.dark ? Colors.white : Colors.black)
                  .withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(AnnotationStrokesPainter old) =>
      !identical(old.strokes, strokes) ||
      old.brightness != brightness ||
      old.selected != selected ||
      old.offset != offset ||
      old.lasso != lasso ||
      old.previewHighlighter != previewHighlighter;
}
