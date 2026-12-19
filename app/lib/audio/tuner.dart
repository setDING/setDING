import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'pitch_detector.dart';

/// What the tuner listens for (ADR-0085): any note ([chromatic]), or the
/// strings of a tuning.
@immutable
class Tuning {
  const Tuning({required this.id, required this.strings, this.name = ''});

  /// Stable key, stored as the last tuning chosen: the name of a built-in
  /// tuning, or `custom-` and a random id.
  final String id;

  /// The strings as MIDI notes (69 = A4), in the order of the instrument,
  /// the thickest first; empty for [chromatic].
  final List<int> strings;

  /// The name the user gave a custom tuning; empty for a built-in one,
  /// whose name is translated.
  final String name;

  bool get isCustom => id.startsWith(customPrefix);

  static const customPrefix = 'custom-';

  /// Strings a custom tuning can have.
  static const maxStrings = 12;

  /// Notes a string can have: C0 to B8.
  static const lowestNote = 12;
  static const highestNote = 119;

  /// Characters of the name of a custom tuning.
  static const maxNameLength = 40;

  static const chromatic = Tuning(id: 'chromatic', strings: []);
  static const guitar = Tuning(id: 'guitar', strings: [40, 45, 50, 55, 59, 64]);
  static const guitarDropD = Tuning(
    id: 'guitarDropD',
    strings: [38, 45, 50, 55, 59, 64],
  );
  static const guitarHalfStepDown = Tuning(
    id: 'guitarHalfStepDown',
    strings: [39, 44, 49, 54, 58, 63],
  );
  static const guitarDadgad = Tuning(
    id: 'guitarDadgad',
    strings: [38, 45, 50, 55, 57, 62],
  );
  static const guitarOpenG = Tuning(
    id: 'guitarOpenG',
    strings: [38, 43, 50, 55, 59, 62],
  );
  static const bass = Tuning(id: 'bass', strings: [28, 33, 38, 43]);
  static const bassHalfStepDown = Tuning(
    id: 'bassHalfStepDown',
    strings: [27, 32, 37, 42],
  );
  static const bass5 = Tuning(id: 'bass5', strings: [23, 28, 33, 38, 43]);
  static const bass5HalfStepDown = Tuning(
    id: 'bass5HalfStepDown',
    strings: [22, 27, 32, 37, 42],
  );

  /// G C E A with a high G (re-entrant).
  static const ukulele = Tuning(id: 'ukulele', strings: [67, 60, 64, 69]);
  static const violin = Tuning(id: 'violin', strings: [55, 62, 69, 76]);

  /// The built-in tunings in the order of the menu.
  static const builtIn = [
    chromatic,
    guitar,
    guitarDropD,
    guitarHalfStepDown,
    guitarDadgad,
    guitarOpenG,
    bass,
    bassHalfStepDown,
    bass5,
    bass5HalfStepDown,
    ukulele,
    violin,
  ];

  /// The standard tuning of the instrument of the settings; chromatic for
  /// an instrument without strings to tune.
  static Tuning of(String instrument, {required int bassStrings}) =>
      switch (instrument) {
        'guitar' => guitar,
        'bass' => bassStrings == 5 ? bass5 : bass,
        'ukulele' => ukulele,
        'violin' => violin,
        _ => chromatic,
      };

  /// The tuning with [id] among the built-in and the [custom] ones, or
  /// null.
  static Tuning? find(String id, List<Tuning> custom) {
    for (final tuning in [...builtIn, ...custom]) {
      if (tuning.id == id) return tuning;
    }
    return null;
  }

  /// Whether this can be stored as a custom tuning.
  bool get isValidCustom =>
      isCustom &&
      id.length > customPrefix.length &&
      name.trim().isNotEmpty &&
      name.length <= maxNameLength &&
      strings.isNotEmpty &&
      strings.length <= maxStrings &&
      strings.every((n) => n >= lowestNote && n <= highestNote);

  Tuning copyWith({String? name, List<int>? strings}) =>
      Tuning(id: id, name: name ?? this.name, strings: strings ?? this.strings);

  Map<String, Object> toJson() => {'id': id, 'name': name, 'strings': strings};

  /// A custom tuning from [json], or null when it is not a valid one.
  static Tuning? fromJson(Object? json) {
    if (json
        case {
          'id': final String id,
          'name': final String name,
          'strings': final List<Object?> strings,
        }
        when strings.every((s) => s is int)) {
      final tuning = Tuning(
        id: id,
        name: name,
        strings: List.unmodifiable(strings.cast<int>()),
      );
      return tuning.isValidCustom ? tuning : null;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is Tuning &&
      other.id == id &&
      other.name == name &&
      listEquals(other.strings, strings);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(strings));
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
  required Tuning tuning,
  required int referencePitch,
}) {
  final pitch = 69 + 12 * math.log(frequency / referencePitch) / math.ln2;
  final note = tuning.strings.isEmpty
      ? pitch.round()
      : tuning.strings.reduce(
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
