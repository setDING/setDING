import 'dart:io';

import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

/// A key suggested from the chords (#919, ADR-0056).
void main() {
  KeyGuess? guess(String body) => guessKey(parseChordPro('{title: T}\n$body'));
  Key key(String name) => Key.tryParse(name)!;

  test('a plain pop song in G', () {
    final g = guess('[G]One [D]two [Em]three [C]four\n[G]Five [D]six [G]end');
    expect(g?.key, key('G'));
  });

  test('a minor song with the major dominant', () {
    final g = guess(
      '[Am]One [Dm]two [E7]three [Am]four\n[F]Five [E]six [Am]end',
    );
    expect(g?.key, key('Am'));
  });

  test('relative major and minor: the first and last chord decide', () {
    final major = guess('[C]La [Am]la [F]la [G]la [C]la');
    expect(major?.key, key('C'));
    final minor = guess('[Am]La [F]la [C]la [G]la [Am]la');
    expect(minor?.key, key('Am'));
    // The relative key is offered as the alternative.
    expect(minor?.alternative, key('C'));
  });

  test('a clear key has no alternative', () {
    final g = guess(
      '[D]La [G]la [A7]la [D]la\n[Bm]La [G]la [A]la [D]la\n[G]La [A]la [D]la',
    );
    expect(g, KeyGuess(key('D')));
  });

  test('a Mixolydian song starting and ending on its tonic', () {
    final g = guess('[G]La [F]la [C]la [G]la\n[G]La [F]la [C]la [G]la');
    expect(g?.key, key('G'));
    expect(g?.alternative, key('C'));
  });

  test('two different chords are too few', () {
    expect(guess('[G]La [D]la [G]la [D]la [G]la'), isNull);
    expect(guess('Just words'), isNull);
  });

  test('no guess when {key} is at the top', () {
    expect(guess('{key: G}\n[G]La [C]la [D]la [G]la'), isNull);
  });

  test('only chords before the first {key} count', () {
    final g = guess('[A]La [D]la [E]la [A]la\n{key: Bb}\n[Bb]La [Eb]la [F]la');
    expect(g?.key, key('A'));
    // Before the key change there are too few chords.
    expect(guess('[A]La [E]la\n{key: Bb}\n[Bb]La [Eb]la [F]la'), isNull);
  });

  test('grids, slash chords and seventh chords count', () {
    final g = guess(
      '{start_of_grid}\n| E . . . | A/E . . . | B7 . . . | E . . . |\n'
      '{end_of_grid}',
    );
    expect(g?.key, key('E'));
  });

  test('annotations, N.C. and Nashville numbers are skipped', () {
    final g = guess('[*Riff][N.C.][1][4]\n[F]La [Bb]la [C7]la [F]la');
    expect(g?.key, key('F'));
  });

  test('the key is spelled as usual for its tonic', () {
    final g = guess('[Gb]La [Cb]la [Db]la [Gb]la');
    expect(g?.key.format(ChordNotation.international), 'F#');
    final flat = guess('[A#]La [D#]la [F]la [A#]la');
    expect(flat?.key.format(ChordNotation.international), 'Bb');
  });

  test('diminished chords fit as the leading-tone chord', () {
    final g = guess('[C]La [Bdim]la [C]la [F]la [Bm7b5]la [C]la');
    expect(g?.key, key('C'));
  });

  test('the feature showcase has a key, so there is no guess', () {
    final source = File(
      '../../docs/examples/feature-showcase.cho',
    ).readAsStringSync();
    expect(guessKey(parseChordPro(source)), isNull);
  });

  group('keyMismatch (#1751)', () {
    ({Key stated, KeyGuess fitting, int capo})? mismatch(String body) =>
        keyMismatch(parseChordPro('{title: T}\n$body'));

    test('chords in G under {key: Ab}', () {
      final m = mismatch('{key: Ab}\n[G]a [C]b [D]c [Em]d [G]e');
      expect(m?.stated, key('Ab'));
      expect(m?.fitting.key, key('G'));
      expect(m?.capo, 0);
    });

    test('the sounding key with a capo in the song (ADR-0012)', () {
      // The chords are G shapes for capo 2; {key} must name G, not A.
      final m = mismatch('{key: A}\n{capo: 2}\n[G]a [C]b [Em]c [D]d [G]e');
      expect((m?.stated, m?.fitting.key, m?.capo), (key('A'), key('G'), 2));
      // Another capo does not explain the key.
      expect(
        mismatch('{key: A}\n{capo: 3}\n[G]a [C]b [Em]c [D]d [G]e')?.capo,
        0,
      );
      // With {key} naming the shapes, all is well.
      expect(
        mismatch('{key: G}\n{capo: 2}\n[G]a [C]b [Em]c [D]d [G]e'),
        isNull,
      );
    });

    test('chords transposed a semitone without changing {key}', () {
      final m = mismatch('{key: Ab}\n[A]a [D]b [E]c [F#m]d [A]e');
      expect(m?.fitting.key, key('A'));
    });

    test('fitting keys, also the relative major or minor', () {
      for (final body in [
        '{key: G}\n[G]a [C]b [D]c [Em]d [G]e',
        '{key: Ab}\n[Ab]a [Db]b [Eb]c [Fm]d [Ab]e',
        '{key: Em}\n[G]a [C]b [D]c [G]d',
        '{key: Am}\n[Am]a [Dm]b [E7]c [Am]d [F]e [G]f [C]g',
      ]) {
        expect(mismatch(body), isNull, reason: body);
      }
    });

    test('secondary dominants, borrowed and modal chords fit', () {
      for (final body in [
        '{key: C}\n[C]a [A7]b [Dm]c [G]d [E7]e [Am]f [F]g [C]h',
        '{key: G}\n[G]a [F]b [C]c [G]d',
        '{key: G}\n[G]a [Eb]b [F]c [G]d [C]e [Cm]f [G]g',
        '{key: Ab}\n[Ab]a [Ab/C]b [Db]c [Eb/G]d [Fm]e [Bbm7]f [Eb7]g [Ab]h',
      ]) {
        expect(mismatch(body), isNull, reason: body);
      }
    });

    test('only chords up to the next {key} count', () {
      expect(
        mismatch(
          '{key: G}\n[G]a [C]b [D]c [G]d\n{key: A}\n[A]a [D]b [E]c [A]d',
        ),
        isNull,
      );
      // The first key is wrong, the modulation after it does not hide it.
      expect(
        mismatch(
          '{key: Ab}\n[G]a [C]b [D]c [G]d\n{key: A}\n[A]a [D]b [E]c',
        )?.stated,
        key('Ab'),
      );
    });

    test('no mismatch without {key} or with too few chords', () {
      expect(mismatch('[G]a [C]b [D]c [Em]d [G]e'), isNull);
      expect(mismatch('{key: Ab}\n[G]a [D]b [G]c'), isNull);
      expect(mismatch('{key: Ab}'), isNull);
    });
  });
}
