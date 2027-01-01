/// Turns bar lines and beat marks written as chords into annotations (#2213).
///
/// SongSelect writes bar lines and beats in chord brackets, also between
/// the lyrics:
///
/// ```text
/// [|] [Eb](You) Whoa [Gm7]     [|] [F]      [Bb]  [Bb/D] [|]
/// ```
///
/// They are no chords; the ChordPro specification marks such text with an
/// asterisk, and it shows the same:
///
/// ```text
/// [*|] [Eb](You) Whoa [Gm7]     [*|] [F]      [Bb]  [Bb/D] [*|]
/// ```
library;

import 'ccli_grid.dart';
import 'highlight.dart';
import 'markup.dart';

/// A bar line or beat mark in chord brackets, such as `[|]` or `[.]`.
class BarMark {
  const BarMark({required this.start, required this.end});

  /// Range in the source, with the brackets.
  final int start;
  final int end;

  @override
  String toString() => 'BarMark($start–$end)';
}

/// Only signs of bar lines, repeats and beats: `|`, `||:`, `:|`, `|.`, `.`,
/// `/ / /`. Anything with a letter or digit could be a mistyped chord.
final _barSigns = RegExp(r'^[|:./%\-\s]+$');

/// The bar lines and beat marks in [source] that are written as chords, in
/// source order. `[/]`, `[-]` and `[%]` are valid special chords, and lines
/// that can become a grid section are left to [findCcliGrids].
List<BarMark> findBarMarks(String source) {
  final marks = [
    for (final t in highlightChordPro(source))
      if (t.kind == SourceTokenKind.unknownChord &&
          _barSigns.hasMatch(
            stripMarkup(source.substring(t.start + 1, t.end - 1)),
          ))
        BarMark(start: t.start, end: t.end),
  ];
  if (marks.isEmpty) return marks;
  final grids = findCcliGrids(source);
  return [
    for (final m in marks)
      if (!grids.any((g) => m.start >= g.linesStart && m.end <= g.linesEnd)) m,
  ];
}

/// [source] with [marks] (from [findBarMarks], default all) written as
/// annotations: `[|]` becomes `[*|]`.
String convertBarMarks(String source, [List<BarMark>? marks]) {
  final out = StringBuffer();
  var last = 0;
  for (final mark in marks ?? findBarMarks(source)) {
    out
      ..write(source.substring(last, mark.start + 1))
      ..write('*');
    last = mark.start + 1;
  }
  out.write(source.substring(last));
  return out.toString();
}
