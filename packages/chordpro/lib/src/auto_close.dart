/// Typing aids of the ChordPro editor (#747): closing brackets and section
/// blocks as in a code editor.
///
/// Pure functions on the text before and after a keystroke, so the editor
/// only applies their result (as a text input formatter, for hardware and
/// software keyboards alike).
library;

import 'directive.dart';
import 'directive_names.dart';
import 'editing.dart';
import 'source_sections.dart';

const _pairs = {'[': ']', '{': '}'};

/// Sections whose content is not ChordPro: brackets there are plain text.
const _rawSections = {'tab', 'abc', 'ly', 'svg', 'textblock'};

/// Adjusts the edit from [before] (selection [start]..[end]) to [after]
/// (cursor [cursor]) made by one keystroke; null keeps it as it is.
///
/// - `[` / `{` also inserts `]` / `}` after the cursor, or wraps a
///   selection within one line.
/// - `]` / `}` right before the same character steps over it.
/// - Backspace in an empty pair `[]` / `{}` deletes both.
/// - `"` after `=` or `:` in a directive also inserts the closing `"`
///   (`{start_of_chorus label="|"}`); a typed `"` before the closing one
///   steps over it; Backspace in an empty `""` deletes both (#754).
/// - Enter at the end of an open section start (`{start_of_verse}`) adds
///   an empty line and the end directive, see [closeSectionBlock]; inside
///   one it goes to the content, see [leaveSectionStart].
///
/// Brackets are left alone in comment lines, after `\` and in tab and
/// delegate sections (abc, ly, svg, textblock).
SourceEdit? autoClose(
  String before,
  int start,
  int end,
  String after,
  int cursor,
) {
  if (start > end) (start, end) = (end, start);
  if (start < 0 || end > before.length) return null;
  final prefix = before.substring(0, start);
  final suffix = before.substring(end);

  // Backspace right after the opening bracket of an empty pair.
  if (start == end &&
      start > 0 &&
      start < before.length &&
      cursor == start - 1 &&
      after == before.replaceRange(start - 1, start, '') &&
      _pairs[before[start - 1]] == before[start] &&
      _bracketsAllowed(before, start - 1)) {
    return SourceEdit(
      before.replaceRange(start - 1, start + 1, ''),
      cursor,
      cursor,
    );
  }
  // Backspace right after the opening quote of an empty `""`.
  if (start == end &&
      start > 0 &&
      start < before.length &&
      cursor == start - 1 &&
      after == before.replaceRange(start - 1, start, '') &&
      before[start - 1] == '"' &&
      before[start] == '"' &&
      _opensQuote(before, start - 1)) {
    return SourceEdit(
      before.replaceRange(start - 1, start + 1, ''),
      cursor,
      cursor,
    );
  }

  if (after.length < prefix.length + suffix.length ||
      !after.startsWith(prefix) ||
      !after.endsWith(suffix)) {
    return null;
  }
  final typed = after.substring(prefix.length, after.length - suffix.length);
  if (cursor != start + typed.length) return null;

  if (typed == '\n') {
    final left = leaveSectionStart(before, start, end);
    if (left != null) return left;
    if (start == end) return closeSectionBlock(before, start);
  }

  if (typed == '"' && start == end) {
    if (start < before.length &&
        before[start] == '"' &&
        _quoteOpen(before, start)) {
      return SourceEdit(before, start + 1, start + 1);
    }
    if (!_opensQuote(before, start)) return null;
    return SourceEdit('$prefix""$suffix', start + 1, start + 1);
  }

  if (typed == ']' || typed == '}') {
    // Step over the closing bracket that is already there.
    if (start == end && start < before.length && before[start] == typed) {
      return SourceEdit(before, start + 1, start + 1);
    }
    return null;
  }

  final close = _pairs[typed];
  if (close == null || !_bracketsAllowed(before, start)) return null;
  if (start != end) {
    final selected = before.substring(start, end);
    if (selected.contains('\n')) return null;
    return SourceEdit(
      '$prefix$typed$selected$close$suffix',
      start + 1,
      end + 1,
    );
  }
  // Not before a closing bracket without its opening one, e.g. when the
  // `[` of `[Am]` was deleted and is typed again.
  if (_unmatchedClose(_restOfLine(before, start), typed, close)) return null;
  return SourceEdit('$prefix$typed$close$suffix', start + 1, start + 1);
}

