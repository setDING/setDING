import 'dart:math' as math;
import 'dart:typed_data';

import 'pitch_detector.dart';

/// What the tuner listens for (ADR-0085).
enum TunerMode {
  /// Any note.
  chromatic([]),

  /// E A D G B E.
  guitar([40, 45, 50, 55, 59, 64]),

  /// E A D G.
  bass([28, 33, 38, 43]),

  /// B E A D G.
  bass5([23, 28, 33, 38, 43]);

  const TunerMode(this.strings);

  /// The strings in standard tuning as MIDI notes (69 = A4), the lowest
  /// first; empty for [chromatic].
  final List<int> strings;

  /// The mode for the instrument of the settings.
  static TunerMode of(String instrument, {required int bassStrings}) =>
      switch (instrument) {
        'guitar' => guitar,
        'bass' => bassStrings == 5 ? bass5 : bass,
        _ => chromatic,
      };
}

/// A note and how far the sound is from it.
class TunerReading {
  const TunerReading({
    required this.note,
    required this.cents,
    required this.frequency,
  });

  /// The MIDI note aimed at: the nearest string, or the nearest note.
  final int note;

  /// Deviation from [note] in cents; negative is too low. With strings it
  /// can be more than 50.
  final double cents;
  final double frequency;

  /// Close enough that the ear hears no difference.
  static const inTuneCents = 3.0;

  bool get inTune => cents.abs() <= inTuneCents;

  /// Octave as musicians write it: A4 is the reference pitch.
  int get octave => note ~/ 12 - 1;
}

/// [frequency] as a note, with A4 at [referencePitch] Hz.
TunerReading readPitch(
  double frequency, {
  required TunerMode mode,
  required int referencePitch,
}) {
  final pitch = 69 + 12 * math.log(frequency / referencePitch) / math.ln2;
  final note = mode.strings.isEmpty
      ? pitch.round()
      : mode.strings.reduce(
          (a, b) => (b - pitch).abs() < (a - pitch).abs() ? b : a,
        );
  return TunerReading(
    note: note,
    cents: (pitch - note) * 100,
    frequency: frequency,
  );
}

/// Turns the stream of the microphone (16-bit little-endian PCM, mono) into
/// a steady pitch: the median of the last readings, so one wrong reading
/// does not make the needle jump.
class PitchTracker {
  PitchTracker({required int sampleRate})
    : _detector = PitchDetector(sampleRate: sampleRate),
      _hop = sampleRate ~/ 15 {
    _buffer = Float64List(_detector.windowSize);
  }

  final PitchDetector _detector;

  /// New samples between two readings.
  final int _hop;
  late final Float64List _buffer;
  var _filled = 0;
  var _fresh = 0;
  int? _oddByte;

  static const _kept = 5;

  /// Unclear readings in a row after which the note counts as gone.
  static const _patience = 5;
  final _recent = <double>[];
  var _misses = 0;

  /// The frequency heard now, or null.
  double? get frequency {
    // One or two readings can be the noise of the pick.
    if (_recent.length < 3) return null;
    final sorted = [..._recent]..sort();
    return sorted[sorted.length ~/ 2];
  }

  /// Takes the next [bytes] of the microphone; true when there was a new
  /// reading and [frequency] may have changed.
  bool add(Uint8List bytes) {
    var read = false;
    for (final byte in bytes) {
      final low = _oddByte;
      if (low == null) {
        _oddByte = byte;
        continue;
      }
      _oddByte = null;
      final value = low | byte << 8;
      _push((value >= 0x8000 ? value - 0x10000 : value) / 0x8000);
      if (_fresh >= _hop && _filled == _buffer.length) {
        _fresh = 0;
        _take(_detector.detect(_buffer));
        read = true;
      }
    }
    return read;
  }

  void _push(double sample) {
    if (_filled == _buffer.length) {
      // Makes room for a whole hop at once instead of per sample.
      final keep = _buffer.length - _hop;
      _buffer.setRange(0, keep, _buffer, _hop);
      _filled = keep;
    }
    _buffer[_filled++] = sample;
    _fresh++;
  }

  void _take(double? frequency) {
    if (frequency == null) {
      if (++_misses >= _patience) _recent.clear();
      return;
    }
    _misses = 0;
    _recent.add(frequency);
    if (_recent.length > _kept) _recent.removeAt(0);
  }
}
