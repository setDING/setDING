import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chordpro/chordpro.dart';

import '../settings/settings.dart' show ClickSound;

/// Sample rate of the rendered click and of the audio engine.
const clickSampleRate = 44100;

/// How strongly a click sounds.
enum ClickLevel {
  /// The accented 1.
  bar,

  /// The first beat of a group of an odd meter.
  group,

  /// A main beat among the eighths of a compound meter, e.g. the 4 of 6/8
  /// (#1966): between [bar] and [beat], so the bar stays clear. Only with the
  /// accent on the 1 (#2161).
  main,
  beat,
  subdivision,
}

/// One click of a bar: where it starts (in samples) and how strong it is.
typedef ClickHit = ({int offset, ClickLevel level});

/// Length of one bar in samples at [bpm].
int barSamples(Meter meter, int bpm, {int sampleRate = clickSampleRate}) =>
    (sampleRate * 60 * meter.beatsPerBar / bpm).round();

/// The clicks of one bar (ADR-0026): every beat, accented on the 1 (and on
/// the groups of an odd meter) when [accent] is on, and quieter
/// [subdivision] clicks in between. The main beats of a compound meter are
/// stressed among its subdivisions (#1966); without [accent] all its eighths
/// sound the same (#2161).
List<ClickHit> clickHits(
  Meter meter,
  int bpm, {
  bool accent = true,
  Subdivision subdivision = Subdivision.off,
  int sampleRate = clickSampleRate,
}) {
  final total = barSamples(meter, bpm, sampleRate: sampleRate);
  final beats = meter.beatsPerBar;
  final steps = meter.stepsPerBeat(subdivision);
  final accents = meter.accents;
  final compound = meter.kind == MeterKind.compound && steps > 1;
  // Steps from one eighth of a compound meter to the next.
  final eighth = compound ? steps ~/ meter.subdivisions : steps;
  return [
    for (var beat = 0; beat < beats; beat++)
      for (var step = 0; step < steps; step++)
        (
          offset: (total * (beat * steps + step) / (beats * steps)).round(),
          level: !accent
              ? (step % eighth == 0 ? ClickLevel.beat : ClickLevel.subdivision)
              : step > 0
              ? ClickLevel.subdivision
              : switch (accents[beat]) {
                  BeatAccent.bar => ClickLevel.bar,
                  BeatAccent.group => ClickLevel.group,
                  BeatAccent.none =>
                    compound ? ClickLevel.main : ClickLevel.beat,
                },
        ),
  ];
}

/// Drive of the soft limiter at a [renderClickBar] gain of 1: it gives the
/// short clicks more body at the same peak (#1789).
const clickLimiterDrive = 2.0;

/// One bar of clicks as a mono 16-bit WAV file, to be looped by the audio
/// engine: the engine keeps the time, so the click never wavers.
///
/// The bar goes through a soft limiter, so its peaks reach full scale and
/// never clip. A [gain] above 1 (a volume above 100 %, #1789) drives the
/// limiter harder: louder at the same peak, as the audio engine clips
/// anything above full scale hard.
///
/// [pitch] shifts all clicks by semitones, the accented ones too (#2185).
Uint8List renderClickBar(
  Meter meter,
  int bpm, {
  ClickSound sound = ClickSound.click,
  bool accent = true,
  Subdivision subdivision = Subdivision.off,
  int pitch = 0,
  double gain = 1,
  int sampleRate = clickSampleRate,
}) {
  final total = barSamples(meter, bpm, sampleRate: sampleRate);
  final mix = Float64List(total);
  for (final hit in clickHits(
    meter,
    bpm,
    accent: accent,
    subdivision: subdivision,
    sampleRate: sampleRate,
  )) {
    final samples = _hitSamples(sound, hit.level, pitch, sampleRate);
    final end = math.min(total, hit.offset + samples.length);
    for (var i = hit.offset; i < end; i++) {
      mix[i] += samples[i - hit.offset];
    }
  }
  _limit(mix, gain);
  return _wav(mix, sampleRate);
}

/// A single click of [level] as a WAV file, sounding as in [renderClickBar]:
/// for the rest of the first bar after a tap, before the loop takes over
/// (#2012).
Uint8List renderClick(
  ClickLevel level, {
  ClickSound sound = ClickSound.click,
  int pitch = 0,
  double gain = 1,
  int sampleRate = clickSampleRate,
}) {
  final samples = _hitSamples(sound, level, pitch, sampleRate);
  _limit(samples, gain);
  return _wav(samples, sampleRate);
}

void _limit(Float64List mix, double gain) {
  final drive = clickLimiterDrive * gain * gain;
  final norm = _tanh(drive);
  for (var i = 0; i < mix.length; i++) {
    mix[i] = _tanh(drive * mix[i]) / norm;
  }
}

double _tanh(double x) {
  if (x > 20) return 1;
  if (x < -20) return -1;
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

double _amplitude(ClickLevel level) => switch (level) {
  ClickLevel.bar => 1.0,
  ClickLevel.group || ClickLevel.main => 0.9,
  ClickLevel.beat => 0.8,
  ClickLevel.subdivision => 0.5,
};

/// A single synthesised click: a short decaying tone, higher on accents,
/// shifted by [pitch] semitones.
Float64List _hitSamples(
  ClickSound sound,
  ClickLevel level,
  int pitch,
  int sampleRate,
) {
  // The tone: high for accents, in between for main beats, else low.
  double tone(double high, double low) => switch (level) {
    ClickLevel.bar || ClickLevel.group => high,
    ClickLevel.main => (high + low) / 2,
    ClickLevel.beat || ClickLevel.subdivision => low,
  };
  final (double base, double decay, double length) = switch (sound) {
    ClickSound.click => (tone(2500, 1800), 0.01, 0.06),
    ClickSound.woodblock => (tone(1250, 900), 0.02, 0.08),
    ClickSound.beep => (tone(1760, 880), 0.02, 0.06),
  };
  final freq = base * math.pow(2, pitch / 12);
  final n = (length * sampleRate).round();
  final out = Float64List(n);
  final amp = _amplitude(level);
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    var envelope = math.exp(-t / decay);
    if (sound == ClickSound.beep) {
      // Short fades against clicks at the edges. The one at the start is
      // barely there: a soft start is heard as a late beat (#2183).
      const fadeIn = 0.0005;
      const fadeOut = 0.003;
      envelope *= math.min(1.0, math.min(t / fadeIn, (length - t) / fadeOut));
    }
    var v = math.sin(2 * math.pi * freq * t);
    if (sound == ClickSound.woodblock) {
      v = 0.75 * v + 0.25 * math.sin(2 * math.pi * freq * 2.7 * t);
    }
    out[i] = amp * envelope * v;
  }
  return out;
}

Uint8List _wav(Float64List samples, int sampleRate) {
  final data = ByteData(44 + samples.length * 2);
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    data.setInt16(44 + i * 2, v, Endian.little);
  }
  return data.buffer.asUint8List();
}
