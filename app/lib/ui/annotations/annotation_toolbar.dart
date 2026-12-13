import 'package:material_ui/material_ui.dart';

import '../../data/annotation.dart';
import '../../l10n/generated/app_localizations.dart';
import 'annotation_editor.dart';
import 'annotation_paint.dart';
import '../widgets/menu_action.dart';

/// Touch target of the toolbar's buttons: larger than Material's 48 dp, so
/// they are easy to hit on a tablet on stage.
const annotationToolbarButtonSize = 56.0;
const _iconSize = 32.0;

/// The tools of drawing mode in live mode (ADR-0032): pen, highlighter,
/// text, erasers, lasso and stamps, colour and size, the selection's actions,
/// "whole page" while zoomed, undo/redo and "done".
class AnnotationToolbar extends StatelessWidget {
  const AnnotationToolbar({
    super.key,
    required this.editor,
    required this.onDone,
    this.onDeleteAll,
  });

  final AnnotationEditor editor;
  final VoidCallback onDone;

  /// Deletes all annotations of the current song; null without a song.
  final VoidCallback? onDeleteAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([editor, editor.zoom]),
      builder: (context, _) {
        Widget tool(DrawingTool t, Widget icon, String tooltip) => IconButton(
          key: Key('annotation-tool-${t.name}'),
          tooltip: tooltip,
          isSelected: editor.tool == t,
          icon: icon,
          onPressed: () => editor.tool = t,
        );
        final selection = editor.selection != null;
        return Material(
          key: const Key('annotation-toolbar'),
          color: theme.colorScheme.surfaceContainerHigh,
          child: IconButtonTheme(
            data: IconButtonThemeData(
              style: IconButton.styleFrom(
                iconSize: _iconSize,
                minimumSize: const Size.square(annotationToolbarButtonSize),
                padding: const EdgeInsets.all(12),
                visualDensity: VisualDensity.standard,
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  tool(
                    DrawingTool.pen,
                    const Icon(Icons.edit),
                    l10n.annotationPen,
                  ),
                  tool(
                    DrawingTool.highlighter,
                    const Icon(Icons.border_color),
                    l10n.annotationHighlighter,
                  ),
                  tool(
                    DrawingTool.text,
                    const Icon(Icons.text_fields),
                    l10n.annotationText,
                  ),
                  tool(
                    DrawingTool.eraser,
                    const EraserIcon(),
                    l10n.annotationEraser,
                  ),
                  tool(
                    DrawingTool.partialEraser,
                    const EraserIcon(partial: true),
                    l10n.annotationPartialEraser,
                  ),
                  tool(
                    DrawingTool.lasso,
                    const Icon(Icons.highlight_alt),
                    l10n.annotationLasso,
                  ),
                  _StampPicker(editor: editor),
                  const _Divider(),
                  _ColorPicker(editor: editor),
                  _SizePicker(editor: editor),
                  if (selection) ...[
                    const _Divider(),
                    IconButton(
                      key: const Key('annotation-selection-smaller'),
                      tooltip: l10n.annotationSmaller,
                      icon: const Icon(Icons.zoom_out),
                      onPressed: () => editor.act(SelectionAction.smaller),
                    ),
                    IconButton(
                      key: const Key('annotation-selection-larger'),
                      tooltip: l10n.annotationLarger,
                      icon: const Icon(Icons.zoom_in),
                      onPressed: () => editor.act(SelectionAction.larger),
                    ),
                    IconButton(
                      key: const Key('annotation-selection-delete'),
                      tooltip: l10n.annotationDeleteSelection,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => editor.act(SelectionAction.delete),
                    ),
                  ],
                  const _Divider(),
                  // Back to the whole page after zooming in (#1790).
                  if (editor.zoom.zoomed)
                    IconButton(
                      key: const Key('annotation-zoom-reset'),
                      tooltip: l10n.annotationZoomReset,
                      icon: const Icon(Icons.zoom_out_map),
                      onPressed: editor.zoom.reset,
                    ),
                  IconButton(
                    key: const Key('annotation-undo'),
                    tooltip: l10n.annotationUndo,
                    icon: const Icon(Icons.undo),
                    onPressed: editor.canUndo ? editor.undo : null,
                  ),
                  IconButton(
                    key: const Key('annotation-redo'),
                    tooltip: l10n.annotationRedo,
                    icon: const Icon(Icons.redo),
                    onPressed: editor.canRedo ? editor.redo : null,
                  ),
                  PopupMenuButton<String>(
                    key: const Key('annotation-more'),
                    tooltip: l10n.annotationMore,
                    iconSize: _iconSize,
                    itemBuilder: (context) => [
                      CheckedPopupMenuItem(
                        key: const Key('annotation-finger'),
                        value: 'finger',
                        checked: editor.fingerDraws,
                        child: Text(l10n.annotationDrawWithFinger),
                      ),
                      if (onDeleteAll != null) ...[
                        const PopupMenuDivider(),
                        MenuAction(
                          key: const Key('annotation-delete-all'),
                          value: 'delete-all',
                          icon: Icons.delete_sweep_outlined,
                          label: l10n.annotationsDeleteAll,
                          destructive: true,
                        ),
                      ],
                    ],
                    onSelected: (value) => switch (value) {
                      'finger' => editor.fingerDraws = !editor.fingerDraws,
                      'delete-all' => onDeleteAll?.call(),
                      _ => null,
                    },
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    key: const Key('annotation-done'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, annotationToolbarButtonSize),
                      iconSize: 28,
                      textStyle: theme.textTheme.titleMedium,
                      visualDensity: VisualDensity.standard,
                    ),
                    onPressed: onDone,
                    icon: const Icon(Icons.check),
                    label: Text(l10n.annotationDone),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// An eraser above a line, drawn in the [IconTheme]'s colour and size:
/// Material Icons has no eraser glyph. The whole-stroke eraser stands above
/// an intact squiggle (it removes what it touches as a whole); the partial
/// eraser ([partial]) above a straight line with a gap under its tip.
class EraserIcon extends StatelessWidget {
  const EraserIcon({super.key, this.partial = false});

  final bool partial;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = theme.size ?? 24;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _EraserPainter(
          partial: partial,
          color: theme.color ?? Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _EraserPainter extends CustomPainter {
  _EraserPainter({required this.partial, required this.color});

  final bool partial;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 24 × 24 grid like the Material icons.
    final scale = size.width / 24;
    canvas.scale(scale);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    // The eraser, tilted by 45°: a filled rubber tip at the lower left and
    // an outlined sleeve.
    canvas.save();
    canvas.translate(14, 9);
    canvas.rotate(-0.785398); // -45°
    const body = Rect.fromLTRB(-8.5, -4, 8.5, 4);
    final rubber = RRect.fromRectAndCorners(
      Rect.fromLTRB(body.left, body.top, -2.5, body.bottom),
      topLeft: const Radius.circular(1.5),
      bottomLeft: const Radius.circular(1.5),
    );
    canvas.drawRRect(rubber, fill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(1.5)),
      line,
    );
    canvas.restore();

    if (partial) {
      // A straight line, interrupted where the tip has rubbed it out.
      canvas.drawLine(const Offset(2, 21), const Offset(5, 21), line);
      canvas.drawLine(const Offset(13, 21), const Offset(22, 21), line);
    } else {
      // An intact squiggle: the stroke that is removed as a whole.
      final squiggle = Path()
        ..moveTo(2, 21)
        ..cubicTo(6, 18, 8, 18, 11, 21)
        ..cubicTo(14, 24, 17, 24, 22, 20);
      canvas.drawPath(squiggle, line);
    }
  }

  @override
  bool shouldRepaint(_EraserPainter old) =>
      old.partial != partial || old.color != color;
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 40, child: VerticalDivider(width: 16));
}

/// A palette entry as a filled circle; [selected] gets a thick ring.
class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.index, this.selected = false});

  final int index;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: annotationToolbarButtonSize - 24,
      height: annotationToolbarButtonSize - 24,
      decoration: BoxDecoration(
        color: annotationColor(index, theme.brightness),
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: selected ? 3 : 1,
        ),
      ),
    );
  }
}

