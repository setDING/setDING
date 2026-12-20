import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

void main() {
  String up(String text, int by) => transposeSource(text, by)!.text;

  test('chords, optional chords, bass notes and the key', () {
    expect(
      up('{title: A}\n{key: G}\n[G]la [Em7]la [(D/F#)]la [Cmaj7]', 3),
      '{title: A}\n{key: Bb}\n[Bb]la [Gm7]la [(F/A)]la [Ebmaj7]',
    );
    expect(up('{key: Bb}\n[Eb]la', 1), '{key: B}\n[E]la');
    expect(up('{meta: key Em}\n[Em]la', -2), '{meta: key Dm}\n[Dm]la');
  });

  test('a key change spells the chords after it', () {
    expect(
      up('{key: C}\n[F]la\n{key: D}\n[G]la', 1),
      '{key: Db}\n[Gb]la\n{key: Eb}\n[Ab]la',
    );
  });

  test('without a key, the chords tell sharps or flats', () {
    expect(up('[C]la [F]la [G]la [C]la', 3), '[Eb]la [Ab]la [Bb]la [Eb]la');
    expect(up('[C]la', 1), '[C#]la');
  });

  test('what is no chord stays', () {
    const rest =
        '# [G] remark\n{start_of_verse: label="[G]"}\nla [*G] [N.C.] [AB]\n'
        '{end_of_verse}\n{define: G frets 3 2 0 0 0 3}\n'
        '{start_of_tab}\nG|--0--[G]\n{end_of_tab}\n'
        '{start_of_abc}\nK:G\n[GBd]\n{end_of_abc}\n';
    expect(up('$rest[G]la', 2), '$rest[A]la');
    expect(transposeSource(rest, 2), isNull);
    expect(transposeSource('[G]la', 0), isNull);
    expect(transposeSource('[G]la', 12), isNull);
  });

  test('comments and grids', () {
    expect(up('{key: G}\n{c: [G] twice}', 2), '{key: A}\n{c: [A] twice}');
    expect(
      up(
        '{key: G}\n{start_of_grid}\nA | G . C~D . | % . |: Em / | A\n'
        '|s dn up |\n{end_of_grid}',
        2,
      ),
      '{key: A}\n{start_of_grid}\nA | A . D~E . | % . |: F#m / | A\n'
      '|s dn up |\n{end_of_grid}',
    );
  });

  test('only the selection, which stays selected', () {
    const text = '{key: G}\n[G]la\n[G]lo\n[G]li';
    final start = text.indexOf('[G]lo');
    final edit = transposeSource(text, 1, start: start, end: start + 5)!;
    expect(edit.text, '{key: G}\n[G]la\n[Ab]lo\n[G]li');
    expect(edit.text.substring(edit.base, edit.extent), '[Ab]lo');
  });

  test('the cursor stays at its place', () {
    const text = '{key: G}\n[G]la\nhere';
    final edit = transposeSource(text, 1, cursor: text.indexOf('here'))!;
    expect(edit.text.substring(edit.base), 'here');
  });

  test('there and back again', () {
    const text = '{key: D}\n[D]la [G]la [A7]la [Bm]la [F#m/C#]la';
    expect(up(up(text, 5), -5), text);
  });
}
