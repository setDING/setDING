// The pieces of chord/lyrics lines, free of Flutter widgets: shared by the
// song widgets and the PDF export (ADR-0074 §2).
import 'package:chordpro/chordpro.dart';

final _wordPattern = RegExp(r'\S+\s*|\s+');

/// A letter or digit: only these are syllables of a word (#1542).
final _wordChar = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// A word of a chord/lyrics line, with the chord above its start.
class LinePiece {
  const LinePiece(
    this.chordParts,
    this.chordMarkup,
    this.runs, {
    this.root,
    this.lead = const [],
    this.joinsNext = false,
  });

  /// Formatted chord, or null.
  final List<ChordPart>? chordParts;

  /// Formatted chord as plain text, or null.
  String? get chord => chordParts == null ? null : chordPartsText(chordParts!);

  /// Markup style of the chord (e.g. `[<b>C</b>]`).
  final MarkupStyle chordMarkup;

  /// The word with its markup runs (may be empty), without [lead].
  final List<MarkupRun> runs;

  /// A chord over a space (`[Am7b5] Es`): the root of the chord (`A`) and
  /// the spaces under it. The word starts behind the root or the spaces,
  /// whichever is wider, and the rest of the chord hangs over the word
  /// (#1379). Null and empty otherwise.
  final String? root;
  final List<MarkupRun> lead;

  /// Whether a chord splits a word after this piece: it ends and the next
  /// piece begins without a space, e.g. `wür[A]dig` (#1542). Where the
  /// chord above leaves a gap behind the piece, a hyphen joins the
  /// syllables. False when the text has a hyphen of its own at the split.
  final bool joinsNext;

  /// The spaces of [lead] as plain text.
  String get leadText => lead.map((r) => r.text).join();

  String get text => leadText + runs.map((r) => r.text).join();
}

/// Where the hyphen of a syllable with [LinePiece.joinsNext] starts, from
/// the start of its piece: centred in the gap between the syllable
/// ([textWidth] wide) and the end of the piece ([pieceWidth], as wide as
/// its chord). Null when the gap has no room for the hyphen with [padding]
/// on each side: the gap stays empty and no line gets wider (#1542).
double? hyphenOffset({
  required double pieceWidth,
  required double textWidth,
  required double hyphenWidth,
  required double padding,
}) {
  final gap = pieceWidth - textWidth;
  if (gap < hyphenWidth + 2 * padding) return null;
  return textWidth + (gap - hyphenWidth) / 2;
}

/// The chord of column [i] of a stacked line: in parentheses when only
/// some verses have it (#1913), with [stackedChordMark] below.
List<ChordPart> stackedChordParts(
  StackedLine line,
  int i,
  ChordFormatter formatter,
) {
  final parts = formatter.formatParts(line.chords[i]!);
  if (line.only[i] == null) return parts;
  return [const ChordPart('('), ...parts, const ChordPart(')')];
}

/// Size of the verse numbers below a chord only some verses of a stacked
/// line have (#1913), relative to the chord.
const stackedMarkScale = 0.6;

/// The verses that have the chord of column [i] of a stacked line when
/// not all of them have it, written like the row numbers: `2.`, `1,3.`
/// (#1913); null when every verse has it.
String? stackedChordMark(StackedLine line, int i) {
  final verses = line.only[i];
  return verses == null ? null : '${verses.join(',')}.';
}

/// The columns of [line] to show: all but an empty first one (no chord,
/// no text before the first chord in any verse).
List<int> stackedColumns(StackedLine line) => [
  for (var i = 0; i < line.chords.length; i++)
    if (i > 0 ||
        line.chords[i] != null ||
        line.rows.any((r) => (r.cells?[i] ?? '').isNotEmpty))
      i,
];

/// Splits a lyrics line into word pieces (so lines can wrap between
/// words); the chord of a segment sits on its first word. Markup may span
/// several segments.
List<LinePiece> chordLinePieces(LyricLine line, ChordFormatter formatter) {
  final raw = line.segments.map((s) => s.text).join();
  final markup = parseMarkup(raw);
  final plain = markup.plain;
  final pieces = <LinePiece>[];
  var rawPos = 0;
  for (final (index, segment) in line.segments.indexed) {
    final start = markup.plainIndex(rawPos);
    rawPos += segment.text.length;
    final end = markup.plainIndex(rawPos);
    final chordToken = segment.chord;
    final chord = chordToken == null ? null : formatter.formatParts(chordToken);
    final chordMarkup = chordToken == null
        ? MarkupStyle.plain
        : chordMarkupStyle(chordToken);
    final words = _wordPattern.allMatches(plain.substring(start, end)).toList();
    if (words.isEmpty) {
      pieces.add(LinePiece(chord, chordMarkup, const []));
      continue;
    }
    // A chord over a space followed by a word: one piece, the word
    // indented by the root (#1379).
    final overSpace =
        chordToken != null &&
        words.length > 1 &&
        words.first.group(0)!.trim().isEmpty;
    final firstWord = overSpace ? 1 : 0;
    // The segment ends inside a word that goes on under the next chord.
    final joins =
        index + 1 < line.segments.length &&
        end > start &&
        end < plain.length &&
        _wordChar.hasMatch(plain[end - 1]) &&
        _wordChar.hasMatch(plain[end]);
    for (var i = firstWord; i < words.length; i++) {
      final w = words[i];
      final first = i == firstWord;
      pieces.add(
        LinePiece(
          first ? chord : null,
          chordMarkup,
          markup.slice(start + w.start, start + w.end),
          root: first && overSpace ? formatter.rootText(chordToken) : null,
          lead: first && overSpace
              ? markup.slice(start + words.first.start, start + w.start)
              : const [],
          joinsNext: joins && i == words.length - 1,
        ),
      );
    }
  }
  return pieces;
}
