/// Chord fingerings for fretted instruments and keyboard voicings
/// (ADR-0012, phase 4). Fingerings are generated from the chord tones, so
/// no external chord library is needed.
library;

import 'chord.dart';
import 'chord_tones.dart';
import 'diagrams.dart';

/// A fretted string instrument.
class StringInstrument {
  const StringInstrument(
    this.name,
    this.tuning, {
    this.maxMuted = 2,
    this.rootInBass = true,
    this.bassLine = false,
  });

  final String name;

  /// Open string pitches as MIDI numbers, from the lowest string.
  final List<int> tuning;

  /// Strings that may be muted (only at the low end).
  final int maxMuted;

  /// Whether the lowest note must be the root (or the slash bass). Not for
  /// re-entrant tunings such as the ukulele, where chords are inverted.
  final bool rootInBass;

  /// A bass: plays only the lowest note and one more chord tone (#940).
  final bool bassLine;

  int get strings => tuning.length;

  static const guitar = StringInstrument('guitar', [40, 45, 50, 55, 59, 64]);

  /// Ukulele in re-entrant G-C-E-A tuning.
  static const ukulele = StringInstrument(
    'ukulele',
    [67, 60, 64, 69],
    maxMuted: 0,
    rootInBass: false,
  );

  /// Violin, G-D-A-E in fifths (as a mandolin). It has no frets: a "fret"
  /// is a semitone on the fingerboard. Chords are played across all four
  /// strings and are often inverted (#1495).
  static const violin = StringInstrument(
    'violin',
    [55, 62, 69, 76],
    maxMuted: 0,
    rootInBass: false,
  );

  /// Four-string bass, E-A-D-G.
  static const bass = StringInstrument(
    'bass',
    [28, 33, 38, 43],
    maxMuted: 3,
    bassLine: true,
  );

  /// Five-string bass with a low B string, B-E-A-D-G.
  static const bass5 = StringInstrument(
    'bass5',
    [23, 28, 33, 38, 43],
    maxMuted: 4,
    bassLine: true,
  );
}

/// A generated fingering: frets per string from the lowest (`null` =
/// muted, `0` = open), absolute fret numbers.
class Fingering {
  const Fingering(this.frets);

  final List<int?> frets;

  /// First fret to show in a diagram (1 for open positions).
  int get baseFret {
    final fretted = [
      for (final f in frets)
        if (f != null && f > 0) f,
    ];
    if (fretted.isEmpty) return 1;
    final highest = fretted.reduce((a, b) => a > b ? a : b);
    if (highest <= 4) return 1;
    return fretted.reduce((a, b) => a < b ? a : b);
  }

  /// As a [ChordDefinition] (frets relative to [baseFret]).
  ChordDefinition toDefinition(String name) {
    final base = baseFret;
    return ChordDefinition(
      name: name,
      baseFret: base,
      frets: [
        for (final f in frets)
          f == null
              ? null
              : f == 0
              ? 0
              : f - base + 1,
      ],
    );
  }
}

final _cache = <String, Fingering?>{};

/// Finds a playable fingering of [chord] on [instrument], preferring low
/// positions, open strings, small stretches and few muted strings. Returns
/// null if no fingering with all required tones exists within 12 frets.
Fingering? fingeringFor(Chord chord, StringInstrument instrument) {
  final cacheKey =
      '${instrument.name}:${chord.root.pitch}:${chord.suffix}:'
      '${chord.bass?.pitch}';
  return _cache.putIfAbsent(cacheKey, () => _search(chord, instrument));
}

Fingering? _search(Chord chord, StringInstrument instrument) {
  final tones = chordTones(chord);
  final allowed = tones.pitchClasses;
  // On a bass only the lowest note matters, plus the fifth of the chord
  // (also a diminished or augmented one) when it has one.
  final isBass = instrument.bassLine;
  final fifth = [7, 6, 8].where(tones.intervals.contains).firstOrNull;
  final required = isBass
      ? {tones.lowest, if (fifth != null) (tones.root + fifth) % 12}
      : tones.required;
  final strings = instrument.strings;

  Fingering? best;
  var bestScore = double.infinity;
  final frets = List<int?>.filled(strings, null);

  void evaluate() {
    final sounding = <int>[];
    var lowestPitch = 1 << 30;
    var lowestString = -1;
    for (var s = 0; s < strings; s++) {
      final f = frets[s];
      if (f == null) continue;
      final pitch = instrument.tuning[s] + f;
      sounding.add(pitch % 12);
      if (pitch < lowestPitch) {
        lowestPitch = pitch;
        lowestString = s;
      }
    }
    if (lowestString < 0) return;
    if (!sounding.toSet().containsAll(required)) return;
    if (instrument.rootInBass && lowestPitch % 12 != tones.lowest) return;
    // Muted strings only at the low end; a bass mutes the strings above
    // its notes as well, but never one between them (#940).
    var muted = 0;
    for (var s = 0; s < strings && frets[s] == null; s++) {
      muted++;
    }
    var mutedHigh = 0;
    if (isBass) {
      for (var s = strings - 1; s >= 0 && frets[s] == null; s--) {
        mutedHigh++;
      }
    }
    if (muted > instrument.maxMuted) return;
    if (frets
        .skip(muted)
        .take(strings - muted - mutedHigh)
        .any((f) => f == null)) {
      return;
    }
    if (isBass && sounding.length > 2) return;

    final fretted = [
      for (final f in frets)
        if (f != null && f > 0) f,
    ];
    final low = fretted.isEmpty ? 0 : fretted.reduce((a, b) => a < b ? a : b);
    final high = fretted.isEmpty ? 0 : fretted.reduce((a, b) => a > b ? a : b);
    final span = high - low;
    if (span > 3) return;
    // Fingers needed: a barre on the lowest fret counts as one finger.
    final atLow = fretted.where((f) => f == low).length;
    final fingers = fretted.length - (atLow > 1 ? atLow - 1 : 0);
    if (fingers > 4) return;

    final score =
        low * 1.2 + // prefer low positions
        span * 0.8 +
        fingers * 0.3 +
        muted * (isBass ? 0 : 1.5) -
        frets.where((f) => f == 0).length * 0.4 + // open strings sound full
        (sounding.length < strings - muted ? 0 : 0) +
        (tones.pitchClasses.length - sounding.toSet().length) * 1.0;
    if (score < bestScore) {
      bestScore = score;
      best = Fingering([...frets]);
    }
  }

  // Each window covers 4 frets starting at `start`; open strings always
  // allowed.
  for (var start = 1; start <= 12; start++) {
    void place(int s) {
      if (s == strings) {
        evaluate();
        return;
      }
      final open = instrument.tuning[s] % 12;
      final options = <int?>[null];
      if (allowed.contains(open)) options.add(0);
      for (var f = start; f < start + 4; f++) {
        if (allowed.contains((instrument.tuning[s] + f) % 12)) options.add(f);
      }
      for (final option in options) {
        frets[s] = option;
        place(s + 1);
      }
      frets[s] = null;
    }

    place(0);
    // A good open-position fingering is not beaten by higher positions.
    if (best != null && start >= 3 && bestScore < start * 1.2) break;
  }
  return best;
}

