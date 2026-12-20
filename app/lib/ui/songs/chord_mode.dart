import 'package:chordpro/chordpro.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../render/song_view.dart';
import '../widgets/dialogs.dart';
import '../widgets/sequence_dialog.dart' show sequenceDragDelay;

/// The chord mode of the editor's preview (#1865): what is selected in the
/// source shown, and what taps and drags do.
class ChordMode {
  const ChordMode({
    required this.source,
    required this.spot,
    required this.onSelect,
    required this.onMove,
  });

  /// The text the preview shows.
  final String source;

  /// The selected chord, or the syllable to set one above.
  final ChordSpot? spot;

  /// A syllable or chord was tapped, or a place without (null).
  final ValueChanged<ChordSpot?> onSelect;

  /// A chord was dragged to another syllable.
  final void Function(ChordSpot from, ChordSpot to) onMove;
}

/// The rendered song [child] in chord mode: a tap selects a syllable, a
/// gap between words or a chord; a chord is dragged to another place, with the mouse at once,
/// with a finger after a short press, so that the song still scrolls.
class ChordModeLayer extends StatefulWidget {
  const ChordModeLayer({
    super.key,
    required this.mode,
    required this.bodyKey,
    required this.child,
  });

  final ChordMode mode;

  /// The key of the [SongBody] in [child].
  final GlobalKey bodyKey;
  final Widget child;

  @override
  State<ChordModeLayer> createState() => _ChordModeLayerState();
}

class _ChordModeLayerState extends State<ChordModeLayer> {
  /// The dragged chord, where it would go, and the pointer.
  ChordSpot? _dragged;
  ChordSpot? _target;
  Offset _pointer = Offset.zero;

  /// Taps this far above or below a line still mean it.
  static const _reach = 16.0;

  /// A gap between two words is narrow: so far before it, on the end of the
  /// word, still means it. The start of the next word does not, as most
  /// chords go there.
  static const _gapReach = 8.0;

  ChordSpot? _spotAt(Offset global, {bool drop = false}) {
    final (spot, :tight) = _spotExactlyAt(global, drop: drop);
    if (spot == null || tight) return spot;
    final (near, tight: _) = _spotExactlyAt(
      global.translate(_gapReach, 0),
      drop: drop,
    );
    if (near != null && !near.hasChord && near.isGapIn(widget.mode.source)) {
      return near;
    }
    return spot;
  }

  /// The spot at [global] itself. [tight]: on a chord or a very short word,
  /// which the gaps beside it must not swallow.
  (ChordSpot?, {bool tight}) _spotExactlyAt(
    Offset global, {
    required bool drop,
  }) {
    final body = widget.bodyKey.currentContext?.findRenderObject();
    if (body is! RenderBox || !body.hasSize) return (null, tight: false);
    final place = songPlaceAt(
      body,
      body.globalToLocal(global),
      reach: drop ? double.infinity : _reach,
    );
    if (place == null) return (null, tight: false);
    final spot = chordSpotAt(
      widget.mode.source,
      place.line,
      place.textIndex,
      onChord: place.onChord,
      nth: place.nth,
    );
    var tight = place.onChord;
    if (spot != null && !spot.isGapIn(widget.mode.source)) {
      final (:start, :end, line: _, nth: _) = chordSpotText(
        widget.mode.source,
        spot,
      );
      tight |= end - start < 2;
    }
    return (spot, tight: tight);
  }

  void _start(Offset global) {
    final spot = _spotAt(global);
    if (spot == null || !spot.hasChord) return;
    widget.mode.onSelect(spot);
    setState(() {
      _dragged = spot;
      _target = null;
      _pointer = global;
    });
  }

  void _move(Offset global) {
    if (_dragged == null) return;
    setState(() {
      _pointer = global;
      _target = _spotAt(global, drop: true) ?? _target;
    });
  }

  void _end() {
    final from = _dragged;
    final to = _target;
    _cancel();
    if (from != null && to != null && from != to) widget.mode.onMove(from, to);
  }

