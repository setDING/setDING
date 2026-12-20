/// Taking the chords of one section over to others (#1866), e.g. from the
/// first verse to the second.
library;

import 'chord_stops.dart';
import 'directive.dart';
import 'directive_names.dart';
import 'editing.dart';
import 'source_sections.dart';

/// A section of the source with what the editor shows of it in lists.
class SourcePart {
  const SourcePart(
    this.section, {
    this.label,
    this.firstLine = '',
    this.hasChords = false,
    this.hasLyrics = false,
  });

  final SourceSection section;

  /// Its label or heading, null for a plain `{start_of_verse}`.
  final String? label;

  /// Its first line of lyrics, without chords and markup.
  final String firstLine;

  /// Whether lyric lines of it have chords.
  final bool hasChords;

  /// Whether it has lyrics: not so in tab, grid and notation sections.
  final bool hasLyrics;
}

final _chord = RegExp(r'\[(?!\*)[^\]\n]*\]');
final _marks = RegExp(r'\[[^\]]*\]|<[^>]*>');
final _beforeSpace = RegExp(r'^(?:\[[^\]]*\])*[ \t]');
final _letter = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Lyrics of a source line without chords and markup.
String _plain(String line) => line.replaceAll(_marks, '');

/// Sections whose content is no lyrics.
bool _isMusic(String type) =>
    type == 'tab' || type == 'grid' || delegateSectionNames.containsKey(type);

/// Offsets (start, end) of the lines of [section] with words, without
/// directives and comments.
List<(int, int)> _lyricLines(String source, SourceSection section) {
  final out = <(int, int)>[];
  if (_isMusic(section.type)) return out;
  var start = section.start;
  while (start < section.end) {
    final next = source.indexOf('\n', start);
    final end = next < 0 || next > section.end ? section.end : next;
    final line = source.substring(start, end);
    final trimmed = line.trimLeft();
    if (!trimmed.startsWith('{') &&
        !trimmed.startsWith('#') &&
        _letter.hasMatch(_plain(line))) {
      out.add((start, end));
    }
    start = end + 1;
  }
  return out;
}

/// The sections of [source] with their labels, in order.
List<SourcePart> sourceParts(String source) => [
  for (final section in sourceSections(source))
    () {
      final lineEnd = source.indexOf('\n', section.start);
      final first = source.substring(
        section.start,
        lineEnd < 0 ? source.length : lineEnd,
      );
      final lines = _lyricLines(source, section);
      return SourcePart(
        section,
        label: parseDirective(first.trim())?.label,
        firstLine: lines.isEmpty
            ? ''
            : _plain(source.substring(lines.first.$1, lines.first.$2)).trim(),
        hasChords: lines.any(
          (l) => _chord.hasMatch(source.substring(l.$1, l.$2)),
        ),
        hasLyrics: lines.isNotEmpty,
      );
    }(),
];

/// The syllables of a lyric line: the offset of each and the word it is in.
List<({int offset, int word})> _syllables(String line) {
  final out = <({int offset, int word})>[];
  var word = -1;
  final stops = chordStops(line);
  // Without the last one, the end of the line.
  for (final stop in stops.take(stops.length - 1)) {
    final before = _plain(line.substring(0, stop));
    if (before.trim().isEmpty ? word < 0 : before.trimRight() != before) word++;
    out.add((offset: stop, word: word));
  }
  return out;
}

/// The syllable of [to] that corresponds to number [index] of [from]: the
/// same one when both lines have equally many, the same one of the same
/// word when they have equally many words, else the one at the same part of
/// the line.
int _matching(
  List<({int offset, int word})> from,
  List<({int offset, int word})> to,
  int index,
) {
  if (from.length == to.length) return index;
  final word = from[index].word;
  if (from.last.word == to.last.word) {
    final inWord = index - from.indexWhere((s) => s.word == word);
    final first = to.indexWhere((s) => s.word == word);
    final count = to.where((s) => s.word == word).length;
    return first + (inWord < count ? inWord : count - 1);
  }
  if (from.length == 1) return 0;
  return (index * (to.length - 1) / (from.length - 1)).round();
}

/// The lyric line [to] with the chords of [from] in place of its own.
/// Annotations such as `[*Riff]` stay as they are.
String copyChordsToLine(String from, String to) {
  final chords = _chord.allMatches(from).toList();
  final target = to.replaceAll(_chord, '').trimRight();
  final source = _syllables(from);
  final goal = _syllables(target);
  if (source.isEmpty || goal.isEmpty) return to;
  // Chords behind the last word keep their spaces.
  var tailStart = from.length;
  for (final chord in chords.reversed) {
    if (_plain(from.substring(chord.start)).trim().isNotEmpty) break;
    tailStart = chord.start;
  }
  tailStart = from.substring(0, tailStart).trimRight().length;
  final inserts = <int, String>{};
  for (final chord in chords) {
    if (chord.start >= tailStart) break;
    // In the gap between two words, it stays in front of the next one.
    final next = source.indexWhere((s) => s.offset > chord.end);
    final gap = next > 0 && _beforeSpace.hasMatch(from.substring(chord.end));
    var index = gap
        ? next
        : source.lastIndexWhere((s) => s.offset <= chord.end);
    if (index < 0) index = 0;
    final at = goal[_matching(source, goal, index)].offset;
    final space = gap && (at == 0 || target[at - 1] == ' ') ? ' ' : '';
    inserts[at] = '${inserts[at] ?? ''}${chord.group(0)!}$space';
  }
  var result = target;
  for (final at in inserts.keys.toList()..sort((a, b) => b.compareTo(a))) {
    result = result.replaceRange(at, at, inserts[at]!);
  }
  return result + from.substring(tailStart).trimRight();
}

/// [text] with the chords of the section [from] in each section of [to],
/// line by line; more lines than [from] has stay as they are. The cursor
/// goes to the first changed section. Null when nothing changes.
SourceEdit? copyChords(
  String text,
  SourceSection from,
  List<SourceSection> to,
) {
  final pattern = [
    for (final (start, end) in _lyricLines(text, from))
      text.substring(start, end),
  ];
  final targets = [...to]..sort((a, b) => b.start.compareTo(a.start));
  var result = text;
  for (final section in targets) {
    final lines = _lyricLines(text, section);
    for (var i = lines.length - 1; i >= 0; i--) {
      if (i >= pattern.length) continue;
      final (start, end) = lines[i];
      result = result.replaceRange(
        start,
        end,
        copyChordsToLine(pattern[i], text.substring(start, end)),
      );
    }
  }
  if (result == text) return null;
  final cursor = targets.last.start;
  return SourceEdit(result, cursor, cursor);
}
