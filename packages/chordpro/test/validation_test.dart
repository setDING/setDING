import 'dart:io';

import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

typedef P = ChordProProblemKind;

List<(P, int, String)> problems(String source) => [
  for (final p in validateChordPro(source))
    (p.kind, p.line, source.substring(p.start, p.end)),
];

void main() {
  test('a valid song has no problems', () {
    expect(
      problems('{title: T}\n[G]la [C]li\n{start_of_abc}\nX:1\n{end_of_abc}'),
      isEmpty,
    );
    expect(problems(''), isEmpty);
  });

  test('a chord the app does not understand (#1748)', () {
    // The song of the report: in Ab, [AB] instead of [Ab]. The parser
    // read it as A with the suffix "B", so the song showed no problem.
    expect(problems('{title: T}\n{key: Ab}\n[Ab]la [AB]li\n[Xyz]lo'), [
      (P.unknownChord, 3, '[AB]'),
      (P.unknownChord, 4, '[Xyz]'),
    ]);
    // Chords with suffixes, special chords, annotations, markup and
    // optional chords are no problem.
    expect(
      problems(
        '[Ab]a [Bbmaj7]b [C#m7b5]c [G7(b9)]d [Dsus4]e [Cadd9]f [F/A]g '
        '[Hm]h [E°]i [N.C.]j [x]k [%]l [*Riff]m [<b>Am</b>]n [(D/F#)]o',
      ),
      isEmpty,
    );
    // Names from {define} and {chord} are chords, also before their
    // definition and with a selector.
    expect(
      problems(
        '[Am-alt]la [Gx]li\n{define: Am-alt base-fret 1 frets x 0 2 2 1 0}\n'
        '{chord-guitar: Gx}',
      ),
      isEmpty,
    );
    // Not chords: escaped brackets, delegated environments.
    expect(
      problems(
        r'\[AB\] la'
        '\n{start_of_ly}\nc4 [ fis]\n{end_of_ly}',
      ),
      isEmpty,
    );
    expect(canFixChordProProblem(validateChordPro('[AB]').single), isFalse);
  });

  test('a {key} that does not fit the chords (#1751)', () {
    const source = '{title: T}\n{key: Ab}\n[G]a [C]b [D]c [Em]d [G]e';
    final p = validateChordPro(source).single;
    expect(
      (p.kind, p.line, source.substring(p.start, p.end)),
      (P.keyMismatch, 2, '{key: Ab}'),
    );
    expect(p.statedKey, Key.tryParse('Ab'));
    expect(p.fittingKeys?.key, Key.tryParse('G'));
    expect(canFixChordProProblem(p), isFalse);
    // A fitting key, no key, and a second song are no problem.
    expect(problems('{key: G}\n[G]a [C]b [D]c [Em]d [G]e'), isEmpty);
    expect(problems('[G]a [C]b [D]c [Em]d [G]e'), isEmpty);
    expect(
      problems('{title: A}\n[G]x\n{new_song}\n{key: Ab}\n[G]a [C]b [D]c [G]e'),
      isEmpty,
    );
    // An invalid {key} is only that problem.
    expect(problems('{key: Xyz}\n[G]a [C]b [D]c [Em]d [G]e'), [
      (P.invalidKey, 1, '{key: Xyz}'),
    ]);
  });

  test('an empty or invalid {key} (#933)', () {
    expect(problems('{title: T}\n{key}\n[G]la\n  {key: }  \n{key: Xyz}'), [
      (P.invalidKey, 2, '{key}'),
      (P.invalidKey, 4, '{key: }'),
      (P.invalidKey, 5, '{key: Xyz}'),
    ]);
    // Keys the parser understands, also conditional and in the middle.
    expect(
      problems(
        '{key: G}\n{key:H}\n{key: F#m}\n{key: Bb}\n{key: G/D}\n{key-piano: Eb}\n'
        '[G]la\n{key: Ebm}',
      ),
      isEmpty,
    );
    // Without {key} a song is valid: the key is optional.
    expect(problems('{title: T}\n[G]la'), isEmpty);
    // Inside a delegated environment nothing is a directive.
    expect(problems('{start_of_abc}\n{key}\n{end_of_abc}'), isEmpty);
    expect(canFixChordProProblem(validateChordPro('{key}').single), isFalse);
  });

  test('unclosed brackets', () {
    expect(problems('{title: T\n[G]la [Am li\n{c: ok}'), [
      (P.unclosedDirective, 1, '{title: T'),
      (P.unclosedChord, 2, '[Am li'),
    ]);
  });

  test('an unclosed delegated environment', () {
    expect(problems('[G]la\n  {start_of_svg}  \n<svg/>\n[C]li'), [
      (P.unclosedEnvironment, 2, '{start_of_svg}'),
    ]);
    // Brackets inside the environment are not checked.
    expect(problems('{start_of_abc}\n[GBd\n{end_of_abc}'), isEmpty);
  });

  test('each song of a file is checked', () {
    expect(problems('{start_of_ly}\nx\n{new_song}\n{title: B}\n[C'), [
      (P.unclosedEnvironment, 1, '{start_of_ly}'),
      (P.unclosedChord, 5, '[C'),
    ]);
  });

  test('text after a directive (#309)', () {
    expect(
      problems('{title: T}\n{comment: Chorus} (first time a cappella)\n[G]la'),
      [(P.textAfterDirective, 2, '(first time a cappella)')],
    );
    expect(problems('  {soc} [G]la [Am'), [
      (P.textAfterDirective, 1, '[G]la [Am'),
    ]);
    // Braces in lyrics, a directive whose argument contains a brace and
    // the content of a delegated environment are fine.
    expect(
      problems(
        'la {c: x} li\n{c: a} b}\n{start_of_abc}\n{c: x} y\n{end_of_abc}',
      ),
      isEmpty,
    );
  });

  group('fixes', () {
    test('plain text becomes an italic comment before the directive', () {
      const source =
          '{title: T}\n{comment: Chorus} (first time a cappella)\n[G]la';
      const fixed =
          '{title: T}\n{comment_italic: (first time a cappella)}\n'
          '{comment: Chorus}\n[G]la';
      expect(fixChordProProblems(source), fixed);
      final problem = validateChordPro(source).single;
      expect(canFixChordProProblem(problem), isTrue);
      expect(fixChordProProblem(source, problem), fixed);
      expect(validateChordPro(fixed), isEmpty);
      // Indentation and Windows line breaks are kept.
      expect(
        fixChordProProblems('  {soc}   x2  \r\n[G]la'),
        '  {comment_italic: x2}\r\n  {soc}\r\n[G]la',
      );
    });

    test('chords, directives and remarks move to a line of their own', () {
      expect(fixChordProProblems('{soc} [G]la\n'), '{soc}\n[G]la\n');
      expect(fixChordProProblems('{soc} # note'), '{soc}\n# note');
      // A fix that reveals another problem is followed by its fix.
      expect(
        fixChordProProblems('{c: a} {c: b} x'),
        '{c: a}\n{comment_italic: x}\n{c: b}',
      );
    });

    test('several problems are all fixed', () {
      expect(
        fixChordProProblems('{c: A} one\n[G]la\n{c: B} two'),
        '{comment_italic: one}\n{c: A}\n[G]la\n{comment_italic: two}\n{c: B}',
      );
    });

    test('an added fourth written as (4) (#2152)', () {
      const source =
          '[F(4)]la [Eb(4)]li [Am7(4)]lo [F(4)/A]lu [(D(4))]le [AB]x\r\n'
          '{soc} [G(4)]la\r\n';
      const fixed =
          '[F(add4)]la [Eb(add4)]li [Am7(add4)]lo [F(add4)/A]lu '
          '[(D(add4))]le [AB]x\r\n'
          '{soc}\r\n[G(add4)]la\r\n';
      expect(fixChordProProblems(source), fixed);
      // The chord nobody can guess stays a problem.
      expect(problems(fixed), [(P.unknownChord, 1, '[AB]')]);
      // The third stays, unlike in F(sus4).
      expect(chordTones(Chord.tryParse('F(add4)')!).pitchClasses, {
        5,
        9,
        10,
        0,
      });
    });

    test('a (4) without a clear correction is not fixed', () {
      for (final source in ['[Xyz(4)]', '[F(4)(4)]', '[*Riff (4)]', '(4)']) {
        expect(fixChordProProblems(source), source);
      }
      // A name from {define} is a chord, not a problem.
      const defined = '{define: F(4) base-fret 1 frets 1 3 3 3 1 1}\n[F(4)]la';
      expect(fixChordProProblems(defined), defined);
    });

    test('other problems have no fix', () {
      final problem = validateChordPro('{title: T').single;
      expect(canFixChordProProblem(problem), isFalse);
      expect(fixChordProProblem('{title: T', problem), isNull);
      expect(fixChordProProblems('{title: T\n[C'), '{title: T\n[C');
    });
  });

  test('the feature showcase has no problems', () {
    final source = File(
      '../../docs/examples/feature-showcase.cho',
    ).readAsStringSync();
    expect(validateChordPro(source), isEmpty);
  });

  test('the Nord test set has no problems', () {
    final files = Directory('../../docs/examples/nord-test')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.cho'))
        .toList();
    expect(files, hasLength(9));
    for (final file in files) {
      final source = file.readAsStringSync();
      expect(validateChordPro(source), isEmpty, reason: file.path);
      expect(parseChordPro(source).title, startsWith('Nord '));
    }
  });
}
