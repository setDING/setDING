import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

List<StackedLine> stackedLines(Section s) =>
    s.lines.whereType<StackedLine>().toList();

void main() {
  const source = '''
{title: X}
{start_of_verse: Verse 1}
[A]First [B]line of [C]one
[D]Second [E]line of [F]one
{end_of_verse}
{start_of_chorus}
[G]Chorus
{end_of_chorus}
{start_of_verse: Verse 2}
[A]First [B]line of [C]two, longer
[D]Second [E]line of [F]two
{end_of_verse}
''';

  test('stacks verses with the same chords line by line', () {
    final song = stackVerses(parseChordPro(source));
    final sections = song.sections.toList();
    expect(sections, hasLength(2));
    final block = sections[0];
    expect(block.label, 'Verse 1–2');
    final lines = stackedLines(block);
    expect(lines, hasLength(2));
    final first = lines[0];
    expect([for (final c in first.chords) c?.raw], [null, 'A', 'B', 'C']);
    expect([for (final r in first.rows) r.verse], [1, 2]);
    expect(first.rows[0].cells, ['', 'First ', 'line of ', 'one']);
    expect(first.rows[1].cells, ['', 'First ', 'line of ', 'two, longer']);
    expect(lines[1].rows[1].cells, ['', 'Second ', 'line of ', 'two']);
    // The chorus stays where it was.
    expect(sections[1].kind, SectionKind.chorus);
  });

  test('a verse without chords joins with its text in one piece', () {
    final song = stackVerses(
      parseChordPro('''
{start_of_verse: Verse 1}
[A]One [B]a
[C] [D]
[E]One b
{end_of_verse}
{start_of_verse: Verse 2}
Two a
Two b
{end_of_verse}
{start_of_verse: Verse 3}
Three a
Three b
{end_of_verse}
'''),
    );
    final block = song.sections.single;
    expect(block.label, 'Verse 1–3');
    // The line of chords only stays a single line.
    expect(block.lines[1], isA<LyricLine>());
    final lines = stackedLines(block);
    expect(lines, hasLength(2));
    expect(
      [for (final r in lines[1].rows) r.line.text],
      ['One b', 'Two b', 'Three b'],
    );
    expect(lines[1].rows[1].cells, isNull);
  });

  test('verses with other chords or lines stay on their own', () {
    final song = stackVerses(
      parseChordPro('''
{start_of_verse: Verse 1}
[A]One
{end_of_verse}
{start_of_verse: Verse 2}
[B]Two
{end_of_verse}
{start_of_verse: Verse 3}
[B]Three
{end_of_verse}
{start_of_verse: Verse 4}
[B]Four
{c: softer}
{end_of_verse}
'''),
    );
    final sections = song.sections.toList();
    expect(sections, hasLength(3));
    expect(stackedLines(sections[0]), isEmpty);
    expect(sections[1].label, 'Verse 2–3');
    expect(stackedLines(sections[1]).single.rows, hasLength(2));
    expect(sections[2].label, 'Verse 4');
  });

  test('keeps the source lines of the stacked lines and rows', () {
    final parsed = parseChordPro(source);
    final song = stackVerses(parsed);
    final before = parsed.sections.toList();
    final block = song.sections.first;
    expect(sourceLineOf(block), sourceLineOf(before[0]));
    final line = stackedLines(block).first;
    expect(sourceLineOf(line), isNull);
    expect(
      sourceLineOf(line.rows[0].line),
      sourceLineOf(before[0].lines.first),
    );
    expect(
      sourceLineOf(line.rows[1].line),
      sourceLineOf(before[2].lines.first),
    );
    expect(sourceLineOf(line.rows[1].line), isNotNull);
  });

  test('returns the song itself when nothing can be stacked', () {
    final one = parseChordPro('{sov}\n[G]Only\n{eov}\n{soc}\n[C]C\n{eoc}');
    expect(stackVerses(one), same(one));
    final plain = parseChordPro('{sov}\nA\n{eov}\n{sov}\nB\n{eov}');
    expect(stackVerses(plain), same(plain));
    final different = parseChordPro('{sov}\n[G]A\n{eov}\n{sov}\n[C]B\n{eov}');
    expect(stackVerses(different), same(different));
  });

  test('numbers rows by position when verses have no numbered labels', () {
    final song = stackVerses(
      parseChordPro('{sov}\n[G]A\n{eov}\n{sov}\n[G]B\n{eov}'),
    );
    final line = stackedLines(song.sections.single).single;
    expect([for (final r in line.rows) r.verse], [1, 2]);
    expect(song.sections.single.label, isNull);
  });

  test('knows where a chord splits a word of a verse', () {
    final song = stackVerses(
      parseChordPro(
        '{sov}\nA[G]mazing [D]grace\n{eov}\n'
        '{sov}\n\'Twas [G]grace that [D]taught\n{eov}\n'
        '{sov}\n<b>Be</b>[G]<b>lieve</b> [D]me\n{eov}',
      ),
    );
    final rows = stackedLines(song.sections.single).single.rows;
    // Cells: before the first chord, under G, under D.
    expect(
      [for (var i = 0; i < 3; i++) rows[0].splitsWord(i)],
      [true, false, false],
    );
    expect(
      [for (var i = 0; i < 3; i++) rows[1].splitsWord(i)],
      [false, false, false],
    );
    // Markup does not count as text.
    expect(rows[2].splitsWord(0), isTrue);
  });

  group('choruses (#953)', () {
    const choruses = '''
{start_of_verse: Verse 1}
[A]One
{end_of_verse}
{start_of_chorus}
[G]Sing it [C]loud
{end_of_chorus}
{start_of_verse: Verse 2}
[A]Two
{end_of_verse}
{start_of_chorus}
[G]Sing it [C]loud
{end_of_chorus}
{start_of_verse: Verse 3}
[A]Three
{end_of_verse}
{start_of_chorus}
[G]Sing it [C]soft
{end_of_chorus}
{chorus}
''';

    test('stacks choruses whose words change, without repeats', () {
      final parsed = parseChordPro(choruses);
      final song = stackChoruses(parsed);
      final sections = song.sections.toList();
      // Verses stay; the choruses become one block after verse 1.
      expect(
        [for (final s in sections) s.kind],
        [
          SectionKind.verse,
          SectionKind.chorus,
          SectionKind.verse,
          SectionKind.verse,
        ],
      );
      final rows = stackedLines(sections[1]).single.rows;
      // The second chorus repeats the first and adds no row.
      expect([for (final r in rows) r.verse], [1, 3]);
      expect(
        [for (final r in rows) r.line.text],
        ['Sing it loud', 'Sing it soft'],
      );
      // The recall stays.
      expect(song.elements.last, isA<ChorusRecall>());
      expect(stackedLines(sections[0]), isEmpty);
    });

    test('choruses that are all the same stay as they are', () {
      final repeated = parseChordPro(
        '{soc}\n[G]Same\n{eoc}\n{sov}\n[A]V\n{eov}\n{soc}\n[G]Same\n{eoc}',
      );
      expect(stackChoruses(repeated), same(repeated));
      final recalled = parseChordPro('{soc}\n[G]Same\n{eoc}\n{chorus}');
      expect(stackChoruses(recalled), same(recalled));
    });

    test('verses and choruses can both be stacked', () {
      final song = stackVerses(stackChoruses(parseChordPro(choruses)));
      expect(
        [for (final s in song.sections) s.kind],
        [SectionKind.verse, SectionKind.chorus],
      );
      expect(song.sections.first.label, 'Verse 1–3');
    });
  });

  test('a verse with the same text as an earlier one adds no row', () {
    final song = stackVerses(
      parseChordPro(
        '{sov}\n[G]A\n{eov}\n{sov}\n[G]B\n{eov}\n{sov}\n[G]A\n{eov}',
      ),
    );
    expect(song.sections, hasLength(1));
    final rows = stackedLines(song.sections.single).single.rows;
    expect([for (final r in rows) r.verse], [1, 2]);
  });

  group('sections that differ a little (#1913)', () {
    test('a verse with an extra line at the end is stacked', () {
      final song = stackVerses(
        parseChordPro('''
{start_of_verse: Verse 1}
[A]One a [D]end
[F#m]One b
{end_of_verse}
{start_of_verse: Verse 2}
[A]Two a [D]end
[F#m]Two b
[F#m7]Two [Esus]extra [D2]line
{end_of_verse}
'''),
      );
      final block = song.sections.single;
      expect(block.label, 'Verse 1–2');
      final lines = stackedLines(block);
      expect(lines, hasLength(3));
      expect([for (final r in lines[1].rows) r.verse], [1, 2]);
      // Only verse 2 has the last line, under its own chords.
      final extra = lines[2];
      expect([for (final r in extra.rows) r.verse], [2]);
      expect(
        [for (final c in extra.chords) c?.raw],
        [null, 'F#m7', 'Esus', 'D2'],
      );
      expect(extra.only, everyElement(isNull));
    });

    test('the leader may have the extra line, and a verse without chords '
        'may be shorter', () {
      final song = stackVerses(
        parseChordPro('''
{start_of_verse: Verse 1}
[A]One a
[D]One b
{end_of_verse}
{start_of_verse: Verse 2}
[A]Two a
{end_of_verse}
{start_of_verse: Verse 3}
Three a
{end_of_verse}
'''),
      );
      final lines = stackedLines(song.sections.single);
      expect([for (final r in lines[0].rows) r.verse], [1, 2, 3]);
      expect([for (final r in lines[1].rows) r.verse], [1]);
    });

    test('a chord only one chorus has is in the chord line, marked', () {
      final song = stackChoruses(
        parseChordPro('''
{start_of_chorus: Chorus 1}
Und de Himmel [D2]singt, Hei [F#m7]-[E]lig.
Dini Schöpfig [A/C#]singt, Hei -[F#m7]lig.
{end_of_chorus}
{start_of_verse: Verse 2}
[A]Verse
{end_of_verse}
{start_of_chorus: Chorus 2}
Und dis [A/C#]Volk singt [D2]dir, Hei [F#m7]-[E]lig.
Dir, em höchschte [A/C#]Herr, Hei-[F#m7]lig.
{end_of_chorus}
'''),
      );
      final block = song.sections.first;
      expect(block.label, 'Chorus 1–2');
      final line = stackedLines(block).first;
      expect(
        [for (final c in line.chords) c?.raw],
        [null, 'A/C#', 'D2', 'F#m7', 'E'],
      );
      expect(line.only, [
        null,
        [2],
        null,
        null,
        null,
      ]);
      expect(line.rows[0].cells, [
        'Und de Himmel ',
        '',
        'singt, Hei ',
        '-',
        'lig.',
      ]);
      expect(line.rows[1].cells, [
        'Und dis ',
        'Volk singt ',
        'dir, Hei ',
        '-',
        'lig.',
      ]);
      // The second line is the same in both: nothing marked.
      expect(stackedLines(block)[1].only, everyElement(isNull));
    });

    test('a syllable before a missing chord still gets its hyphen', () {
      final song = stackVerses(
        parseChordPro('{sov}\nA[G]mazing\n{eov}\n{sov}\nGr[C]a[G]ce\n{eov}'),
      );
      final line = stackedLines(song.sections.single).single;
      expect([for (final c in line.chords) c?.raw], [null, 'C', 'G']);
      expect(line.rows[0].cells, ['A', '', 'mazing']);
      expect(line.rows[0].splitsWord(0), isTrue);
    });

    test('conflicting chords or too many extra chords are not stacked', () {
      for (final source in [
        // Another chord at the same place.
        '{sov}\n[A]One [B]x\n{eov}\n{sov}\n[A]Two [C]x\n{eov}',
        // The same chords in another order.
        '{sov}\n[A]One [B]x\n{eov}\n{sov}\n[B]Two [A]x\n{eov}',
        // Less than half of the chords in common.
        '{sov}\n[A]One\n{eov}\n{sov}\n[A]T[B]w[C]o\n{eov}',
        // A line without chords against one with chords.
        '{sov}\n[A]One\nOne b\n{eov}\n{sov}\n[A]Two\n[B]Two b\n{eov}',
        // An empty line against a lyric line.
        '{sov}\n[A]One\n\n[B]x\n{eov}\n{sov}\n[A]Two\n[B]y\n{eov}',
      ]) {
        final song = parseChordPro(source);
        expect(stackVerses(song), same(song), reason: source);
      }
    });
  });
}
