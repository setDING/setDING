import 'dart:math' as math;
import 'dart:typed_data';

/// Finds the pitch of a single note in a piece of sound (ADR-0085).
///
/// It looks for the period of the signal (the YIN difference function), not
/// for its strongest frequency: the small microphone of a phone hardly picks
/// up the fundamental of a bass string, but the overtones repeat with the
/// same period. A coarse search on a reduced signal finds the period, a fine
/// one on the full signal around it gives the precision.
class PitchDetector {
  PitchDetector({required this.sampleRate})
    : _maxLag = (sampleRate / minFrequency).ceil(),
      _compared = (sampleRate * 0.1).round();

  final int sampleRate;

  /// Below the low B of a 5-string bass (30.87 Hz), with room for a slack
  /// string.
  static const minFrequency = 26.0;
  static const maxFrequency = 1400.0;

  /// Quieter than this (root mean square, full scale 1) counts as silence.
  static const silence = 0.0008;

  /// The largest share of the signal that may not repeat with the period;
  /// above it there is no clear note.
  static const _maxAperiodicity = 0.2;

  /// A shorter period is taken when it repeats nearly as well as the best
  /// one: all multiples of a period repeat too. Small, since a note with a
  /// weak fundamental nearly repeats after half its period.
  static const _tolerance = 0.015;

  static const _reduction = 2;

  /// Samples averaged (twice) before the search: takes away the hiss above
  /// the overtones that matter. It delays all of them alike, so the period
  /// stays.
  static const _smoothing = 8;

  final int _maxLag;
  final int _compared;

  /// How many samples [detect] needs.
  int get windowSize => _compared + _maxLag + _reduction * 2 + _smoothing * 2;

  /// The frequency of the note in the last [windowSize] of [samples] (full
  /// scale 1), or null for silence, noise and unclear sounds.
  double? detect(Float64List samples) {
    if (samples.length < windowSize) return null;
    final signal = _smooth(
      _smooth(Float64List.sublistView(samples, samples.length - windowSize)),
    );
    var mean = 0.0;
    for (final s in signal) {
      mean += s;
    }
    mean /= signal.length;
    var power = 0.0;
    for (final s in signal) {
      power += (s - mean) * (s - mean);
    }
    if (math.sqrt(power / signal.length) < silence) return null;

    final reduced = Float64List(signal.length ~/ _reduction);
    for (var i = 0; i < reduced.length; i++) {
      var sum = 0.0;
      for (var k = 0; k < _reduction; k++) {
        sum += signal[i * _reduction + k];
      }
      reduced[i] = sum / _reduction - mean;
    }
    final coarse = _coarseLag(reduced);
    if (coarse == null) return null;

    // Whole periods further on, the same error of the lag weighs less.
    final period = coarse * _reduction;
    final near = _fineLag(signal, period, _reduction.toDouble());
    final periods = math.max(1, (_maxLag - _reduction) ~/ near);
    var lag = near;
    for (var n = 2; n <= periods; n *= 2) {
      lag = _fineLag(signal, lag * n, 2) / n;
    }
    final frequency = sampleRate / lag;
    return frequency < minFrequency || frequency > maxFrequency
        ? null
        : frequency;
  }

  static Float64List _smooth(Float64List samples) {
    final result = Float64List(samples.length - _smoothing);
    var sum = 0.0;
    for (var i = 0; i < _smoothing; i++) {
      sum += samples[i];
    }
    for (var i = 0; i < result.length; i++) {
      result[i] = sum / _smoothing;
      sum += samples[i + _smoothing] - samples[i];
    }
    return result;
  }

  /// The period in samples of the [reduced] signal.
  double? _coarseLag(Float64List reduced) {
    final compared = _compared ~/ _reduction;
    final maxLag = math.min(
      _maxLag ~/ _reduction + 1,
      reduced.length - compared - 1,
    );
    final minLag = math.max(2, sampleRate / _reduction ~/ maxFrequency);
    final d = Float64List(maxLag + 1);
    var energy0 = 0.0;
    for (var i = 0; i < compared; i++) {
      energy0 += reduced[i] * reduced[i];
    }
    var energy = energy0;
    for (var lag = 1; lag <= maxLag; lag++) {
      final out = reduced[lag - 1], into = reduced[lag + compared - 1];
      energy += into * into - out * out;
      var sum = 0.0;
      for (var i = 0; i < compared; i++) {
        final diff = reduced[i] - reduced[i + lag];
        sum += diff * diff;
      }
      // 0: repeats exactly; 1: nothing in common.
      final total = energy0 + energy;
      d[lag] = total <= 0 ? 1 : sum / total;
    }
    // The minima after the signal first differs from itself, each with the
    // depth between the samples: a short period falls between two of them.
    var lag = 1;
    while (lag < maxLag && d[lag] < 0.5 && d[lag + 1] >= d[lag]) {
      lag++;
    }
    final minima = <({double lag, double depth})>[];
    for (lag = math.max(lag, minLag); lag < maxLag; lag++) {
      if (d[lag] <= d[lag - 1] && d[lag] < d[lag + 1]) {
        final (offset, depth) = _vertex(d[lag - 1], d[lag], d[lag + 1]);
        minima.add((lag: lag + offset, depth: math.max(0, depth)));
      }
    }
    if (minima.isEmpty) return null;
    final best = minima.map((m) => m.depth).reduce(math.min);
    if (best > _maxAperiodicity) return null;
    return minima.firstWhere((m) => m.depth <= best + _tolerance).lag;
  }

  /// The lag within [reach] of [around] where [signal] repeats best.
  double _fineLag(Float64List signal, double around, double reach) {
    final from = math.max(1, (around - reach).floor());
    final to = math.min(signal.length - _compared - 1, (around + reach).ceil());
    final d = [for (var lag = from; lag <= to; lag++) _difference(signal, lag)];
    var best = 0;
    for (var i = 1; i < d.length; i++) {
      if (d[i] < d[best]) best = i;
    }
    if (best == 0 || best == d.length - 1) return (from + best).toDouble();
    return from + best + _vertex(d[best - 1], d[best], d[best + 1]).$1;
  }

  double _difference(Float64List signal, int lag) {
    var sum = 0.0;
    for (var i = 0; i < _compared; i++) {
      final diff = signal[i] - signal[i + lag];
      sum += diff * diff;
    }
    return sum;
  }

  /// Offset and value of the lowest point of the parabola through three
  /// neighbours.
  static (double, double) _vertex(double a, double b, double c) {
    final curve = a - 2 * b + c;
    if (curve <= 0) return (0, b);
    final offset = (a - c) / (2 * curve);
    return (offset, b - (a - c) * offset / 4);
  }
}
