/// The order of a song's sections in the source, to move and duplicate them
/// in the editor (#1867), and the labels of new sections.
library;

import 'dart:math';

import 'copy_chords.dart';
import 'directive.dart';
import 'editing.dart';

/// A section in the outline, or a `{chorus}` that repeats the last chorus.
class OutlineItem {
  const OutlineItem(this.start, this.end, {this.part, this.label});

  /// Its text from the start of its first line, with what belongs to it
  /// such as a comment right above it, to the end of its last line.
  final int start;
  final int end;

  /// The section; null for a `{chorus}`.
  final SourcePart? part;

  /// The label of the section or of the repeated chorus.
  final String? label;

  bool get isRecall => part == null;

  /// Where the section itself starts, for the cursor.
  int get jump => part?.section.start ?? start;
}

/// The sections and repeated choruses of [source] in order. Text between
/// two of them goes with the one it touches: lines right above a section
/// belong to it, all others to the section before.
List<OutlineItem> sourceOutline(String source) {
  final items = <OutlineItem>[
    for (final part in sourceParts(source))
      OutlineItem(
        part.section.start,
        part.section.end,
        part: part,
        label: part.label,
      ),
  ];
  var start = 0;
  while (start < source.length) {
    final next = source.indexOf('\n', start);
    final end = next < 0 ? source.length : next;
    final directive = parseDirective(source.substring(start, end).trim());
    if (directive?.name == 'chorus' &&
        !items.any((i) => i.start <= start && start < i.end)) {
      items.add(OutlineItem(start, end, label: directive!.label));
    }
    start = end + 1;
  }
  items.sort((a, b) => a.start.compareTo(b.start));

  for (var i = 1; i < items.length; i++) {
    final gapStart = items[i - 1].end;
    final gapEnd = items[i].start;
    if (gapEnd <= gapStart + 1) continue;
    final gap = source.substring(gapStart, gapEnd);
    if (gap.trim().isEmpty) continue;
    // After the last empty line of the gap; all of it without one.
    final blank = RegExp(r'\n[ \t]*(?=\n)').allMatches(gap).lastOrNull;
    final own = blank == null ? 1 : blank.end + 1;
    final before = gap.substring(0, blank == null ? 0 : blank.start);
    items[i] = _resized(items[i], start: gapStart + own);
    items[i - 1] = _resized(
      items[i - 1],
      end: gapStart + before.trimRight().length,
    );
  }
  return items;
}

OutlineItem _resized(OutlineItem item, {int? start, int? end}) => OutlineItem(
  start ?? item.start,
  end ?? item.end,
  part: item.part,
  label: item.label,
);

/// [text] with the outline item number [from] moved to number [to]; the
/// empty lines between the sections stay where they are. Null when nothing
/// moves.
SourceEdit? moveOutlineItem(String text, int from, int to) {
  final items = sourceOutline(text);
  if (from == to || from >= items.length || to >= items.length) return null;
  final order = [...items];
  order.insert(to, order.removeAt(from));
  final result = StringBuffer(text.substring(0, items.first.start));
  var cursor = 0;
  for (final (i, item) in order.indexed) {
    if (i > 0) {
      result.write(text.substring(items[i - 1].end, items[i].start));
    }
    if (i == to) cursor = result.length + item.jump - item.start;
    result.write(text.substring(item.start, item.end));
  }
  result.write(text.substring(items.last.end));
  return SourceEdit(result.toString(), cursor, cursor);
}

/// [text] with a copy of the outline item number [index] after it. A label
/// with a number such as `Verse 1` gets the next free one.
SourceEdit? duplicateOutlineItem(String text, int index) {
  final items = sourceOutline(text);
  if (index >= items.length) return null;
  final item = items[index];
  var copy = text.substring(item.start, item.end);
  if (item.part != null && item.label != null) {
    final label = _nextLabel(items, item.label!);
    if (label != null) {
      final at = item.part!.section.start - item.start;
      copy =
          copy.substring(0, at) +
          copy.substring(at).replaceFirst(item.label!, label);
    }
  }
  const gap = '\n\n';
  final cursor = item.end + gap.length + item.jump - item.start;
  return SourceEdit(
    text.replaceRange(item.end, item.end, '$gap$copy'),
    cursor,
    cursor,
  );
}

final _numbered = RegExp(r'^(.*\D)(\d+)$', dotAll: true);

/// [label] with the number after the highest one of its kind in [items];
/// null for a label without a number.
String? _nextLabel(Iterable<OutlineItem> items, String label) {
  final name = _numbered.firstMatch(label)?.group(1);
  if (name == null) return null;
  var highest = 0;
  for (final item in items) {
    final match = _numbered.firstMatch(item.label ?? '');
    if (match == null || match.group(1)!.toLowerCase() != name.toLowerCase()) {
      continue;
    }
    final number = int.tryParse(match.group(2)!) ?? 0;
    if (number > highest) highest = number;
  }
  return '$name${highest + 1}';
}

