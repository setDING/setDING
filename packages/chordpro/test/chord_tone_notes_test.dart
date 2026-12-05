import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

String tones(
  String chord, {
  ChordNotation notation = ChordNotation.international,
}) =>
    chordToneNotes(Chord.tryParse(chord)!)
        .map((n) => n.spell(notation))
        .join(' ');

void main() {
  group('chordToneNotes (#1497)', () {
    test('triads are spelled by scale degree', () {
      expect(tones('C'), 'C E G');
      expect(tones('D'), 'D F# A');
      expect(tones('Cm'), 'C Eb G');
      expect(tones('F#'), 'F# A# C#');
      expect(tones('Gb'), 'Gb Bb Db');
      expect(tones('Bbm'), 'Bb Db F');
      expect(tones('Edim'), 'E G Bb');
      expect(tones('Caug'), 'C E G#');
      expect(tones('Dsus4'), 'D G A');
      expect(tones('A5'), 'A E');
    });

    test('sevenths and extensions follow the root upwards', () {
      expect(tones('C7'), 'C E G Bb');
      expect(tones('Dmaj7'), 'D F# A C#');
      expect(tones('Em7'), 'E G B D');
      expect(tones('Bm7b5'), 'B D F A');
      expect(tones('G9'), 'G B D F A');
      expect(tones('E7#9'), 'E G# B D G');
      expect(tones('C7b9'), 'C E G Bb Db');
      expect(tones('Cmaj7#11'), 'C E G B F#');
      expect(tones('Cadd9'), 'C E G D');
    });

    test('a tone that would need a double accidental follows the root', () {
      // The third of D# is F##, the diminished seventh of C is Bbb.
      expect(tones('D#'), 'D# G A#');
      expect(tones('Cdim7'), 'C Eb Gb A');
      expect(tones('Abm'), 'Ab B Eb');
    });

    test('a slash bass outside the chord comes first', () {
      expect(tones('D/C'), 'C D F# A');
      expect(tones('C/E'), 'C E G');
      expect(tones('Am/G'), 'G A C E');
    });

    test('German notation: H and B', () {
      expect(tones('G', notation: ChordNotation.german), 'G H D');
      expect(tones('Gm', notation: ChordNotation.german), 'G B D');
    });
  });
}
