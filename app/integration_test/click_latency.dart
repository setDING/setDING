// The way from a touch to the click on a real device (#2022, ADR-0026), run
// with `make perf ONLY=click_latency,click_stress`
// (docs/development/performance.md). Both scenarios start the audio engine
// themselves, once per variant, and play with the app's own Metronome.
import 'dart:async';
import 'dart:developer' show Timeline;
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show PlatformDispatcher, PointerChange;

import 'package:chordpro/chordpro.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:setding/audio/click_output.dart';
import 'package:setding/audio/metronome.dart';
import 'package:setding/audio/microphone.dart';

/// How the audio engine is started.
class ClickVariant {
  const ClickVariant(
    this.name, {
    this.sampleRate = 44100,
    this.bufferSize = 2048,
    this.period,
    this.ahead,
  });

  final String name;
  final int sampleRate;
  final int bufferSize;
  final int? period;
  final int? ahead;

  /// Starts the engine; again when the device does not start, as the app
  /// does at the next song or tap.
  Future<void> init(SoLoud soloud) async {
    for (var attempt = 1; ; attempt++) {
      final watch = Stopwatch()..start();
      try {
        await soloud.init(
          sampleRate: sampleRate,
          bufferSize: bufferSize,
          devicePeriodFrames: period,
          renderAheadFrames: ahead,
        );
        debugPrint(
          'perf: click $name: attempt $attempt started the audio in '
          '${watch.elapsedMilliseconds} ms',
        );
        return;
      } catch (e) {
        debugPrint(
          'perf: click $name: attempt $attempt failed after '
          '${watch.elapsedMilliseconds} ms: $e',
        );
        if (attempt == 5) rethrow;
      }
    }
  }
}

const _variants = [
  ClickVariant('buffer2048'),
  ClickVariant('buffer1024', bufferSize: 1024),
  ClickVariant('buffer512', bufferSize: 512),
  ClickVariant('buffer256', bufferSize: 256),
  ClickVariant('ring512', period: 512, ahead: 4096),
  ClickVariant('ring256', period: 256, ahead: 4096),
  ClickVariant('buffer2048at48k', sampleRate: 48000),
  ClickVariant('buffer512at48k', sampleRate: 48000, bufferSize: 512),
  ClickVariant('ring256at48k', sampleRate: 48000, period: 256, ahead: 4096),
];

/// Only these variants, e.g. `buffer2048,ring256` (`CLICK_VARIANTS=…`).
const _only = String.fromEnvironment('CLICK_VARIANTS');

/// Seconds of `click_stress` per variant (`CLICK_SECONDS=…`).
const stressSeconds = int.fromEnvironment('CLICK_SECONDS', defaultValue: 60);

Iterable<ClickVariant> get clickVariants => _only.isEmpty
    ? _variants
    : _variants.where((v) => _only.split(',').contains(v.name));

const _meter = Meter.common;
const _bpm = 100;
const _step = 600.0;
const _config = ClickConfig(enabled: true, volume: 1, accent: false);

double _ms(Duration d) => d.inMicroseconds / 1000;

String _spread(Iterable<double> values) {
  if (values.isEmpty) return 'none';
  final v = [...values]..sort();
  String f(double x) => x.toStringAsFixed(1);
  return '${f(v[v.length ~/ 2])} (${f(v.first)} to ${f(v.last)}, n=${v.length})';
}

/// Runs [body] with the engine started as [variant].
Future<void> withEngine(
  ClickVariant variant,
  Future<void> Function(Metronome metronome, SoLoud soloud) body,
) async {
  final soloud = SoLoud.instance;
  if (soloud.isInitialized) soloud.deinit();
  await variant.init(soloud);
  final metronome = Metronome(output: SoLoudClickOutput(soloud: soloud));
  try {
    await metronome.prepare(meter: _meter, bpm: _bpm, config: _config);
    // As in live mode before a tap: the clock is measured.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    await body(metronome, soloud);
  } finally {
    await metronome.stop();
    await metronome.release();
    soloud.deinit();
  }
}

/// What the microphone hears, on the metronome's wall clock. The delay of
/// the microphone itself is in every time, the same for all variants.
class _Recording {
  _Recording(this._clock);

