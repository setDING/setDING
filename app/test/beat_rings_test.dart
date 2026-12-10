import 'package:chordpro/chordpro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/live/live_beat.dart';

/// Which rings a beat dot gets and which one lights on each subdivision
/// step (#1744).
void main() {
  int steps(String time, Subdivision s, {String? grouping}) =>
      Meter.tryParse(time, grouping: grouping)!.stepsPerBeat(s);

  test('rings per meter and subdivision', () {
    expect(BeatDots.ringsFor(steps('4/4', Subdivision.off)), 0);
    expect(BeatDots.ringsFor(steps('4/4', Subdivision.eighths)), 1);
    expect(BeatDots.ringsFor(steps('4/4', Subdivision.triplets)), 1);
    expect(BeatDots.ringsFor(steps('4/4', Subdivision.sixteenths)), 2);
    // Compound: eighths are three per beat, sixteenths six.
    expect(BeatDots.ringsFor(steps('6/8', Subdivision.eighths)), 1);
    expect(BeatDots.ringsFor(steps('6/8', Subdivision.sixteenths)), 2);
    // Odd meters: the beats already are eighths.
    expect(
      BeatDots.ringsFor(steps('7/8', Subdivision.eighths, grouping: '2+2+3')),
      0,
    );
    expect(
      BeatDots.ringsFor(
        steps('7/8', Subdivision.sixteenths, grouping: '2+2+3'),
      ),
      1,
    );
  });

  test('the ring of each step', () {
    // Eighths and triplets: the one ring on every subdivision.
    expect([for (var s = 0; s < 2; s++) BeatDots.ringOf(s, 2)], [0, 1]);
    expect([for (var s = 0; s < 3; s++) BeatDots.ringOf(s, 3)], [0, 1, 1]);
    // Sixteenths: 1 e + a – inside the "and", outside "e" and "a".
    expect([for (var s = 0; s < 4; s++) BeatDots.ringOf(s, 4)], [0, 2, 1, 2]);
    // 6/8 sixteenths: inside the eighths, outside the sixteenths between.
    expect(
      [for (var s = 0; s < 6; s++) BeatDots.ringOf(s, 6)],
      [0, 2, 1, 2, 1, 2],
    );
    expect(BeatDots.ringOf(-1, 4), 0);
  });

  test('the rings take room like the small dots', () {
    final meter = Meter.common;
    final plain = BeatDots.widthFactor(meter);
    final rings = BeatDots.widthFactor(
      meter,
      steps: 4,
      style: BeatSubdivisionStyle.rings,
    );
    expect(rings, greaterThan(plain));
    expect(
      BeatDots.widthFactor(meter, style: BeatSubdivisionStyle.rings),
      plain,
    );
  });
}
