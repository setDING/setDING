import 'song.dart';

/// What [token] sounds like, to compare chords of different parts of a
/// song (#1980): equal for chords written the same with the same
/// `{transpose}` in effect. Number chords (`[1]`, `[vi]`) also depend on the
/// `{key}`. Other text (annotations, `N.C.`) is compared as written.
Object soundingChord(ChordToken token) {
  if (token.isAnnotation) return token.raw;
  if (token.chord != null) return (token.raw, token.transpose % 12);
  if (_degree.hasMatch(token.raw)) return (token.raw, soundingKey(token));
  return token.raw;
}

/// The key in effect at [token], `{transpose}` included; only the
/// transposition when the song has no `{key}`.
Object soundingKey(ChordToken token) =>
    token.key?.transpose(token.transpose) ?? token.transpose % 12;

/// A chord written as a number or Roman numeral, e.g. `1`, `b7`, `(vi)`.
final _degree = RegExp(r'^\(?[#b♯♭]?([1-7]|[iv]+|[IV]+)(?![a-zA-Z]{3})');