/// Inserts a line break at [cursor] when it is at the end of the line of a
/// section start directive (`{start_of_verse}`, `{soc}`,
/// `{start_of_chorus label="Refrain"}`) and the section is not closed yet:
/// then also an empty line and the end directive, with the cursor on the
/// empty line. Null otherwise.
///
/// The section counts as closed when the next section directive below is
/// its end directive; sections do not nest (ADR-0012).
///
/// With the matching end directive right after the cursor on the same
/// line (`{start_of_verse}|{end_of_verse}`), both get lines of their own
/// with the empty line between them (#754).
SourceEdit? closeSectionBlock(String text, int cursor) {
  if (cursor < 0 || cursor > text.length) return null;
  final lineStart = cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;
  final lineEnd = _lineEnd(text, cursor);
  final rest = text.substring(cursor, lineEnd).trim();
  final line = text.substring(lineStart, cursor);
  final trimmed = line.trim();
  if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) return null;
  final name = parseDirective(trimmed)?.name;
  if (name == null) return null;
  final short = shortSectionStarts[name];
  final type = short ?? _after(name, 'start_of_');
  if (type == null || type.isEmpty) return null;
  final indent = RegExp(r'^[ \t]*').stringMatch(line)!;
  if (rest.isNotEmpty) {
    if (_endType(rest) != type) return null;
    // Split `{start_of_verse}|{end_of_verse}`.
    final endAt = text.indexOf(rest, cursor);
    final at = cursor + 1 + indent.length;
    return SourceEdit(
      text.replaceRange(cursor, endAt, '\n$indent\n$indent'),
      at,
      at,
    );
  }
  if (_isClosed(text, lineEnd, type)) return null;

  final endDirective = short != null
      ? '{e${name.substring(1)}}'
      : '{end_of_$type}';
  final inserted = '\n$indent\n$indent$endDirective';
  final at = cursor + 1 + indent.length;
  return SourceEdit(text.replaceRange(cursor, cursor, inserted), at, at);
}

/// Leaves the start directive of a section for its content (#1977): with the
/// selection [start]..[end] inside `{start_of_verse: label="Verse 1"}`, the
/// cursor goes to the start of the next line and the label stays as it is,
/// so naming a section never breaks the directive. A missing content line is
/// added; with [close] also a missing end directive ([closeSectionBlock]).
/// Null outside a section start.
SourceEdit? leaveSectionStart(
  String text,
  int start,
  int end, {
  bool close = true,
}) {
  if (start > end) (start, end) = (end, start);
  if (start < 0 || end > text.length) return null;
  final lineStart = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
  final lineEnd = _lineEnd(text, start);
  if (end > lineEnd) return null;
  final line = text.substring(lineStart, lineEnd);
  final mark = _sectionMark(line);
  if (mark == null || !mark.start || mark.type.isEmpty) return null;
  // Inside the directive, after its name.
  final name = RegExp(r'^\s*\{\s*[^\s:}]*').firstMatch(line)!;
  if (start <= lineStart + name.end ||
      end > lineStart + line.indexOf('}') ||
      !_bracketsAllowed(text, start)) {
    return null;
  }
  if (close) {
    if (closeSectionBlock(text, lineEnd) case final block?) return block;
  }
  final next = lineEnd + 1;
  if (next > text.length ||
      _endType(text.substring(next, _lineEnd(text, next))) == mark.type) {
    return SourceEdit(text.replaceRange(lineEnd, lineEnd, '\n'), next, next);
  }
  return SourceEdit(text, next, next);
}

