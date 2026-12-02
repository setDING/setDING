/// Long rows of grid sections split at bar lines (#1426): a row of more than
/// [gridRowMaxMeasures] bars becomes rows of about equal numbers of
/// measures, the longer ones first, e.g. 8 bars into 4 + 4 and 7 into
/// 4 + 3. The song PDF splits rows the same way when they would not fit its
/// column (`splitGridRow`, #1425); the editor offers it as a conversion so
/// the source itself reads four bars a row.
///
/// ```text
/// | Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . | Bb5 . . . | x2
/// ```
///
/// becomes
///
/// ```text
/// | Bb5 . . . | Bb5 . . . | Bb5 . . . |
/// | Bb5 . . . | Bb5 . . . | Bb5 . . . | x2
/// ```
///
/// The bar line between two parts ends the one row and starts the next; a
/// repeat or volta sign at that place is divided between them (`:|:` ends
/// the one with `:|` and starts the next with `|:`). The left margin stays
/// on the first part, the right margin on the last. A strum row
/// (`| s …`) is split together with the chord row above it, interleaved.
library;

import 'directive.dart';
import 'directive_names.dart';
import 'grid.dart';

/// Rows of grid sections with more measures than this are long.
const gridRowMaxMeasures = 4;

/// Sizes of [parts] parts of [measures] measures, as equal as possible,
/// the longer ones first: 7 into 2 parts is `[4, 3]`.
List<int> gridPartSizes(int measures, int parts) => [
  for (var p = 0; p < parts; p++)
    measures ~/ parts + (p < measures % parts ? 1 : 0),
];

/// How a bar line where a row is split ends the first part and starts the
/// next: a repeat end stays on the first, a repeat start or volta goes to
/// the next.
(String end, String start) splitGridBar(String symbol) {
  if (symbol == ':|:') return (':|', '|:');
  if (symbol == '|:') return ('|', '|:');
  final repeatEnd = RegExp(r'^:\|(\d+>?)$').firstMatch(symbol);
  if (repeatEnd != null) return (':|', '|${repeatEnd.group(1)}');
  if (symbol.startsWith(':|')) return (symbol, '|');
  if (RegExp(r'^\|\d').hasMatch(symbol)) return ('|', symbol);
  if (symbol == '||' || symbol == '|.') return (symbol, '|');
  return (symbol, symbol);
}

/// [row] split at its bar lines into [parts] rows of about equal numbers
/// of measures, the longer ones first (`gridPartSizes`). Fewer parts when
/// the row has fewer measures; the row itself when [parts] is 1 or less.
List<GridRow> splitGridRow(GridRow row, int parts) {
  final bars = [
    for (final (i, t) in row.tokens.indexed)
      if (t is GridBar) i,
  ];
  final measures = bars.length - 1;
  if (parts <= 1 || measures < 2) return [row];
  final sizes = gridPartSizes(measures, parts > measures ? measures : parts);
  final result = <GridRow>[];
  var first = 0;
  for (final (p, size) in sizes.indexed) {
    final last = first + size;
    final isFirst = p == 0;
    final isLast = p == sizes.length - 1;
    final tokens = row.tokens.sublist(
      isFirst ? 0 : bars[first],
      isLast ? row.tokens.length : bars[last] + 1,
    );
    if (!isFirst) {
      final (_, start) = splitGridBar((tokens.first as GridBar).symbol);
      tokens[0] = GridBar(start);
    }
    if (!isLast) {
      final (end, _) = splitGridBar((tokens.last as GridBar).symbol);
      tokens[tokens.length - 1] = GridBar(end);
    }
    result.add(
      GridRow(
        leftMargin: isFirst ? row.leftMargin : null,
        tokens: tokens,
        rightMargin: isLast ? row.rightMargin : null,
        strum: row.strum,
        hideBars: row.hideBars,
      ),
    );
    first = last;
  }
  return result;
}

/// A long row of a grid section in the source (with the strum rows below
/// it) and the rows it is split into.
class LongGridRow {
  const LongGridRow({
    required this.start,
    required this.end,
    required this.line,
    required this.measures,
    required this.replacement,
  });

  /// Range in the source that [replacement] replaces: the chord row and
  /// its strum rows, without the line break after the last.
  final int start;
  final int end;

  /// Line number of the chord row, starting at 1.
  final int line;

  /// Measures of the row before the split.
  final int measures;

  /// The split rows, interleaved with their strum rows.
  final String replacement;

  @override
  String toString() => 'LongGridRow(line $line: $measures measures)';
}

