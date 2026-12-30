import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../data/annotation.dart';
import '../render/line_marks.dart';
import 'annotation_draw_recognizer.dart';
import 'annotation_editor.dart';
import 'annotation_eraser.dart';
import 'annotation_hints.dart';
import 'annotation_hit_test.dart';
import 'annotation_paint.dart';
import 'annotation_placement.dart';
import 'annotation_strokes_painter.dart';
import 'annotation_text_field.dart';

const _uuid = Uuid();

/// Freehand annotations over one page (ADR-0032): a page of a song in live
/// mode, the scrolled song, or a page of a PDF. Shows the strokes (the
/// highlighter behind [child], the rest above it) and, while [editor] is
/// active, draws, erases and selects with a stylus or a mouse (fingers only
/// when the editor allows it; otherwise they keep turning pages).
class AnnotationLayer extends StatefulWidget {
  const AnnotationLayer({
    super.key,
    required this.songId,
    this.target = '',
    required this.page,
    required this.strokes,
    this.layout,
    this.font = 20,
    this.songLines,
    this.editor,
    this.visible = true,
    this.fill = 0,
    required this.child,
  });

  final String songId;

  /// Empty for the ChordPro text, otherwise the PDF attachment's ID.
  final String target;

  /// The page shown (see [PagePlacement.page]).
  final int page;

  /// All strokes of the song on [target].
  final List<AnnotationStroke> strokes;

  /// Layout of a ChordPro page; null for a PDF page.
  final LayoutFingerprint? layout;

  /// Font size of the page, for line anchors and line widths.
  final double font;

  /// Lines of the whole song, to tell orphaned strokes (ChordPro only).
  final ({Set<int> lines, Set<int> hashes})? songLines;

  /// Drawing mode; null = show only.
  final AnnotationEditor? editor;

  /// The annotations are shown (hidden ones still show while drawing).
  final bool visible;

  /// Share of [annotationMaxBytes] the strokes on [target] take: drawing
  /// mode warns when they are nearly full.
  final double fill;

  final Widget child;

  @override
  State<AnnotationLayer> createState() => _AnnotationLayerState();
}

class _AnnotationLayerState extends State<AnnotationLayer> {
  final _childKey = GlobalKey();
  List<RenderedLine> _lines = const [];
  bool _collecting = false;

  // The gesture in progress.
  List<Offset>? _drawing;
  List<double>? _pressure;
  bool _pressureSeen = false;
  DrawingTool? _gestureTool;
  Offset? _downAt;
  List<Offset>? _lasso;
  Offset? _moveStart;
  Offset _moveOffset = Offset.zero;

  /// A text being typed (#570): its top left corner on the page and, when an
  /// existing text is edited, that one (hidden meanwhile).
  ({Offset at, PlacedStroke? editing})? _text;
  final _textController = TextEditingController();
  late final _textFocus = FocusNode(
    debugLabel: 'annotation text',
    onKeyEvent: _onTextKey,
  );
  final _textFieldKey = GlobalKey();

  /// How far the text field is lifted so the on-screen keyboard does not
  /// cover it.
  double _textLift = 0;

  /// The gesture in progress closed the text field: it does not open
  /// another one.
  bool _textClosedByGesture = false;

  /// The pointer whose tap beside the text field closed it.
  int? _textClosedBy;

  /// What the eraser gesture erased so far.
  final _eraser = StrokeEraser();

  AnnotationEditor? get _editor => widget.editor;
  bool get _editing => _editor?.active ?? false;

  @override
  void initState() {
    super.initState();
    _editor?.addListener(_onEditor);
    _editor?.selectionActions.addListener(_onAction);
  }

  @override
  void didUpdateWidget(AnnotationLayer old) {
    super.didUpdateWidget(old);
    if (old.editor != widget.editor) {
      old.editor?.removeListener(_onEditor);
      old.editor?.selectionActions.removeListener(_onAction);
      _editor?.addListener(_onEditor);
      _editor?.selectionActions.addListener(_onAction);
    }
  }