  void _cancel() {
    if (_dragged == null) return;
    setState(() => _dragged = _target = null);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ChordMode(:source, :spot) = widget.mode;
    final box = context.findRenderObject();
    final name = _dragged?.nameIn(source);
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              TapGestureRecognizer.new,
              (tap) =>
                  tap.onTapUp = (details) =>
                      widget.mode.onSelect(_spotAt(details.globalPosition)),
            ),
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(
                duration: sequenceDragDelay,
                supportedDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.stylus,
                  PointerDeviceKind.invertedStylus,
                  PointerDeviceKind.unknown,
                },
              ),
              (press) => press
                ..onLongPressStart = ((d) => _start(d.globalPosition))
                ..onLongPressMoveUpdate = ((d) => _move(d.globalPosition))
                ..onLongPressEnd = ((_) => _end())
                ..onLongPressCancel = _cancel,
            ),
        PanGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
              () => PanGestureRecognizer(
                supportedDevices: {PointerDeviceKind.mouse},
              )..dragStartBehavior = DragStartBehavior.down,
              (pan) => pan
                ..onStart = ((d) => _start(d.globalPosition))
                ..onUpdate = ((d) => _move(d.globalPosition))
                ..onEnd = ((_) => _end())
                ..onCancel = _cancel,
            ),
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            painter: _SpotPainter(
              bodyKey: widget.bodyKey,
              source: source,
              selected: spot,
              target: _target,
              selectedColor: scheme.primaryContainer,
              targetColor: scheme.tertiaryContainer,
            ),
            child: widget.child,
          ),
          // The chord under the finger, above it so that it can be read.
          if (name != null && box is RenderBox)
            Positioned(
              left: box.globalToLocal(_pointer).dx - 20,
              top: box.globalToLocal(_pointer).dy - 56,
              child: IgnorePointer(
                child: Material(
                  key: const ValueKey('chord-drag'),
                  elevation: 4,
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Text(
                      name,
                      style: TextStyle(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Marks the selected chord or syllable and the place a dragged chord goes
/// to, behind the song. It reads the positions when it paints, so it is
/// right after every resize.
class _SpotPainter extends CustomPainter {
  _SpotPainter({
    required this.bodyKey,
    required this.source,
    required this.selected,
    required this.target,
    required this.selectedColor,
    required this.targetColor,
  });

  final GlobalKey bodyKey;
  final String source;
  final ChordSpot? selected;
  final ChordSpot? target;
  final Color selectedColor;
  final Color targetColor;

  void _mark(Canvas canvas, RenderBox body, ChordSpot spot, Color color) {
    if (spot.end > source.length) return;
    final place = chordSpotText(source, spot);
    for (final rect in songPlaceRects(
      body,
      line: place.line,
      start: place.start,
      end: place.end,
      chord: spot.hasChord,
      nth: place.nth,
    )) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(3), const Radius.circular(4)),
        Paint()..color = color,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final body = bodyKey.currentContext?.findRenderObject();
    if (body is! RenderBox || !body.hasSize) return;
    if (selected case final spot?) _mark(canvas, body, spot, selectedColor);
    if (target case final spot?) _mark(canvas, body, spot, targetColor);
  }

  @override
  bool shouldRepaint(_SpotPainter old) => true;
}

/// The bar below the preview in chord mode: the chords of the song by use,
/// then those of its key, and what can be done with the selected chord.
class ChordBar extends StatelessWidget {
  const ChordBar({
    super.key,
    required this.source,
    required this.spot,
    required this.notation,
    required this.onSet,
    required this.onRemove,
    required this.onNudge,
    required this.onDone,
  });

  final String source;
  final ChordSpot? spot;
  final ChordNotation notation;

  /// A chord was chosen, in international notation.
  final ValueChanged<String> onSet;
  final VoidCallback onRemove;

  /// Moves the chord to the next syllable.
  final void Function({required bool right}) onNudge;
  final VoidCallback onDone;

  /// Room for about two rows of chords; more scroll.
  static const _chordsHeight = 112.0;

  Future<void> _other(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final german = notation == ChordNotation.german;
    Chord? parse(String text) =>
        Chord.tryParse(text.trim(), germanInput: german);
    final text = await askText(
      context,
      title: l10n.chordModeOther,
      label: l10n.editorChordButton,
      hint: 'F#m7/C#',
      validate: (text) => parse(text) == null ? l10n.chordModeInvalid : null,
    );
    final chord = text == null ? null : parse(text);
    if (chord != null) onSet(chord.format(ChordNotation.international));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final spot = this.spot;
    final current = spot?.nameIn(source);
    final hasChord = spot?.hasChord ?? false;
    Widget action(String key, IconData icon, String tip, VoidCallback run) =>
        IconButton(
          key: ValueKey(key),
          tooltip: tip,
          icon: Icon(icon),
          onPressed: hasChord ? run : null,
        );
    return Material(
      key: const ValueKey('chord-bar'),
      color: scheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    spot == null
                        ? l10n.chordModeHint
                        : hasChord
                        ? l10n.chordModeChange
                        : l10n.chordModeSet,
                  ),
                ),
                action(
                  'chord-left',
                  Icons.chevron_left,
                  l10n.moveChordLeft,
                  () => onNudge(right: false),
                ),
                action(
                  'chord-right',
                  Icons.chevron_right,
                  l10n.moveChordRight,
                  () => onNudge(right: true),
                ),
                action(
                  'chord-remove',
                  Icons.delete_outline,
                  l10n.chordModeRemove,
                  onRemove,
                ),
                IconButton(
                  key: const ValueKey('chord-done'),
                  tooltip: l10n.chordModeDone,
                  icon: const Icon(Icons.close),
                  onPressed: onDone,
                ),
              ],
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: _chordsHeight),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final name in chordsByUse(source))
                      ChoiceChip(
                        key: ValueKey('chord-$name'),
                        showCheckmark: false,
                        label: Text(
                          Chord.tryParse(name)?.format(notation) ?? name,
                        ),
                        selected: name == current,
                        onSelected: spot == null ? null : (_) => onSet(name),
                      ),
                    ActionChip(
                      key: const ValueKey('chord-other'),
                      avatar: const Icon(Icons.keyboard_outlined, size: 18),
                      label: Text(l10n.chordModeOther),
                      onPressed: spot == null ? null : () => _other(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
