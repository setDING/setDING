import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

const _source = '''{start_of_verse: label="Interlude 1b"}
[|] [Eb](You) Whoa [Gm7]     [|] [F]      [Bb]  [Bb/D] [|]
{end_of_verse}''';

void main() {
  test('bar lines between lyrics become annotations', () {
    expect(findBarMarks(_source), hasLength(3));
    final converted = convertBarMarks(_source);
    expect(converted, '''{start_of_verse: label="Interlude 1b"}
[*|] [Eb](You) Whoa [Gm7]     [*|] [F]      [Bb]  [Bb/D] [*|]
{end_of_verse}''');
    expect(findBarMarks(converted), isEmpty);
    expect(validateChordPro(_source), hasLength(3));
    expect(validateChordPro(converted), isEmpty);
  });

  test('the song shows the same', () {
    List<String> shown(String source) => [
      for (final section in parseChordPro(source).sections)
        for (final line in section.lines.whereType<LyricLine>())
          for (final segment in line.segments)
            '${segment.chord?.annotationText}|${segment.text}',
    ];
    expect(shown(convertBarMarks(_source)), shown(_source));
  });

  test('converts the repeat signs with one and two lines', () {
    expect(
      convertBarMarks('[|:] [C]La [:|] [||:] [G]la [:||] [:|:] la'),
      '[*|:] [C]La [*:|] [*||:] [G]la [*:||] [*:|:] la',
    );
  });

  test('converts repeats, beats and marks with markup', () {
    expect(
      convertBarMarks('[||:][C]La [.] [:||] [|.] [| |] [<b>|</b>] la'),
      '[*||:][C]La [*.] [*:||] [*|.] [*| |] [*<b>|</b>] la',
    );
  });

  test('leaves chords, special chords and annotations alone', () {
    for (final source in [
      '[C]La [N.C.] [x] [/] [-] [%] [*|] [*Riff] la',
      // Could be a mistyped chord: stays a problem to look at.
      '[|Eb]La [Xyz] [|1] la',
      '[]La',
      '{comment: a [|] b}',
      '# [C]La [|] la',
      '{start_of_tab}\n[|] la\n{end_of_tab}',
      '{start_of_grid}\n| C . |\n{end_of_grid}',
    ]) {
      expect(findBarMarks(source), isEmpty, reason: source);
      expect(convertBarMarks(source), source);
    }
  });

  test('leaves lines that can become a grid to that conversion', () {
    const grid = '{comment: Intro}\n[|][C] [.] [|][G] [.] [|]\n\n';
    expect(findBarMarks(grid), isEmpty);
    expect(convertBarMarks('$grid[C]La [|] la'), '$grid[C]La [*|] la');
    // All conversions together make a grid of the one, annotations of the
    // other.
    const mixed = '$grid{start_of_verse}\n[C]La [|] la\n{end_of_verse}';
    expect(countChordProConversions(mixed), 2);
    final converted = applyChordProConversions(mixed);
    expect(converted, contains('| C . | G . |'));
    expect(converted, contains('[C]La [*|] la'));
    expect(countChordProConversions(converted), 0);
  });

  group('convertBarMarksIn', () {
    const source = '[C]La [|] la\n[G]Lo [|] lo [|]';

    test('converts all without a selection', () {
      expect(
        convertBarMarksIn(source, 0, 0),
        const SourceEdit('[C]La [*|] la\n[G]Lo [*|] lo [*|]', 6, 6),
      );
    });

    test('converts the selected lines', () {
      final start = source.indexOf('[G]');
      final edit = convertBarMarksIn(source, start, start + 3)!;
      expect(edit.text, '[C]La [|] la\n[G]Lo [*|] lo [*|]');
      expect(edit.text.substring(edit.base, edit.extent), '[G]Lo [*|] lo [*|]');
    });

    test('does nothing without bar marks', () {
      expect(convertBarMarksIn('[C]La', 0, 0), isNull);
    });
  });
}