/// Whether the next section directive after [from] ends a section of
/// [type].
bool _isClosed(String text, int from, String type) {
  var lineStart = from + 1;
  while (lineStart <= text.length) {
    final lineEnd = _lineEnd(text, lineStart);
    final trimmed = text.substring(lineStart, lineEnd).trim();
    final name = trimmed.startsWith('{') ? parseDirective(trimmed)?.name : null;
    if (name != null) {
      final endType = shortSectionEnds[name] ?? _after(name, 'end_of_');
      if (endType != null) return endType == type;
      if (shortSectionStarts.containsKey(name) ||
          _after(name, 'start_of_') != null) {
        return false;
      }
    }
    lineStart = lineEnd + 1;
  }
  return false;
}

/// The section type a line ends (`{end_of_verse}`, `{eov}`), if any.
String? _endType(String line) {
  final trimmed = line.trim();
  if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) return null;
  final name = parseDirective(trimmed)?.name;
  if (name == null) return null;
  return shortSectionEnds[name] ?? _after(name, 'end_of_');
}

/// The part of the directive before [offset] on its line, or null when
/// [offset] is not inside a directive (after its `{`, before its `}`).
String? _directiveBefore(String text, int offset) {
  final lineStart = offset == 0 ? 0 : text.lastIndexOf('\n', offset - 1) + 1;
  final line = text.substring(lineStart, offset);
  final open = line.lastIndexOf('{');
  if (open < 0 || line.substring(0, open).trim().isNotEmpty) return null;
  final inside = line.substring(open);
  return inside.contains('}') ? null : inside;
}

/// Whether a `"` typed at [offset] opens a quoted value: inside a
/// directive, after `=` or `:` (spaces between allowed), not inside
/// another quoted value.
bool _opensQuote(String text, int offset) {
  final inside = _directiveBefore(text, offset);
  if (inside == null || !_bracketsAllowed(text, offset)) return false;
  if ('"'.allMatches(inside).length.isOdd) return false;
  final last = inside.trimRight();
  return last.endsWith('=') || last.endsWith(':');
}

/// Whether [offset] is inside a quoted value of a directive.
bool _quoteOpen(String text, int offset) {
  final inside = _directiveBefore(text, offset);
  return inside != null && '"'.allMatches(inside).length.isOdd;
}

/// Whether brackets typed at [offset] are ChordPro syntax.
bool _bracketsAllowed(String text, int offset) {
  if (offset > 0 && text[offset - 1] == r'\') return false;
  final lineStart = offset == 0 ? 0 : text.lastIndexOf('\n', offset - 1) + 1;
  if (text.substring(lineStart, offset).trimLeft().startsWith('#')) {
    return false;
  }
  for (final section in sourceSections(text)) {
    if (section.start > offset) break;
    if (!_rawSections.contains(section.type) || offset > section.end) continue;
    // The start and end directive lines are ChordPro, the lines between not.
    final firstLineEnd = _lineEnd(text, section.start);
    if (offset <= firstLineEnd) continue;
    final lastLineStart = text.lastIndexOf('\n', section.end - 1) + 1;
    if (lastLineStart > firstLineEnd &&
        offset >= lastLineStart &&
        _endType(text.substring(lastLineStart, section.end)) != null) {
      continue;
    }
    return false;
  }
  return true;
}

/// Whether [rest] has a [close] bracket before any [open] one.
bool _unmatchedClose(String rest, String open, String close) {
  var depth = 0;
  for (var i = 0; i < rest.length; i++) {
    final c = rest[i];
    if (c == open) depth++;
    if (c == close) {
      if (depth == 0) return true;
      depth--;
    }
  }
  return false;
}

String _restOfLine(String text, int from) =>
    text.substring(from, _lineEnd(text, from));

int _lineEnd(String text, int from) {
  final nl = text.indexOf('\n', from);
  return nl < 0 ? text.length : nl;
}

String? _after(String name, String prefix) =>
    name.startsWith(prefix) ? name.substring(prefix.length) : null;

/// A section directive line: start or end, its type (may be empty while
/// the name is typed, `{start_of_}`) and whether it is a short form.
typedef _SectionMark = ({bool start, String type, bool short});

_SectionMark? _sectionMark(String line) {
  final trimmed = line.trim();
  if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) return null;
  final name = parseDirective(trimmed)?.name;
  if (name == null) return null;
  if (shortSectionStarts[name] case final type?) {
    return (start: true, type: type, short: true);
  }
  if (shortSectionEnds[name] case final type?) {
    return (start: false, type: type, short: true);
  }
  if (_after(name, 'start_of_') case final type?) {
    return (start: true, type: type, short: false);
  }
  if (_after(name, 'end_of_') case final type?) {
    return (start: false, type: type, short: false);
  }
  return null;
}