/// Names of the sections that are numbered, with or without a number.
final _countedNames = {
  'verse': RegExp(r'^(verse|vers|strophe)(?:\s+\d+)?$', caseSensitive: false),
  'chorus': RegExp(r'^(chorus|refrain)(?:\s+\d+)?$', caseSensitive: false),
  'bridge': RegExp(r'^(bridge|brücke)(?:\s+\d+)?$', caseSensitive: false),
};

const _defaultNames = {
  'verse': 'Verse',
  'chorus': 'Chorus',
  'bridge': 'Bridge',
};

/// The label for a new section of [type] at [offset] in [source] (#1977).
///
/// Verses are numbered from `Verse 1`; a second chorus or bridge gets the
/// number 2. Sections without a label or number count too, and the name is
/// the one the song uses (`Strophe 2` after `Strophe 1`).
///
/// A grid or tab gets the name of the part it most likely is: `Grid` says
/// nothing to the band and would become a part of the song sequence.
String newSectionLabel(String source, String type, int offset) =>
    _newLabel(sourceOutline(source), type, offset);

String _newLabel(List<OutlineItem> items, String type, int offset) {
  final names = _countedNames[type];
  if (names == null) {
    final first =
        !items.any((i) => i.start < offset) &&
        !items.any((i) => i.label?.toLowerCase() == 'intro');
    if (first) return 'Intro';
    return type == 'tab' ? 'Solo' : 'Instrumental';
  }
  var name = _defaultNames[type]!;
  var count = 0;
  var highest = 0;
  for (final item in items) {
    if (item.isRecall) continue;
    final label = item.label?.trim();
    if (label == null) {
      if (item.part!.section.type == type) count++;
      continue;
    }
    final match = names.firstMatch(label);
    if (match == null) continue;
    count++;
    name = match.group(1)!;
    final number = _numbered.firstMatch(label)?.group(2);
    highest = max(highest, int.tryParse(number ?? '') ?? 0);
  }
  final next = max(count, highest) + 1;
  return next == 1 && type != 'verse' ? name : '$name $next';
}

/// The label for the section that starts at [start] in [source] and has none
/// (#1979): numbered by its place among the sections of its type, or the next
/// free number when another section has that label.
String sectionLabelFor(String source, int start) {
  final all = sourceOutline(source);
  final item = all.firstWhere((i) => i.part?.section.start == start);
  final type = item.part!.section.type;
  final others = [
    for (final i in all)
      if (i != item) i,
  ];
  if (!_countedNames.containsKey(type)) {
    // `{start_of_pre_chorus}` says its name itself.
    if (const {'grid', 'tab', 'abc', 'ly', 'svg', 'textblock'}.contains(type)) {
      return _newLabel(others, type, item.start);
    }
    final name = type.replaceAll('_', ' ');
    return name[0].toUpperCase() + name.substring(1);
  }
  final label = _newLabel(
    [
      for (final i in others)
        if (i.start < item.start) i,
    ],
    type,
    item.start,
  );
  final taken = others.any(
    (i) => i.label?.trim().toLowerCase() == label.toLowerCase(),
  );
  return taken ? _newLabel(others, type, item.start) : label;
}

/// Section names offered for a label, besides the numbered ones; the same
/// as in the editor's section menu.
const _sectionNames = [
  'Pre-chorus',
  'Intro',
  'Interlude',
  'Solo',
  'Instrumental',
  'Outro',
  'Post-chorus',
  'Breakdown',
  'Ending',
  'Tag',
  'Turnaround',
  'Vamp',
];

/// Suggestions for the label of the section whose start line is at
/// [lineStart] in [source] (#1977): the next verse, chorus and bridge, the
/// labels of the other sections (numbered ones with their next number) and
/// the usual section names.
List<String> sectionLabelSuggestions(String source, int lineStart) {
  final items = [
    for (final item in sourceOutline(source))
      if (item.part?.section.start != lineStart) item,
  ];
  final out = <String, String>{};
  void add(String label) => out.putIfAbsent(label.toLowerCase(), () => label);
  for (final type in _defaultNames.keys) {
    add(_newLabel(items, type, lineStart));
  }
  for (final item in items) {
    final label = item.label?.trim();
    // Quotes and braces would end the value.
    if (label == null || label.isEmpty || label.contains(RegExp('["}]'))) {
      continue;
    }
    add(_nextLabel(items, label) ?? label);
  }
  _sectionNames.forEach(add);
  return out.values.toList();
}
