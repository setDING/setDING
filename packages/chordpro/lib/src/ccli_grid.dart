/// Converts CCLI SongSelect bar lines to grid sections (#481).
///
/// SongSelect writes instrumental parts as lines of chords and bar lines in
/// brackets, after a comment that names the part:
///
/// ```text
/// {comment: Instrumental}
/// [||:][G/B]  [C2]  [.]  [.][|][D(4)]  [Em7]  [.]  [.][|]
/// [|]   [Am7(4)]          [|][D7sus]               [:||]
/// ```
///
/// becomes
///
/// ```text
/// {start_of_grid shape="2x4" label="Instrumental"}
/// |: G/B C2 . . | D(4) Em7 . . |
/// | Am7(4) . . . | D7sus . . . :|
/// {end_of_grid}
/// ```
///
/// A verse, chorus or bridge that holds only bar lines becomes a grid
/// section as a whole and keeps its label (#1852).
library;

import 'directive.dart';
import 'directive_names.dart';

/// A block of CCLI bar lines in a source, with its grid section.
class CcliGrid {
  const CcliGrid({
    required this.start,
    required this.end,
    required this.linesStart,
    required this.linesEnd,
    required this.line,
    required this.replacement,
  });

  /// Range in the source that [replacement] replaces: the bar lines and,
  /// when it becomes the grid label, the comment before them, or the whole
  /// section that holds nothing else.
  final int start;
  final int end;

  /// Range of the bar lines alone, without the comment before them or the
  /// directives of their section.
  final int linesStart;
  final int linesEnd;

  /// Line number of the first bar line, starting at 1.
  final int line;

  /// The grid section.
  final String replacement;

  @override
  String toString() => 'CcliGrid(line $line, $start–$end)';
}

final _bracketLine = RegExp(r'^[ \t]*(?:\[[^\[\]]*\][ \t]*)+$');
final _bracket = RegExp(r'\[([^\[\]]*)\]');
final _ccliBar = RegExp(r'^(:?)(\|\|?)(:?)$');

/// The grid bar symbol of a CCLI bar token, or null if [token] is no bar.
String? _barSymbol(String token) {
  if (token == '|.' || token == '||.') return '|.';
  final m = _ccliBar.firstMatch(token);
  if (m == null) return null;
  final open = m.group(3)!.isNotEmpty;
  final close = m.group(1)!.isNotEmpty;
  if (open && close) return ':|:';
  if (open) return '|:';
  if (close) return ':|';
  return m.group(2);
}

/// Grid tokens of a CCLI bar line, or null if [line] is none: only
/// bracketed tokens, at least one bar line and one chord or mark.
List<String>? _gridTokens(String line) {
  if (!_bracketLine.hasMatch(line)) return null;
  final tokens = <String>[];
  var bars = 0;
  for (final m in _bracket.allMatches(line)) {
    final token = m.group(1)!.trim();
    if (token.isEmpty || token.contains(RegExp(r'\s'))) return null;
    if (token.startsWith('*')) return null;
    final bar = _barSymbol(token);
    if (bar != null) bars++;
    tokens.add(bar ?? token);
  }
  final cells = tokens.length - bars;
  return bars > 0 && cells > 0 ? tokens : null;
}

bool _isBar(String token) => _barSymbol(token) == token;

/// One grid row: bars and measures of cells.
typedef _Row = List<Object>; // String (bar) or List<String> (measure)

_Row _row(List<String> tokens) {
  final row = <Object>[];
  var measure = <String>[];
  void flush() {
    if (measure.isNotEmpty) row.add(measure);
    measure = <String>[];
  }

  for (final token in tokens) {
    if (_isBar(token)) {
      flush();
      row.add(token);
    } else {
      measure.add(token);
    }
  }
  flush();
  // A grid line starts and ends with a bar line: words before the first
  // bar are its left margin.
  if (row.first is! String) row.insert(0, '|');
  if (row.last is! String) row.add('|');
  return row;
}

/// [cells] filled up to [beats] cells: chords that divide the measure
/// evenly are spread over it (`C G` in 4 → `C . G .`), others are followed
/// by empty cells.
List<String> _fill(List<String> cells, int beats) {
  final n = cells.length;
  if (n >= beats) return cells;
  if (beats % n == 0) {
    final step = beats ~/ n;
    return [
      for (final cell in cells) ...[cell, for (var i = 1; i < step; i++) '.'],
    ];
  }
  return [...cells, for (var i = n; i < beats; i++) '.'];
}

String _gridSection(List<_Row> rows, String? label, String nl) {
  var beats = 1;
  var measures = 1;
  for (final row in rows) {
    var count = 0;
    for (final part in row) {
      if (part is List<String>) {
        count++;
        if (part.length > beats) beats = part.length;
      }
    }
    if (count > measures) measures = count;
  }
  final attributes = StringBuffer('shape="${measures}x$beats"');
  if (label != null && label.isNotEmpty) {
    attributes.write(' label="${label.replaceAll('"', "'")}"');
  }
  return [
    '{start_of_grid $attributes}',
    for (final row in rows)
      [
        for (final part in row)
          if (part is List<String>) _fill(part, beats).join(' ') else part,
      ].join(' '),
    '{end_of_grid}',
  ].join(nl);
}

