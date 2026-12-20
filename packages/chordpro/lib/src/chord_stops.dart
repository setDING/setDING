/// Where a chord sensibly stands in a lyric line: at the start of a word or
/// of a syllable (#1864).
library;

const _vowels = 'aeiouyäöüàâæáãåèéêëìíîïòóôõœøùúûýÿ';

/// Consonants that stay together at the start of a syllable.
const _onsets = {
  'bl', 'br', 'ch', 'cl', 'cr', 'dr', 'fl', 'fr', 'gl', 'gr', 'ph', 'pl', //
  'pr', 'qu', 'rh', 'sh', 'th', 'tr', 'vr', 'wh', 'kl', 'kr', 'ck', 'gn',
};

final _letters = RegExp(r"[\p{L}\p{M}'’]+", unicode: true);
final _words = RegExp(r'\S+');

bool _isSpace(String text, int at) =>
    at >= 0 && at < text.length && (text[at] == ' ' || text[at] == '\t');

/// [text] without the chord from [start] to [end], and the place it stood
/// at. Of the spaces around a chord in a gap between two words, one stays.
(String, int) liftChord(String text, int start, int end) =>
    _isSpace(text, start - 1) && _isSpace(text, end)
    ? (text.replaceRange(start, end + 1, ''), start - 1)
    : (text.replaceRange(start, end, ''), start);

/// [text] with [chord] (`[G]`) at the place [at], and the chord's start. In
/// a gap between two words, it gets a space on both sides.
(String, int) dropChord(String text, int at, String chord) {
  final gap =
      _isSpace(text, at) &&
      at > 0 &&
      !_isSpace(text, at - 1) &&
      text[at - 1] != '\n' &&
      text[at - 1] != ']';
  return (
    text.replaceRange(at, at, gap ? ' $chord' : chord),
    gap ? at + 1 : at,
  );
}

bool _isVowel(String word, int i) {
  final char = word[i];
  if (!_vowels.contains(char)) return false;
  // `qu` is a consonant, as is `y` before a vowel (`yes`, `beyond`).
  if (char == 'u' && i > 0 && word[i - 1] == 'q') return false;
  if (char == 'y' && i + 1 < word.length && _vowels.contains(word[i + 1])) {
    return false;
  }
  return true;
}

/// Starts of the syllables of [word] (letters only) after the first one, by
/// its vowels and consonants. It needs no dictionary and knows no language,
/// so a place may be off by a letter; a silent `e` counts as a syllable.
List<int> syllableStarts(String word) {
  final lower = word.toLowerCase();
  // Some scripts change their length in lower case; then words are enough.
  if (lower.length != word.length) return const [];
  final starts = <int>[];
  var i = 0;
  // To the end of the first group of vowels.
  while (i < lower.length && !_isVowel(lower, i)) {
    i++;
  }
  while (i < lower.length && _isVowel(lower, i)) {
    i++;
  }
  while (i < lower.length) {
    final from = i;
    while (i < lower.length && !_isVowel(lower, i)) {
      i++;
    }
    if (i == lower.length) break;
    var start = i - 1;
    if (start > from && _onsets.contains(lower.substring(start - 1, i))) {
      start--;
    }
    if (start > from && lower.substring(start - 1, i) == 'sch') start--;
    starts.add(start);
    while (i < lower.length && _isVowel(lower, i)) {
      i++;
    }
  }
  return starts;
}

/// The offsets in the lyric line [line] of ChordPro source at which a chord
/// sensibly stands: before each word and syllable, and at the end of the
/// line. Chords and markup tags in the line do not count as lyrics; an
/// offset is that of the letter, after a chord already there.
///
/// With [gaps], the spaces between two words are places too (#1887), for a
/// chord played between them: `Grössi [G] dini`. The offset is that of the
/// first space, or of the one after each chord already there.
List<int> chordStops(String line, {bool gaps = false}) {
  // The lyrics without chords and tags, with the offset of each character.
  final lyrics = StringBuffer();
  final offsets = <int>[];
  var i = 0;
  while (i < line.length) {
    final char = line[i];
    if (char == '[' || char == '<') {
      final close = line.indexOf(char == '[' ? ']' : '>', i);
      if (close > 0) {
        i = close + 1;
        continue;
      }
    }
    lyrics.write(char);
    offsets.add(i);
    i++;
  }
  final text = lyrics.toString();
  final stops = <int>{};
  for (final word in _words.allMatches(text)) {
    stops.add(word.start);
    for (final (n, part) in _letters.allMatches(word.group(0)!).indexed) {
      final start = word.start + part.start;
      // Parts of a word such as `hal-le`; marks in front of the word, e.g.
      // an opening quote, belong to it.
      if (n > 0) stops.add(start);
      for (final syllable in syllableStarts(part.group(0)!)) {
        stops.add(start + syllable);
      }
    }
  }
  final result = [for (final stop in stops) offsets[stop]];
  if (gaps) {
    final words = _words.allMatches(text).toList();
    for (var i = 1; i < words.length; i++) {
      final spaces = [
        for (var at = words[i - 1].end; at < words[i].start; at++) offsets[at],
      ];
      final chords = spaces.where((at) => line[at - 1] == ']');
      result.addAll(chords.isEmpty ? spaces.take(1) : chords);
    }
    result.sort();
  }
  return [...result, line.length];
}
