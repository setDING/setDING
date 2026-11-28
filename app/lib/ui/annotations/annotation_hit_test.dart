import 'package:material_ui/material_ui.dart';

import '../../data/annotation.dart';
import 'annotation_placement.dart';

/// The topmost of [placed] within a finger's reach of [p], if any.
PlacedStroke? strokeAt(List<PlacedStroke> placed, Offset p) {
  const reach = 12.0;
  for (final placed in placed.reversed) {
    final near = switch (placed.stroke.tool) {
      AnnotationTool.stamp =>
        (placed.points.first - p).distance <= reach + placed.width / 2,
      AnnotationTool.text => placed.bounds.inflate(reach).contains(p),
      _ => strokeNear(
        [
          for (final q in placed.points) ...[q.dx, q.dy],
        ],
        p.dx,
        p.dy,
        reach + placed.width / 2,
      ),
    };
    if (near) return placed;
  }
  return null;
}

/// [s] lies in the lasso [polygon] (flat x, y pairs): a text by its centre,
/// anything else when at least half of its points are inside.
bool insideLasso(PlacedStroke s, List<double> polygon) {
  if (s.stroke.tool == AnnotationTool.text) {
    final c = s.bounds.center;
    return pointInPolygon(c.dx, c.dy, polygon);
  }
  final n = s.points.where((p) => pointInPolygon(p.dx, p.dy, polygon)).length;
  return n * 2 >= s.points.length;
}

/// The bounds of all of [placed]; null when there are none.
Rect? boundsOf(Iterable<PlacedStroke> placed) {
  Rect? bounds;
  for (final p in placed) {
    bounds = bounds == null ? p.bounds : bounds.expandToInclude(p.bounds);
  }
  return bounds;
}
