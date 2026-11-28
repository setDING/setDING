import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Wins the gesture arena at once for the pointers that draw, so a stroke
/// never scrolls the page or turns it; other pointers (fingers, unless they
/// draw) do not take part and keep their gestures.
class AnnotationDrawRecognizer extends OneSequenceGestureRecognizer {
  AnnotationDrawRecognizer({super.debugOwner});

  bool Function(PointerDeviceKind kind) accepts = (_) => false;
  void Function(PointerEvent event)? onStart;
  void Function(PointerEvent event)? onMove;
  void Function(PointerEvent event)? onEnd;
  VoidCallback? onCancel;

  int? _pointer;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      _pointer == null && accepts(event.kind) && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    resolve(GestureDisposition.accepted);
    onStart?.call(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) {
      onMove?.call(event);
    } else if (event is PointerUpEvent) {
      onEnd?.call(event);
      _pointer = null;
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      onCancel?.call();
      _pointer = null;
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer == _pointer) {
      onCancel?.call();
      _pointer = null;
    }
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'draw annotation';
}
