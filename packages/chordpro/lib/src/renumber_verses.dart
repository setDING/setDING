/// Numbering the verses of a song in order (#1985).
library;

import 'editing.dart';
import 'outline.dart';
import 'rename_section.dart';
import 'sequence.dart';

/// The result of [renumberVerses].
class VerseRenumbering {
  const VerseRenumbering(this.edit, {required this.moved});

  final SourceEdit edit;

  /// Whether a verse got another number than before, so that a sequence
  /// stored outside the source (a band's arrangement) may mean another one.
  final bool moved;
}

/// A verse label: the name, its number and an addition such as `(quiet)`.
final _verse = RegExp(
  r'^(verse|vers|strophe)(?:\s+(\d+))?(\s*\([^)]*\))?(\s*:)?$',
  caseSensitive: false,
);

typedef _Verse = ({OutlineItem item, RegExpMatch? label, int? old});

/// [text] with its verses numbered from 1 in their order, and the numbers in
/// `{x_sequence}` changed along, so it plays the same verses. The cursor
/// stays at its place. Null when nothing changes.
///
/// Verses without a label or number get one. A verse repeated word for word
/// under the same numbered label keeps the number of the first.
VerseRenumbering? renumberVerses(String text, int cursor) {
  final verses = _verses(text);
  if (verses.isEmpty) return null;

  final name = verses
      .map((v) => v.label?.group(1))
      .firstWhere((n) => n != null, orElse: () => 'Verse')!;
  final edits = <(int, int, String)>[];
  final numbers = <int>[];
  final repeated = <String, int>{};
  var next = 1;
  for (final (:item, :label, old: _) in verses) {
    final start = item.jump;
    final line = _lineAt(text, start);
    final number = label?.group(2) == null
        ? next++
        : repeated.putIfAbsent(
            '${label!.group(0)!.toLowerCase()}\n'
            '${_body(text, item)}',
            () => next++,
          );
    numbers.add(number);
    if (label == null) {
      final named = renameSection(text, start)!;
      final changed = named.text.replaceRange(
        named.base,
        named.extent,
        '$name $number',
      );
      edits.add((start, start + line.length, _lineAt(changed, start)));
      continue;
    }
    final at = start + line.lastIndexOf(label.group(0)!);
    final digits = label.group(2);
    if (digits == null) {
      final end = at + label.group(1)!.length;
      edits.add((end, end, ' $number'));
    } else if (int.parse(digits) != number) {
      final from = at + label.group(0)!.indexOf(digits);
      edits.add((from, from + digits.length, '$number'));
    }
  }

  final renamed = <int, List<int>>{};
  final unnumbered = <int>[];
  for (final (i, verse) in verses.indexed) {
    final list = verse.old == null
        ? unnumbered
        : renamed.putIfAbsent(verse.old!, () => []);
    if (!list.contains(numbers[i])) list.add(numbers[i]);
  }
  for (final (start, end, value) in sequenceValues(text)) {
    final changed = renumberSequenceVerses(
      value,
      // A verse without a number is played by any (`V1` and `V`).
      (number) => renamed[number] ?? unnumbered,
    );
    if (changed != value) edits.add((start, end, changed));
  }
  if (edits.isEmpty) return null;

  edits.sort((a, b) => a.$1.compareTo(b.$1));
  var result = text;
  for (final (start, end, value) in edits.reversed) {
    result = result.replaceRange(start, end, value);
    if (cursor >= end) {
      cursor += value.length - (end - start);
    } else if (cursor > start) {
      cursor = cursor.clamp(start, start + value.length);
    }
  }
  return VerseRenumbering(
    SourceEdit(result, cursor, cursor),
    moved: renamed.entries.any((e) => e.value.any((n) => n != e.key)),
  );
}

/// The verses of [text] with the number a sequence knows them by: the one in
/// the label or, for several without, their count (see [songParts]).
List<_Verse> _verses(String text) {
  final found = [
    for (final item in sourceOutline(text))
      if (item.part?.section.type case final type?)
        if (item.label == null && type == 'verse')
          (item: item, label: null)
        else if (_verse.firstMatch(item.label?.trim() ?? '') case final label?)
          (item: item, label: label),
  ];
  final several = found.where((v) => v.label?.group(2) == null).length > 1;
  var count = 0;
  return [
    for (final (:item, :label) in found)
      (
        item: item,
        label: label,
        old: label?.group(2) == null
            ? (several ? ++count : null)
            : int.parse(label!.group(2)!),
      ),
  ];
}

/// The lines of a section after its first one.
String _body(String text, OutlineItem item) {
  final section = item.part!.section;
  return text
      .substring(
        section.start + _lineAt(text, section.start).length,
        section.end,
      )
      .trim();
}

String _lineAt(String text, int start) {
  final end = text.indexOf('\n', start);
  return text.substring(start, end < 0 ? text.length : end);
}
