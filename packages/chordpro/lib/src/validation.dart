/// Checks of the ChordPro source before saving (#109).
library;

import 'chord.dart';
import 'directive.dart';
import 'directive_names.dart';
import 'highlight.dart';
import 'key_guess.dart';
import 'parser.dart';

/// Kind of a [ChordProProblem].
enum ChordProProblemKind {
  /// A `{` without `}` on its line.
  unclosedDirective,

  /// A `[` without `]` on its line.
  unclosedChord,

  /// `{start_of_abc}` (ly, svg, textblock) without its end: the rest of
  /// the song becomes part of the environment.
  unclosedEnvironment,

  /// Text after a directive on the same line, such as
  /// `{comment: Chorus} (a cappella)`: the whole line is shown as lyrics
  /// (#309). The range is the trailing text. [fixChordProProblem] fixes it.
  textAfterDirective,

  /// `{key}` without a value or with one that is no key, such as
  /// `{key: Xyz}` (#933): the parser ignores it, so the song has no key for
  /// transposing, the chord views and the capo labels. The range is the
  /// directive. A song without `{key}` is valid (the key is optional).
  invalidKey,

  /// A chord the app does not understand, such as `[AB]` in a song in Ab
  /// or `[Xyz]` (#1748): transposing, the chord views and the diagrams
  /// show it unchanged. The range is the chord with its brackets. Special
  /// chords (`[N.C.]`), annotations (`[*Riff]`) and names from `{define}`
  /// are no problem. [fixChordProProblem] fixes `[F(4)]`, see
  /// [ChordProProblem.correction].
  unknownChord,

  /// The chords under the first `{key}` clearly do not fit that key, such
  /// as `{key: Ab}` over chords in G (#1751, [keyMismatch]): the song was
  /// probably transposed without changing `{key}`, or the key is wrong.
  /// The range is the directive; [ChordProProblem.fittingKeys] names the
  /// keys that fit. The relative major or minor, borrowed chords and a
  /// modulation with its own `{key}` are no problem.
  keyMismatch,
}

/// A problem that changes how the source is parsed.
class ChordProProblem {
  const ChordProProblem(
    this.kind, {
    required this.start,
    required this.end,
    required this.line,
    this.statedKey,
    this.fittingKeys,
    this.capo = 0,
    this.correction,
  });

  final ChordProProblemKind kind;

  /// Range of the problem in the source.
  final int start;
  final int end;

  /// Line number, starting at 1.
  final int line;

  /// For [ChordProProblemKind.keyMismatch]: the key the directive names.
  final Key? statedKey;

  /// For [ChordProProblemKind.keyMismatch]: the keys that fit the chords.
  final KeyGuess? fittingKeys;

  /// For [ChordProProblemKind.keyMismatch]: the song's `{capo}` when the
  /// stated key is the sounding key of a fitting one, otherwise 0.
  final int capo;

  /// For [ChordProProblemKind.unknownChord]: the chord with its brackets as
  /// it is probably meant (`[F(add4)]` for `[F(4)]`), null if unclear.
  final String? correction;

  @override
  bool operator ==(Object other) =>
      other is ChordProProblem &&
      other.kind == kind &&
      other.start == start &&
      other.end == end &&
      other.line == line &&
      other.statedKey == statedKey &&
      other.fittingKeys == fittingKeys &&
      other.capo == capo &&
      other.correction == correction;

  @override
  int get hashCode => Object.hash(
    kind,
    start,
    end,
    line,
    statedKey,
    fittingKeys,
    capo,
    correction,
  );

  @override
  String toString() => 'ChordProProblem(${kind.name}, line $line, $start–$end)';
}

