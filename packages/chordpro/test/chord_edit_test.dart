import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

void main() {
  const text = '{title: T}\nA[G]mazing <b>grace</b>[C] la\n{c: note}';
  String at(ChordSpot? spot) => spot!.hasChord
      ? text.substring(spot.start, spot.end)
      : '|${text.substring(spot.start).split('\n').first}';

  group('chordSpotAt', () {
    test('a letter belongs to its syllable, with the chord there', () {
      expect(at(chordSpotAt(text, 1, 0)), '|A[G]mazing <b>grace</b>[C] la');
      expect(at(chordSpotAt(text, 1, 1)), '[G]');
      expect(at(chordSpotAt(text, 1, 2)), '[G]');
      expect(at(chordSpotAt(text, 1, 4)), '|zing <b>grace</b>[C] la');
      expect(at(chordSpotAt(text, 1, 9)), '|grace</b>[C] la');
    });

    test('a chord, and the end of the line', () {
      expect(at(chordSpotAt(text, 1, 1, onChord: true)), '[G]');
      expect(at(chordSpotAt(text, 1, 17)), '|');
    });

    test('chords next to each other', () {
      const two = '[C][G]la';
      expect(
        chordSpotAt(two, 0, 0, onChord: true, nth: 1),
        const ChordSpot(3, 6),
      );
      expect(chordSpotAt(two, 0, 0, onChord: true), const ChordSpot(0, 3));
    });

    test('no lyrics, no spot', () {
      expect(chordSpotAt(text, 0, 1), isNull);
      expect(chordSpotAt(text, 2, 1), isNull);
      expect(chordSpotAt(text, 9, 1), isNull);
    });
  });

  test('chordSpotText is where the spot is shown', () {
    expect(chordSpotText(text, chordSpotAt(text, 1, 1)!), (
      line: 1,
      start: 1,
      end: 3,
      nth: 0,
    ));
    expect(chordSpotText('[C][G]la', const ChordSpot(3, 6)).nth, 1);
    final end = chordSpotText(text, chordSpotAt(text, 1, 17)!);
    expect((end.start, end.end), (16, 16));
  });

  test('a chord is set, replaced and removed', () {
    const source = 'la lu';
    final (set, spot) = setChord(source, const ChordSpot(3, 3), 'G')!;
    expect(set, 'la [G]lu');
    expect(setChord(set, spot, 'G'), isNull);
    final (changed, second) = setChord(set, spot, 'Am7')!;
    expect(changed, 'la [Am7]lu');
    expect(second.nameIn(changed), 'Am7');
    final (removed, place) = removeChord(changed, second)!;
    expect(removed, source);
    expect(place, const ChordSpot(3, 3));
    expect(removeChord(removed, place), isNull);
  });

  group('moveChordTo', () {
    (String, String)? move(String text, int from, int to) {
      final spot = chordSpotAtOffset(text, from);
      final result = moveChordTo(text, spot, chordSpotAtOffset(text, to));
      if (result == null) return null;
      return (result.$1, result.$2.nameIn(result.$1)!);
    }

    test('forward, back and to another line', () {
      expect(move('[C]la lu', 3, 6), ('la [C]lu', 'C'));
      expect(move('la [C]lu', 6, 0), ('[C]la lu', 'C'));
      expect(move('[C]la\nlu', 3, 6), ('la\n[C]lu', 'C'));
    });

    test('replaces the chord there', () {
      expect(move('[C]la [Gm7]lu', 3, 11), ('la [C]lu', 'C'));
      expect(move('[Gm7]la [C]lu', 11, 5), ('[C]la lu', 'C'));
    });

    test('to its own place does nothing', () {
      expect(move('[C]la', 3, 3), isNull);
      expect(
        moveChordTo('[C]la', const ChordSpot(0, 3), const ChordSpot(3, 3)),
        isNull,
      );
    });
  });

  test('chordsByUse: the most used first, then those of the key', () {
    expect(chordsByUse('{key: G}\n[C]a [D7]b [D7]c [G][C]d [D7]e [x y]f'), [
      'D7', 'C', 'G', 'Am', 'Bm', 'D', 'Em', //
    ]);
    expect(chordsByUse('la').first, 'C');
  });
}
