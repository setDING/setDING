/// Making a song out of text copied from a website, an e-mail or a chord
/// sheet (#1868).
library;

import 'chords_over_lyrics.dart';
import 'comment_headings.dart';
import 'directive.dart';
import 'section_heading.dart';

final _bracketHeading = RegExp(r'^\s*\[([^\]]+)\]\s*:?\s*$');

/// [text] as ChordPro: chords above the lyrics go into the lines, headings
/// such as `Verse 1:` or `[Chorus]` become sections, and a single line at
/// the top becomes the title. Text that is ChordPro already keeps its
/// directives. Lines it cannot place stay as they are.
String songFromText(String text) {
  final lines = text
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll('\u00a0', ' ')
      .split('\n')
      .map((line) => line.trimRight())
      .toList();
  while (lines.isNotEmpty && lines.first.isEmpty) {
    lines.removeAt(0);
  }
  while (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }
  if (lines.isEmpty) return '';
  final hasTitle = lines.any((line) {
    final directive = parseDirective(line.trim());
    return directive != null &&
        (directive.name == 'title' ||
            directive.name == 't' ||
            (directive.name == 'meta' &&
                directive.argument.trimLeft().startsWith('title')));
  });

  String? title;
  if (!hasTitle && _isTitle(lines)) {
    title = lines.removeAt(0).trim();
    while (lines.isNotEmpty && lines.first.isEmpty) {
      lines.removeAt(0);
    }
  }

  final out = <String>[];
  for (var i = 0; i < lines.length; i++) {
    final heading = _headingOf(lines[i]);
    // Within a paragraph, such a line may be lyrics.
    final alone = i == 0 || lines[i - 1].isEmpty || _inBrackets(lines[i]);
    if (heading == null || !alone) {
      out.add(lines[i]);
      continue;
    }
    if (out.isNotEmpty && out.last.isNotEmpty) out.add('');
    out.add('{comment: $heading}');
    // The heading belongs to the paragraph after it.
    if (i + 2 < lines.length &&
        lines[i + 1].isEmpty &&
        _headingOf(lines[i + 2]) == null) {
      i++;
    }
  }
  var song = out.join('\n');
  if (looksLikeChordsOverLyrics(song)) song = convertChordsOverLyrics(song);
  song = convertCommentHeadings(song);
  if (!hasTitle) song = '{title: ${title ?? ''}}\n\n$song';
  return '${song.trimRight()}\n';
}

bool _inBrackets(String line) => _bracketHeading.hasMatch(line);

/// The section name of a line that is nothing else, without the colon.
String? _headingOf(String line) {
  final text = (_bracketHeading.firstMatch(line)?.group(1) ?? line).trim();
  if (text.isEmpty || headingSectionKind(text) == null) return null;
  return text.endsWith(':') ? text.substring(0, text.length - 1).trim() : text;
}

/// Whether the first of [lines] stands alone above the song.
bool _isTitle(List<String> lines) {
  final first = lines.first.trim();
  if (lines.length < 2 ||
      first.startsWith('{') ||
      first.startsWith('#') ||
      first.contains(RegExp(r'[\[\]{}]')) ||
      isChordLine(first) ||
      _headingOf(first) != null) {
    return false;
  }
  return lines[1].isEmpty || _headingOf(lines[1]) != null;
}