/// Name of the start or end directive of [type], short when [short] and
/// a short form exists.
String _sectionName(String type, {required bool start, required bool short}) {
  if (short) {
    final shorts = start ? shortSectionStarts : shortSectionEnds;
    for (final MapEntry(:key, :value) in shorts.entries) {
      if (value == type) return key;
    }
  }
  return start ? 'start_of_$type' : 'end_of_$type';
}

/// Renames the partner of a section directive whose name an edit changed
/// (#755): from [before] to [after] (cursor [cursor]), a changed
/// `{start_of_verse}` → `{start_of_chorus}` also changes its end
/// `{end_of_verse}` → `{end_of_chorus}`, and the other way round. Short
/// forms stay short where the new type has one (`{eov}` → `{eoc}`).
/// Null when the edit touches more than one line or no such partner
/// exists; the partner is the next (previous) section directive, which
/// must belong to the old type.
SourceEdit? syncSectionPartner(String before, String after, int cursor) {
  if (before == after) return null;
  var p = 0;
  final shorter = before.length < after.length ? before.length : after.length;
  while (p < shorter && before.codeUnitAt(p) == after.codeUnitAt(p)) {
    p++;
  }
  var q = 0;
  while (q < shorter - p &&
      before.codeUnitAt(before.length - 1 - q) ==
          after.codeUnitAt(after.length - 1 - q)) {
    q++;
  }
  if (before.substring(p, before.length - q).contains('\n') ||
      after.substring(p, after.length - q).contains('\n')) {
    return null;
  }
  final lineStart = p == 0 ? 0 : before.lastIndexOf('\n', p - 1) + 1;
  final oldEnd = _lineEnd(before, lineStart);
  final newEnd = _lineEnd(after, lineStart);
  final old = _sectionMark(before.substring(lineStart, oldEnd));
  final now = _sectionMark(after.substring(lineStart, newEnd));
  if (old == null ||
      now == null ||
      old.start != now.start ||
      old.type == now.type) {
    return null;
  }

  // The partner line in [before].
  int? partnerStart;
  _SectionMark? partner;
  if (old.start) {
    var at = oldEnd + 1;
    while (at <= before.length) {
      final end = _lineEnd(before, at);
      final mark = _sectionMark(before.substring(at, end));
      if (mark != null) {
        (partnerStart, partner) = (at, mark);
        break;
      }
      at = end + 1;
    }
  } else {
    var end = lineStart - 1;
    while (end >= 0) {
      final at = end == 0 ? 0 : before.lastIndexOf('\n', end - 1) + 1;
      final mark = _sectionMark(before.substring(at, end));
      if (mark != null) {
        (partnerStart, partner) = (at, mark);
        break;
      }
      if (at == 0) break;
      end = at - 1;
    }
  }
  if (partner == null ||
      partner.start == old.start ||
      partner.type != old.type) {
    return null;
  }

  // The partner is outside the edited line, so it is unchanged in
  // [after]; below the edit it moved by the length difference.
  final shift = old.start ? after.length - before.length : 0;
  final at = partnerStart! + shift;
  final line = after.substring(at, _lineEnd(after, at));
  final name = RegExp(r'^(\s*\{\s*)([A-Za-z_][A-Za-z0-9_]*)').firstMatch(line)!;
  final renamed = _sectionName(
    now.type,
    start: partner.start,
    short: partner.short,
  );
  final from = at + name.group(1)!.length;
  final to = from + name.group(2)!.length;
  final delta = renamed.length - (to - from);
  final moved = old.start ? cursor : cursor + delta;
  return SourceEdit(after.replaceRange(from, to, renamed), moved, moved);
}