/// One source line of a grid section with its words.
class _Row {
  _Row(this.start, this.end, this.line, this.indent, this.words) {
    for (final (i, w) in words.indexed) {
      if (isGridBar(w)) bars.add(i);
    }
    strum =
        bars.isNotEmpty &&
        bars.first + 1 < words.length &&
        (words[bars.first + 1] == 's' || words[bars.first + 1] == 'S');
  }

  final int start;
  final int end;
  final int line;
  final String indent;
  final List<String> words;
  final bars = <int>[];
  late final bool strum;

  int get measures => bars.length < 2 ? 0 : bars.length - 1;

  /// The words of the row split into parts of [sizes] measures.
  List<String> split(List<int> sizes) {
    final result = <String>[];
    var first = 0;
    for (final (p, size) in sizes.indexed) {
      final last = first + size;
      final isFirst = p == 0;
      final isLast = p == sizes.length - 1;
      final part = words.sublist(
        isFirst ? 0 : bars[first],
        isLast ? words.length : bars[last] + 1,
      );
      if (!isFirst) {
        final (_, start) = splitGridBar(part.first);
        part[0] = start;
        if (strum) part.insert(1, words[bars.first + 1]);
      }
      if (!isLast) {
        final (end, _) = splitGridBar(part.last);
        part[part.length - 1] = end;
      }
      result.add('$indent${part.join(' ')}');
      first = last;
    }
    return result;
  }
}

/// Rows of grid sections in [source] with more than [gridRowMaxMeasures]
/// measures, in source order, each with the strum rows right below it. A
/// row whose strum rows have another number of measures is left alone, as
/// it would no longer line up.
List<LongGridRow> findLongGridRows(String source) {
  final found = <LongGridRow>[];
  var inGrid = false;
  var group = <_Row>[];
  var newline = '\n';

  void flush() {
    if (group.isEmpty) return;
    final rows = group;
    group = [];
    final measures = rows.first.measures;
    if (measures <= gridRowMaxMeasures) return;
    if (rows.any((r) => r.measures != measures)) return;
    final sizes = gridPartSizes(
      measures,
      (measures / gridRowMaxMeasures).ceil(),
    );
    final pieces = [for (final r in rows) r.split(sizes)];
    found.add(
      LongGridRow(
        start: rows.first.start,
        end: rows.last.end,
        line: rows.first.line,
        measures: measures,
        replacement: [
          for (var p = 0; p < sizes.length; p++)
            for (final piece in pieces) piece[p],
        ].join(newline),
      ),
    );
  }

  var lineStart = 0;
  var lineNumber = 1;
  while (lineStart <= source.length) {
    var lineEnd = source.indexOf('\n', lineStart);
    if (lineEnd < 0) lineEnd = source.length;
    var raw = source.substring(lineStart, lineEnd);
    final crlf = raw.endsWith('\r');
    if (crlf) raw = raw.substring(0, raw.length - 1);
    final trimmed = raw.trim();
    final d = trimmed.startsWith('{') ? parseDirective(trimmed) : null;
    if (d != null) {
      flush();
      final start = d.name.startsWith('start_of_')
          ? d.name.substring('start_of_'.length)
          : shortSectionStarts[d.name];
      final end = d.name.startsWith('end_of_')
          ? d.name.substring('end_of_'.length)
          : shortSectionEnds[d.name];
      if (start == 'grid') inGrid = true;
      if (end == 'grid' || d.name == 'new_song' || d.name == 'ns') {
        inGrid = false;
      }
    } else if (inGrid && trimmed.isNotEmpty && !trimmed.startsWith('#')) {
      final row = _Row(
        lineStart,
        lineStart + raw.length,
        lineNumber,
        raw.substring(0, raw.length - raw.trimLeft().length),
        trimmed.split(RegExp(r'\s+')),
      );
      if (row.measures == 0) {
        flush();
      } else {
        // A chord row starts a group; the strum rows below it join it.
        if (!row.strum) flush();
        if (group.isEmpty) newline = crlf ? '\r\n' : '\n';
        group.add(row);
      }
    } else {
      flush();
    }
    lineStart = lineEnd + 1;
    lineNumber++;
  }
  flush();
  return found;
}

/// [source] with [rows] (from [findLongGridRows], default all) split.
String splitLongGridRows(String source, [List<LongGridRow>? rows]) {
  for (final row in (rows ?? findLongGridRows(source)).reversed) {
    source = source.replaceRange(row.start, row.end, row.replacement);
  }
  return source;
}
