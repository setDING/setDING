// The pieces of chord/lyrics lines, free of Flutter widgets: shared by the
// song widgets and the PDF export (ADR-0074 §2).
import 'package:chordpro/chordpro.dart';

final _wordPattern = RegExp(r'\S+\s*|\s+');

/// A word of a chord/lyrics line, with the chord above its start.
class LinePiece {
  const LinePiece(this.chordParts, this.chordMarkup, this.runs);

  /// Formatted chord, or null.
  final List<ChordPart>? chordParts;

  /// Formatted chord as plain text, or null.
  String? get chord => chordParts == null ? null : chordPartsText(chordParts!);

  /// Markup style of the chord (e.g. `[<b>C</b>]`).
  final MarkupStyle chordMarkup;

  /// The word with its markup runs (may be empty).
  final List<MarkupRun> runs;

  String get text => runs.map((r) => r.text).join();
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
  for (final segment in line.segments) {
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
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      pieces.add(
        LinePiece(
          i == 0 ? chord : null,
          chordMarkup,
          markup.slice(start + w.start, start + w.end),
        ),
      );
    }
  }
  return pieces;
}
