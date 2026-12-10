/// A key suggested from the chords of a song without `{key}` (#919,
/// ADR-0056). Only a suggestion: a person confirms it before it is written,
/// and it is never used in place of a missing `{key}`.
library;

import 'chord.dart';
import 'grid.dart';
import 'song.dart';

/// The key that fits the chords of a song best, and the runner-up when it
/// fits nearly as well (typically the relative minor or major).
class KeyGuess {
  const KeyGuess(this.key, {this.alternative});

  final Key key;

  /// A second key that fits almost as well; null when [key] is clear.
  final Key? alternative;

  @override
  bool operator ==(Object other) =>
      other is KeyGuess && other.key == key && other.alternative == alternative;

  @override
  int get hashCode => Object.hash(key, alternative);

  @override
  String toString() => alternative == null ? '$key' : '$key (or $alternative)';
}

/// The fewest different chords that make a guess worthwhile: two chords fit
/// too many keys.
const minChordsForKeyGuess = 3;

/// The runner-up is offered when it scores at least this share of the best.
const _alternativeShare = 0.75;

/// Extra weight of the tonic chord as first or last chord, as a share of
/// the number of chords: songs usually start and end on the tonic.
const _tonicBonus = 0.3;

/// Guesses the key of [song] from its chords; null when there are too few
/// chords (see [minChordsForKeyGuess]).
///
/// Only chords before the first `{key}` count (chords after it belong to the
/// key it names), so a song with `{key}` at the top gets no guess. The
/// chords are taken as written: `{capo}` and `{transpose}` do not change
/// them, as `{key}` names the key of the written chords.
///
/// Each of the 24 keys scores every chord by its degree in that key: the
/// tonic, subdominant and dominant most, the other diatonic chords less and
/// the usual borrowed chords (`bVII` in major, the major `V` in minor) a
/// little. The tonic chord as first and as last chord adds a bonus.
KeyGuess? guessKey(Song song) {
  final chords = _chordsBeforeKey(song);
  if (!_enoughChords(chords)) return null;
  return _guess(_scores(chords));
}

/// The stated key does not fit when it scores less than this share of the
/// key that fits the chords best (#1751).
const _mismatchShare = 0.5;

/// The first `{key}` of [song] (`stated`) and the keys that fit the chords
/// under it (`fitting`) when the stated key clearly does not fit them, such
/// as `{key: Ab}` over chords in G (#1751); otherwise null. `capo` is the
/// song's `{capo}` when the stated key is the sounding key of the fitting
/// one (the chords are capo shapes, but `{key}` names the key of the
/// shapes, ADR-0012), otherwise 0.
///
/// The chords count from the first `{key}` up to the next one, so a
/// modulation with its own `{key}` is not held against the first. The
/// scores are those of [guessKey]; the stated key does not fit when it
/// scores less than half of the best key and is neither that key, its
/// runner-up nor the relative major or minor of one of them (relative keys
/// share their chords). Too few different chords (see
/// [minChordsForKeyGuess]) never mismatch.
({Key stated, KeyGuess fitting, int capo})? keyMismatch(Song song) {
  final under = _chordsUnderFirstKey(song);
  if (under == null) return null;
  final (stated, chords) = under;
  if (!_enoughChords(chords)) return null;
  final scores = _scores(chords);
  final guess = _guess(scores);
  if (guess == null) return null;
  final fitting = [guess.key, ?guess.alternative];
  if (fitting.any((k) => k == stated || _relative(k) == stated)) return null;
  final best = scores.first.$2;
  final own = scores.where((s) => s.$1 == stated).firstOrNull?.$2 ?? 0;
  if (own >= best * _mismatchShare) return null;
  // A common mistake: {key} names the sounding key although the chords are
  // the shapes for the song's {capo} (ADR-0012).
  final capo = song.capoFret;
  final sounding = capo > 0 && fitting.any((k) => k.transpose(capo) == stated);
  return (stated: stated, fitting: guess, capo: sounding ? capo : 0);
}

/// The relative minor of a major key and the relative major of a minor key.
Key _relative(Key key) =>
    Key(key.tonic, minor: !key.minor).transpose(key.minor ? 3 : -3);

bool _enoughChords(List<Chord> chords) =>
    {for (final c in chords) (c.root.pitch, _quality(c))}.length >=
    minChordsForKeyGuess;

