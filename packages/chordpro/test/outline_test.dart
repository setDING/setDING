import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

void main() {
  const song =
      '{title: T}\n{key: G}\n\n'
      '{start_of_verse: label="Verse 1"}\none\n{end_of_verse}\n\n'
      '{c: loud}\n{start_of_chorus}\nsing\n{end_of_chorus}\n\n\n'
      '{start_of_verse: label="Verse 2"}\ntwo\n{end_of_verse}\n{c: rest}\n\n'
      '{chorus}\n';
  String textOf(String text, OutlineItem item) =>
      text.substring(item.start, item.end);

  test('lists sections and repeated choruses with what belongs to them', () {
    final items = sourceOutline(song);
    expect(items, hasLength(4));
    expect(
      [for (final i in items) i.label],
      ['Verse 1', null, 'Verse 2', null],
    );
    expect([for (final i in items) i.isRecall], [false, false, false, true]);
    expect(textOf(song, items[1]), startsWith('{c: loud}\n{start_of_chorus}'));
    expect(song.substring(items[1].jump), startsWith('{start_of_chorus}'));
    expect(textOf(song, items[2]), endsWith('{end_of_verse}\n{c: rest}'));
    expect(sourceOutline('la\nla'), isEmpty);
  });

  test('moves a section and keeps header and empty lines in place', () {
    final edit = moveOutlineItem(song, 2, 0)!;
    expect(
      edit.text,
      '{title: T}\n{key: G}\n\n'
      '{start_of_verse: label="Verse 2"}\ntwo\n{end_of_verse}\n{c: rest}\n\n'
      '{start_of_verse: label="Verse 1"}\none\n{end_of_verse}\n\n\n'
      '{c: loud}\n{start_of_chorus}\nsing\n{end_of_chorus}\n\n'
      '{chorus}\n',
    );
    expect(
      edit.text.substring(edit.base),
      startsWith('{start_of_verse: label="Verse 2"}'),
    );
    // And back again.
    expect(moveOutlineItem(edit.text, 0, 2)!.text, song);
    expect(moveOutlineItem(song, 1, 1), isNull);
  });

  test('sections without empty lines between them', () {
    const tight = '{sov}\na\n{eov}\n{soc}\nb\n{eoc}';
    expect(
      moveOutlineItem(tight, 0, 1)!.text,
      '{soc}\nb\n{eoc}\n{sov}\na\n{eov}',
    );
  });

  test('a section that is not closed', () {
    const open = '{sov}\na\n\n{soc}\nb\n{eoc}';
    final edit = moveOutlineItem(open, 0, 1)!;
    expect(edit.text.indexOf('{soc}'), lessThan(edit.text.indexOf('{sov}')));
  });

  test('a duplicate follows with the next number', () {
    final edit = duplicateOutlineItem(song, 0)!;
    expect(
      edit.text,
      song.replaceFirst(
        'one\n{end_of_verse}\n',
        'one\n{end_of_verse}\n\n'
            '{start_of_verse: label="Verse 3"}\none\n{end_of_verse}\n',
      ),
    );
    expect(edit.text.substring(edit.base), startsWith('{start_of_verse'));
    expect(edit.text.substring(edit.base), contains('Verse 3'));
    // Without a number, the copy is the same.
    expect(
      duplicateOutlineItem(song, 1)!.text.split('{start_of_chorus}'),
      hasLength(3),
    );
  });

  test('nextVerseLabel continues the numbers, also of German labels', () {
    expect(nextVerseLabel(song), 'Verse 3');
    expect(nextVerseLabel('{sov: Vers 1}\na\n{eov}'), 'Vers 2');
    expect(nextVerseLabel('{sov}\na\n{eov}'), isNull);
    expect(nextVerseLabel('{sov: Intro 1}\na\n{eov}'), isNull);
    expect(nextVerseLabel(''), isNull);
  });
}
