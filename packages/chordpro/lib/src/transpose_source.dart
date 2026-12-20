/// Transposing the chords in the source for good (#1869).
library;

import 'chord.dart';
import 'directive.dart';
import 'directive_names.dart';
import 'editing.dart';
import 'grid.dart';
import 'key_guess.dart';
import 'markup.dart';
import 'parser.dart';
import 'song.dart';
import 'source_sections.dart';

final _brackets = RegExp(r'\[(?!\*)([^\[\]\n]+)\]');
final _keyLine = RegExp(
  r'^(\s*\{\s*(?:meta\s*:?\s*key|key)\s*[:\s]\s*)([^}]*?)(\s*\}.*)$',
  caseSensitive: false,
);
final _word = RegExp(r'\S+');

/// [text] with its chords [semitones] higher, from [start] to [end] or in
/// the whole song. `{key}` lines in that part change as well, so the key
/// still fits. Chords in lines, comments and grids are transposed; text,
/// annotations and chords setDING does not understand stay, as do tabs,
/// notation (ABC, LilyPond) and chord definitions. Sharps or flats follow
/// the new key.
///
/// The edit selects the transposed part, or keeps the cursor at [start] when
/// the whole song is transposed. Null when there is nothing to transpose.
SourceEdit? transposeSource(
  String text,
  int semitones, {
  int? start,
  int? end,
  int cursor = 0,
}) {
  if (semitones % 12 == 0) return null;
  final from = start ?? 0;
  final to = end ?? text.length;
  final sections = sourceSections(text);
  Key? key = _firstKey(text);
  final changes = <(int, int, String)>[];

  void change(int at, String chord) {
    final stop = at + chord.length;
    if (stop <= from || at >= to) return;
    final result = _transposed(chord, semitones, key);
    if (result != null && result != chord) changes.add((at, stop, result));
  }

  var lineStart = 0;
  while (lineStart < text.length) {
    final next = text.indexOf('\n', lineStart);
    final lineEnd = next < 0 ? text.length : next;
    final line = text.substring(lineStart, lineEnd);
    final trimmed = line.trim();
    final type = sections
        .where((s) => s.start <= lineStart && lineStart < s.end)
        .firstOrNull
        ?.type;
    if (_keyLine.firstMatch(line) case final match?) {
      final at = lineStart + match.group(1)!.length;
      final written = Key.tryParse(match.group(2)!);
      if (written != null) {
        key = written;
        final stop = at + match.group(2)!.length;
        if (stop > from && at < to) {
          changes.add((at, stop, '${written.transpose(semitones)}'));
        }
      }
    } else if (trimmed.startsWith('#')) {
      // A remark in the source.
    } else if (trimmed.startsWith('{')) {
      if (commentDirectives.containsKey(parseDirective(trimmed)?.name)) {
        for (final m in _brackets.allMatches(line)) {
          change(lineStart + m.start + 1, m.group(1)!);
        }
      }
    } else if (type == 'grid') {
      for (final (at, chord) in _gridChords(line)) {
        change(lineStart + at, chord);
      }
    } else if (type != 'tab' && !delegateSectionNames.containsKey(type)) {
      for (final m in _brackets.allMatches(line)) {
        change(lineStart + m.start + 1, m.group(1)!);
      }
    }
    lineStart = lineEnd + 1;
  }
  if (changes.isEmpty) return null;

  int moved(int offset) {
    var result = offset;
    for (final (at, stop, chord) in changes) {
      if (stop <= offset) result += chord.length - (stop - at);
    }
    return result;
  }

  var result = text;
  for (final (at, stop, chord) in changes.reversed) {
    result = result.replaceRange(at, stop, chord);
  }
  return start == null || end == null
      ? SourceEdit(result, moved(cursor), moved(cursor))
      : SourceEdit(result, moved(start), moved(end));
}

/// The key the first chords are in: that of the first `{key}`, else a guess.
Key? _firstKey(String text) {
  for (final line in text.split('\n')) {
    final match = _keyLine.firstMatch(line);
    if (match == null) continue;
    final key = Key.tryParse(match.group(2)!);
    if (key != null) return key;
  }
  return guessKey(parseChordPro(text))?.key;
}

/// [written] transposed, or null when it is no chord.
String? _transposed(String written, int semitones, Key? key) {
  // Markup around a chord would get lost.
  if (stripMarkup(written) != written) return null;
  final token = ChordToken(written);
  final chord = token.chord;
  if (chord?.parsedSuffix == null) return null;
  final name = chord!
      .transpose(
        semitones,
        useFlats: key?.transpose(semitones).usesFlats ?? chord.root.preferFlat,
      )
      .format(ChordNotation.international);
  return token.parenthesized ? '($name)' : name;
}

/// The chords of a grid row with their offsets: between the first and the
/// last bar line, without the marks and strokes between them.
List<(int, String)> _gridChords(String line) {
  final words = _word.allMatches(line).toList();
  final first = words.indexWhere((w) => isGridBar(w.group(0)!));
  if (first < 0 || parseGridRow(line).strum) return const [];
  final last = words.lastIndexWhere((w) => isGridBar(w.group(0)!));
  return [
    for (final word in words.sublist(first, last + 1))
      if (!isGridBar(word.group(0)!))
        for (final part in RegExp('[^~]+').allMatches(word.group(0)!))
          (word.start + part.start, part.group(0)!),
  ];
}
