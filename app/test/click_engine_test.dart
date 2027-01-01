import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chordpro/chordpro.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/audio/click_output.dart';
import 'package:setding/audio/beat_timeline.dart';
import 'package:setding/audio/click_sound.dart';
import 'package:setding/audio/metronome.dart';
import 'package:setding/settings/settings.dart';

import 'fake_click_output.dart';

/// Click engine of the drummer mode (ADR-0026, #332).
void main() {
  test('Android mixes in small steps, the others as before (#2022)', () {
    for (final platform in TargetPlatform.values) {
      expect(
        SoLoudClickOutput.bufferSizeOn(platform),
        platform == TargetPlatform.android ? 512 : 2048,
      );
    }
  });

  // Regression tests for #2164.
  group('the start of the audio engine', () {
    test('is tried again at once when it fails the first time', () async {
      final soloud = _FailingSoLoud(failures: 1);
      expect(await SoLoudClickOutput(soloud: soloud).ensureReady(), isTrue);
      expect((soloud.inits, soloud.deviceStarts), (2, 1));
    });

    test('is given up after the second time, until asked again', () async {
      final soloud = _FailingSoLoud(failures: 2);
      final output = SoLoudClickOutput(soloud: soloud);
      expect(await output.ensureReady(), isFalse);
      expect((soloud.inits, soloud.deviceStarts), (2, 0));
      expect(await output.ensureReady(), isTrue);
      expect(soloud.inits, 3);
    });

    test('without audio the beat runs without the click, with the '
        'notice', () async {
      final metronome = Metronome(
        output: SoLoudClickOutput(soloud: _FailingSoLoud(failures: 100)),
      );
      await metronome.start(
        meter: Meter.common,
        bpm: 120,
        config: const ClickConfig(enabled: true),
      );
      expect(metronome.running.value, isTrue);
      expect(metronome.clickUnavailable.value, isTrue);
      await metronome.stop();
    });
  });

  final fourFour = Meter.common;
  final sixEight = Meter.tryParse('6/8')!;
  final sevenEight = Meter.tryParse('7/8', grouping: '2+2+3')!;

  group('BeatTimeline', () {
    test('positions are computed from the start, without drift', () {
      final t = BeatTimeline(
        meter: fourFour,
        bpm: 120,
        start: const Duration(seconds: 1),
        countInBars: 2,
      );
      expect(t.positionAt(Duration.zero), isNull);
      final first = t.positionAt(const Duration(seconds: 1))!;
      expect((first.bar, first.beat, first.phase), (0, 0, 0.0));
      expect(first.inCountIn, isTrue);
      final p = t.positionAt(const Duration(milliseconds: 1750))!;
      expect((p.bar, p.beat), (0, 1));
      expect(p.phase, closeTo(0.5, 0.001));
      // Bar 2 is the first bar of the song after two count-in bars.
      final song = t.positionAt(const Duration(seconds: 5))!;
      expect(song.bar, 2);
      expect(song.songBar, 0);
      expect(song.inCountIn, isFalse);
      // An hour later, still exactly on the beat (no accumulated error).
      final later = t.positionAt(const Duration(seconds: 1 + 3600))!;
      expect(later.bar, 1800);
      expect(later.beat, 0);
      expect(later.phase, lessThan(0.001));
    });

    test('a tempo change starts at the next bar line', () {
      final t = BeatTimeline(meter: fourFour, bpm: 120, start: Duration.zero);
      final at = t.changeTempo(60, now: const Duration(milliseconds: 2500));
      expect(at, const Duration(seconds: 4));
      expect(t.bpm, 60);
      expect(t.positionAt(const Duration(milliseconds: 3900))!.bpm, 120);
      final p = t.positionAt(const Duration(seconds: 5))!;
      expect((p.bar, p.beat, p.bpm), (2, 1, 60));
      expect(t.timeOfBar(3), const Duration(seconds: 8));
      // A second change before the first is reached replaces it.
      t.changeTempo(90, now: const Duration(milliseconds: 3000));
      expect(t.positionAt(const Duration(seconds: 5))!.bpm, 90);
    });

    test('compound and odd meters', () {
      final c = BeatTimeline(meter: sixEight, bpm: 60, start: Duration.zero);
      expect(c.positionAt(const Duration(milliseconds: 1500))!.beat, 1);
      expect(c.positionAt(const Duration(seconds: 2))!.bar, 1);
      final o = BeatTimeline(meter: sevenEight, bpm: 210, start: Duration.zero);
      final p = o.positionAt(const Duration(milliseconds: 600))!;
      expect(p.beat, 2);
      expect(p.accent, BeatAccent.group);
    });
  });

  group('click sound', () {
    test('one bar: beats, accents and subdivisions', () {
      final hits = clickHits(fourFour, 120);
      expect(hits.map((h) => h.offset), [0, 22050, 44100, 66150]);
      expect(hits.first.level, ClickLevel.bar);
      expect(hits[1].level, ClickLevel.beat);
      expect(
        clickHits(fourFour, 120, accent: false).first.level,
        ClickLevel.beat,
      );
      final sub = clickHits(sixEight, 60, subdivision: Subdivision.eighths);
      expect(sub, hasLength(6));
      expect(sub.where((h) => h.level == ClickLevel.subdivision), hasLength(4));
      // #698: sixteenths and triplets.
      final sixteenths = clickHits(
        fourFour,
        120,
        subdivision: Subdivision.sixteenths,
      );
      expect(sixteenths, hasLength(16));
      expect(sixteenths[4].level, ClickLevel.beat);
      expect(sixteenths[4].offset, 22050);
      final triplets = clickHits(
        fourFour,
        120,
        subdivision: Subdivision.triplets,
      );
      expect(triplets, hasLength(12));
      expect(triplets.map((h) => h.offset).take(4), [0, 7350, 14700, 22050]);
      final odd = clickHits(sevenEight, 210);
      expect(odd.map((h) => h.level), [
        ClickLevel.bar,
        ClickLevel.beat,
        ClickLevel.group,
        ClickLevel.beat,
        ClickLevel.group,
        ClickLevel.beat,
        ClickLevel.beat,
      ]);
    });

    test('6/8: six clicks by default, the 1 and the 4 stressed (#1966)', () {
      final standard = ClickConfig.of(const AppSettings()).subdivision;
      List<ClickLevel> levels(Meter meter, {bool accent = true}) => [
        for (final h in clickHits(
          meter,
          58,
          accent: accent,
          subdivision: standard,
        ))
          h.level,
      ];
      const sub = ClickLevel.subdivision;
      expect(levels(sixEight), [
        ClickLevel.bar,
        sub,
        sub,
        ClickLevel.main,
        sub,
        sub,
      ]);
      expect(levels(Meter.tryParse('12/8')!), hasLength(12));
      // The main beats stay where they are: the 4 in the middle of the bar.
      final hits = clickHits(sixEight, 58, subdivision: standard);
      final two = clickHits(sixEight, 58, subdivision: Subdivision.off);
      expect(two.map((h) => h.level), [ClickLevel.bar, ClickLevel.beat]);
      expect([hits[0].offset, hits[3].offset], two.map((h) => h.offset));
      // Other meters do not change.
      expect(levels(fourFour), hasLength(4));
      expect(levels(sevenEight), hasLength(7));
    });

    // Regression test for #2161.
    test('compound meters without the accent: all eighths sound the same', () {
      List<ClickLevel> levels(Meter meter, Subdivision subdivision) => [
        for (final h in clickHits(
          meter,
          58,
          accent: false,
          subdivision: subdivision,
        ))
          h.level,
      ];
      for (final (name, eighths) in [('6/8', 6), ('9/8', 9), ('12/8', 12)]) {
        final meter = Meter.tryParse(name)!;
        for (final s in [Subdivision.standard, Subdivision.eighths]) {
          expect(
            levels(meter, s),
            List.filled(eighths, ClickLevel.beat),
            reason: '$name $s',
          );
        }
        // Sixteenths in between stay quieter.
        expect(levels(meter, Subdivision.sixteenths), [
          for (var i = 0; i < eighths; i++) ...[
            ClickLevel.beat,
            ClickLevel.subdivision,
          ],
        ], reason: name);
      }
      // The subdivisions of other meters stay quieter than the beats.
      expect(levels(fourFour, Subdivision.eighths), [
        for (var i = 0; i < 4; i++) ...[
          ClickLevel.beat,
          ClickLevel.subdivision,
        ],
      ]);
    });

    test('rendered as a WAV exactly one bar long', () {
      for (final sound in ClickSound.values) {
        final wav = renderClickBar(fourFour, 100, sound: sound);
        final data = ByteData.sublistView(wav);
        expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
        expect(data.getUint32(24, Endian.little), clickSampleRate);
        final samples = data.getUint32(40, Endian.little) ~/ 2;
        expect(samples, barSamples(fourFour, 100));
        expect(samples, clickSampleRate * 60 * 4 ~/ 100);
        // The click is at the start, silence before the second beat.
        expect(data.getInt16(44 + 20, Endian.little).abs(), greaterThan(0));
        final beforeSecond = 44 + (samples ~/ 4 - 10) * 2;
        expect(data.getInt16(beforeSecond, Endian.little), 0);
      }
    });
  });

  group('loudness (#1789)', () {
    /// Peak and mean level (dBFS) of a rendered bar.
    (int, double) level(Uint8List wav) {
      final data = ByteData.sublistView(wav);
      final n = (wav.length - 44) ~/ 2;
      var peak = 0;
      var power = 0.0;
      for (var i = 0; i < n; i++) {
        final v = data.getInt16(44 + i * 2, Endian.little);
        peak = math.max(peak, v.abs());
        power += (v / 32767) * (v / 32767);
      }
      return (peak, 10 * math.log(power / n) / math.ln10);
    }

    test('every sound reaches full scale and is loud enough', () {
      for (final sound in ClickSound.values) {
        final (peak, db) = level(renderClickBar(fourFour, 120, sound: sound));
        expect(peak, greaterThan(32000), reason: '$sound');
        // The click was at about -31 dBFS before #1789.
        expect(db, greaterThan(-22), reason: '$sound');
      }
    });

    test('a gain above 1 is louder at the same peak, without clipping', () {
      for (final sound in ClickSound.values) {
        final (peak1, db1) = level(renderClickBar(fourFour, 120, sound: sound));
        final (peak2, db2) = level(
          renderClickBar(fourFour, 120, sound: sound, gain: 2),
        );
        expect(peak2, lessThanOrEqualTo(32767));
        expect(peak2, greaterThanOrEqualTo(peak1), reason: '$sound');
        expect(db2, greaterThan(db1 + 4), reason: '$sound');
      }
    });

    test('accents stay louder than beats, beats than subdivisions', () {
      double hitPeak(Uint8List wav, int from, int to) {
        final data = ByteData.sublistView(wav);
        var peak = 0;
        for (var i = from; i < to; i++) {
          peak = math.max(peak, data.getInt16(44 + i * 2, Endian.little).abs());
        }
        return peak.toDouble();
      }

      final wav = renderClickBar(
        fourFour,
        60,
        sound: ClickSound.beep,
        subdivision: Subdivision.eighths,
      );
      final step = barSamples(fourFour, 60) ~/ 8;
      final bar = hitPeak(wav, 0, step);
      final sub = hitPeak(wav, step, 2 * step);
      final beat = hitPeak(wav, 2 * step, 3 * step);
      expect(bar, greaterThan(beat));
      expect(beat, greaterThan(sub));
    });
  });

  // Regression test for #2183: the beep faded in slowly and kept its level for
  // 60 ms, so it seemed to come after the beat.
  test('every sound strikes at once and dies away', () {
    for (final sound in ClickSound.values) {
      for (final level in ClickLevel.values) {
        final data = ByteData.sublistView(renderClick(level, sound: sound));
        final samples = [
          for (var i = 44; i < data.lengthInBytes; i += 2)
            data.getInt16(i, Endian.little) / 32767,
        ];
        double ms(int sample) => sample * 1000 / clickSampleRate;
        final reason = '$sound $level';

        final peak = samples.map((v) => v.abs()).reduce(math.max);
        final attack = samples.indexWhere((v) => v.abs() >= 0.9 * peak);
        expect(ms(attack), lessThan(1), reason: reason);

        final energy = samples.fold(0.0, (sum, v) => sum + v * v);
        var sum = 0.0;
        final half = samples.indexWhere((v) => (sum += v * v) >= energy / 2);
        expect(ms(half), lessThan(12), reason: reason);

        // No audible edge where the sound ends.
        expect(samples.last.abs(), lessThan(0.02), reason: reason);
      }
    }
  });

  group('pitch (#2185)', () {
    /// How often the sound crosses zero upwards in its first 20 ms.
    int waves(Uint8List wav) {
      final data = ByteData.sublistView(wav);
      var count = 0;
      for (var i = 1; i < clickSampleRate ~/ 50; i++) {
        final before = data.getInt16(44 + (i - 1) * 2, Endian.little);
        final v = data.getInt16(44 + i * 2, Endian.little);
        if (before < 0 && v >= 0) count++;
      }
      return count;
    }

    test('an octave doubles or halves the tone of every level', () {
      for (final sound in [ClickSound.click, ClickSound.beep]) {
        for (final level in ClickLevel.values) {
          int at(int pitch) =>
              waves(renderClick(level, sound: sound, pitch: pitch));
          expect(at(12), closeTo(2 * at(0), 2), reason: '$sound $level');
          expect(at(-12), closeTo(at(0) / 2, 2), reason: '$sound $level');
        }
      }
    });

    test('changes every sound, and no pitch leaves it as it is', () {
      for (final sound in ClickSound.values) {
        final plain = renderClickBar(fourFour, 120, sound: sound);
        expect(renderClickBar(fourFour, 120, sound: sound, pitch: 0), plain);
        for (final pitch in [-12, -1, 1, 12]) {
          final bar = renderClickBar(fourFour, 120, sound: sound, pitch: pitch);
          expect(bar, hasLength(plain.length));
          expect(bar, isNot(plain), reason: '$sound $pitch');
        }
      }
    });

    test(
      'the loop and the single clicks get it, also after a change',
      () async {
        final out = FakeClickOutput();
        final m = Metronome(output: out);
        for (final pitch in [0, 5]) {
          await m.prepare(
            meter: fourFour,
            bpm: 120,
            config: ClickConfig(enabled: true, pitch: pitch),
          );
          expect(
            out.loaded,
            containsAll([
              renderClickBar(fourFour, 120, pitch: pitch),
              renderClick(ClickLevel.bar, pitch: pitch),
              renderClick(ClickLevel.beat, pitch: pitch),
            ]),
            reason: '$pitch',
          );
        }
        await m.release();
      },
    );
  });

  group('Metronome', () {
    test('plays one looped bar, scheduled on the engine clock', () async {
      final out = FakeClickOutput()..time = const Duration(seconds: 10);
      final m = Metronome(output: out);
      await m.start(
        meter: fourFour,
        bpm: 120,
        countInBars: 2,
        config: const ClickConfig(enabled: true, volume: 0.5),
      );
      expect(m.running.value, isTrue);
      expect(m.tempo.value, 120);
      final play = out.plays.single;
      expect(play.at, const Duration(seconds: 10) + Metronome.lead);
      expect(play.volume, 0.5);
      expect(play.until, isNull);
      expect(out.loaded.single.length, 44 + barSamples(fourFour, 120) * 2);

      out.time = play.at + const Duration(milliseconds: 500);
      expect(m.position()!.beat, 1);
      await m.stop();
      expect(m.running.value, isFalse);
      expect(out.stops.single.at, Duration.zero);
      expect(out.unloaded, [0]);
      expect(m.position(), isNull);
    });

    test('a stop right after the start cancels it (#2074)', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      final start = m.start(
        meter: fourFour,
        bpm: 120,
        config: const ClickConfig(enabled: true),
      );
      await m.stop();
      await start;
      expect(m.running.value, isFalse);
      expect(out.plays, isEmpty);
    });

    test('the display follows the audio delay', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      await m.start(
        meter: fourFour,
        bpm: 60,
        config: const ClickConfig(
          enabled: true,
          latency: Duration(milliseconds: 200),
        ),
      );
      final start = out.plays.single.at;
      out.time = start + const Duration(milliseconds: 1100);
      // Heard: 0.9 s after the start, still the first beat.
      expect(m.position()!.beat, 0);
      out.time = start + const Duration(milliseconds: 1250);
      expect(m.position()!.beat, 1);
      await m.stop();
    });

    test('count-in only stops the click and the beat after it', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      await m.start(
        meter: fourFour,
        bpm: 120,
        countInBars: 1,
        countInOnly: true,
        config: const ClickConfig(enabled: true),
      );
      final play = out.plays.single;
      expect(play.until, play.at + const Duration(seconds: 2));
      out.time = play.at + const Duration(milliseconds: 1900);
      expect(m.position()!.inCountIn, isTrue);
      out.time = play.at + const Duration(seconds: 2);
      expect(m.position(), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(m.running.value, isFalse);
    });

    test('a tempo change on stage switches the bar at the bar line', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      await m.start(
        meter: fourFour,
        bpm: 120,
        config: const ClickConfig(enabled: true),
      );
      final start = out.plays.single.at;
      out.time = start + const Duration(milliseconds: 500);
      await m.setTempo(121);
      expect(m.tempo.value, 121);
      expect(out.plays, hasLength(2));
      final barLine = start + m.timeline!.barLength(120);
      expect(out.plays.last.at, barLine);
      expect(out.stops.single, (handle: 'handle-0', at: barLine));
      await m.setTempo(1000);
      expect(m.tempo.value, Metronome.maxBpm);
      await m.stop();
    });

    group('tempo changes while the bar loads (#2018)', () {
      // Regression tests for #2018.
      late FakeClickOutput out;
      late Metronome m;
      late Duration start;
      const ms = Duration(milliseconds: 1);

      Future<void> begin({
        int countInBars = 0,
        bool countInOnly = false,
      }) async {
        out = FakeClickOutput();
        m = Metronome(output: out);
        await m.start(
          meter: fourFour,
          bpm: 120,
          countInBars: countInBars,
          countInOnly: countInOnly,
          config: const ClickConfig(enabled: true),
        );
        start = out.plays.single.at;
      }

      test('two changes within one load leave one loop playing', () async {
        await begin();
        out.time = start + ms * 500;
        out.loading = Completer<void>();
        final first = m.setTempo(121);
        final second = m.setTempo(122);
        out.loading!.complete();
        await Future.wait([first, second]);

        expect(m.tempo.value, 122);
        // Every loop but the last is stopped.
        final stopped = {for (final s in out.loopStops) s.handle};
        expect(stopped, {
          for (var i = 0; i < out.loops.length - 1; i++) 'handle-$i',
        });
        expect(
          out.wavOf(out.loops.last).length,
          44 + barSamples(fourFour, 122) * 2,
        );
        expect(out.loops.last.at, start + ms * 2000);
        await m.stop();
      });

      test('a bar loaded after its bar line waits for the next one, with '
          'the display', () async {
        await begin();
        out.time = start + ms * 1900;
        out.loading = Completer<void>();
        final change = m.setTempo(100);
        await Future<void>.delayed(Duration.zero);
        // The bar line at two seconds passes while the bar loads.
        out.time = start + ms * 2100;
        out.loading!.complete();
        await change;

        final next = start + ms * 4000;
        expect(out.loops.last.at, next);
        expect(out.loopStops.single, (handle: 'handle-0', at: next));
        out.time = start + ms * 3000;
        expect(m.position()!.bpm, 120);
        expect((m.position()!.bar, m.position()!.beat), (1, 2));
        out.time = next + ms * 600;
        expect(m.position()!.bpm, 100);
        expect((m.position()!.bar, m.position()!.beat), (2, 1));
        await m.stop();
      });

      test('count-in only: a change in the last count-in bar starts no '
          'loop', () async {
        await begin(countInBars: 1, countInOnly: true);
        out.time = start + ms * 1000;
        await m.setTempo(100);
        expect(out.loops, hasLength(1));
        expect(out.loops.single.until, start + ms * 2000);
        await m.stop();
      });
    });

    test('a grouping or subdivision change switches the bar at the bar '
        'line, without changing its length (#698)', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      await m.start(
        meter: sevenEight,
        bpm: 210,
        config: const ClickConfig(enabled: true),
      );
      final start = out.plays.single.at;
      out.time = start + const Duration(milliseconds: 500);
      await m.changeBar(
        meter: sevenEight,
        subdivision: Subdivision.standard,
        accent: true,
      );
      expect(out.plays, hasLength(1), reason: 'nothing changed');
      final grouped = sevenEight.withGrouping('3+2+2');
      await m.changeBar(
        meter: grouped,
        subdivision: Subdivision.sixteenths,
        accent: true,
      );
      expect(out.plays, hasLength(2));
      expect(out.plays.last.at, start + m.timeline!.barLength(210));
      expect(m.timeline!.meter.groups, [3, 2, 2]);
      expect(m.tempo.value, 210);
      // Another number of beats would change the bar length: ignored.
      await m.changeBar(
        meter: fourFour,
        subdivision: Subdivision.off,
        accent: true,
      );
      expect(out.plays, hasLength(2));
      await m.stop();
    });

    test('switching the accent on the 1 off renders the next bar without '
        'it, from the bar line on (#1666)', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      await m.start(
        meter: fourFour,
        bpm: 120,
        config: const ClickConfig(enabled: true),
      );
      final start = out.plays.single.at;
      expect(out.loaded.single, renderClickBar(fourFour, 120));
      out.time = start + const Duration(milliseconds: 500);
      await m.changeBar(
        meter: fourFour,
        subdivision: Subdivision.off,
        accent: false,
      );
      expect(out.plays, hasLength(2));
      expect(out.plays.last.at, start + m.timeline!.barLength(120));
      expect(out.loaded.last, renderClickBar(fourFour, 120, accent: false));
      await m.stop();
    });

    test('without a click or without audio, a monotonic clock runs', () async {
      var wall = Duration.zero;
      final out = FakeClickOutput(available: false);
      final m = Metronome(output: out, wallClock: () => wall);
      await m.start(
        meter: fourFour,
        bpm: 60,
        config: const ClickConfig(enabled: true),
      );
      expect(m.clickUnavailable.value, isTrue);
      expect(out.plays, isEmpty);
      wall = Metronome.lead + const Duration(milliseconds: 2100);
      expect(m.position()!.beat, 2);
      await m.start(meter: fourFour, bpm: 60);
      expect(m.clickUnavailable.value, isFalse);
      await m.stop();
    });

    test('an audio output that does not answer: the beat runs without '
        'the click', () async {
      var wall = Duration.zero;
      final out = FakeClickOutput()..ready = Completer<bool>();
      final m = Metronome(
        output: out,
        wallClock: () => wall,
        readyTimeout: const Duration(milliseconds: 20),
      );
      await m.start(
        meter: fourFour,
        bpm: 60,
        config: const ClickConfig(enabled: true),
      );
      expect(m.running.value, isTrue);
      expect(m.clickUnavailable.value, isTrue);
      expect(out.plays, isEmpty);
      wall = Metronome.lead + const Duration(milliseconds: 1100);
      expect(m.position()!.beat, 1);
      // Once the output answers, the next start plays the click.
      out.ready!.complete(true);
      await m.start(
        meter: fourFour,
        bpm: 60,
        config: const ClickConfig(enabled: true),
      );
      expect(m.clickUnavailable.value, isFalse);
      expect(out.plays, hasLength(1));
      await m.stop();
    });

    group('start from a tap (#2012)', () {
      late FakeClickOutput out;
      late Duration wall;
      late Metronome m;
      const ms = Duration(milliseconds: 1);

      setUp(() {
        out = FakeClickOutput()..time = const Duration(seconds: 10);
        wall = const Duration(seconds: 3);
        m = Metronome(output: out, wallClock: () => wall);
      });

      Future<void> start({
        Meter? meter,
        int bpm = 120,
        int late = 0,
        int latency = 0,
        int countInBars = 0,
        bool countInOnly = false,
      }) {
        final tappedAt = wall;
        wall += ms * late;
        out.time += ms * late;
        return m.start(
          meter: meter ?? fourFour,
          bpm: bpm,
          countInBars: countInBars,
          countInOnly: countInOnly,
          tappedAt: tappedAt,
          config: ClickConfig(enabled: true, latency: ms * latency),
        );
      }

      const tap = Duration(seconds: 10);

      test('the first click at once, the others on the beats after the '
          'tap', () async {
        await start(late: 30);
        expect(m.timeline!.start, tap);
        expect(out.plays.map((p) => (p.at - tap).inMilliseconds), [
          30,
          500,
          1000,
          1500,
          2000,
        ]);
        expect(out.loops.single.at, tap + ms * 2000);
        expect(
          out.wavOf(out.plays.first),
          renderClick(ClickLevel.bar),
          reason: 'the accented 1',
        );
        expect(out.wavOf(out.plays[1]), renderClick(ClickLevel.beat));
        expect(m.position()!.beat, 0);
        out.time = tap + ms * 500;
        expect(m.position()!.beat, 1);

        await m.stop();
        expect(out.stops, hasLength(5));
        expect(out.stops.every((s) => s.at == Duration.zero), isTrue);
        expect(out.unloaded.toSet(), {0, 1, 2});
      });

      test('the audio delay is taken off, a clearly late first click left '
          'out', () async {
        await start(late: 10, latency: 200);
        // Played 200 ms early, so heard on the beat.
        expect(out.plays.map((p) => (p.at - tap).inMilliseconds), [
          300,
          800,
          1300,
          1800,
        ]);
        await m.stop();
      });

      test('the limit of a late first click follows the tempo', () async {
        await start(late: 90);
        expect(out.plays.first.at, tap + ms * 90);
        await m.stop();
        out.plays.clear();
        // Eighths at 200 dotted quarters: 100 ms apart.
        await start(meter: sixEight, bpm: 200, late: 30);
        expect(out.plays.first.at, greaterThan(out.time));
        await m.stop();
      });

      test('an audio device that wakes late: the beat keeps to the '
          'tap', () async {
        await start(late: 2700);
        expect(m.timeline!.start, tap);
        expect(out.plays.map((p) => (p.at - tap).inMilliseconds), [
          3000,
          3500,
          4000,
        ]);
        expect(m.position()!.bar, 1);
        await m.stop();
      });

      test('a count-in of one bar only plays no loop', () async {
        await start(countInBars: 1, countInOnly: true);
        expect(out.plays, hasLength(4));
        expect(out.loops, isEmpty);
        await m.stop();
      });

      test('a tempo change in the first bar: the old loop never '
          'sounds', () async {
        await start();
        out.time = tap + ms * 700;
        await m.setTempo(100);
        expect(out.loops.last.at, tap + ms * 2000);
        expect(out.loopStops.single.at, Duration.zero);
        await m.stop();
      });

      test('stopped while the clock is read: nothing goes on', () async {
        out.syncing = Completer<void>();
        final started = start();
        await pumpEventQueue();
        expect(out.plays, hasLength(1));
        await m.stop();
        out.syncing!.complete();
        await started;
        expect(m.running.value, isFalse);
        expect(out.plays, hasLength(1));
        expect(out.stops, hasLength(1));
        expect(out.unloaded, hasLength(out.loaded.length));
      });

      test('without a click the display counts from the tap', () async {
        final tappedAt = wall;
        wall += ms * 40;
        await m.start(meter: fourFour, bpm: 120, tappedAt: tappedAt);
        expect(m.position()!.beat, 0);
        wall = tappedAt + ms * 500;
        expect(m.position()!.beat, 1);
        await m.stop();
      });

      test('prepared: awake and loaded, the start loads nothing', () async {
        const config = ClickConfig(enabled: true);
        await m.prepare(meter: fourFour, bpm: 120, config: config);
        expect(out.awake, isTrue);
        final loaded = out.loaded.length;
        await m.prepare(meter: fourFour, bpm: 120, config: config);
        await start();
        expect(out.loaded, hasLength(loaded));
        await m.stop();

        // Another tempo replaces it, the release frees it.
        await m.prepare(meter: fourFour, bpm: 120, config: config);
        await m.prepare(meter: fourFour, bpm: 90, config: config);
        await m.release();
        expect(out.awake, isFalse);
        expect(out.unloaded.toSet(), hasLength(out.loaded.length));
      });
    });

    test('the clock stays measured while anyone holds it (#2019)', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      const config = ClickConfig(enabled: true);
      await m.prepare(meter: fourFour, bpm: 120, config: config);
      m.holdClock();
      expect(out.awake, isTrue);
      // Live mode lets go while the calibration still measures.
      await m.release();
      expect(out.awake, isTrue);
      m.releaseClock();
      expect(out.awake, isFalse);
      // Without a hold there is nothing to let go.
      m.releaseClock();
      m.holdClock();
      expect(out.awake, isTrue);
      m.releaseClock();
      expect(out.awake, isFalse);
    });

    test('volume of a running click', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      await m.start(
        meter: fourFour,
        bpm: 100,
        config: const ClickConfig(enabled: true),
      );
      await m.setVolume(0.3);
      expect(out.volumes, [0.3]);
      expect(out.loaded, hasLength(1));
      await m.stop();
    });

    test('a volume above 100 % renders a louder bar (#1789)', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      await m.start(
        meter: fourFour,
        bpm: 100,
        config: const ClickConfig(enabled: true, volume: 1.5),
      );
      expect(out.plays.single.volume, 1.0);
      expect(out.loaded.single, renderClickBar(fourFour, 100, gain: 1.5));

      // Above 100 %: a new bar from the next bar line on.
      out.time = const Duration(seconds: 1);
      await m.setVolume(1.8);
      expect(out.volumes, [1.0]);
      expect(out.loaded.last, renderClickBar(fourFour, 100, gain: 1.8));
      expect(out.plays.last.volume, 1.0);
      expect(out.plays.last.at, const Duration(milliseconds: 2520));

      // Back below 100 %: the bar at gain 1, quieter in the engine.
      await m.setVolume(0.5);
      expect(out.volumes.last, 0.5);
      expect(out.loaded.last, renderClickBar(fourFour, 100));
      expect(out.plays.last.volume, 0.5);
      await m.stop();
    });

    test('settings give the click configuration', () {
      final c = ClickConfig.of(
        const AppSettings(
          instrument: 'drums',
          clickVolume: 0.4,
          clickSound: ClickSound.beep,
          pitchClick: -4,
          pitchBeep: 3,
          audioLatencyMs: 150,
        ),
      );
      expect(c.enabled, isTrue);
      expect(c.volume, 0.4);
      expect(c.sound, ClickSound.beep);
      expect(c.pitch, 3);
      expect(c.copyWith(accent: false).pitch, 3);
      expect(c.latency, const Duration(milliseconds: 150));
    });
  });

  group('latency calibration', () {
    test('tap offsets from the nearest beat', () async {
      final out = FakeClickOutput();
      final m = Metronome(output: out);
      await m.start(
        meter: fourFour,
        bpm: 60,
        config: const ClickConfig(enabled: true),
      );
      final start = out.plays.single.at;
      out.time = start + const Duration(milliseconds: 1180);
      expect(m.tapOffset(), const Duration(milliseconds: 180));
      out.time = start + const Duration(milliseconds: 1950);
      expect(m.tapOffset(), const Duration(milliseconds: -50));
      await m.stop();
      expect(m.tapOffset(), isNull);
    });

    test('the median of the taps, within the allowed range', () {
      Duration ms(int v) => Duration(milliseconds: v);
      expect(latencyFromTaps([ms(100), ms(120)]), isNull);
      expect(latencyFromTaps([ms(100), ms(120), ms(500), ms(110)]), 115);
      expect(latencyFromTaps([ms(-30), ms(-10), ms(-20), ms(-40)]), 0);
      expect(
        latencyFromTaps([for (var i = 0; i < 5; i++) ms(900)]),
        AppSettings.maxAudioLatencyMs,
      );
    });
  });
}

/// An audio engine whose first [failures] starts fail, as on a cold tablet.
class _FailingSoLoud extends Fake implements SoLoud {
  _FailingSoLoud({required this.failures});

  final int failures;
  var inits = 0;
  var deviceStarts = 0;

  @override
  bool get isInitialized => inits > failures;

  @override
  Future<void> init({
    PlaybackDevice? device,
    bool automaticCleanup = false,
    int sampleRate = 44100,
    int bufferSize = 2048,
    Channels channels = Channels.stereo,
    bool lowLatency = true,
    AndroidAAudioAttributes androidAAudioAttributes =
        AndroidAAudioAttributes.mediaMusic,
    LinuxAudioBackend linuxAudioBackend = LinuxAudioBackend.auto,
    int? devicePeriodFrames,
    int? renderAheadFrames,
  }) async {
    inits++;
    if (!isInitialized) throw StateError('ma_device_start failed');
  }

  @override
  Future<void> startAudioDevice() async => deviceStarts++;

  @override
  void setMaxActiveVoiceCount(int maxVoiceCount) {}

  @override
  void setInaudibleBehavior(SoundHandle handle, bool mustTick, bool kill) {}

  @override
  Duration getPlayheadTime() => Duration.zero;
}