  @override
  void dispose() {
    // A page turned away while typing keeps its text.
    _commitText(rebuild: false);
    _editor?.removeListener(_onEditor);
    _editor?.selectionActions.removeListener(_onAction);
    _textController.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  void _onEditor() {
    if (!mounted) return;
    // Leaving drawing mode or the text tool stores the text being typed.
    if (_text != null && (!_editing || _editor!.tool != DrawingTool.text)) {
      _commitText();
    }
    setState(() {});
  }

  bool get _needsLines =>
      widget.layout != null && (widget.strokes.isNotEmpty || _editing);

  /// Collects the rendered lines after layout, when they changed.
  void _scheduleLines() {
    // Not while a stroke is drawn: the lines do not move meanwhile.
    if (_collecting || !_needsLines || _gestureTool != null) return;
    _collecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _collecting = false;
      if (!mounted) return;
      final root = _childKey.currentContext?.findRenderObject();
      final self = context.findRenderObject();
      if (root == null || self is! RenderBox || !self.hasSize) return;
      final lines = collectLines(root, self);
      if (!_sameLines(lines, _lines)) setState(() => _lines = lines);
    });
  }

  static bool _sameLines(List<RenderedLine> a, List<RenderedLine> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].mark.line != b[i].mark.line ||
          a[i].mark.hash != b[i].mark.hash ||
          a[i].rect != b[i].rect) {
        return false;
      }
    }
    return true;
  }

  PagePlacement _placement(double width) => PagePlacement(
    width: width,
    page: widget.page,
    layout: widget.layout,
    lines: _lines,
    font: widget.font,
    songLines: widget.songLines,
  );

  bool _isSelected(String id) {
    final s = _editor?.selection;
    return s != null &&
        s.songId == widget.songId &&
        s.target == widget.target &&
        s.page == widget.page &&
        s.ids.contains(id);
  }

  Set<String> get _selectedIds {
    final s = _editor?.selection;
    if (s == null ||
        s.songId != widget.songId ||
        s.target != widget.target ||
        s.page != widget.page) {
      return const {};
    }
    return s.ids;
  }

  // Placement -----------------------------------------------------------------

  double _width = 0;
  List<PlacedStroke> _placed = const [];

  List<PlacedStroke> _place(double width) {
    final placement = _placement(width);
    return [
      for (final s in widget.strokes)
        ?placement.place(s, withOrphans: _editing),
    ];
  }

  /// What is painted: placed strokes with the gesture's erasures applied.
  List<PlacedStroke> get _shown => _eraser.shown(_placed);

  // Input ----------------------------------------------------------------------

  bool _accepts(PointerDeviceKind kind) => switch (kind) {
    PointerDeviceKind.stylus ||
    PointerDeviceKind.invertedStylus ||
    PointerDeviceKind.mouse => true,
    PointerDeviceKind.touch => _editor?.fingerDraws ?? false,
    _ => false,
  };

  /// The gesture is a finger's: a pinch (#1790) drops it.
  bool _touch = false;

  bool get _pinched => _touch && (_editor?.zoom.pinching ?? false);

  void _onStart(PointerEvent e) {
    final editor = _editor!;
    final p = e.localPosition;
    _touch = e.kind == PointerDeviceKind.touch;
    if (_pinched) return;
    final tool = e.kind == PointerDeviceKind.invertedStylus
        ? DrawingTool.eraser
        : editor.tool;
    _gestureTool = tool;
    _downAt = p;
    _textClosedByGesture = e.pointer == _textClosedBy;
    if (_text != null) {
      // A pointer beside the text field ends typing.
      _commitText();
      _textClosedByGesture = true;
    }
    setState(() {
      switch (tool) {
        case DrawingTool.pen || DrawingTool.highlighter:
          _drawing = [p];
          _pressureSeen = e.kind == PointerDeviceKind.stylus;
          _pressure = [_normalizedPressure(e)];
        case DrawingTool.eraser || DrawingTool.partialEraser:
          _erase(p, partial: tool == DrawingTool.partialEraser);
        case DrawingTool.lasso:
          final selected = _selectionBounds();
          if (selected != null && selected.inflate(12).contains(p)) {
            _moveStart = p;
            _moveOffset = Offset.zero;
          } else if (strokeAt(_placed, p) case final hit?) {
            // Touching a stroke selects it, and dragging moves it right away.
            editor.selection = (
              songId: widget.songId,
              target: widget.target,
              page: widget.page,
              ids: {hit.stroke.id},
            );
            _moveStart = p;
            _moveOffset = Offset.zero;
          } else {
            editor.selection = null;
            _lasso = [p];
          }
        case DrawingTool.stamp || DrawingTool.text:
          break;
      }
    });
  }

  static double _normalizedPressure(PointerEvent e) {
    final range = e.pressureMax - e.pressureMin;
    if (range <= 0) return 0.5;
    return ((e.pressure - e.pressureMin) / range).clamp(0.0, 1.0);
  }

  void _onMove(PointerEvent e) {
    if (_pinched) {
      // A second finger came: the gesture is a pinch, not a stroke.
      if (_gestureTool != null) _reset();
      return;
    }
    final p = e.localPosition;
    setState(() {
      switch (_gestureTool) {
        case DrawingTool.pen || DrawingTool.highlighter:
          _drawing?.add(p);
          _pressure?.add(_normalizedPressure(e));
        case DrawingTool.eraser || DrawingTool.partialEraser:
          _erase(p, partial: _gestureTool == DrawingTool.partialEraser);
        case DrawingTool.lasso:
          if (_moveStart != null) {
            _moveOffset = p - _moveStart!;
          } else {
            _lasso?.add(p);
          }
        case DrawingTool.stamp || DrawingTool.text || null:
          break;
      }
    });
  }

  void _onEnd(PointerEvent e) {
    if (_pinched) {
      _reset();
      return;
    }
    final editor = _editor!;
    final placement = _placement(_width);
    final tool = _gestureTool;
    switch (tool) {
      case DrawingTool.pen || DrawingTool.highlighter:
        final points = _drawing;
        if (points != null && points.isNotEmpty) {
          final (kept, pressure) = simplifyStroke(
            points,
            _pressureSeen && tool == DrawingTool.pen ? _pressure : null,
          );
          final stroke = placement.toStroke(
            id: _uuid.v4(),
            tool: tool == DrawingTool.pen
                ? AnnotationTool.pen
                : AnnotationTool.highlighter,
            color: editor.color,
            points: kept,
            lineWidth: editor.lineWidth(widget.font, tool: tool),
            pressure: pressure,
          );
          unawaited(
            editor.commit(widget.songId, widget.target, after: [stroke]),
          );
        }
      case DrawingTool.stamp:
        final at = _downAt;
        if (at != null && (e.localPosition - at).distance < 16) {
          unawaited(
            editor.commit(
              widget.songId,
              widget.target,
              after: [
                placement.toStroke(
                  id: _uuid.v4(),
                  tool: AnnotationTool.stamp,
                  color: editor.color,
                  points: [at],
                  lineWidth: editor.stampSize(widget.font),
                  stamp: editor.stamp,
                ),
              ],
            ),
          );
        }
      case DrawingTool.text:
        final at = _downAt;
        if (!_textClosedByGesture &&
            at != null &&
            (e.localPosition - at).distance < 16) {
          _openText(at);
        }
      case DrawingTool.eraser || DrawingTool.partialEraser:
        _commitErase(placement);
      case DrawingTool.lasso:
        if (_moveStart != null) {
          final offset = _moveOffset;
          if (offset.distance > 1) {
            final selected = [
              for (final p in _placed)
                if (_isSelected(p.stroke.id)) p,
            ];
            unawaited(
              editor.commit(
                widget.songId,
                widget.target,
                before: [for (final p in selected) p.stroke],
                after: [
                  for (final p in selected) placement.restore(p.moved(offset)),
                ],
              ),
            );
          }
        } else if (_lasso case final lasso? when lasso.length > 2) {
          final polygon = [
            for (final p in lasso) ...[p.dx, p.dy],
          ];
          editor.selection = (
            songId: widget.songId,
            target: widget.target,
            page: widget.page,
            ids: {
              for (final p in _placed)
                if (insideLasso(p, polygon)) p.stroke.id,
            },
          );
        }
      case null:
        break;
    }
    _reset();
  }

  void _onCancel() => _reset();

  void _reset() {
    if (!mounted) return;
    setState(() {
      _drawing = null;
      _pressure = null;
      _gestureTool = null;
      _downAt = null;
      _lasso = null;
      _moveStart = null;
      _moveOffset = Offset.zero;
      _eraser.clear();
    });
  }

  void _erase(Offset p, {required bool partial}) => _eraser.erase(
    _placed,
    p,
    radius: _editor!.eraserRadius(widget.font),
    partial: partial,
  );

  void _commitErase(PagePlacement placement) {
    final (:before, :after) = _eraser.result(_placed, placement);
    unawaited(
      _editor!.commit(
        widget.songId,
        widget.target,
        before: before,
        after: after,
      ),
    );
  }

  // Text ------------------------------------------------------------------------

  /// Opens the text field for a tap at [p]: on the text there to edit it,
  /// otherwise for a new text whose first line is centred on [p].
  void _openText(Offset p) {
    final editor = _editor!;
    PlacedStroke? hit;
    for (final placed in _placed) {
      if (placed.stroke.tool == AnnotationTool.text &&
          placed.bounds.inflate(8).contains(p)) {
        hit = placed; // The last one is on top.
      }
    }
    final size = hit?.width ?? editor.textSize(widget.font);
    final at =
        hit?.points.first ??
        p - Offset(size * 0.1, annotationTextSize('X', size).height / 2);
    _textController.text = hit?.stroke.text ?? '';
    _textController.selection = TextSelection.collapsed(
      offset: _textController.text.length,
    );
    editor.selection = null;
    setState(() {
      _text = (at: at, editing: hit);
      _textLift = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _text != null) _textFocus.requestFocus();
    });
  }

  /// Stores the text being typed: a new text, the edited one, or, when it
  /// was emptied, erases it.
  void _commitText({bool rebuild = true}) {
    final open = _text;
    final editor = _editor;
    if (open == null || editor == null) return;
    _text = null;
    final text = _textController.text.trimRight();
    final placement = _placement(_width);
    final editing = open.editing;
    // From dispose the change is stored after the frame: it rebuilds the
    // other pages, which must not happen while the tree is locked.
    void commit({
      List<AnnotationStroke> before = const [],
      List<AnnotationStroke> after = const [],
    }) {
      void store() => editor.commit(
        widget.songId,
        widget.target,
        before: before,
        after: after,
      );
      rebuild ? store() : scheduleMicrotask(store);
    }

    if (editing == null) {
      if (text.trim().isNotEmpty) {
        commit(
          after: [
            placement.toStroke(
              id: _uuid.v4(),
              tool: AnnotationTool.text,
              color: editor.color,
              points: [open.at],
              lineWidth: editor.textSize(widget.font),
              text: text,
            ),
          ],
        );
      }
    } else if (text.trim().isEmpty) {
      commit(before: [editing.stroke]);
    } else if (text != editing.stroke.text) {
      commit(
        before: [editing.stroke],
        after: [placement.restore(editing, text: text)],
      );
    }
    _closeText(rebuild: rebuild);
  }

  void _closeText({bool rebuild = true}) {
    _text = null;
    if (_textFocus.hasFocus) _textFocus.unfocus();
    if (rebuild && mounted) setState(() {});
  }

  /// Enter stores the text, Shift+Enter starts a new line (the text field
  /// does that), Escape drops it.
  KeyEventResult _onTextKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (HardwareKeyboard.instance.isShiftPressed) {
        return KeyEventResult.ignored;
      }
      if (event is KeyDownEvent) _commitText();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (event is KeyDownEvent) _closeText();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Lifts the text field above the on-screen keyboard.
  void _scheduleTextLift() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _text == null) return;
      final box = _textFieldKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final media = MediaQuery.of(context);
      final visibleBottom = media.size.height - media.viewInsets.bottom - 8;
      final bottom =
          box.localToGlobal(Offset(0, box.size.height)).dy + _textLift;
      final lift = math.max(0.0, bottom - visibleBottom);
      if ((lift - _textLift).abs() > 0.5) setState(() => _textLift = lift);
    });
  }

  Widget _textField(BuildContext context, double width) {
    final open = _text!;
    final editor = _editor!;
    final editing = open.editing;
    _scheduleTextLift();
    return AnnotationTextField(
      at: open.at,
      width: width,
      lift: _textLift,
      size: editing?.width ?? editor.textSize(widget.font),
      color: annotationColor(
        editing?.stroke.color ?? editor.color,
        Theme.of(context).brightness,
      ),
      controller: _textController,
      focusNode: _textFocus,
      fieldKey: _textFieldKey,
      // A tap beside the field stores the text; on this page it does not
      // open a new field.
      onTapOutside: (e) {
        _textClosedBy = e.pointer;
        _commitText();
      },
      onDone: _commitText,
    );
  }

  Rect? _selectionBounds() => boundsOf([
    for (final p in _placed)
      if (_isSelected(p.stroke.id)) p,
  ]);

  /// A request of the toolbar for the selection on this page.
  void _onAction() {
    final action = _editor?.selectionActions.value;
    final ids = _selectedIds;
    if (action == null || ids.isEmpty || !mounted) return;
    final editor = _editor!;
    final selected = [
      for (final p in _placed)
        if (ids.contains(p.stroke.id)) p,
    ];
    if (selected.isEmpty) return;
    final placement = _placement(_width);
    final before = [for (final p in selected) p.stroke];
    switch (action) {
      case SelectionAction.delete:
        editor.selection = null;
        unawaited(editor.commit(widget.songId, widget.target, before: before));
      case SelectionAction.recolour:
        unawaited(
          editor.commit(
            widget.songId,
            widget.target,
            before: before,
            after: [
              for (final p in selected)
                placement.restore(p, color: editor.color),
            ],
          ),
        );
      case SelectionAction.larger || SelectionAction.smaller:
        final factor = action == SelectionAction.larger ? 1.25 : 0.8;
        final center = _selectionBounds()!.center;
        unawaited(
          editor.commit(
            widget.songId,
            widget.target,
            before: before,
            after: [
              for (final p in selected)
                placement.restore(
                  p,
                  points: scaleAround(p.points, center, factor),
                  lineWidth: p.width * factor,
                  pressure: p.stroke.pressure,
                ),
            ],
          ),
        );
    }
  }

  // Build ------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    _scheduleLines();
    final brightness = Theme.of(context).brightness;
    final show = widget.visible || _editing;
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        _placed = show && _width.isFinite && _width > 0
            ? _place(_width)
            : const [];
        final editedId = _text?.editing?.stroke.id;
        final shown = editedId == null
            ? _shown
            : [
                for (final p in _shown)
                  if (p.stroke.id != editedId) p,
              ];
        final selected = _selectedIds;
        final editing = _editing;
        final current = widget.layout;
        final others = !editing || current == null
            ? const <LayoutFingerprint>[]
            : [
                for (final s in widget.strokes)
                  if (s.layout case final l? when !current.matches(l)) l,
              ];
        final orphans = editing ? shown.where((p) => p.orphan).length : 0;
        final full = editing && (_editor!.full || widget.fill >= 1);
        final nearlyFull =
            editing && !full && widget.fill >= annotationWarnShare;
        final preview = _drawing;
        return Stack(
          children: [
            if (shown.any((p) => p.stroke.tool == AnnotationTool.highlighter))
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: AnnotationStrokesPainter(
                      shown,
                      brightness: brightness,
                      highlighters: true,
                      selected: selected,
                      offset: _moveOffset,
                    ),
                  ),
                ),
              ),
            KeyedSubtree(key: _childKey, child: widget.child),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: AnnotationStrokesPainter(
                    [
                      ...shown,
                      if (preview != null && preview.isNotEmpty)
                        _previewStroke(preview),
                    ],
                    brightness: brightness,
                    highlighters: false,
                    selected: selected,
                    offset: _moveOffset,
                    lasso: _lasso,
                    previewHighlighter:
                        preview != null &&
                            _gestureTool == DrawingTool.highlighter
                        ? _previewStroke(preview)
                        : null,
                  ),
                ),
              ),
            ),
            if (editing)
              Positioned.fill(
                child: RawGestureDetector(
                  behavior: HitTestBehavior.translucent,
                  gestures: {
                    AnnotationDrawRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          AnnotationDrawRecognizer
                        >(
                          () => AnnotationDrawRecognizer(debugOwner: this),
                          (r) => r
                            ..accepts = _accepts
                            ..onStart = _onStart
                            ..onMove = _onMove
                            ..onEnd = _onEnd
                            ..onCancel = _onCancel,
                        ),
                  },
                ),
              ),
            if (editing && _text != null) _textField(context, _width),
            if (others.isNotEmpty || orphans > 0 || full || nearlyFull)
              Positioned(
                top: 4,
                right: 4,
                child: AnnotationHints(
                  otherLayout: others.isEmpty
                      ? null
                      : others.every((l) => l.landscape && !current!.landscape)
                      ? AnnotationOtherLayout.landscape
                      : others.every((l) => !l.landscape && current!.landscape)
                      ? AnnotationOtherLayout.portrait
                      : AnnotationOtherLayout.other,
                  orphans: orphans,
                  fill: full
                      ? 1
                      : nearlyFull
                      ? widget.fill
                      : null,
                ),
              ),
          ],
        );
      },
    );
  }

  PlacedStroke _previewStroke(List<Offset> points) {
    final editor = _editor!;
    final tool = _gestureTool == DrawingTool.highlighter
        ? AnnotationTool.highlighter
        : AnnotationTool.pen;
    return PlacedStroke(
      stroke: AnnotationStroke(
        id: '',
        tool: tool,
        color: editor.color,
        width: 0,
        points: const [0, 0],
        pressure: _pressureSeen && tool == AnnotationTool.pen
            ? _pressure
            : null,
      ),
      points: points,
      width: editor.lineWidth(widget.font, tool: _gestureTool),
    );
  }
}
