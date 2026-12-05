import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

void main() {
  group('sourceTags', () {
    test('reads the tags of the first song in order', () {
      expect(
        sourceTags(
          '{title: A}\n{tag: Rock}\n  { TAG : Live }\n{meta: tag Advent}\n'
          '{tag:}\ntext\n{new_song}\n{tag: Other}',
        ),
        ['Rock', 'Live', 'Advent'],
      );
      expect(sourceTags('{title: A}\ntext'), isEmpty);
    });
  });

  group('setSourceTags (#1550)', () {
    test('unchanged tags leave the source as it is', () {
      const source = '{title: A}\n{tag: Rock}\n\ntext\n{tag: Live}\n';
      expect(setSourceTags(source, ['Rock', 'Live']), source);
      expect(setSourceTags(source, ['Live', 'Rock']), source);
    });

    test('adds tags after the last tag line', () {
      expect(
        setSourceTags('{title: A}\n{tag: Rock}\n{key: G}\n\ntext', [
          'Rock',
          'Live',
          'Advent',
        ]),
        '{title: A}\n{tag: Rock}\n{tag: Live}\n{tag: Advent}\n{key: G}\n\ntext',
      );
    });

    test('adds the first tags at the end of the header', () {
      expect(
        setSourceTags('{title: A}\n{key: G}\n\ntext', ['Rock', 'Live']),
        '{title: A}\n{key: G}\n{tag: Rock}\n{tag: Live}\n\ntext',
      );
      expect(setSourceTags('', ['Rock']), '{tag: Rock}\n');
      expect(
        setSourceTags('{title: A}', ['Rock']),
        '{title: A}\n{tag: Rock}\n',
      );
    });

    test('removes tags no longer wanted, empty and repeated ones', () {
      expect(
        setSourceTags(
          '{title: A}\n{tag: Rock}\n{tag:}\n{tag: Live}\n{tag: rock}\ntext',
          ['Live'],
        ),
        '{title: A}\n{tag: Live}\ntext',
      );
      expect(setSourceTags('{title: A}\n{tag: Rock}', []), '{title: A}');
      expect(setSourceTags('{tag: Rock}\n{tag: Live}', []), '');
    });

    test('takes over another spelling and keeps the indent', () {
      expect(
        setSourceTags('{title: A}\n  {meta: tag rock}\ntext', ['Rock']),
        '{title: A}\n  {tag: Rock}\ntext',
      );
    });

    test('removes and adds at once', () {
      expect(
        setSourceTags('{tag: Rock}\n{tag: Live}\n{title: A}\n', [
          'Advent',
          'Rock',
        ]),
        '{tag: Rock}\n{tag: Advent}\n{title: A}\n',
      );
    });

    test('cleans the tags: braces, blanks, duplicates', () {
      expect(
        setSourceTags('{title: A}\n', [' Rock ', 'rock', '{}', 'Li}ve']),
        '{title: A}\n{tag: Rock}\n{tag: Live}\n',
      );
    });

    test('leaves the next song alone', () {
      const source = '{title: A}\n{new_song}\n{title: B}\n{tag: Other}\n';
      expect(
        setSourceTags(source, ['Rock']),
        '{title: A}\n{tag: Rock}\n{new_song}\n{title: B}\n{tag: Other}\n',
      );
    });

    test('round trip', () {
      for (final source in ['', 'text', '{title: A}\n{tag: x}\n\n{tag: y}']) {
        for (final tags in [
          <String>[],
          ['a'],
          ['y', 'b', 'x'],
        ]) {
          final changed = setSourceTags(source, tags);
          expect(sourceTags(changed).toSet(), tags.toSet());
          expect(setSourceTags(changed, tags), changed);
        }
      }
    });
  });

  group('tag spellings (#1551)', () {
    const known = ['Advent', 'Live', 'Rock'];
    test('finds tags the library writes differently', () {
      expect(
        differingTagSpellings(
          '{tag: rock}\n{tag: Live}\n{tag: ADVENT}\n{tag: New}\n{tag: rock}',
          known,
        ),
        [(tag: 'rock', known: 'Rock'), (tag: 'ADVENT', known: 'Advent')],
      );
      expect(differingTagSpellings('{tag: Rock}', known), isEmpty);
      expect(differingTagSpellings('{tag: rock}', const []), isEmpty);
    });

    test('adopting rewrites only those tag lines', () {
      expect(
        adoptTagSpellings(
          '{title: A}\n  {meta: tag rock}\n{tag:}\n{tag: Live}\n{tag: New}\n'
          'text\n{tag: rock}',
          known,
        ),
        '{title: A}\n  {tag: Rock}\n{tag:}\n{tag: Live}\n{tag: New}\n'
        'text\n{tag: Rock}',
      );
      const same = '{title: A}\n{tag: Rock}\n';
      expect(adoptTagSpellings(same, known), same);
    });
  });

  group('mapSourceTags (#1552)', () {
    const source = '{title: A}\n{tag: Rock}\n  {tag: Live}\nla\n{tag: Advent}';
    test('renames in place', () {
      expect(
        mapSourceTags(source, (t) => t == 'Live' ? 'On stage' : t),
        '{title: A}\n{tag: Rock}\n  {tag: On stage}\nla\n{tag: Advent}',
      );
      expect(mapSourceTags(source, (t) => t), source);
    });

    test('merging into a tag the song has drops the line', () {
      expect(
        mapSourceTags(source, (t) => t == 'Advent' ? 'rock' : t),
        '{title: A}\n{tag: Rock}\n  {tag: Live}\nla',
      );
      expect(
        mapSourceTags(source, (t) => t == 'Rock' ? 'Advent' : t),
        '{title: A}\n{tag: Advent}\n  {tag: Live}\nla',
      );
    });

    test('removes a tag', () {
      expect(
        mapSourceTags(source, (t) => t == 'Rock' ? null : t),
        '{title: A}\n  {tag: Live}\nla\n{tag: Advent}',
      );
      expect(mapSourceTags('{tag: Rock}', (t) => ''), '');
    });
  });
}
