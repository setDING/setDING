import 'dart:math' as math;

import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

import 'diagram_data.dart';

export 'diagram_data.dart';

/// A chord diagram for a fretted instrument or a keyboard.
class ChordDiagramView extends StatelessWidget {
  const ChordDiagramView({
    super.key,
    required this.data,
    required this.fontSize,
    required this.color,
    required this.accent,
    this.nameStyle,
  });

  final DiagramData data;
  final double fontSize;
  final Color color;
  final Color accent;
  final TextStyle? nameStyle;

  @override
  Widget build(BuildContext context) {
    final width = data.widthUnits * fontSize;
    final height = data.heightUnits * fontSize;
    return SizedBox(
      width: width,
      height: height,
      child: Column(
        children: [
          SizedBox(
            height: DiagramData.nameHeight * fontSize,
            child: Text(
              data.name,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: (nameStyle ?? const TextStyle()).copyWith(
                fontSize: fontSize * 0.8,
                fontWeight: FontWeight.w700,
                color: accent,
                height: 1.2,
              ),
            ),
          ),
          if (data.tones.isNotEmpty)
            SizedBox(
              height: DiagramData.tonesHeight * fontSize,
              // The width is an estimate: a wider line shrinks to fit.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topCenter,
                child: Text(
                  data.tonesText,
                  maxLines: 1,
                  softWrap: false,
                  style: (nameStyle ?? const TextStyle()).copyWith(
                    fontSize: fontSize * DiagramData.tonesFontSize,
                    fontWeight: FontWeight.w400,
                    color: color,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          if (data.shape case final shape?)
            Expanded(
              child: CustomPaint(
                size: Size.infinite,
                painter: data.fretless
                    ? _FingerboardPainter(
                        data,
                        fontSize,
                        color,
                        accent,
                        DefaultTextStyle.of(context).style.fontFamily,
                      )
                    : _StringPainter(
                        shape,
                        fontSize,
                        color,
                        accent,
                        // The base fret in the app's font, not the engine's.
                        DefaultTextStyle.of(context).style.fontFamily,
                      ),
              ),
            )
          else if (data.keys case final keys?)
            Expanded(
              child: CustomPaint(
                size: Size.infinite,
                painter: _KeyboardPainter(keys, color, accent),
              ),
            ),
        ],
      ),
    );
  }
}

class _StringPainter extends CustomPainter {
  _StringPainter(
    this.shape,
    this.fontSize,
    this.color,
    this.accent,
    this.fontFamily,
  );

  final ChordDefinition shape;
  final double fontSize;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final frets = shape.frets ?? const [];
    final strings = frets.length;
    if (strings == 0) return;
    final gap = DiagramData.stringGap * fontSize;
    final fretH = DiagramData.fretHeight * fontSize;
    final left = (size.width - (strings - 1) * gap) / 2;
    final top = 0.6 * fontSize;
    final line = Paint()
      ..color = color
      ..strokeWidth = math.max(1, fontSize * 0.05);
    final nut = Paint()
      ..color = color
      ..strokeWidth = math.max(2, fontSize * 0.16);

    // Strings and frets.
    for (var s = 0; s < strings; s++) {
      final x = left + s * gap;
      canvas.drawLine(Offset(x, top), Offset(x, top + 4 * fretH), line);
    }
    for (var f = 0; f <= DiagramData.frets; f++) {
      final y = top + f * fretH;
      canvas.drawLine(
        Offset(left, y),
        Offset(left + (strings - 1) * gap, y),
        f == 0 && shape.baseFret <= 1 ? nut : line,
      );
    }
    if (shape.baseFret > 1) {
      _text(
        canvas,
        '${shape.baseFret}',
        Offset(left - fontSize * 0.25, top + fretH * 0.5),
        fontSize * 0.5,
        color,
        alignRight: true,
      );
    }

    final dot = Paint()..color = accent;
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, fontSize * 0.06);
    final radius = gap * 0.36;
    for (var s = 0; s < strings; s++) {
      final x = left + s * gap;
      final f = frets[s];
      if (f == null) {
        final d = radius * 0.8;
        final y = top - fontSize * 0.32;
        canvas.drawLine(Offset(x - d, y - d), Offset(x + d, y + d), ring);
        canvas.drawLine(Offset(x - d, y + d), Offset(x + d, y - d), ring);
      } else if (f == 0) {
        canvas.drawCircle(Offset(x, top - fontSize * 0.32), radius * 0.8, ring);
      } else if (f <= DiagramData.frets) {
        canvas.drawCircle(Offset(x, top + (f - 0.5) * fretH), radius, dot);
      }
    }
  }

  final String? fontFamily;

  void _text(
    Canvas canvas,
    String text,
    Offset at,
    double size,
    Color color, {
    bool alignRight = false,
  }) => _paintText(
    canvas,
    text,
    at,
    size,
    color,
    fontFamily,
    align: alignRight ? 1 : 0,
  );

  @override
  bool shouldRepaint(_StringPainter old) =>
      old.shape != shape ||
      old.fontSize != fontSize ||
      old.color != color ||
      old.fontFamily != fontFamily;
}

/// Paints [text] vertically centred on [at]; [align] 0 starts it there, 0.5
/// centres it, 1 ends it there.
void _paintText(
  Canvas canvas,
  String text,
  Offset at,
  double size,
  Color color,
  String? fontFamily, {
  double align = 0,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(fontFamily: fontFamily, fontSize: size, color: color),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(
    canvas,
    Offset(at.dx - painter.width * align, at.dy - painter.height / 2),
  );
  painter.dispose();
}

/// The fingerboard of an instrument without frets (violin, #1499): the
/// strings from the nut, in first position with guide lines where the
/// fingers fall, a dot where a finger stops a string and the finger numbers
/// below. Strings that are not played are faint.
class _FingerboardPainter extends CustomPainter {
  _FingerboardPainter(
    this.data,
    this.fontSize,
    this.color,
    this.accent,
    this.fontFamily,
  );

  final DiagramData data;
  final double fontSize;
  final Color color;
  final Color accent;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = data.shape!;
    final frets = shape.frets ?? const [];
    final strings = frets.length;
    if (strings == 0) return;
    final gap = DiagramData.stringGap * fontSize;
    final length = DiagramData.frets * DiagramData.fretHeight * fontSize;
    final left = (size.width - (strings - 1) * gap) / 2;
    final right = left + (strings - 1) * gap;
    final top = 0.6 * fontSize;
    // The guide lines stay behind the strings, also those not played.
    final faint = color.withValues(alpha: 0.22);
    final unplayed = color.withValues(alpha: 0.5);
    final thin = math.max(1.0, fontSize * 0.05);

    // Guide lines of first position, behind the strings.
    if (data.firstPosition) {
      final guide = Paint()
        ..color = faint
        ..strokeWidth = thin;
      for (final semitones in DiagramData.fretlessGuides) {
        final y = top + length * semitones / DiagramData.fretlessSemitones;
        canvas.drawLine(
          Offset(left - gap * 0.2, y),
          Offset(right + gap * 0.2, y),
          guide,
        );
      }
      canvas.drawLine(
        Offset(left, top),
        Offset(right, top),
        Paint()
          ..color = color
          ..strokeWidth = math.max(2, fontSize * 0.16),
      );
    } else {
      _paintText(
        canvas,
        '${shape.baseFret}',
        Offset(
          left - fontSize * 0.25,
          top + DiagramData.fretHeight * fontSize / 2,
        ),
        fontSize * 0.5,
        color,
        fontFamily,
        align: 1,
      );
    }

    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, fontSize * 0.06);
    final dot = Paint()..color = accent;
    final radius = gap * 0.32;
    final fingers = data.fingers;
    for (var s = 0; s < strings; s++) {
      final x = left + s * gap;
      final f = frets[s];
      canvas.drawLine(
        Offset(x, top),
        Offset(x, top + length),
        Paint()
          ..color = f == null ? unplayed : color
          ..strokeWidth = f == null ? thin : thin * 1.6,
      );
      if (f == null) continue;
      if (f == 0) {
        canvas.drawCircle(Offset(x, top - fontSize * 0.32), radius * 0.8, ring);
        continue;
      }
      final stop = data.fretlessStop(f);
      if (stop > 1) continue;
      canvas.drawCircle(Offset(x, top + length * stop), radius, dot);
      final finger = s < fingers.length ? fingers[s] : null;
      if (finger != null) {
        _paintText(
          canvas,
          '$finger',
          Offset(
            x,
            top + length + (0.2 + DiagramData.fingerRowHeight / 2) * fontSize,
          ),
          fontSize * 0.5,
          color,
          fontFamily,
          align: 0.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FingerboardPainter old) =>
      old.data != data ||
      old.fontSize != fontSize ||
      old.color != color ||
      old.accent != accent ||
      old.fontFamily != fontFamily;
}

class _KeyboardPainter extends CustomPainter {
  _KeyboardPainter(this.notes, this.color, this.accent);

  final List<int> notes;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final whites = whiteKeys(notes);
    final keyWidth = size.width / whites.length;
    final height = size.height * 0.9;
    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final pressed = Paint()..color = accent;
    final black = Paint()..color = color;
    for (var i = 0; i < whites.length; i++) {
      final rect = Rect.fromLTWH(i * keyWidth, 0, keyWidth, height);
      if (notes.contains(whites[i])) canvas.drawRect(rect, pressed);
      canvas.drawRect(rect, outline);
    }
    for (var i = 0; i < whites.length; i++) {
      final next = whites[i] + 1;
      if (!isBlackKey(next)) continue;
      final rect = Rect.fromLTWH(
        (i + 1) * keyWidth - keyWidth * 0.3,
        0,
        keyWidth * 0.6,
        height * 0.6,
      );
      canvas.drawRect(rect, notes.contains(next) ? pressed : black);
    }
  }

  @override
  bool shouldRepaint(_KeyboardPainter old) =>
      old.notes != notes || old.color != color;
}