/// The line width [size] (0 … 2) as a dot of growing diameter.
class _SizeDot extends StatelessWidget {
  const _SizeDot({required this.size});

  final int size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _iconSize,
    child: Center(
      child: Container(
        width: 8.0 + size * 8,
        height: 8.0 + size * 8,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface,
          shape: BoxShape.circle,
        ),
      ),
    ),
  );
}

const _dropUpPadding = EdgeInsets.symmetric(vertical: 4);

/// Shifts a menu of [items] rows so that it opens above its button in the
/// toolbar at the bottom (a drop-up) and leaves the button visible.
Offset _dropUpOffset(int items) =>
    Offset(0, -(items * annotationToolbarButtonSize + _dropUpPadding.vertical));

/// A drop-up of the palette (issue #1412): the button shows the current
/// colour, the menu opens a narrow column of all colours above it, so the
/// toolbar stays calm however many colours there are.
class _ColorPicker extends StatelessWidget {
  const _ColorPicker({required this.editor});

  final AnnotationEditor editor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<int>(
      key: const Key('annotation-color'),
      tooltip: l10n.annotationColorPicker,
      iconSize: _iconSize,
      icon: _ColorDot(index: editor.color),
      menuPadding: _dropUpPadding,
      offset: _dropUpOffset(_colorRows),
      constraints: const BoxConstraints(
        minWidth: _colorColumns * annotationToolbarButtonSize + 8,
        maxWidth: _colorColumns * annotationToolbarButtonSize + 8,
      ),
      onSelected: (i) => editor.color = i,
      itemBuilder: (context) => [_ColorGrid(selected: editor.color)],
    );
  }
}

