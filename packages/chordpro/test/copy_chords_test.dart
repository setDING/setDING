import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

void main() {
  group('copyChordsToLine', () {
    test('equally many syllables: the same syllable', () {
      expect(
        copyChordsToLine('A[G]mazing [C]day for me', 'Hal[F]lelu to you all'),
        'Hal[G]lelu [C]to you all',
      );
    });

    test('equally many words: the same word', () {
      expect(
        copyChordsToLine('[G]I will [C]sing to[D]day', '[A]We are singing now'),
        '[G]We are [C]singing [D]now',
      );
    });

    test('else the same part of the line', () {
      expect(
        copyChordsToLine('[G]la la la la [C]la', 'lu lu lu'),
        '[G]lu lu [C]lu',
      );
    });

    test('chords behind the last word keep their spaces', () {
      expect(
        copyChordsToLine('[G]la la [C] [D]', 'lu lu [A]'),
        '[G]lu lu [C] [D]',
      );
      expect(copyChordsToLine('la[C]', 'lu'), 'lu[C]');
    });

    test('annotations are not copied and stay', () {
      expect(
        copyChordsToLine('[G]la [*Riff]la', 'lu [*Fill]lu'),
        '[G]lu [*Fill]lu',
      );
    });

    test('nothing to place', () {
      expect(copyChordsToLine('la la', '[G]lu lu'), 'lu lu');
      expect(copyChordsToLine('[G]la', '[C]'), '[C]');
    });
  });

  const song =
      '{title: T}\n{start_of_verse: label="Verse 1"}\n[G]One two\n'
      '[C]three four\n{end_of_verse}\n\n{start_of_verse}\n{c: soft}\n'
      'Five six\nseven [A]eight\nnine\n{end_of_verse}\n'
      '{start_of_tab}\ne|--0--\n{end_of_tab}\n{sov}\nten ten\n{eov}';

  test('sourceParts names the sections', () {
    final parts = sourceParts(song);
    expect(
      [for (final p in parts) (p.section.type, p.label, p.firstLine)],
      [
        ('verse', 'Verse 1', 'One two'),
        ('verse', null, 'Five six'),
        ('tab', null, ''),
        ('verse', null, 'ten ten'),
      ],
    );
    expect([for (final p in parts) p.hasChords], [true, true, false, false]);
    expect([for (final p in parts) p.hasLyrics], [true, true, false, true]);
  });

  test('copyChords goes line by line through all targets', () {
    final parts = sourceParts(song);
    final edit = copyChords(song, parts[0].section, [
      parts[1].section,
      parts[3].section,
    ])!;
    expect(
      edit.text,
      song
          .replaceFirst(
            'Five six\nseven [A]eight',
            '[G]Five six\n[C]seven eight',
          )
          .replaceFirst('ten ten', '[G]ten ten'),
    );
    expect(edit.base, parts[1].section.start);
    expect(copyChords(song, parts[0].section, const []), isNull);
  });
}
