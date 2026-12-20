/// Setting, moving and deleting single chords in ChordPro source, for the
/// chord mode of the editor's preview (#1865). The text stays the source of
/// truth (ADR-0003): only `[…]` in lyric lines changes.
library;

import 'chord.dart';
import 'chord_stops.dart';
import 'completion.dart';
import 'editing.dart';
import 'highlight.dart';
import 'source_metadata.dart';

/// A place for a chord in the source: the chord's `[…]` from [start] to
/// [end], or the empty place [start] in front of a syllable without one.
class ChordSpot {
  const ChordSpot(this.start, this.end);

  final int start;
  final int end;

  bool get hasChord => end > start;

  /// Whether it is in the gap between two words of [text] (#1887).
  bool isGapIn(String text) =>
      end < text.length && (text[end] == ' ' || text[end] == '\t');

  /// What is between the brackets in [text], null without a chord.
  String? nameIn(String text) =>
      hasChord ? text.substring(start + 1, end - 1) : null;

  @override
  bool operator ==(Object other) =>
      other is ChordSpot && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'ChordSpot($start, $end)';
}

/// Spaces and chords up to a space.
final _gap = RegExp(r'^[ \t](?:[ \t]|\[[^\]]*\])*[ \t]$');

/// Start and end of line number [line] of [text], null when it has none.
(int, int)? _lineRange(String text, int line) {
  var start = 0;
  for (var i = 0; i < line; i++) {
    final next = text.indexOf('\n', start);
    if (next < 0) return null;
    start = next + 1;
  }
  final end = text.indexOf('\n', start);
  return (start, end < 0 ? text.length : end);
}

/// The spot for a tap on the rendered line number [line] of [text]: the
/// chord shown above the character [textIndex] of its lyrics ([onChord],
/// the [nth] one there), else the syllable or word that character belongs
/// to, with its chord if it has one. Null in lines that are no lyrics.
ChordSpot? chordSpotAt(
  String text,
  int line,
  int textIndex, {
  bool onChord = false,
  int nth = 0,
}) {
  final range = _lineRange(text, line);
  if (range == null) return null;
  final (lineStart, lineEnd) = range;
  final source = text.substring(lineStart, lineEnd);
  final trimmed = source.trimLeft();
  if (trimmed.startsWith('{') || trimmed.startsWith('#')) return null;
  if (onChord) {
    var at = sourceColumn(source, textIndex, atChord: true);
    for (var i = 0; at < source.length && source[at] == '['; i++) {
      final close = source.indexOf(']', at) + 1;
      if (close == 0) break;
      if (i == nth) return ChordSpot(lineStart + at, lineStart + close);
      at = close;
    }
    // A chord the line only borrows from an earlier verse: its place.
  }
  final column = sourceColumn(source, textIndex);
  var stop = column;
  if (column < source.length) {
    stop = 0;
    for (final s in chordStops(source, gaps: true)) {
      if (s <= column && s > stop) stop = s;
      // A space before the chord in the same gap.
      if (s > column &&
          s < source.length &&
          _gap.hasMatch(source.substring(column, s + 1))) {
        stop = s;
        break;
      }
    }
  }
  return chordSpotAtOffset(text, lineStart + stop);
}

/// The spot at [offset] of [text]: the chord that ends there, or the place
/// without one.
ChordSpot chordSpotAtOffset(String text, int offset) {
  final lineStart = offset == 0 ? 0 : text.lastIndexOf('\n', offset - 1) + 1;
  if (offset > lineStart && text[offset - 1] == ']') {
    final open = text.lastIndexOf('[', offset - 1);
    if (open >= lineStart) return ChordSpot(open, offset);
  }
  return ChordSpot(offset, offset);
}

/// Line number and range in the line's text without chords and markup of
/// the syllable [spot] stands at, the inverse of [chordSpotAt], and how
/// many chords stand right before it (`nth`). The range is empty at the end
/// of the line.
({int line, int start, int end, int nth}) chordSpotText(
  String text,
  ChordSpot spot,
) {
  final line = '\n'.allMatches(text.substring(0, spot.start)).length;
  final (lineStart, lineEnd) = _lineRange(text, line)!;
  final source = text.substring(lineStart, lineEnd);
  int index(int column) {
    // The first character of the lyrics that is not before the column.
    for (var i = 0; i <= source.length; i++) {
      if (sourceColumn(source, i) >= column) return i;
    }
    return source.length;
  }

  final from = spot.end - lineStart;
  final next = chordStops(source, gaps: true).where((s) => s > from);
  final to = next.isEmpty ? from : next.reduce((a, b) => a < b ? a : b);
  var nth = 0;
  for (
    var at = spot.start - lineStart;
    at > 0 && source[at - 1] == ']';
    nth++
  ) {
    at = source.lastIndexOf('[', at - 1);
  }
  return (line: line, start: index(from), end: index(to), nth: nth);
}

/// [text] with the chord [name] at [spot], replacing the one there, and the
/// spot of the new chord. Null when [name] is already there.
(String, ChordSpot)? setChord(String text, ChordSpot spot, String name) {
  if (spot.nameIn(text) == name) return null;
  final chord = '[$name]';
  if (!spot.hasChord) {
    final (result, start) = dropChord(text, spot.start, chord);
    return (result, ChordSpot(start, start + chord.length));
  }
  return (
    text.replaceRange(spot.start, spot.end, chord),
    ChordSpot(spot.start, spot.start + chord.length),
  );
}

/// [text] without the chord at [spot], and its place.
(String, ChordSpot)? removeChord(String text, ChordSpot spot) {
  if (!spot.hasChord) return null;
  final (result, at) = liftChord(text, spot.start, spot.end);
  return (result, ChordSpot(at, at));
}

/// [text] with the chord at [from] moved to [to], where it replaces the
/// chord there, and its new spot. Null when nothing moves.
(String, ChordSpot)? moveChordTo(String text, ChordSpot from, ChordSpot to) {
  if (!from.hasChord || from == to || from.end == to.start && !to.hasChord) {
    return null;
  }
  final chord = text.substring(from.start, from.end);
  (String, int) put(String text) => to.hasChord
      ? (text.replaceRange(to.start, to.end, chord), to.start)
      : dropChord(text, to.start, chord);
  if (to.start >= from.end) {
    final (placed, at) = put(text);
    final (result, _) = liftChord(placed, from.start, from.end);
    final start = at - (placed.length - result.length);
    return (result, ChordSpot(start, start + chord.length));
  }
  final (result, start) = put(liftChord(text, from.start, from.end).$1);
  return (result, ChordSpot(start, start + chord.length));
}

/// The chords to choose from for the song [source]: its own by use, the
/// most frequent first, then the common ones of its key it does not have.
List<String> chordsByUse(String source) {
  final uses = <String, int>{};
  for (final token in highlightChordPro(source)) {
    if (token.kind != SourceTokenKind.chord) continue;
    // Neighbouring chords are one token: `[C][G]`.
    for (final m in RegExp(
      r'\[([^\]]*)\]',
    ).allMatches(source.substring(token.start, token.end))) {
      final name = m.group(1)!.trim();
      if (Chord.tryParse(name) != null) uses[name] = (uses[name] ?? 0) + 1;
    }
  }
  final order = uses.keys.toList();
  final names = [...order]
    ..sort((a, b) {
      final byUse = uses[b]!.compareTo(uses[a]!);
      return byUse != 0 ? byUse : order.indexOf(a).compareTo(order.indexOf(b));
    });
  final key = Key.tryParse(sourceMetadata(source, 'key') ?? '');
  return {...names, ...commonChords(key)}.toList();
}
