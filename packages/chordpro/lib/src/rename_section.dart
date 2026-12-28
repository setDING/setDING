/// Renaming the section at the cursor of the editor (#1979).
library;

import 'directive.dart';
import 'editing.dart';
import 'outline.dart';
import 'section_labels.dart';
import 'source_sections.dart';

/// [text] with the label of the section at [cursor] selected, to type
/// another one. Null outside a section.
///
/// A missing or empty label gets the name the section would get when
/// inserted ([sectionLabelFor]). A short form such as `{sov: Verse 1}` and a
/// comment heading become a section start with a `label` attribute first, so
/// leaving the label and its suggestions work as for a new section; a
/// heading that cannot be converted only has its text selected.
SourceEdit? renameSection(String text, int cursor) {
  final section = _sectionAt(text, cursor);
  if (section == null) return null;
  final start = section.start;
  var line = _lineAt(text, start);
  final heading = !_isStart(line);
  if (heading) {
    // The whole section is the range, so only its heading is converted.
    final converted = section.end > start
        ? convertCommentHeadingsIn(text, start, section.end)
        : null;
    if (converted == null) return _selectArgument(text, start, line);
    text = converted.text;
    line = _lineAt(text, start);
  }
  final attributes = convertLegacySectionLabels(line);
  text = text.replaceRange(start, start + line.length, attributes);
  line = attributes;

  final directive = parseDirective(line.trim());
  if (directive == null) return null;
  for (final m in attributeMatches(line)) {
    if (m.group(1)!.toLowerCase() != 'label') continue;
    final value = m.group(2) ?? m.group(3) ?? m.group(4)!;
    // A bare value (`label=Intro`) ends before the closing brace.
    if (m.group(4) != null || value.trim().isEmpty) {
      final name = value.replaceFirst(RegExp(r'\}$'), '').trim();
      final label = name.isEmpty ? sectionLabelFor(text, start) : name;
      final tail = value.endsWith('}') ? '}' : '';
      return _withLabel(text, start + m.start, start + m.end, label, tail);
    }
    final from = start + m.end - 1 - value.length;
    return SourceEdit(text, from, from + value.length);
  }
  // A label with both kinds of quotes stays a plain argument.
  if (directive.argument.isNotEmpty && directive.attributes.isEmpty) {
    return _selectArgument(text, start, line);
  }

  final brace = line.lastIndexOf('}');
  final head = line.substring(0, brace).trimRight();
  final separator = directive.argument.isNotEmpty || head.endsWith(':')
      ? ' '
      : ': ';
  final at = start + head.length;
  final label = sectionLabelFor(text, start);
  return _withLabel(
    text.replaceRange(at, start + brace, separator),
    at + separator.length,
    at + separator.length,
    label,
    '',
  );
}

SourceSection? _sectionAt(String text, int cursor) {
  for (final section in sourceSections(text)) {
    if (section.start <= cursor && cursor <= section.end) return section;
  }
  return null;
}

String _lineAt(String text, int start) {
  final end = text.indexOf('\n', start);
  final line = text.substring(start, end < 0 ? text.length : end);
  return line.endsWith('\r') ? line.substring(0, line.length - 1) : line;
}

bool _isStart(String line) {
  final name = parseDirective(line.trim())?.name ?? '';
  return name.startsWith('start_of_') || RegExp(r'^so[vcbtg]$').hasMatch(name);
}

/// [text] with `label="[label]"` and [tail] for [from]..[to], and the label
/// selected.
SourceEdit _withLabel(
  String text,
  int from,
  int to,
  String label,
  String tail,
) {
  final at = from + 'label="'.length;
  return SourceEdit(
    text.replaceRange(from, to, 'label="$label"$tail'),
    at,
    at + label.length,
  );
}

SourceEdit? _selectArgument(String text, int start, String line) {
  final argument = parseDirective(line.trim())?.argument ?? '';
  if (argument.isEmpty) return null;
  final at = start + line.lastIndexOf(argument);
  return SourceEdit(text, at, at + argument.length);
}