  final Duration Function() _clock;
  final _samples = <int>[];
  double _start = double.infinity;

  void add(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    for (var i = 0; i + 1 < bytes.length; i += 2) {
      _samples.add(data.getInt16(i, Endian.little));
    }
    // The chunks arrive late by a varying time; the earliest one counts.
    _start = min(_start, _ms(_clock()) - _length);
  }

  double get _length => _samples.length * 1000 / Microphone.sampleRate;

  static const _clickLength = 600;

  /// The samples between two times, without the rumble of the room.
  Float64List _window(double from, double to) {
    int index(double ms) => ((ms - _start) * Microphone.sampleRate / 1000)
        .round()
        .clamp(0, _samples.length);
    const around = 22;
    final first = index(from), last = index(to);
    final out = Float64List(max(0, last - first));
    for (var i = 0; i < out.length; i++) {
      var sum = 0, n = 0;
      final at = first + i;
      for (
        var k = max(0, at - around);
        k <= min(_samples.length - 1, at + around);
        k++
      ) {
        sum += _samples[k];
        n++;
      }
      out[i] = _samples[at] - sum / n;
    }
    return out;
  }

  /// Where [click] fits best into [window], and how far it stands out.
  static ({int at, double clear}) _find(Float64List window, Float64List click) {
    var best = 0.0, at = 0, sum = 0.0;
    final lags = window.length - click.length;
    for (var lag = 0; lag < lags; lag++) {
      var c = 0.0;
      for (var i = 0; i < click.length; i++) {
        c += window[lag + i] * click[i];
      }
      c = c.abs();
      sum += c;
      if (c > best) {
        best = c;
        at = lag;
      }
    }
    return (at: at, clear: sum == 0 ? 0 : best * lags / sum);
  }

  /// How long after each of [times] (ms) its click is heard, within 450 ms;
  /// null where none stands out. The sound of the click is learned from the
  /// clicks after [learnFrom]: a quiet speaker barely rises above the noise,
  /// but every click sounds the same.
  List<double?> delays(List<double> times, List<double> learnFrom) {
    Float64List heard(double t) => _window(t, t + 450);
    final learned = [for (final t in learnFrom) heard(t)]
      ..removeWhere((w) => w.length < 4 * _clickLength);
    if (learned.isEmpty) return [for (final _ in times) null];
    // The loudest moment they have in common, to begin with.
    final length = learned.map((w) => w.length).reduce(min);
    var peak = 0, loudest = 0.0;
    for (var i = 0; i + 100 < length; i += 20) {
      var energy = 0.0;
      for (final w in learned) {
        for (var k = i; k < i + 100; k++) {
          energy += w[k] * w[k];
        }
      }
      if (energy > loudest) {
        loudest = energy;
        peak = i;
      }
    }
    final begin = min(max(0, peak - 150), length - _clickLength);
    var click = Float64List.sublistView(
      learned.first,
      begin,
      begin + _clickLength,
    );
    for (var round = 0; round < 3; round++) {
      final next = Float64List(_clickLength);
      for (final w in learned) {
        final at = _find(w, click).at;
        for (var i = 0; i < _clickLength; i++) {
          next[i] += w[at + i];
        }
      }
      click = next;
    }
    return [
      for (final t in times)
        if (_find(heard(t), click) case (:final at, :final clear)
            when clear > 6)
          at * 1000 / Microphone.sampleRate
        else
          null,
    ];
  }
}

