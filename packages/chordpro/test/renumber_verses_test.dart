import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

String verse(String? label, String text) =>
    '{sov${label == null ? '' : ': label="$label"'}}\n$text\n{eov}\n';

String? renumber(String source) => renumberVerses(source, 0)?.edit.text;

/// Verses numbered in order, with the song sequence (#1985).
void main() {
  test('numbers the verses in order and leaves other sections', () {
    expect(
      renumber(
        '${verse('Verse 3', 'a')}${verse('Intro', 'i')}{soc}\nc\n{eoc}\n'
        '${verse('Verse 1', 'b')}',
      ),
      '${verse('Verse 1', 'a')}${verse('Intro', 'i')}{soc}\nc\n{eoc}\n'
      '${verse('Verse 2', 'b')}',
    );
  });

  test('keeps names, additions, short forms and headings', () {
    expect(
      renumber(
        '${verse('Strophe 2 (leise)', 'a')}{sov: Vers 5}\nb\n{eov}\n\n'
        '{c: Verse 9:}\nc',
      ),
      '${verse('Strophe 1 (leise)', 'a')}{sov: Vers 2}\nb\n{eov}\n\n'
      '{c: Verse 3:}\nc',
    );
  });

  test('names verses without a label or number', () {
    expect(
      renumber('${verse(null, 'a')}${verse('Strophe', 'b')}'),
      '${verse('Strophe 1', 'a')}${verse('Strophe 2', 'b')}',
    );
  });

  test('a verse repeated word for word keeps its number', () {
    final source =
        '${verse('Verse 2', 'a')}${verse('Verse 3', 'b')}'
        '${verse('Verse 2', 'a')}${verse('Verse 2', 'other')}';
    expect(
      renumber(source),
      '${verse('Verse 1', 'a')}${verse('Verse 2', 'b')}'
      '${verse('Verse 1', 'a')}${verse('Verse 3', 'other')}',
    );
  });

  test('null when nothing changes', () {
    expect(renumber(''), isNull);
    expect(renumber('{soc}\nc\n{eoc}'), isNull);
    expect(
      renumber('${verse('Verse 1', 'a')}${verse('Verse 2', 'b')}'),
      isNull,
    );
  });

  group('the sequence', () {
    String? sequence(String value, List<String?> labels) {
      final verses = [
        for (final (i, label) in labels.indexed) verse(label, 'line $i'),
      ].join();
      final text = renumber('{x_sequence: $value}\n$verses');
      return text == null ? null : findSequence(text);
    }

    test('plays the same verses', () {
      expect(
        sequence('Intro, V2, C x2, V1 x2; 2x V3, V, v 2', [
          'Verse 2',
          'Verse 1',
          'Verse 3',
        ]),
        'Intro, V1, C x2, V2 x2; 2x V3, V, v 1',
      );
      expect(sequence('V1, V3', ['Verse 1', 'Verse 3']), 'V1, V2');
    });

    test('with verses that had no number', () {
      expect(sequence('V1, V2', [null, null]), 'V1, V2');
      expect(sequence('V, C', [null]), 'V, C');
    });

    test('leaves out no verse that shared its number', () {
      expect(sequence('V1, C, V1', ['Verse 1', 'Verse 1']), 'V1, C, V2');
      expect(sequence('V1, C', ['Verse 1', 'Verse 1']), 'V1, V2, C');
      expect(sequence('V1, V1, V1', ['Verse 1', 'Verse 1']), 'V1, V2, V2');
    });

    test('keeps a number without a verse', () {
      expect(sequence('V7, V2', ['Verse 2']), 'V7, V1');
    });
  });

  test('says whether a verse got another number', () {
    expect(renumberVerses(verse('Verse 2', 'a'), 0)!.moved, isTrue);
    final unlabelled = '${verse(null, 'a')}${verse(null, 'b')}';
    expect(renumberVerses(unlabelled, 0)!.moved, isFalse);
  });

  test('the cursor stays at its place', () {
    final source = '${verse(null, 'a')}${verse('Verse 12', 'here')}';
    final edit = renumberVerses(source, source.indexOf('here'))!.edit;
    expect(edit.text.substring(edit.base), startsWith('here'));
    expect(edit.base, edit.extent);
  });
}
