import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

Chord c(String name) => Chord.tryParse(name)!;

List<int> intervals(String name) => chordTones(c(name)).intervals;

String frets(String name, StringInstrument instrument) => fingeringFor(
  c(name),
  instrument,
)!.frets.map((f) => f?.toString() ?? 'x').join(' ');

void main() {
  group('chordTones', () {
    test('triads and sevenths', () {
      expect(intervals('C'), [0, 4, 7]);
      expect(intervals('Am'), [0, 3, 7]);
      expect(intervals('G7'), [0, 4, 7, 10]);
      expect(intervals('Cmaj7'), [0, 4, 7, 11]);
      expect(intervals('Em7'), [0, 3, 7, 10]);
      expect(intervals('Bdim'), [0, 3, 6]);
      expect(intervals('Bm7b5'), [0, 3, 6, 10]);
      expect(intervals('Cdim7'), [0, 3, 6, 9]);
      expect(intervals('Caug'), [0, 4, 8]);
    });

    test('suspensions, additions and extensions', () {
      expect(intervals('Dsus4'), [0, 5, 7]);
      expect(intervals('Dsus2'), [0, 2, 7]);
      expect(intervals('Fsus'), [0, 5, 7]);
      expect(intervals('Eb2'), [0, 4, 7, 14]);
      expect(intervals('F(4)'), [0, 4, 5, 7]);
      expect(intervals('Cadd9'), [0, 4, 7, 14]);
      expect(intervals('C6'), [0, 4, 7, 9]);
      expect(intervals('C9'), [0, 4, 7, 10, 14]);
      expect(intervals('G7(b9)'), [0, 4, 7, 10, 13]);
      expect(intervals('E5'), [0, 7]);
    });

    test('ChordPro reference suffixes', () {
      expect(intervals('Cm9maj7'), [0, 3, 7, 11, 14]);
      expect(intervals('Cm9^7'), [0, 3, 7, 11, 14]);
      expect(intervals('Cm(maj9)'), [0, 3, 7, 11, 14]);
      expect(intervals('Cm#7'), [0, 3, 7, 11]);
      expect(intervals('Ch7'), [0, 3, 6, 10]);
      expect(intervals('C0'), [0, 3, 6]);
      expect(intervals('C7+'), [0, 4, 8, 10]);
      expect(intervals('Csus9'), [0, 7, 14]);
    });

    test('slash chords keep the bass note', () {
      final t = chordTones(c('D/F#'));
      expect(t.bass, 6);
      expect(t.lowest, 6);
      expect(chordTones(c('C/C')).bass, isNull);
    });
  });

  group('fingeringFor guitar', () {
    const g = StringInstrument.guitar;

    test('common open chords', () {
      expect(frets('C', g), 'x 3 2 0 1 0');
      expect(frets('G', g), '3 2 0 0 0 3');
      expect(frets('Am', g), 'x 0 2 2 1 0');
      expect(frets('E', g), '0 2 2 1 0 0');
      expect(frets('D', g), 'x x 0 2 3 2');
      expect(frets('Em', g), '0 2 2 0 0 0');
    });

    test('barre chords and slash chords are playable', () {
      for (final name in [
        'F',
        'Bb',
        'Bm',
        'F#m',
        'C#m7',
        'D/F#',
        'G/B',
        'Ebmaj7',
        'Ab',
      ]) {
        final f = fingeringFor(c(name), g);
        expect(f, isNotNull, reason: name);
        final tones = chordTones(c(name));
        final sounding = [
          for (var s = 0; s < 6; s++)
            if (f!.frets[s] != null) (g.tuning[s] + f.frets[s]!) % 12,
        ];
        expect(
          sounding.toSet().containsAll(tones.required),
          isTrue,
          reason: name,
        );
      }
      // D/F#: the F# must be the lowest note.
      final dfs = fingeringFor(c('D/F#'), g)!;
      final lowest = [
        for (var s = 0; s < 6; s++)
          if (dfs.frets[s] != null) g.tuning[s] + dfs.frets[s]!,
      ].reduce((a, b) => a < b ? a : b);
      expect(lowest % 12, 6);
    });

    test('definition relative to base fret', () {
      final def = fingeringFor(c('Bm'), g)!.toDefinition('Bm');
      expect(def.name, 'Bm');
      expect(def.frets, hasLength(6));
    });
  });

  group('fingeringFor ukulele and bass', () {
    test('ukulele open chords', () {
      expect(frets('C', StringInstrument.ukulele), '0 0 0 3');
      expect(frets('Am', StringInstrument.ukulele), '2 0 0 0');
      expect(frets('F', StringInstrument.ukulele), '2 0 1 0');
      expect(frets('G', StringInstrument.ukulele), '0 2 3 2');
    });

    // The violin is tuned G-D-A-E and plays all four strings (#1495).
    test('violin chords across all four strings', () {
      const violin = StringInstrument.violin;
      expect(violin.tuning, [55, 62, 69, 76]);
      expect(frets('G', violin), '0 0 2 3');
      expect(frets('C', violin), '0 2 3 0');
      expect(frets('D', violin), '2 0 0 2');
      expect(frets('A', violin), '2 2 4 0');
      expect(frets('Em', violin), '0 2 2 0');
      expect(frets('F#m', violin), '2 4 4 2');
    });

    // A bow sustains two strings: a double stop in first position (#1499).
    test('violin double stops on adjacent strings', () {
      const violin = StringInstrument.violin;
      String stop(String name) => doubleStopFor(
        c(name),
        violin,
      )!.frets.map((f) => f?.toString() ?? 'x').join(' ');
      // Root and third as a third or a sixth.
      expect(stop('C'), 'x x 3 0');
      expect(stop('G'), 'x x 2 3');
      expect(stop('D'), 'x 4 5 x');
      expect(stop('Em'), '0 2 x x');
      expect(stop('Am'), 'x x 3 5');
      // Seventh chords: the third with the seventh.
      expect(stop('G7'), 'x x 2 1');
      expect(stop('C7'), 'x x 1 0');
      // No third: root and fifth, or what replaces the third.
      expect(stop('A5'), 'x x 0 0');
      expect(stop('Dsus4'), '0 0 x x');
      // The bass of a slash chord is left to the bass.
      expect(stop('D/F#'), stop('D'));

      // Every chord gets two different chord tones on adjacent strings
      // within first position.
      for (final root in [
        'C',
        'C#',
        'D',
        'Eb',
        'E',
        'F',
        'F#',
        'G',
        'Ab',
        'A',
        'Bb',
        'B',
      ]) {
        for (final suffix in [
          '',
          'm',
          '7',
          'maj7',
          'm7',
          'dim',
          'aug',
          'sus4',
          '6',
          'm7b5',
          '9',
          '5',
        ]) {
          final chord = c('$root$suffix');
          final frets = doubleStopFor(chord, violin)!.frets;
          final played = [
            for (var s = 0; s < 4; s++)
              if (frets[s] != null) s,
          ];
          expect(played, hasLength(2), reason: chord.toString());
          expect(played[1] - played[0], 1, reason: chord.toString());
          final pitches = {
            for (final s in played) (violin.tuning[s] + frets[s]!) % 12,
          };
          expect(pitches, hasLength(2), reason: chord.toString());
          expect(
            chordTones(chord).pitchClasses.containsAll(pitches),
            isTrue,
            reason: chord.toString(),
          );
          expect(
            frets.whereType<int>().every((f) => f >= 0 && f <= 7),
            isTrue,
            reason: chord.toString(),
          );
        }
      }
    });

    test('fingers of first position on a string tuned in fifths', () {
      expect(
        [for (var s = 0; s <= 8; s++) firstPositionFinger(s)],
        [null, 1, 1, 2, 2, 3, 3, 4, null],
      );
    });

    test('bass plays the lowest note', () {
      final f = fingeringFor(c('G/B'), StringInstrument.bass)!;
      final notes = [
        for (var s = 0; s < 4; s++)
          if (f.frets[s] != null) StringInstrument.bass.tuning[s] + f.frets[s]!,
      ];
      expect(notes.reduce((a, b) => a < b ? a : b) % 12, 11);
    });

    // Regression test for #940: the bass used the guitar rule "mute only
    // low strings" and moved up the neck (C at the 10th fret).
    test('bass plays root and fifth on low strings, mutes the others', () {
      const bass = StringInstrument.bass;
      expect(frets('C', bass), 'x 3 5 x');
      expect(frets('G', bass), '3 5 x x');
      expect(frets('F', bass), '1 3 x x');
      expect(frets('E', bass), '0 2 x x');
      expect(frets('Am', bass), 'x 0 2 x');
      expect(frets('D', bass), 'x x 0 2');
      expect(frets('G/B', bass), 'x 2 0 x');
      expect(frets('C/E', bass), 'x x 2 0');
    });

    test('bass finds chords without a perfect fifth', () {
      expect(frets('Bdim', StringInstrument.bass), 'x 2 3 x');
      expect(frets('Caug', StringInstrument.bass), 'x 3 6 x');
    });

    test('five-string bass has a low B string', () {
      const bass5 = StringInstrument.bass5;
      expect(bass5.strings, 5);
      expect(frets('B', bass5), '0 2 x x x');
      expect(frets('E', bass5), 'x 0 2 x x');
      expect(frets('C', bass5), '1 3 x x x');
    });
  });

  test('keyboard voicing', () {
    expect(keyboardVoicing(c('C')), [60, 64, 67]);
    expect(keyboardVoicing(c('Am/C')), [48, 69, 72, 76]);
  });
}