/// The palette's columns in the drop-up: a block of at most three rows, so
/// the menu fits above the toolbar on a phone in landscape (#1412).
const _colorColumns = 3;
const _colorRows = (annotationColorCount + _colorColumns - 1) ~/ _colorColumns;

/// The colours of the drop-up as a grid; a tap returns the index.
class _ColorGrid extends PopupMenuEntry<int> {
  const _ColorGrid({required this.selected});

  final int selected;

  @override
  double get height => _colorRows * annotationToolbarButtonSize;

  @override
  bool represents(int? value) => value == selected;

  @override
  State<_ColorGrid> createState() => _ColorGridState();
}

class _ColorGridState extends State<_ColorGrid> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Wrap(
        children: [
          for (var i = 0; i < annotationColorCount; i++)
            Semantics(
              button: true,
              label: l10n.annotationColor(i + 1),
              selected: widget.selected == i,
              child: InkResponse(
                key: Key('annotation-color-$i'),
                onTap: () => Navigator.pop(context, i),
                radius: annotationToolbarButtonSize / 2,
                child: SizedBox.square(
                  dimension: annotationToolbarButtonSize,
                  child: Center(
                    child: _ColorDot(index: i, selected: widget.selected == i),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A drop-up of the three line widths (issue #1412), so a width is picked
/// with one tap instead of clicking through them.
class _SizePicker extends StatelessWidget {
  const _SizePicker({required this.editor});

  final AnnotationEditor editor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final names = [
      l10n.annotationSizeFine,
      l10n.annotationSizeMedium,
      l10n.annotationSizeBold,
    ];
    return PopupMenuButton<int>(
      key: const Key('annotation-size'),
      tooltip: l10n.annotationSize,
      iconSize: _iconSize,
      icon: _SizeDot(size: editor.size),
      menuPadding: _dropUpPadding,
      offset: _dropUpOffset(3),
      onSelected: (i) => editor.size = i,
      itemBuilder: (context) => [
        for (var i = 0; i < 3; i++)
          PopupMenuItem(
            key: Key('annotation-size-$i'),
            value: i,
            height: annotationToolbarButtonSize,
            child: Row(
              children: [
                _SizeDot(size: i),
                const SizedBox(width: 12),
                Text(
                  names[i],
                  style: editor.size == i
                      ? TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        )
                      : null,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Picks a stamp (and the stamp tool) from the three groups.
class _StampPicker extends StatelessWidget {
  const _StampPicker({required this.editor});

  final AnnotationEditor editor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface;
    Widget preview(AnnotationStamp stamp, {double size = 28}) =>
        SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: _StampPreview(stamp, color)),
        );
    PopupMenuEntry<AnnotationStamp> header(String text) => PopupMenuItem(
      enabled: false,
      height: 32,
      child: Text(text, style: theme.textTheme.labelMedium),
    );
    PopupMenuEntry<AnnotationStamp> item(AnnotationStamp s) => PopupMenuItem(
      key: Key('annotation-stamp-${s.name}'),
      value: s,
      child: Row(
        children: [
          preview(s),
          const SizedBox(width: 12),
          Text(stampName(l10n, s)),
        ],
      ),
    );
    return PopupMenuButton<AnnotationStamp>(
      key: const Key('annotation-tool-stamp'),
      tooltip: l10n.annotationStamps,
      iconSize: _iconSize,
      icon: editor.tool == DrawingTool.stamp
          ? preview(editor.stamp, size: _iconSize)
          : const Icon(Icons.approval),
      style: IconButton.styleFrom(
        backgroundColor: editor.tool == DrawingTool.stamp
            ? theme.colorScheme.secondaryContainer
            : null,
      ),
      onSelected: (s) => editor.stamp = s,
      itemBuilder: (context) => [
        header(l10n.annotationStampsMusic),
        for (final s in _music) item(s),
        const PopupMenuDivider(),
        header(l10n.annotationStampsRepeats),
        for (final s in _repeats) item(s),
        const PopupMenuDivider(),
        header(l10n.annotationStampsCues),
        for (final s in _cues) item(s),
      ],
    );
  }
}

const _music = [
  AnnotationStamp.fermata,
  AnnotationStamp.breath,
  AnnotationStamp.crescendo,
  AnnotationStamp.decrescendo,
  AnnotationStamp.ritardando,
  AnnotationStamp.accent,
];
const _repeats = [
  AnnotationStamp.repeat2,
  AnnotationStamp.repeat3,
  AnnotationStamp.repeat4,
  AnnotationStamp.repeatStart,
  AnnotationStamp.repeatEnd,
  AnnotationStamp.coda,
  AnnotationStamp.segno,
];
const _cues = [
  AnnotationStamp.glasses,
  AnnotationStamp.stop,
  AnnotationStamp.eye,
  AnnotationStamp.exclamation,
  AnnotationStamp.star,
];

/// The localized name of [stamp].
String stampName(AppLocalizations l10n, AnnotationStamp stamp) =>
    switch (stamp) {
      AnnotationStamp.fermata => l10n.stampFermata,
      AnnotationStamp.breath => l10n.stampBreath,
      AnnotationStamp.crescendo => l10n.stampCrescendo,
      AnnotationStamp.decrescendo => l10n.stampDecrescendo,
      AnnotationStamp.ritardando => l10n.stampRitardando,
      AnnotationStamp.accent => l10n.stampAccent,
      AnnotationStamp.repeat2 => l10n.stampRepeat(2),
      AnnotationStamp.repeat3 => l10n.stampRepeat(3),
      AnnotationStamp.repeat4 => l10n.stampRepeat(4),
      AnnotationStamp.repeatStart => l10n.stampRepeatStart,
      AnnotationStamp.repeatEnd => l10n.stampRepeatEnd,
      AnnotationStamp.coda => l10n.stampCoda,
      AnnotationStamp.segno => l10n.stampSegno,
      AnnotationStamp.glasses => l10n.stampGlasses,
      AnnotationStamp.stop => l10n.stampStop,
      AnnotationStamp.eye => l10n.stampEye,
      AnnotationStamp.exclamation => l10n.stampExclamation,
      AnnotationStamp.star => l10n.stampStar,
    };

class _StampPreview extends CustomPainter {
  _StampPreview(this.stamp, this.color);

  final AnnotationStamp stamp;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      paintStamp(canvas, stamp, size.center(Offset.zero), size.width, color);

  @override
  bool shouldRepaint(_StampPreview old) =>
      old.stamp != stamp || old.color != color;
}