/// The finger (1–4) that stops a string [semitones] above the open string
/// in first position on an instrument tuned in fifths (#1499): the first
/// finger a semitone (low) or a whole tone above, the second three (low) or
/// four, the third five or six (high), the fourth seven. Null for the open
/// string and above first position.
int? firstPositionFinger(int semitones) => semitones < 1 || semitones > 7
    ? null
    : const [1, 1, 2, 2, 3, 3, 4][semitones - 1];

final _doubleStops = <String, Fingering?>{};

/// A double stop of [chord] on [instrument] (a violin, #1499): two chord
/// tones on adjacent strings in first position, the other strings not
/// played. A bow sustains two strings, not four.
///
/// The pair names the chord as well as two notes can: the third with the
/// root, or with the seventh (or sixth) when the chord has one; thirds and
/// sixths are preferred to fifths and seconds, low fingers and open strings
/// to high ones. The bass of a slash chord is left to the bass player.
/// Null when the chord has fewer than two tones.
Fingering? doubleStopFor(Chord chord, StringInstrument instrument) =>
    _doubleStops.putIfAbsent(
      '${instrument.name}:${chord.root.pitch}:${chord.suffix}',
      () => _doubleStop(chord, instrument),
    );

Fingering? _doubleStop(Chord chord, StringInstrument instrument) {
  final tones = chordTones(chord);
  // How much each tone says about the chord.
  final weights = <int, double>{};
  for (final interval in tones.intervals) {
    final weight = switch (interval) {
      0 => 2.0,
      // The third, or what a sus chord plays instead.
      3 || 4 || 2 || 5 => 3.0,
      9 || 10 || 11 => 2.5,
      6 || 7 || 8 => 1.0,
      _ => 0.5,
    };
    final pitch = (tones.root + interval) % 12;
    if (weight > (weights[pitch] ?? 0)) weights[pitch] = weight;
  }

  Fingering? best;
  var bestScore = double.negativeInfinity;
  for (var s = 0; s + 1 < instrument.strings; s++) {
    for (var low = 0; low <= 7; low++) {
      final lowWeight = weights[(instrument.tuning[s] + low) % 12];
      if (lowWeight == null) continue;
      for (var high = 0; high <= 7; high++) {
        final highPitch = instrument.tuning[s + 1] + high;
        final highWeight = weights[highPitch % 12];
        if (highWeight == null) continue;
        final apart = highPitch - instrument.tuning[s] - low;
        if (apart % 12 == 0) continue;
        final score =
            lowWeight +
            highWeight +
            switch (apart) {
              3 || 4 || 8 || 9 => 0.6, // thirds and sixths
              1 || 2 => -0.8,
              10 || 11 || 13 || 14 => -0.3,
              _ => 0.0,
            } -
            (low > high ? low : high) * 0.15 -
            // One finger across both strings (a fifth).
            (low == high && low > 0 ? 1.0 : 0.0) -
            (low == 7 || high == 7 ? 0.5 : 0.0) +
            (low == 0 ? 0.3 : 0.0) +
            (high == 0 ? 0.3 : 0.0);
        if (score > bestScore) {
          bestScore = score;
          best = Fingering([
            for (var i = 0; i < instrument.strings; i++)
              i == s
                  ? low
                  : i == s + 1
                  ? high
                  : null,
          ]);
        }
      }
    }
  }
  return best;
}

/// Keyboard voicing of [chord]: MIDI notes in root position around C4,
/// with the bass note of a slash chord below.
List<int> keyboardVoicing(Chord chord) {
  final tones = chordTones(chord);
  final root = 60 + tones.root;
  final notes = <int>[
    if (tones.bass != null) 48 + tones.bass!,
    for (final i in tones.intervals) root + i,
  ];
  return notes;
}
