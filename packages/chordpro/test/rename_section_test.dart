import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

/// Renames at `|`; the selection of the result is `<` … `>`.
String? rename(String marked) {
  final at = marked.indexOf('|');
  final edit = renameSection(marked.replaceFirst('|', ''), at);
  return edit?.text
      .replaceRange(edit.extent, edit.extent, '>')
      .replaceRange(edit.base, edit.base, '<');
}

/// The section at the cursor is renamed by selecting its label (#1979).
void main() {
  test('selects the label from anywhere in the section', () {
    const renamed = '{sov: label="<Verse 1>"}\nla\n{eov}';
    expect(rename('{sov: label="Verse 1"}\nl|a\n{eov}'), renamed);
    expect(rename('|{sov: label="Verse 1"}\nla\n{eov}'), renamed);
    expect(rename('{sov: label="Verse 1"}\nla\n{eov}|'), renamed);
    expect(
      rename("{sog: label='A' shape=\"2x4\"}\n|\n{eog}"),
      "{sog: label='<A>' shape=\"2x4\"}\n\n{eog}",
    );
    expect(rename('{sov: label=A}\n|\n{eov}'), '{sov: label="<A>"}\n\n{eov}');
  });

  test('null outside a section', () {
    expect(rename('{title: T}|\n\n{sov}\nla\n{eov}'), isNull);
    expect(rename('{sov}\nla\n{eov}\n|'), isNull);
    expect(rename('|'), isNull);
  });

  test('a short form becomes the attribute form', () {
    expect(
      rename('{sov: Verse 1}\nl|a\n{eov}'),
      '{sov: label="<Verse 1>"}\nla\n{eov}',
    );
    expect(
      rename('{sog: 1+4x2+4 Intro}\n|\n{eog}'),
      '{sog: shape="1+4x2+4" label="<Intro>"}\n\n{eog}',
    );
  });

  test('a comment heading becomes a section', () {
    expect(
      rename('{c: Verse 1}\nl|a\n\n{c: Verse 2}\nlo'),
      '{start_of_verse: label="<Verse 1>"}\nla\n{end_of_verse}\n\n'
      '{c: Verse 2}\nlo',
    );
  });

  test('adds a missing label', () {
    expect(rename('{soc}\n|\n{eoc}'), '{soc: label="<Chorus>"}\n\n{eoc}');
    expect(rename('{soc:}\n|\n{eoc}'), '{soc: label="<Chorus>"}\n\n{eoc}');
    expect(
      rename('{soc: label=""}\n|\n{eoc}'),
      '{soc: label="<Chorus>"}\n\n{eoc}',
    );
    expect(
      rename('{sog shape="2x4"}\n|\n{eog}'),
      '{sog shape="2x4" label="<Intro>"}\n\n{eog}',
    );
    expect(
      rename('{start_of_pre_chorus}\n|\n{end_of_pre_chorus}'),
      '{start_of_pre_chorus: label="<Pre chorus>"}\n\n{end_of_pre_chorus}',
    );
  });

  test('numbers a verse by its place', () {
    const verse = '{sov}\nla\n{eov}\n';
    expect(rename('|$verse$verse'), startsWith('{sov: label="<Verse 1>"}'));
    expect(rename('$verse|$verse$verse'), contains('"<Verse 2>"'));
    // Not twice the same.
    expect(
      rename('|$verse{sov: Verse 1}\nla\n{eov}'),
      startsWith('{sov: label="<Verse 2>"}'),
    );
  });
}
