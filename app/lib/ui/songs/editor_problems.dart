import 'dart:async';

import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

import 'chordpro_editing_controller.dart';
import 'chordpro_problems_badge.dart';
import 'line_number_gutter.dart';
import 'selection_drag.dart';

/// The explanation of a [ChordProProblem] in the language of the app.
typedef DescribeProblem = String Function(ChordProProblem problem);

/// Explains a problem marked in the ChordPro editor while the mouse is on
/// it (#1854). Touch devices get [EditorProblemLine] instead.
///
/// A text field has no tooltips for parts of its text, so the place under
/// the mouse is found with the editor's own text layout, like the line
/// numbers.
class EditorProblemHover extends StatefulWidget {
  const EditorProblemHover({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.scrollController,
    required this.describe,
    required this.child,
  });

  /// Key of the editor's [TextField].
  final GlobalKey fieldKey;
  final ChordProEditingController controller;
  final ScrollController scrollController;
  final DescribeProblem describe;
  final Widget child;

  /// How long the mouse rests on a problem before the explanation shows.
  static const delay = Duration(milliseconds: 300);

  static const maxWidth = 360.0;

  @override
  State<EditorProblemHover> createState() => _EditorProblemHoverState();
}

class _EditorProblemHoverState extends State<EditorProblemHover> {
  final _portal = OverlayPortalController();
  Timer? _timer;
  ChordProProblem? _problem;

  /// The hovered piece of the marked text, in global coordinates.
  Rect _target = Rect.zero;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onController);
    widget.scrollController.addListener(_hide);
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onController);
    widget.scrollController.removeListener(_hide);
    super.dispose();
  }

  /// The place moves with the text; cursor moves leave it.
  void _onController() {
    final problem = _problem;
    if (problem != null && !widget.controller.problems.contains(problem)) {
      _hide();
    }
  }

  void _hide() {
    _timer?.cancel();
    _timer = null;
    _problem = null;
    if (_portal.isShowing) _portal.hide();
  }

  /// The problem at [global] and the rectangle of its text there.
  (ChordProProblem, Rect)? _problemAt(Offset global) {
    final problems = widget.controller.problems;
    if (problems.isEmpty) return null;
    final editable = findRenderEditable(widget.fieldKey);
    if (editable == null || !editable.hasSize) return null;
    final local = editable.globalToLocal(global);
    for (final problem in problems) {
      final boxes = editable.getBoxesForSelection(
        TextSelection(baseOffset: problem.start, extentOffset: problem.end),
      );
      for (final box in boxes) {
        final rect = box.toRect();
        if (rect.contains(local)) {
          return (problem, editable.localToGlobal(rect.topLeft) & rect.size);
        }
      }
    }
    return null;
  }

  void _onHover(Offset global) {
    final hit = _problemAt(global);
    if (hit == null) {
      _hide();
      return;
    }
    final (problem, target) = hit;
    if (problem == _problem) return;
    _hide();
    _problem = problem;
    _target = target;
    _timer = Timer(EditorProblemHover.delay, _portal.show);
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _portal,
    overlayChildBuilder: _buildBubble,
    child: Listener(
      onPointerDown: (_) => _hide(),
      child: MouseRegion(
        opaque: false,
        onHover: (event) => _onHover(event.position),
        onExit: (_) => _hide(),
        child: widget.child,
      ),
    ),
  );

  Widget _buildBubble(BuildContext context) {
    final problem = _problem;
    final overlay = Overlay.of(this.context).context.findRenderObject();
    if (problem == null || overlay is! RenderBox) {
      return const SizedBox.shrink();
    }
    final target = overlay.globalToLocal(_target.topLeft) & _target.size;
    final scheme = Theme.of(context).colorScheme;
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _BubbleLayout(target),
          child: Material(
            elevation: 4,
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(8),
            child: _Explanation(text: widget.describe(problem)),
          ),
        ),
      ),
    );
  }
}

/// Below [target], or above it when there is no room.
class _BubbleLayout extends SingleChildLayoutDelegate {
  const _BubbleLayout(this.target);

  final Rect target;

  static const _gap = 4.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().copyWith(
        maxWidth: constraints.maxWidth.clamp(0, EditorProblemHover.maxWidth),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final below = target.bottom + _gap + childSize.height <= size.height;
    final room = (size.width - childSize.width).clamp(0.0, double.infinity);
    return Offset(
      target.left.clamp(0.0, room),
      below ? target.bottom + _gap : target.top - _gap - childSize.height,
    );
  }

  @override
  bool shouldRelayout(_BubbleLayout old) => old.target != target;
}

/// Explains the problem at the cursor below the text of the ChordPro editor
/// (#1854): on touch devices, which have no mouse to hover with, after a
/// tap on the marked place, and for the keyboard.
class EditorProblemLine extends StatefulWidget {
  const EditorProblemLine({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.describe,
  });

  /// Key of the editor's [TextField].
  final GlobalKey fieldKey;
  final ChordProEditingController controller;
  final DescribeProblem describe;

  /// The line follows the cursor after this time, so it does not flicker
  /// while a chord is typed (`[Csu` on the way to `[Csus4]`).
  static const delay = Duration(milliseconds: 500);

  @override
  State<EditorProblemLine> createState() => _EditorProblemLineState();
}

class _EditorProblemLineState extends State<EditorProblemLine> {
  Timer? _timer;
  ChordProProblem? _problem;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onController);
    _problem = _atCursor();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onController);
    super.dispose();
  }

  void _onController() {
    _timer?.cancel();
    _timer = null;
    if (_atCursor() != _problem) {
      _timer = Timer(EditorProblemLine.delay, _update);
    }
  }

  ChordProProblem? _atCursor() {
    final sel = widget.controller.selection;
    if (!sel.isValid) return null;
    return widget.controller.problems
        .where((p) => sel.start <= p.end && sel.end >= p.start)
        .firstOrNull;
  }

  void _update() {
    if (!mounted) return;
    setState(() => _problem = _atCursor());
    if (_problem == null) return;
    // The line takes room from the text: keep the cursor in view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sel = widget.controller.selection;
      if (!mounted || !sel.isValid) return;
      findEditableTextState(widget.fieldKey)?.bringIntoView(sel.extent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    // The text may have changed since; the line follows after the delay.
    if (problem == null || !widget.controller.problems.contains(problem)) {
      return const SizedBox.shrink();
    }
    return Semantics(
      liveRegion: true,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        child: SizedBox(
          width: double.infinity,
          child: _Explanation(text: widget.describe(problem)),
        ),
      ),
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.warning_amber_rounded,
          size: 20,
          color: chordProProblemColor(context),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
