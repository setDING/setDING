import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../data/annotation.dart';
import 'annotation_placement.dart';

const _uuid = Uuid();

/// What an eraser gesture on one page erased so far (ADR-0032): whole
/// strokes, and for the partial eraser the pieces left of strokes it cut.
/// `AnnotationLayer` paints [shown] while the gesture runs and stores
/// [result] when it ends.
class StrokeEraser {
  /// Strokes erased by the gesture so far.
  final _erased = <String>{};

  /// Pieces left of strokes erased in part: indices into their [_dense]
  /// points.
  final _pieces = <String, List<List<int>>>{};

  /// Points (and pressure) of strokes erased in part, resampled so that a
  /// cut can fall between two stored points.
  final _dense = <String, (List<Offset>, List<double>?)>{};

  /// Forgets the gesture.
  void clear() {
    _erased.clear();
    _pieces.clear();
    _dense.clear();
  }

  /// What is painted: [placed] with the gesture's erasures applied.
  List<PlacedStroke> shown(List<PlacedStroke> placed) => [
    for (final p in placed)
      if (!_erased.contains(p.stroke.id))
        if (_pieces[p.stroke.id] case final pieces?)
          for (final piece in pieces)
            PlacedStroke(
              stroke: p.stroke,
              points: [for (final i in piece) _dense[p.stroke.id]!.$1[i]],
              width: p.width,
            )
        else
          p,
  ];

  /// Erases around [p] with [radius]: whole strokes, or with [partial] the
  /// parts of lines within reach (stamps and texts always go whole).
  void erase(
    List<PlacedStroke> placed,
    Offset p, {
    required double radius,
    required bool partial,
  }) {
    for (final placed in placed) {
      final id = placed.stroke.id;
      if (_erased.contains(id)) continue;
      final flat = [
        for (final q in placed.points) ...[q.dx, q.dy],
      ];
      final tool = placed.stroke.tool;
      if (!partial ||
          tool == AnnotationTool.stamp ||
          tool == AnnotationTool.text) {
        final near = switch (tool) {
          AnnotationTool.stamp =>
            (placed.points.first - p).distance <= radius + placed.width / 2,
          AnnotationTool.text => placed.bounds.inflate(radius).contains(p),
          _ => strokeNear(flat, p.dx, p.dy, radius + placed.width / 2),
        };
        if (near) _erased.add(id);
        continue;
      }
      final (dense, _) = _dense[id] ??= _densify(placed, radius / 3);
      final denseFlat = [
        for (final q in dense) ...[q.dx, q.dy],
      ];
      final pieces =
          _pieces[id] ??
          [
            [for (var i = 0; i < dense.length; i++) i],
          ];
      final next = <List<int>>[];
      var changed = false;
      for (final piece in pieces) {
        final pieceFlat = [
          for (final i in piece) ...[denseFlat[2 * i], denseFlat[2 * i + 1]],
        ];
        final split = piece.length < 2
            ? null
            : eraseAround(pieceFlat, p.dx, p.dy, radius + placed.width / 2);
        if (split == null) {
          next.add(piece);
        } else {
          changed = true;
          for (final part in split) {
            next.add([for (final j in part) piece[j]]);
          }
        }
      }
      if (!changed) continue;
      if (next.isEmpty) {
        _erased.add(id);
        _pieces.remove(id);
      } else {
        _pieces[id] = next;
      }
    }
  }

  /// The change the gesture makes: the strokes it removed ([before]) and the
  /// pieces left of strokes cut in part ([after]), as new strokes.
  ({List<AnnotationStroke> before, List<AnnotationStroke> after}) result(
    List<PlacedStroke> placed,
    PagePlacement placement,
  ) {
    final before = <AnnotationStroke>[];
    final after = <AnnotationStroke>[];
    for (final placed in placed) {
      final id = placed.stroke.id;
      if (_erased.contains(id)) {
        before.add(placed.stroke);
      } else if (_pieces[id] case final pieces?) {
        before.add(placed.stroke);
        final (dense, densePressure) = _dense[id]!;
        for (final piece in pieces) {
          final (points, pressure) = simplifyStroke(
            [for (final i in piece) dense[i]],
            densePressure == null
                ? null
                : [for (final i in piece) densePressure[i]],
          );
          after.add(
            placement.restore(
              placed,
              id: _uuid.v4(),
              points: points,
              pressure: pressure,
            ),
          );
        }
      }
    }
    return (before: before, after: after);
  }

  /// [placed]'s points with at most [step] between two of them.
  static (List<Offset>, List<double>?) _densify(
    PlacedStroke placed,
    double step,
  ) {
    final points = placed.points;
    final pressure = placed.stroke.pressure;
    final outPoints = <Offset>[points.first];
    final outPressure = pressure == null ? null : <double>[pressure.first];
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final n = math.max(1, ((b - a).distance / step).ceil());
      for (var k = 1; k <= n; k++) {
        outPoints.add(Offset.lerp(a, b, k / n)!);
        outPressure?.add(
          pressure![i - 1] + (pressure[i] - pressure[i - 1]) * k / n,
        );
      }
    }
    return (outPoints, outPressure);
  }
}