/// Eight starts by a touch per variant, heard with the microphone.
Future<void> measureClickLatency(Microphone microphone) async {
  for (final variant in clickVariants) {
    await withEngine(variant, (metronome, soloud) async {
      final recording = _Recording(metronome.touchTime);
      final sub = (await microphone.start()).listen(recording.add);
      await Future<void>.delayed(const Duration(seconds: 1));
      final random = Random(2022);
      final taps = <double>[];
      final calls = <double>[];
      final hardware = <double>[];
      final wake = <double>[];
      for (var i = 0; i < 8; i++) {
        final watch = Stopwatch()..start();
        await soloud.startAudioDevice();
        wake.add(_ms(watch.elapsed));
        final tap = metronome.touchTime();
        taps.add(_ms(tap));
        await metronome.start(
          meter: _meter,
          bpm: _bpm,
          config: _config,
          tappedAt: tap,
        );
        calls.add(_ms(metronome.touchTime() - tap));
        await Future<void>.delayed(const Duration(milliseconds: 1750));
        hardware.add(_ms(soloud.getHardwareOutputLatency()));
        await metronome.stop();
        await metronome.prepare(meter: _meter, bpm: _bpm, config: _config);
        await Future<void>.delayed(
          Duration(milliseconds: 500 + random.nextInt(97)),
        );
      }
      await sub.cancel();
      await microphone.stop();
      final beatTimes = [
        for (final tap in taps) ...[tap + _step, tap + 2 * _step],
      ];
      final heard = recording.delays([...taps, ...beatTimes], beatTimes);
      final first = heard.take(taps.length).nonNulls;
      final beats = heard.skip(taps.length).nonNulls;
      final apart = [
        for (final (i, _) in taps.indexed)
          if ((heard[i], heard[taps.length + 2 * i]) case (
            final f?,
            final beat?,
          ))
            f - beat,
      ];
      debugPrint(
        'perf: click_latency ${variant.name}: '
        'first click heard ${_spread(first)}, '
        'beats heard ${_spread(beats)}, '
        'first click behind the beat ${_spread(apart)}, '
        'start() ${_spread(calls)}, startAudioDevice ${_spread(wake)}, '
        'hardware latency ${_spread(hardware)}, '
        'ring latency ${_ms(soloud.getOutputLatency())} ms',
      );
    });
  }
}

/// Lets a click play while [load] works, and reports how much time the
/// engine lost against the wall clock: after a gap in the sound it is
/// behind for good.
Future<void> measureClickStress(Future<void> Function() load) async {
  for (final variant in clickVariants) {
    await withEngine(variant, (metronome, soloud) async {
      await metronome.start(
        meter: _meter,
        bpm: _bpm,
        // Hardly heard: the gaps are counted, not listened to.
        config: _config.copyWith(volume: 0.05),
        tappedAt: metronome.touchTime(),
      );
      final offsets = <double>[];
      var best = double.negativeInfinity;
      final watch = Stopwatch()..start();
      final reader = Timer.periodic(const Duration(milliseconds: 5), (_) {
        best = max(
          best,
          _ms(soloud.getPlayheadTime()) - _ms(metronome.touchTime()),
        );
      });
      debugPrint('perf: click_stress ${variant.name} begins');
      while (watch.elapsed.inSeconds < stressSeconds) {
        best = double.negativeInfinity;
        await load();
        offsets.add(best);
      }
      reader.cancel();
      final drops = [
        for (var i = 1; i < offsets.length; i++)
          if (offsets[i - 1] - offsets[i] > 2) offsets[i - 1] - offsets[i],
      ];
      debugPrint(
        'perf: click_stress ${variant.name} ends: '
        '${watch.elapsed.inSeconds} s, engine against wall clock '
        '${(offsets.last - offsets.first).toStringAsFixed(1)} ms, '
        'steps back ${_spread(drops)}',
      );
    });
  }
}

/// How long after the finger came down (the event's own time) the app gets
/// to handle a touch, while [load] works. Touches come from outside: a hand,
/// or `adb shell input tap` after the line `click_touch begins`.
Future<void> measureTouchDelay(Future<void> Function() load) async {
  final dispatcher = PlatformDispatcher.instance;
  final handler = dispatcher.onPointerDataPacket;
  final delays = <double>[];
  // On Android both times count from the start of the device.
  dispatcher.onPointerDataPacket = (packet) {
    for (final data in packet.data) {
      if (data.change != PointerChange.down) continue;
      delays.add((Timeline.now - data.timeStamp.inMicroseconds) / 1000);
    }
  };
  try {
    debugPrint('perf: click_touch begins');
    final watch = Stopwatch()..start();
    while (watch.elapsed.inSeconds < stressSeconds) {
      await load();
    }
  } finally {
    dispatcher.onPointerDataPacket = handler;
  }
  delays.sort();
  debugPrint(
    'perf: click_touch ends: handled ${_spread(delays)} ms after the touch, '
    'slowest ${[for (final d in delays.reversed.take(8)) d.toStringAsFixed(1)]}',
  );
}
