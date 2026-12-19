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
    for (final note in {for (final t in Tuning.builtIn) ...t.strings}) {
      for (final fundamental in [1.0, 0.3, 0.05, 0.0]) {
        final f = frequencyOf(note);
        final found = detector.detect(string(f, fundamental: fundamental));
        expect(found, isNotNull, reason: '$note $fundamental');
        expect(cents(found!, f), closeTo(0, 3), reason: '$note $fundamental');
      }
    }
  });

  test('hears quiet strings in a noisy room', () {
    for (final note in {for (final t in Tuning.builtIn) ...t.strings}) {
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
    var r = readPitch(440, tuning: Tuning.chromatic, referencePitch: 440);
    expect((r.note, r.octave, r.inTune), (69, 4, true));
    r = readPitch(440, tuning: Tuning.chromatic, referencePitch: 442);
    expect(r.cents, closeTo(-7.85, 0.01));
    expect(r.inTune, isFalse);
    // A slack low E stays the E string, far too low.
    r = readPitch(
      frequencyOf(38.2),
      tuning: Tuning.guitar,
      referencePitch: 440,
    );
    expect(r.note, 40);
    expect(r.cents, closeTo(-180, 0.1));
    r = readPitch(30.87, tuning: Tuning.bass5, referencePitch: 440);
    expect((r.note, r.octave, r.inTune), (23, 0, true));
  });

  test('follows the instrument of the settings', () {
    expect(Tuning.of('guitar', bassStrings: 4), Tuning.guitar);
    expect(Tuning.of('bass', bassStrings: 4), Tuning.bass);
    expect(Tuning.of('bass', bassStrings: 5), Tuning.bass5);
    expect(Tuning.of('ukulele', bassStrings: 5), Tuning.ukulele);
    expect(Tuning.of('violin', bassStrings: 5), Tuning.violin);
    expect(Tuning.of('drums', bassStrings: 5), Tuning.chromatic);
  });

  test('the built-in tunings have the notes of their names (#1835)', () {
    String names(Tuning t) => [
      for (final n in t.strings)
        '${['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'][n % 12]}'
            '${n ~/ 12 - 1}',
    ].join(' ');
    expect(names(Tuning.guitar), 'E2 A2 D3 G3 B3 E4');
    expect(names(Tuning.guitarDropD), 'D2 A2 D3 G3 B3 E4');
    expect(names(Tuning.guitarHalfStepDown), 'Eb2 Ab2 C#3 F#3 Bb3 Eb4');
    expect(names(Tuning.guitarDadgad), 'D2 A2 D3 G3 A3 D4');
    expect(names(Tuning.guitarOpenG), 'D2 G2 D3 G3 B3 D4');
    expect(names(Tuning.bassHalfStepDown), 'Eb1 Ab1 C#2 F#2');
    expect(names(Tuning.bass5HalfStepDown), 'Bb0 Eb1 Ab1 C#2 F#2');
    expect(names(Tuning.ukulele), 'G4 C4 E4 A4');
    expect(names(Tuning.violin), 'G3 D4 A4 E5');
    expect({for (final t in Tuning.builtIn) t.id}, hasLength(12));
    expect(Tuning.builtIn.where((t) => t.isCustom), isEmpty);
  });

  test('finds each string of the new tunings in a played note (#1835)', () {
    for (final tuning in Tuning.builtIn.skip(1)) {
      for (final note in tuning.strings) {
        for (final fundamental in [1.0, 0.3]) {
          final f = frequencyOf(note + 0.1);
          final found = detector.detect(string(f, fundamental: fundamental));
          expect(found, isNotNull, reason: '${tuning.id} $note');
          final r = readPitch(found!, tuning: tuning, referencePitch: 440);
          expect(r.note, note, reason: '${tuning.id} $note');
          expect(r.cents, closeTo(10, 1.5), reason: '${tuning.id} $note');
        }
      }
    }
  });

  test("the violin's E string, at the top of the range, within 1 cent", () {
    for (final off in [-0.3, 0.0, 0.2]) {
      final f = frequencyOf(76 + off);
      final found = detector.detect(string(f, decay: 0));
      expect(cents(found!, f), closeTo(0, 1), reason: '$off');
      final r = readPitch(found, tuning: Tuning.violin, referencePitch: 440);
      expect(r.note, 76);
    }
  });

  test('the high G of a ukulele is not taken for another string', () {
    // Re-entrant: G4 sits between E4 and A4, not below C4.
    for (final (frequency, note) in [
      (392.0, 67),
      (261.6, 60),
      (329.6, 64),
      (440.0, 69),
    ]) {
      final r = readPitch(
        frequency,
        tuning: Tuning.ukulele,
        referencePitch: 440,
      );
      expect(r.note, note);
      expect(r.inTune, isTrue);
    }
  });

  test('a custom tuning is checked when read', () {
    Map<String, Object?> json({
      Object? id = 'custom-1',
      Object? name = 'Low G',
      Object? strings = const [55, 60, 64, 69],
    }) => {'id': id, 'name': name, 'strings': strings};
    final ok = Tuning.fromJson(json())!;
    expect(
      ok,
      const Tuning(id: 'custom-1', name: 'Low G', strings: [55, 60, 64, 69]),
    );
    expect(Tuning.fromJson(ok.toJson()), ok);
    for (final bad in [
      json(id: 'guitar'),
      json(id: 'custom-'),
      json(id: 1),
      json(name: ' '),
      json(name: 'x' * 41),
      json(strings: const []),
      json(strings: List.filled(13, 40)),
      json(strings: const [40, 11]),
      json(strings: const [40, 120]),
      json(strings: const [40, 'E']),
      json(strings: 'E A D'),
      'nothing',
      null,
    ]) {
      expect(Tuning.fromJson(bad), isNull, reason: '$bad');
    }
    expect(Tuning.fromJson(json(strings: List.filled(12, 40))), isNotNull);
  });

  test('finds a tuning by its id', () {
    const own = Tuning(id: 'custom-x', name: 'Mine', strings: [40]);
    expect(Tuning.find('guitarDropD', const []), Tuning.guitarDropD);
    expect(Tuning.find('custom-x', const [own]), own);
    expect(Tuning.find('custom-x', const []), isNull);
    expect(Tuning.find('', const [own]), isNull);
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
