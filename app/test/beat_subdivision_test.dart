import 'package:chordpro/chordpro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/audio/beat_timeline.dart';
import 'package:setding/audio/click_sound.dart';

/// The subdivisions of the beat display fall exactly where the click plays
/// them (#1743): the shown step changes at each subdivision click and stays
/// until the next one, in simple, compound and odd meters.
void main() {
  final meters = <String, Meter>{
    '4/4': Meter.tryParse('4/4')!,
    '2/2': Meter.tryParse('2/2')!,
    '3/4': Meter.tryParse('3/4')!,
    '6/8': Meter.tryParse('6/8')!,
    '12/8': Meter.tryParse('12/8')!,
    '7/8 2+2+3': Meter.tryParse('7/8', grouping: '2+2+3')!,
    '5/8': Meter.tryParse('5/8')!,
  };
  const bpm = 97; // not a round number of samples per beat

  for (final MapEntry(key: name, value: meter) in meters.entries) {
    for (final subdivision in Subdivision.values) {
      test('$name, ${subdivision.name}: steps match the click', () {
        final steps = meter.stepsPerBeat(subdivision);
        final hits = clickHits(meter, bpm, subdivision: subdivision);
        expect(hits, hasLength(meter.beatsPerBar * steps));
        final timeline = BeatTimeline(
          meter: meter,
          bpm: bpm,
          start: Duration.zero,
        );
        Duration at(int samples) =>
            Duration(microseconds: samples * 1000000 ~/ clickSampleRate);
        final bar = barSamples(meter, bpm);
        for (final (i, hit) in hits.indexed) {
          final next = i + 1 < hits.length ? hits[i + 1].offset : bar;
          // Just after this click and just before the next one.
          for (final samples in [hit.offset + 2, next - 2]) {
            final p = timeline.positionAt(at(samples))!;
            expect(p.beat, i ~/ steps, reason: 'click $i at $samples');
            expect(p.stepOf(steps), i % steps, reason: 'click $i at $samples');
            // The click's level says the same: a subdivision or a beat.
            expect(hit.level == ClickLevel.subdivision, p.stepOf(steps) > 0);
          }
        }
      });
    }
  }

  test('one step per beat is always step 0', () {
    final p = BeatTimeline(
      meter: Meter.common,
      bpm: 120,
      start: Duration.zero,
    ).positionAt(const Duration(milliseconds: 499))!;
    expect(p.stepOf(1), 0);
    expect(p.stepOf(0), 0);
  });
}
