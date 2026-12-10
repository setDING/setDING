import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_beat.dart';

/// The arc of the bouncing ball (#1746).
void main() {
  BeatBallPainter painter({int? beat, double phase = 0, int steps = 2}) =>
      BeatBallPainter(
        centres: const [10, 50, 90],
        diameters: const [20, 20, 20],
        top: 40,
        rowHeight: 20,
        ballRadius: 4,
        beat: beat,
        phase: phase,
        steps: steps,
        ballColor: const Color(0xFF000001),
        markColor: const Color(0xFF000002),
        litMarkColor: const Color(0xFF000003),
      );

  test('lands on top of the dot', () {
    expect(painter().landing(1), const Offset(50, 36));
    expect(painter(beat: 1).ball, const Offset(50, 36));
  });

  test('the top of the arc halfway, on the "and"', () {
    expect(painter(beat: 0, phase: 0.5).ball, const Offset(30, 4));
  });

  test('from the last beat back to the first', () {
    final p = painter(beat: 2, phase: 1);
    expect(p.ball, p.landing(0));
  });

  test('stands on the first dot while the beat stands', () {
    expect(painter().ball, painter().landing(0));
    expect(painter().litMarks, 0);
  });

  test('marks lit once passed', () {
    expect(painter(beat: 0, phase: 0.1, steps: 4).litMarks, 0);
    expect(painter(beat: 0, phase: 0.3, steps: 4).litMarks, 1);
    expect(painter(beat: 0, phase: 0.8, steps: 4).litMarks, 3);
    expect(painter(beat: 0, phase: 0.8).litMarks, 1);
    expect(painter(beat: 0, phase: 0.8, steps: 1).litMarks, 0);
  });

  test('repaints when the ball moves', () {
    expect(painter(beat: 0).shouldRepaint(painter(beat: 0)), isFalse);
    expect(
      painter(beat: 0, phase: 0.2).shouldRepaint(painter(beat: 0)),
      isTrue,
    );
  });
}
