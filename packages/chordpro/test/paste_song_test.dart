import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

void main() {
  test('title, headings and chords above the lyrics', () {
    expect(
      songFromText(
        '\nAmazing Grace\r\n\r\nVerse 1:\r\n'
        'G       C\r\nAmazing grace  \r\n\r\n'
        '[Chorus]\r\nD\r\nSing it\r\n\r\n',
      ),
      '{title: Amazing Grace}\n\n'
      '{start_of_verse: label="Verse 1"}\n[G]Amazing [C]grace\n{end_of_verse}\n\n'
      '{start_of_chorus: label="Chorus"}\n[D]Sing it\n{end_of_chorus}\n',
    );
  });

  test('headings without empty lines, and with one after them', () {
    expect(
      songFromText('[Verse]\nla la\n[Chorus]\n\nlo lo'),
      '{title: }\n\n'
      '{start_of_verse: label="Verse"}\nla la\n{end_of_verse}\n\n'
      '{start_of_chorus: label="Chorus"}\nlo lo\n{end_of_chorus}\n',
    );
  });

  test('ChordPro stays as it is', () {
    const song =
        '{title: T}\n{key: G}\n\n{start_of_verse}\n[G]la la\n{end_of_verse}\n';
    expect(songFromText(song), song);
    expect(songFromText('{t: T}\n[G]la'), '{t: T}\n[G]la\n');
  });

  test('lyrics stay lyrics', () {
    // No single line at the top, and a section name within a paragraph.
    expect(
      songFromText('one\ntwo\nBridge\nthree'),
      '{title: }\n\none\ntwo\nBridge\nthree\n',
    );
    expect(songFromText('[G]la la'), '{title: }\n\n[G]la la\n');
  });

  test('nothing to paste', () => expect(songFromText(' \n\n'), ''));
}