/// Every key that fits [chords] at all with its score, best first.
List<(Key, double)> _scores(List<Chord> chords) {
  final candidates = <(Key, double)>[];
  for (final minor in [false, true]) {
    for (var tonic = 0; tonic < 12; tonic++) {
      final fits = minor ? _minorFits : _majorFits;
      var score = 0.0;
      for (final c in chords) {
        score += fits[(_quality(c), (c.root.pitch - tonic) % 12)] ?? 0;
      }
      bool isTonic(Chord c) =>
          c.root.pitch == tonic && _quality(c) == (minor ? _Q.minor : _Q.major);
      final bonus = _tonicBonus * chords.length;
      if (isTonic(chords.first)) score += bonus;
      if (isTonic(chords.last)) score += bonus;
      if (score > 0) {
        candidates.add((
          Key(const Note(0), minor: minor).transpose(tonic),
          score,
        ));
      }
    }
  }
  // Stable on ties: major before minor, then by pitch from C.
  candidates.sort((a, b) => b.$2.compareTo(a.$2));
  return candidates;
}

/// The best of [scores] and the runner-up when it fits nearly as well.
KeyGuess? _guess(List<(Key, double)> scores) {
  if (scores.isEmpty) return null;
  final (best, bestScore) = scores.first;
  final runnerUp = scores.length > 1 ? scores[1] : null;
  return KeyGuess(
    best,
    alternative:
        runnerUp != null && runnerUp.$2 >= bestScore * _alternativeShare
        ? runnerUp.$1
        : null,
  );
}

/// The first `{key}` of [song] and the parsed chords under it, up to the
/// next key; null without `{key}`.
(Key, List<Chord>)? _chordsUnderFirstKey(Song song) {
  Key? stated;
  final result = <Chord>[];
  // False once a chord under another key is reached.
  bool add(ChordToken? token) {
    if (token == null || token.isAnnotation) return true;
    final key = token.key;
    if (key == null) return true;
    stated ??= key;
    if (key != stated) return false;
    if (token.chord case final chord?) result.add(chord);
    return true;
  }

  for (final t in _chordTokens(song)) {
    if (!add(t)) break;
  }
  return stated == null ? null : (stated!, result);
}

/// The chord tokens of [song] in order, of lyrics and grids.
Iterable<ChordToken?> _chordTokens(Song song) sync* {
  for (final section in song.sections) {
    for (final line in section.lines) {
      switch (line) {
        case LyricLine(:final segments):
          for (final s in segments) {
            yield s.chord;
          }
        case GridLine(:final row):
          for (final t in row.tokens) {
            if (t is GridChords) yield* t.chords;
          }
        default:
      }
    }
  }
}

/// The parsed chords of [song] in order, up to the first `{key}`.
List<Chord> _chordsBeforeKey(Song song) {
  final result = <Chord>[];
  // False once a chord under a `{key}` is reached.
  bool add(ChordToken? token) {
    if (token == null || token.isAnnotation) return true;
    if (token.key != null) return false;
    if (token.chord case final chord?) result.add(chord);
    return true;
  }

  for (final t in _chordTokens(song)) {
    if (!add(t)) break;
  }
  return result;
}

/// The chord quality as far as the key is concerned.
enum _Q { major, minor, diminished }

_Q _quality(Chord chord) => switch (chord.parsedSuffix?.quality) {
  ChordQuality.diminished || ChordQuality.halfDiminished => _Q.diminished,
  _ when chord.isMinor => _Q.minor,
  _ => _Q.major,
};

/// How well a chord of a quality fits on a degree (semitones above the
/// tonic) of a major key.
const _majorFits = {
  (_Q.major, 0): 3.0, // I
  (_Q.minor, 2): 1.5, // ii
  (_Q.minor, 4): 1.0, // iii
  (_Q.major, 5): 2.0, // IV
  (_Q.major, 7): 2.5, // V
  (_Q.minor, 9): 1.5, // vi
  (_Q.diminished, 11): 1.0, // vii°
  (_Q.major, 10): 1.0, // bVII (Mixolydian, rock)
  (_Q.major, 2): 0.5, // II (secondary dominant)
  (_Q.minor, 5): 0.5, // iv (borrowed from minor)
};

/// How well a chord of a quality fits on a degree of a minor key.
const _minorFits = {
  (_Q.minor, 0): 3.0, // i
  (_Q.diminished, 2): 1.0, // ii°
  (_Q.major, 3): 1.5, // bIII
  (_Q.minor, 5): 2.0, // iv
  (_Q.minor, 7): 1.0, // v
  (_Q.major, 7): 2.0, // V (harmonic minor)
  (_Q.major, 8): 1.5, // bVI
  (_Q.major, 10): 1.5, // bVII
  (_Q.major, 5): 0.5, // IV (Dorian)
};