/// Problems in [source], in source order. The parser is lenient and never
/// fails; these are the places where it probably does not do what the
/// author meant. [tokens] are the highlighting tokens, if already known.
List<ChordProProblem> validateChordPro(
  String source, {
  List<SourceToken>? tokens,
}) {
  int lineOf(int offset) =>
      '\n'.allMatches(source.substring(0, offset)).length + 1;
  ChordProProblemKind kindOf(SourceToken t) {
    final (start, end) = _lineAround(source, t.start);
    final trailing = splitTrailingText(source.substring(start, end));
    if (trailing != null && t.start == start + trailing.textStart) {
      return ChordProProblemKind.textAfterDirective;
    }
    return source[t.start] == '{'
        ? ChordProProblemKind.unclosedDirective
        : ChordProProblemKind.unclosedChord;
  }

  final problems = <ChordProProblem>[
    for (final t in tokens ?? highlightChordPro(source))
      if (t.kind == SourceTokenKind.error)
        ChordProProblem(
          kindOf(t),
          start: t.start,
          end: t.end,
          line: lineOf(t.start),
        )
      else if (t.kind == SourceTokenKind.unknownChord)
        ChordProProblem(
          ChordProProblemKind.unknownChord,
          start: t.start,
          end: t.end,
          line: lineOf(t.start),
          correction: _correctedChord(source.substring(t.start, t.end)),
        ),
  ];

  // Delegated environments that are still open at the end of a song.
  String? open;
  var openStart = 0;
  var openEnd = 0;
  void unclosed() {
    if (open == null) return;
    problems.add(
      ChordProProblem(
        ChordProProblemKind.unclosedEnvironment,
        start: openStart,
        end: openEnd,
        line: lineOf(openStart),
      ),
    );
    open = null;
  }

  // Valid {key} directives of the first song: (key, start, end).
  final keys = <(Key, int, int)>[];
  var firstSong = true;

  var lineStart = 0;
  while (lineStart <= source.length) {
    var lineEnd = source.indexOf('\n', lineStart);
    if (lineEnd < 0) lineEnd = source.length;
    final raw = source.substring(lineStart, lineEnd);
    final line = raw.trim();
    final d = line.startsWith('{') ? parseDirective(line) : null;
    if (d == null) {
      // Not a directive.
    } else if (d.name == 'new_song' || d.name == 'ns') {
      unclosed();
      if (keys.isNotEmpty || source.substring(0, lineStart).trim().isNotEmpty) {
        firstSong = false;
      }
    } else if (open != null) {
      // Inside a delegated environment nothing is a directive.
      if (d.name == 'end_of_$open') open = null;
    } else if (d.name == 'key') {
      final start = lineStart + raw.indexOf('{');
      final end = lineStart + raw.trimRight().length;
      final key = Key.tryParse(d.argument);
      if (key == null) {
        problems.add(
          ChordProProblem(
            ChordProProblemKind.invalidKey,
            start: start,
            end: end,
            line: lineOf(start),
          ),
        );
      } else if (firstSong) {
        keys.add((key, start, end));
      }
    } else if (d.name.startsWith('start_of_') &&
        delegateSectionNames.containsKey(d.name.substring(9))) {
      open = d.name.substring(9);
      openStart = lineStart + raw.indexOf('{');
      openEnd = lineStart + raw.trimRight().length;
    }
    lineStart = lineEnd + 1;
  }
  unclosed();
  if (keys.isNotEmpty) {
    if (keyMismatch(parseChordPro(source))
        case (:final stated, :final fitting, :final capo)?) {
      final at = keys.where((k) => k.$1 == stated).firstOrNull;
      if (at != null) {
        problems.add(
          ChordProProblem(
            ChordProProblemKind.keyMismatch,
            start: at.$2,
            end: at.$3,
            line: lineOf(at.$2),
            statedKey: stated,
            fittingKeys: fitting,
            capo: capo,
          ),
        );
      }
    }
  }
  problems.sort((a, b) => a.start.compareTo(b.start));
  return problems;
}

/// The chord [bracketed] (`[F(4)]`) as it is probably meant, or null.
///
/// SongSelect writes an added fourth as `(4)` (#2152): `F(4)`, `Am7(4)`. It
/// is no `sus4`, which SongSelect writes as `Fsus`: the third stays. The
/// parentheses are kept, as the added note may be meant as optional.
String? _correctedChord(String bracketed) {
  if (!bracketed.contains('(4)')) return null;
  final fixed = bracketed.replaceFirst('(4)', '(add4)');
  final name = fixed.substring(1, fixed.length - 1);
  return chordKind(name) == SourceTokenKind.chord ? fixed : null;
}

/// Start and end of the line around [offset], without the line break.
(int, int) _lineAround(String source, int offset) {
  final start = offset == 0 ? 0 : source.lastIndexOf('\n', offset - 1) + 1;
  var end = source.indexOf('\n', offset);
  if (end < 0) end = source.length;
  if (end > start && source[end - 1] == '\r') end--;
  return (start, end);
}

/// Whether [fixChordProProblem] can fix [problem].
bool canFixChordProProblem(ChordProProblem problem) =>
    problem.kind == ChordProProblemKind.textAfterDirective ||
    problem.correction != null;

/// [source] with [problem] fixed, or null if it has no automatic fix.
///
/// Text after a directive (#309) becomes valid ChordPro: plain text turns
/// into an italic comment before the directive, as a note such as
/// "(first time a cappella)" belongs to what follows; chords, directives
/// and remarks move to a line of their own after the directive.
///
/// A chord with a [ChordProProblem.correction] is replaced by it (#2152).
String? fixChordProProblem(String source, ChordProProblem problem) {
  if (!canFixChordProProblem(problem)) return null;
  if (problem.correction case final correction?) {
    return source.replaceRange(problem.start, problem.end, correction);
  }
  final (start, end) = _lineAround(source, problem.start);
  final line = source.substring(start, end);
  final trailing = splitTrailingText(line);
  if (trailing == null) return null;
  final lead = line.substring(0, line.indexOf('{'));
  final text = trailing.text;
  final ownLine =
      text.startsWith('{') ||
      text.startsWith('#') ||
      text.contains('[') ||
      text.contains('}');
  final nl = end < source.length && source[end] == '\r' ? '\r\n' : '\n';
  final replacement = ownLine
      ? '$lead${trailing.directive}$nl$text'
      : '$lead{comment_italic: $text}$nl$lead${trailing.directive}';
  return source.replaceRange(start, end, replacement);
}

/// [source] with every problem fixed that [fixChordProProblem] can fix.
String fixChordProProblems(String source) {
  // A fix can reveal another problem, such as a second directive after
  // the first one; a few passes settle it.
  for (var pass = 0; pass < 10; pass++) {
    final fixable = validateChordPro(source).where(canFixChordProProblem);
    if (fixable.isEmpty) break;
    // From the end, so the offsets of earlier problems stay valid.
    for (final p in fixable.toList().reversed) {
      source = fixChordProProblem(source, p) ?? source;
    }
  }
  return source;
}
