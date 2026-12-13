import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// The zoom of the page while drawing (ADR-0032, #1790): a view only, the
/// strokes are stored in page coordinates as without it.
class AnnotationZoomController extends ChangeNotifier {
  /// The largest zoom.
  static const maxScale = 4.0;

  double _scale = 1;

  /// The zoom factor, 1 when not zoomed.
  double get scale => _scale;

  Offset _offset = Offset.zero;

  /// Where the top left corner of the zoomed page lies in the view (zero or
  /// negative on both axes).
  Offset get offset => _offset;

  /// The page is zoomed in.
  bool get zoomed => _scale > 1.001;

  bool _pinching = false;

  /// Two fingers are on the page (or the fingers of a pinch are not all
  /// lifted yet): a stroke a finger started is dropped and nothing turns.
  bool get pinching => _pinching;
  set pinching(bool value) {
    if (value == _pinching) return;
    _pinching = value;
    notifyListeners();
  }

  /// Back to the whole page.
  void reset() {
    if (!zoomed && _offset == Offset.zero) return;
    _scale = 1;
    _offset = Offset.zero;
    notifyListeners();
  }

  /// Sets [scale] and [offset], kept so the page covers a view of [size].
  void set(double scale, Offset offset, Size size) {
    final s = scale.clamp(1.0, maxScale);
    final o = Offset(
      offset.dx.clamp(size.width * (1 - s), 0.0),
      offset.dy.clamp(size.height * (1 - s), 0.0),
    );
    if (s == _scale && o == _offset) return;
    _scale = s;
    _offset = o;
    notifyListeners();
  }
}

/// Zooms [child] with two fingers while [enabled] (drawing mode, #1790):
/// pinching zooms around the fingers and moves the page with them; while
/// zoomed, one finger moves the page unless [fingerDraws]. Raw pointer
/// events, outside the gesture arena, so a stylus keeps drawing and a finger
/// that already draws still takes part in the pinch.
class AnnotationZoom extends StatefulWidget {
  const AnnotationZoom({
    super.key,
    required this.controller,
    required this.enabled,
    required this.fingerDraws,
    required this.child,
  });

  final AnnotationZoomController controller;
  final bool enabled;

  /// Whether fingers draw, asked when a finger moves the zoomed page.
  final ValueGetter<bool> fingerDraws;
  final Widget child;

  @override
  State<AnnotationZoom> createState() => _AnnotationZoomState();
}

class _AnnotationZoomState extends State<AnnotationZoom> {
  /// The fingers on the view and where they are.
  final _fingers = <int, Offset>{};

  /// The stylus, eraser or mouse pointers on the view: while one draws, a
  /// resting hand does not zoom.
  final _pens = <int>{};

  Size _size = Size.zero;

  /// The start of the pinch: zoom, offset, centre and spread of the fingers.
  ({double scale, Offset offset, Offset focal, double spread})? _start;

  AnnotationZoomController get _zoom => widget.controller;

  @override
  void didUpdateWidget(AnnotationZoom old) {
    super.didUpdateWidget(old);
    if (!widget.enabled && old.enabled) {
      _fingers.clear();
      _pens.clear();
      _start = null;
    }
  }

  void _down(PointerDownEvent e) {
    if (!widget.enabled) return;
    if (e.kind != PointerDeviceKind.touch) {
      _pens.add(e.pointer);
      return;
    }
    _fingers[e.pointer] = e.localPosition;
    if (_fingers.length >= 2 && _pens.isEmpty) {
      _zoom.pinching = true;
      _begin();
    }
  }

  void _begin() {
    final (focal, spread) = _focalAndSpread();
    _start = (
      scale: _zoom.scale,
      offset: _zoom.offset,
      focal: focal,
      spread: spread,
    );
  }

  (Offset, double) _focalAndSpread() {
    final points = _fingers.values.take(2).toList();
    return ((points[0] + points[1]) / 2, (points[0] - points[1]).distance);
  }

  void _move(PointerMoveEvent e) {
    final before = _fingers[e.pointer];
    if (before == null) return;
    _fingers[e.pointer] = e.localPosition;
    if (_pens.isNotEmpty) return;
    final start = _start;
    if (start != null && _fingers.length >= 2) {
      final (focal, spread) = _focalAndSpread();
      final scale = start.spread > 0
          ? start.scale * spread / start.spread
          : start.scale;
      // The point of the page under the fingers stays under them.
      final onPage = (start.focal - start.offset) / start.scale;
      final clamped = scale.clamp(1.0, AnnotationZoomController.maxScale);
      _zoom.set(clamped, focal - onPage * clamped, _size);
    } else if (_fingers.length == 1 &&
        !_zoom.pinching &&
        !widget.fingerDraws() &&
        _zoom.zoomed) {
      _zoom.set(_zoom.scale, _zoom.offset + e.localPosition - before, _size);
    }
  }

  void _up(PointerEvent e) {
    _pens.remove(e.pointer);
    if (_fingers.remove(e.pointer) == null) return;
    if (_fingers.length >= 2 && _start != null) {
      _begin();
    } else {
      _start = null;
    }
    if (_fingers.isEmpty) _zoom.pinching = false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _size = constraints.biggest;
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: ClipRect(
          child: ListenableBuilder(
            listenable: _zoom,
            builder: (context, child) => Transform(
              transform: Matrix4.identity()
                ..translateByDouble(_zoom.offset.dx, _zoom.offset.dy, 0, 1)
                ..scaleByDouble(_zoom.scale, _zoom.scale, 1, 1),
              child: child,
            ),
            child: widget.child,
          ),
        ),
      );
    },
  );
}
