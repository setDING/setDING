// Regression tests for #1980: parts written with the same chords that sound
// in another key are not the same.
import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

String verse(int n, String text, [String chord = 'D']) =>
    '{start_of_verse: Verse $n}\n[$chord]$text [G]line\n{end_of_verse}\n';

String chorus(int n, String text) =>
    '{start_of_chorus: Chorus $n}\n[D]$text [G]line\n{end_of_chorus}\n';

List<String?> labels(Song song) => [for (final s in song.sections) s.label];

List<bool> chorded(Song song) => [
  for (final s in song.sections)
    s.lines.any((l) => l is LyricLine && l.hasChords),
];

void main() {
  group('stacked', () {
    test('a modulated verse is not stacked below the old key', () {
      final song = stackVerses(
        parseChordPro(
          '{key: D}\n${verse(1, 'one')}${verse(2, 'two')}'
          '{transpose: +2}\n${verse(3, 'three')}',
        ),
      );
      expect(labels(song), ['Verse 1–2', 'Verse 3']);
      final last = song.sections.last.lines.first as LyricLine;
      expect(last.segments.first.chord!.transpose, 2);
    });

    test('verses after the modulation are stacked with each other', () {
      final song = stackVerses(
        parseChordPro(
          '${verse(1, 'one')}${verse(2, 'two')}'
          '{transpose: +2}\n${verse(3, 'three')}${verse(4, 'four')}',
        ),
      );
      expect(labels(song), ['Verse 1–2', 'Verse 3–4']);
      final line = song.sections.last.lines.first as StackedLine;
      expect(line.chords[1]!.transpose, 2);
    });

    test('a modulated chorus with other words is not stacked', () {
      final song = parseChordPro(
        '${chorus(1, 'one')}{transpose: +2}\n${chorus(2, 'two')}',
      );
      expect(stackChoruses(song), same(song));
    });

    test('a line that modulates halfway is not stacked', () {
      final song = parseChordPro(
        '{sov}\n[D]One\n[G]a\n{eov}\n'
        '{sov}\n[D]Two\n{transpose: +2}\n[G]b\n{eov}',
      );
      expect(stackVerses(song), same(song));
    });

    test('number chords sound in the key in effect', () {
      final song = parseChordPro(
        '{key: D}\n${verse(1, 'one', '1')}{key: E}\n${verse(2, 'two', '1')}',
      );
      expect(stackVerses(song), same(song));
    });

    test('the same sound is stacked', () {
      for (final between in ['{transpose: 0}', '{transpose: 12}', '{key: G}']) {
        final song = stackVerses(
          parseChordPro(
            '{key: D}\n${verse(1, 'one')}$between\n${verse(2, 'two')}',
          ),
        );
        expect(labels(song), ['Verse 1–2'], reason: between);
      }
    });
  });

  group('chords in the first verse only', () {
    test('the first verse of each key keeps its chords', () {
      final song = firstVerseChordsOnly(
        parseChordPro(
          '{key: D}\n${verse(1, 'one')}${verse(2, 'two')}'
          '{transpose: +2}\n${verse(3, 'three')}${verse(4, 'four')}'
          '{transpose}\n${verse(5, 'five')}',
        ),
      );
      expect(chorded(song), [true, false, true, false, false]);
    });

    test('also after a new {key}', () {
      final song = firstVerseChordsOnly(
        parseChordPro(
          '{key: D}\n${verse(1, 'one')}{key: E}\n'
          '${verse(2, 'two', 'E')}${verse(3, 'three', 'E')}',
        ),
      );
      expect(chorded(song), [true, true, false]);
    });

    test('a song with one verse per key stays as it is', () {
      final song = parseChordPro(
        '${verse(1, 'one')}{transpose: +2}\n${verse(2, 'two')}',
      );
      expect(firstVerseChordsOnly(song), same(song));
    });
  });

  group('repeated parts', () {
    final song = parseChordPro(
      '${chorus(1, 'same')}${chorus(2, 'same')}'
      '{transpose: +2}\n${chorus(3, 'same')}${chorus(4, 'same')}',
    );

    test('a modulated chorus is no repeat', () {
      expect(labels(withoutRepeatedChoruses(song)), ['Chorus 1', 'Chorus 3']);
    });

    test('nor is it in the PDF', () {
      expect(labels(withoutRepeatedSections(song)), ['Chorus 1', 'Chorus 3']);
    });
  });
}
