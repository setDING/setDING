import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:setding/audio/pitch_detector.dart';
import 'package:setding/audio/tuner.dart';

/// The pitch detection of the tuner (ADR-0085), with synthetic strings.
void main() {
  const rate = 44100;
  final detector = PitchDetector(sampleRate: rate);

  double frequencyOf(num note) => 440 * math.pow(2, (note - 69) / 12) as double;
  double cents(double a, double b) => 1200 * math.log(a / b) / math.ln2;

  /// A plucked string: overtones that get weaker, all of them fading.
  Float64List string(
    double frequency, {
    double volume = 0.2,
    double fundamental = 1,
    double noise = 0,
    double decay = 1.5,
    int? length,
    int seed = 1,
  }) {
    final random = math.Random(seed);
    return Float64List.fromList([
      for (var i = 0; i < (length ?? detector.windowSize); i++)
        () {
          final t = i / rate;
          var s = 0.0;
          for (var h = 1; h <= 8 && h * frequency < rate / 2; h++) {
            s +=
                (h == 1 ? fundamental : 1 / h) *
                math.sin(2 * math.pi * h * frequency * t + h * h * 0.7);
          }
          return volume * s * math.exp(-decay * t) +
              noise * (random.nextDouble() * 2 - 1);
        }(),
    ]);
  }

  Uint8List pcm(List<double> samples) {
    final data = ByteData(samples.length * 2);
    for (final (i, s) in samples.indexed) {
      data.setInt16(
        i * 2,
        (s * 32767).round().clamp(-32768, 32767),
        Endian.little,
      );
    }
    return data.buffer.asUint8List();
  }

  test('every note from B0 to E5 within 1 cent', () {
    for (var note = 23; note <= 76; note++) {
      for (final off in [-0.4, 0.0, 0.13]) {
        final f = frequencyOf(note + off);
        final found = detector.detect(string(f, decay: 0));
        expect(found, isNotNull, reason: '$note $off');
        expect(cents(found!, f), closeTo(0, 1), reason: '$note $off');
      }
    }
  });

  test('no octave errors on fading strings with a weak fundamental', () {
    for (final note in {for (final mode in TunerMode.values) ...mode.strings}) {
      for (final fundamental in [1.0, 0.3, 0.05, 0.0]) {
        final f = frequencyOf(note);
        final found = detector.detect(string(f, fundamental: fundamental));
        expect(found, isNotNull, reason: '$note $fundamental');
        expect(cents(found!, f), closeTo(0, 3), reason: '$note $fundamental');
      }
    }
  });

  test('hears quiet strings in a noisy room', () {
    for (final note in {for (final mode in TunerMode.values) ...mode.strings}) {
      for (var seed = 0; seed < 5; seed++) {
        final f = frequencyOf(note);
        final tracker = PitchTracker(sampleRate: rate)
          ..add(
            pcm(
              string(
                f,
                volume: 0.02,
                noise: 0.008,
                decay: 0.5,
                seed: seed,
                length: rate,
              ),
            ),
          );
        final found = tracker.frequency;
        expect(found, isNotNull, reason: '$note');
        expect(cents(found!, f), closeTo(0, 5), reason: '$note');
      }
    }
  });

  test('silence, noise and too few samples are no note', () {
    expect(detector.detect(Float64List(detector.windowSize)), isNull);
    expect(detector.detect(Float64List(10)), isNull);
    expect(detector.detect(string(110, volume: 0.0001)), isNull);
    for (var seed = 0; seed < 20; seed++) {
      expect(
        detector.detect(string(110, volume: 0, noise: 0.3, seed: seed)),
        isNull,
      );
    }
  });

  test('reads the nearest note or string', () {
    var r = readPitch(440, mode: TunerMode.chromatic, referencePitch: 440);
    expect((r.note, r.octave, r.inTune), (69, 4, true));
    r = readPitch(440, mode: TunerMode.chromatic, referencePitch: 442);
    expect(r.cents, closeTo(-7.85, 0.01));
    expect(r.inTune, isFalse);
    // A slack low E stays the E string, far too low.
    r = readPitch(
      frequencyOf(38.2),
      mode: TunerMode.guitar,
      referencePitch: 440,
    );
    expect(r.note, 40);
    expect(r.cents, closeTo(-180, 0.1));
    r = readPitch(30.87, mode: TunerMode.bass5, referencePitch: 440);
    expect((r.note, r.octave, r.inTune), (23, 0, true));
  });

  test('follows the instrument of the settings', () {
    expect(TunerMode.of('guitar', bassStrings: 4), TunerMode.guitar);
    expect(TunerMode.of('bass', bassStrings: 4), TunerMode.bass);
    expect(TunerMode.of('bass', bassStrings: 5), TunerMode.bass5);
    expect(TunerMode.of('drums', bassStrings: 5), TunerMode.chromatic);
  });

  test('tracks the stream in chunks of any size, then forgets the note', () {
    final tracker = PitchTracker(sampleRate: rate);
    void feed(List<double> samples) {
      final bytes = pcm(samples);
      for (var i = 0; i < bytes.length; i += 1001) {
        tracker.add(
          Uint8List.sublistView(bytes, i, math.min(i + 1001, bytes.length)),
        );
      }
    }

    expect(tracker.frequency, isNull);
    feed(string(82.41, length: rate));
    expect(cents(tracker.frequency!, 82.41), closeTo(0, 2));
    // The next string within half a second.
    feed(string(110, length: rate ~/ 2));
    expect(cents(tracker.frequency!, 110), closeTo(0, 2));
    feed(Float64List(rate));
    expect(tracker.frequency, isNull);
  });

  test('is fast enough to keep up', () {
    final samples = string(30.87);
    detector.detect(samples);
    final watch = Stopwatch()..start();
    for (var i = 0; i < 15; i++) {
      detector.detect(samples);
    }
    // One second of readings; generous for a busy machine.
    expect(watch.elapsedMilliseconds, lessThan(700));
  });
}