/// Sections that become a grid when they hold only bar lines, with the
/// label of one that has none: a section without a label is named after its
/// environment, also in the song sequence.
const _convertibleSections = {
  'verse': 'Verse',
  'chorus': 'Chorus',
  'bridge': 'Bridge',
};

/// A line of the source: start, end (without line break) and text.
typedef _Line = (int, int, String);

/// The grid for the section [environment] that [start] opens in line
/// [first], or null if it holds anything but bar lines and blank lines, is
/// not closed, or has a selector or attributes the grid would lose.
CcliGrid? _sectionGrid(
  List<_Line> lines,
  int first,
  Directive start,
  String environment,
  String nl,
) {
  final defaultLabel = _convertibleSections[environment];
  if (defaultLabel == null || start.selector != null) return null;
  if (start.attributes.keys.any((key) => key != 'label')) return null;
  final rows = <_Row>[];
  int? firstRow;
  var lastRow = first;
  for (var i = first + 1; i < lines.length; i++) {
    final text = lines[i].$3.trim();
    if (text.isEmpty) continue;
    if (_gridTokens(text) case final tokens?) {
      rows.add(_row(tokens));
      firstRow ??= i;
      lastRow = i;
      continue;
    }
    final end = text.startsWith('{') ? parseDirective(text) : null;
    if (end == null || firstRow == null || end.selector != null) return null;
    if (end.name != 'end_of_$environment' &&
        shortSectionEnds[end.name] != environment) {
      return null;
    }
    // The label as written: `\n` in it stays a line break.
    final label = (start.attributes['label'] ?? start.plainArgument).trim();
    return CcliGrid(
      start: lines[first].$1,
      end: lines[i].$2,
      linesStart: lines[firstRow].$1,
      linesEnd: lines[lastRow].$2,
      line: firstRow + 1,
      replacement: _gridSection(rows, label.isEmpty ? defaultLabel : label, nl),
    );
  }
  return null;
}

/// Whether a `{chorus}` in [lines] repeats a chorus.
bool _recallsChorus(List<_Line> lines) => lines.any((line) {
  final text = line.$3.trim();
  return text.startsWith('{') && parseDirective(text)?.name == 'chorus';
});

/// The blocks of CCLI bar lines in [source], in source order. In a verse,
/// chorus or bridge they count only when the section holds nothing else,
/// and a chorus not when `{chorus}` recalls it; lines inside other
/// environments such as `{start_of_grid}` are left alone.
List<CcliGrid> findCcliGrids(String source) {
  final nl = source.contains('\r\n') ? '\r\n' : '\n';
  final lines = <_Line>[];
  var offset = 0;
  while (true) {
    var end = source.indexOf('\n', offset);
    final last = end < 0;
    if (last) end = source.length;
    var textEnd = end;
    if (textEnd > offset && source[textEnd - 1] == '\r') textEnd--;
    lines.add((offset, textEnd, source.substring(offset, textEnd)));
    if (last) break;
    offset = end + 1;
  }

  final grids = <CcliGrid>[];
  String? environment;
  var i = 0;
  while (i < lines.length) {
    final text = lines[i].$3;
    final trimmed = text.trim();
    if (trimmed.startsWith('{')) {
      final d = parseDirective(trimmed);
      if (d != null) {
        final name = d.name;
        if (environment == null) {
          if (name.startsWith('start_of_')) {
            environment = name.substring(9);
          } else if (shortSectionStarts[name] case final env?) {
            environment = env;
          }
          if (environment != null) {
            final grid = _sectionGrid(lines, i, d, environment, nl);
            if (grid != null &&
                (environment != 'chorus' || !_recallsChorus(lines))) {
              grids.add(grid);
            }
          }
        } else if (name == 'end_of_$environment' ||
            shortSectionEnds[name] == environment) {
          environment = null;
        }
      }
      i++;
      continue;
    }
    if (environment != null || _gridTokens(text) == null) {
      i++;
      continue;
    }
    final first = i;
    final rows = <_Row>[];
    while (i < lines.length) {
      final tokens = _gridTokens(lines[i].$3);
      if (tokens == null) break;
      rows.add(_row(tokens));
      i++;
    }
    final lastLine = lines[i - 1];

    // The comment before the block names the part; it becomes the grid
    // label unless lyrics follow the block in the same part.
    String? label;
    var start = lines[first].$1;
    if (first > 0) {
      final before = lines[first - 1].$3.trim();
      final d = before.startsWith('{') ? parseDirective(before) : null;
      final after = i < lines.length ? lines[i].$3.trim() : '';
      final partEnds = after.isEmpty || after.startsWith('{');
      if (d != null &&
          d.selector == null &&
          commentDirectives.containsKey(d.name) &&
          d.name != 'highlight' &&
          partEnds) {
        label = d.plainArgument;
        start = lines[first - 1].$1;
      }
    }
    grids.add(
      CcliGrid(
        start: start,
        end: lastLine.$2,
        linesStart: lines[first].$1,
        linesEnd: lastLine.$2,
        line: first + 1,
        replacement: _gridSection(rows, label, nl),
      ),
    );
  }
  return grids;
}

/// [source] with [grids] (from [findCcliGrids], default all) replaced by
/// grid sections.
String convertCcliGrids(String source, [List<CcliGrid>? grids]) {
  var result = source;
  for (final grid in (grids ?? findCcliGrids(source)).reversed) {
    result = result.replaceRange(grid.start, grid.end, grid.replacement);
  }
  return result;
}
