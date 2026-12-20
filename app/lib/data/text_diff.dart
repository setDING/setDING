/// Compares two texts line by line, for showing two versions of a song next
/// to each other (ADR-0004, #1895).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

/// How a line of one text relates to the other text.
enum LineDiffKind {
  /// The same line in both texts.
  same,

  /// A line of the left text that became another one in the right text.
  changed,

  /// A line only the left text has.
  onlyLeft,

  /// A line only the right text has.
  onlyRight,
}

/// A piece of a line; [differs] marks what the other text has differently.
@immutable
class DiffSpan {
  const DiffSpan(this.text, {this.differs = false});

  final String text;
  final bool differs;

  @override
  bool operator ==(Object other) =>
      other is DiffSpan && other.text == text && other.differs == differs;

  @override
  int get hashCode => Object.hash(text, differs);

  @override
  String toString() => differs ? '<$text>' : text;
}

/// One row of the comparison: the lines that belong together. [left] or
/// [right] is null where that text has no such line.
@immutable
class LineDiff {
  const LineDiff(this.kind, {this.left, this.right});

  final LineDiffKind kind;
  final List<DiffSpan>? left;
  final List<DiffSpan>? right;

  @override
  String toString() => '${kind.name}: ${left?.join()} | ${right?.join()}';
}

/// Above this number of cells the table of the longest common subsequence
/// is not computed: the lines in between count as replaced. A song stays
/// far below it.
const _maxCells = 4000000;

/// Lines at least this similar (0 to 1) belong together as one changed line.
const _similar = 0.6;

/// Compares [left] and [right]. Kinds of line breaks and a line break at the
/// end do not count as a difference.
List<LineDiff> diffLines(String left, String right) {
  final a = _lines(left);
  final b = _lines(right);
  final rows = <LineDiff>[];
  var i = 0, j = 0;
  for (final (x, y) in [..._matches(a, b), (a.length, b.length)]) {
    rows.addAll(_gap(a.sublist(i, x), b.sublist(j, y)));
    if (x < a.length) {
      final line = [DiffSpan(a[x])];
      rows.add(LineDiff(LineDiffKind.same, left: line, right: line));
    }
    i = x + 1;
    j = y + 1;
  }
  return rows;
}

List<String> _lines(String text) {
  final lines = text.replaceAll('\r\n', '\n').split('\n');
  while (lines.isNotEmpty && lines.last.trim().isEmpty) {
    lines.removeLast();
  }
  return lines;
}

/// The lines between two common ones: similar lines become one changed row,
/// the others stand alone.
List<LineDiff> _gap(List<String> a, List<String> b) {
  final pairs = _pairs(a, b);
  final rows = <LineDiff>[];
  var i = 0, j = 0;
  for (final (x, y) in [...pairs, (a.length, b.length)]) {
    for (; i < x; i++) {
      rows.add(
        LineDiff(LineDiffKind.onlyLeft, left: [DiffSpan(a[i], differs: true)]),
      );
    }
    for (; j < y; j++) {
      rows.add(
        LineDiff(
          LineDiffKind.onlyRight,
          right: [DiffSpan(b[j], differs: true)],
        ),
      );
    }
    if (x < a.length) {
      final (l, r) = _diffWords(a[x], b[y]);
      rows.add(LineDiff(LineDiffKind.changed, left: l, right: r));
      i = x + 1;
      j = y + 1;
    }
  }
  return rows;
}

/// The lines of [a] and [b] that belong together, in order, with the
/// highest total similarity. One line against one line always does.
List<(int, int)> _pairs(List<String> a, List<String> b) {
  if (a.isEmpty || b.isEmpty) return const [];
  if (a.length == 1 && b.length == 1) return const [(0, 0)];
  if (a.length * b.length > 2500) {
    // A replaced song: comparing every line with every other is not worth it.
    return const [];
  }
  final scores = [
    for (final x in a) [for (final y in b) _similarity(x, y)],
  ];
  final best = [for (var i = 0; i <= a.length; i++) Float64List(b.length + 1)];
  for (var i = a.length - 1; i >= 0; i--) {
    for (var j = b.length - 1; j >= 0; j--) {
      var value = math.max(best[i + 1][j], best[i][j + 1]);
      if (scores[i][j] >= _similar) {
        value = math.max(value, best[i + 1][j + 1] + scores[i][j]);
      }
      best[i][j] = value;
    }
  }
  final pairs = <(int, int)>[];
  var i = 0, j = 0;
  while (i < a.length && j < b.length) {
    if (best[i][j] == best[i + 1][j]) {
      i++;
    } else if (best[i][j] == best[i][j + 1]) {
      j++;
    } else {
      pairs.add((i++, j++));
    }
  }
  return pairs;
}

/// How much of two lines is the same, 0 to 1, by their characters without
/// spaces.
double _similarity(String a, String b) {
  List<int> units(String s) {
    final text = s.replaceAll(RegExp(r'\s'), '');
    // Enough to recognise a line; keeps very long ones cheap.
    return text.substring(0, math.min(text.length, 200)).codeUnits;
  }

  final x = units(a);
  final y = units(b);
  if (x.isEmpty || y.isEmpty) return x.length == y.length ? 1 : 0;
  return 2 * _matches(x, y).length / (x.length + y.length);
}

final _token = RegExp(r"[\p{L}\p{M}\p{N}#♯♭'’]+|\s+|.", unicode: true);

/// The words of two lines that differ, marked on both sides.
(List<DiffSpan>, List<DiffSpan>) _diffWords(String left, String right) {
  List<String> tokens(String line) => [
    for (final m in _token.allMatches(line)) m[0]!,
  ];
  final a = tokens(left);
  final b = tokens(right);
  final matches = _matches(a, b);
  return (
    _spans(a, {for (final (x, _) in matches) x}),
    _spans(b, {for (final (_, y) in matches) y}),
  );
}

/// [tokens] joined to spans, those not in [common] marked.
List<DiffSpan> _spans(List<String> tokens, Set<int> common) {
  final spans = <DiffSpan>[];
  for (final (i, token) in tokens.indexed) {
    final differs = !common.contains(i);
    if (spans.isNotEmpty && spans.last.differs == differs) {
      spans.last = DiffSpan(spans.last.text + token, differs: differs);
    } else {
      spans.add(DiffSpan(token, differs: differs));
    }
  }
  return spans;
}

/// The positions of a longest common subsequence of [a] and [b], in order.
List<(int, int)> _matches<T>(List<T> a, List<T> b) {
  var start = 0;
  while (start < a.length && start < b.length && a[start] == b[start]) {
    start++;
  }
  var endA = a.length, endB = b.length;
  while (endA > start && endB > start && a[endA - 1] == b[endB - 1]) {
    endA--;
    endB--;
  }
  final matches = [for (var i = 0; i < start; i++) (i, i)];
  final n = endA - start, m = endB - start;
  if (n > 0 && m > 0 && n * m <= _maxCells) {
    final width = m + 1;
    final length = Uint32List((n + 1) * width);
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        length[i * width + j] = a[start + i] == b[start + j]
            ? length[(i + 1) * width + j + 1] + 1
            : math.max(length[(i + 1) * width + j], length[i * width + j + 1]);
      }
    }
    var i = 0, j = 0;
    while (i < n && j < m) {
      if (a[start + i] == b[start + j]) {
        matches.add((start + i++, start + j++));
      } else if (length[(i + 1) * width + j] >= length[i * width + j + 1]) {
        i++;
      } else {
        j++;
      }
    }
  }
  for (var k = 0; k < a.length - endA; k++) {
    matches.add((endA + k, endB + k));
  }
  return matches;
}
