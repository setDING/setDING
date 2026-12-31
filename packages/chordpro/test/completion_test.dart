import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

/// Completes at the `|` in [marked].
CompletionResult? complete(String marked) =>
    completeChordPro(marked.replaceFirst('|', ''), marked.indexOf('|'));

/// Applies the suggestion [label] at `|` and marks the new cursor with `|`.
String accept(String marked, String label) {
  final source = marked.replaceFirst('|', '');
  final result = complete(marked)!;
  final item = result.items.firstWhere((c) => c.label == label);
  final (text, cursor) = result.apply(source, item);
  return text.replaceRange(cursor, cursor, '|');
}

List<String> labels(String marked) =>
    complete(marked)?.items.map((c) => c.label).toList() ?? const [];

void _tagTests() {
  const tags = ['Advent', 'Communion', 'Rock', 'rock ballad'];
  CompletionResult? at(String marked) => completeChordPro(
    marked.replaceFirst('|', ''),
    marked.indexOf('|'),
    tags: tags,
  );
  List<String> tagLabels(String marked) =>
      at(marked)?.items.map((c) => c.label).toList() ?? const [];
  String acceptTag(String marked, String label) {
    final source = marked.replaceFirst('|', '');
    final result = at(marked)!;
    final item = result.items.firstWhere((c) => c.label == label);
    final (text, cursor) = result.apply(source, item);
    return text.replaceRange(cursor, cursor, '|');
  }

  group('tags (#1549)', () {
    test('suggests the library tags after {tag: ', () {
      expect(at('{tag: |')!.kind, CompletionKind.tag);
      expect(tagLabels('{tag: |'), tags);
      expect(tagLabels('{tag:|}'), tags);
      expect(tagLabels('  { TAG : |'), tags);
      expect(tagLabels('{tag |'), tags);
    });

    test('filters by the typed start without case', () {
      expect(tagLabels('{tag: ro|'), ['Rock', 'rock ballad']);
      expect(tagLabels('{tag: rock b|}'), ['rock ballad']);
      expect(tagLabels('{tag: x|'), isEmpty);
    });

    test('leaves out the tags of the song and the one already written', () {
      expect(tagLabels('{tag: rock}\n{tag: |}'), [
        'Advent',
        'Communion',
        'rock ballad',
      ]);
      expect(tagLabels('{meta: tag Advent}\n{tag: a|'), isEmpty);
      // The tag on the line is complete: nothing to suggest.
      expect(tagLabels('{tag: Advent|}'), isEmpty);
      // In another spelling the library's one is offered.
      expect(tagLabels('{tag: advent|}'), ['Advent']);
    });

    test('accepting writes the tag and the closing brace', () {
      expect(acceptTag('{tag: |', 'Rock'), '{tag: Rock}|');
      expect(acceptTag('{tag: ro|}', 'rock ballad'), '{tag: rock ballad}|');
      expect(acceptTag('{tag: a|dv }\ntext', 'Advent'), '{tag: Advent}|\ntext');
    });

    test('nothing without tags, and not for other directives', () {
      expect(completeChordPro('{tag: ', 6), isNull);
      expect(tagLabels('{tags: |'), isEmpty);
      expect(tagLabels('{title: |'), isEmpty);
    });
  });
}

void main() {
  _chorusLabelTests();
  _tagTests();
  group('directives', () {
    test('suggests names after {, long forms first', () {
      expect(labels('{ti|').take(2), ['title', 'time']);
      expect(labels('{start_of_c|'), ['start_of_chorus']);
      expect(labels('{x_|'), [
        'x_sequence',
        'x_time_grouping',
        'x_link',
        'x_ccli',
        'x_ccli_footer',
      ]);
      // Only the specification's spelling `…colour` is suggested.
      expect(labels('{textcol|'), ['textcolour']);
      expect(
        chordProDirectives.where((d) => d.name.endsWith('color')),
        isEmpty,
      );
      // {footer} is no ChordPro directive (it is {x_ccli_footer}).
      expect(labels('{foot|'), isNot(contains('footer')));
      expect(labels('{so|'), containsAll(['sorttitle', 'soc', 'sov']));
      expect(
        labels('{so|').indexOf('sorttitle'),
        lessThan(labels('{so|').indexOf('soc')),
      );
      // An exact short form comes first.
      expect(labels('{c|').first, 'c');
    });

    test('suggests all directives after an empty {', () {
      expect(labels('{|'), hasLength(chordProDirectives.length));
      expect(labels('  { |').first, 'title');
    });

    test('suggests names by any of their words (#2154)', () {
      expect(labels('{ver|'), ['start_of_verse', 'end_of_verse']);
      expect(labels('{V|'), ['start_of_verse', 'end_of_verse']);
      expect(labels('{bri|}').first, 'start_of_bridge');
      expect(labels('{box|'), ['comment_box']);
      expect(labels('{seq|'), ['x_sequence']);
      // Not inside a word, and not by the filler word `of`.
      expect(labels('{erse|'), isEmpty);
      expect(labels('{o|'), isEmpty);
      expect(labels('{of|'), isEmpty);
    });

    test('the start of a section comes first from three letters on', () {
      expect(labels('{cho|').take(2), ['start_of_chorus', 'chorus']);
      expect(labels('{cho|').last, 'end_of_chorus');
      expect(labels('{tab|').first, 'start_of_tab');
      expect(labels('{ta|').first, 'tag');
      // A name typed in full stays first.
      expect(labels('{chorus|').first, 'chorus');
      expect(labels('{chord|').first, 'chord');
    });

    test('accepting replaces the typed word by the whole name', () {
      expect(accept('{ver|', 'start_of_verse'), '{start_of_verse}|');
      expect(accept('{cho|}', 'start_of_chorus'), '{start_of_chorus}|');
      expect(accept('{ver|: x}', 'start_of_verse'), '{start_of_verse|: x}');
    });

    test('the catalog matches the parser', () {
      final names = chordProDirectives.map((d) => d.name).toList();
      expect(names.toSet(), hasLength(names.length));
      expect(
        names,
        containsAll([
          't',
          'st',
          'key',
          'capo',
          'meta',
          'comment',
          'ci',
          'chorus',
          'start_of_verse',
          'end_of_grid',
          'start_of_abc',
          'end_of_textblock',
          'sov',
          'eoc',
          'transpose',
          'define',
          'column_break',
          'np',
          'new_song',
          'textsize',
          'chordcolour',
          'cf',
          'x_sequence',
        ]),
      );
      for (final d in chordProDirectives) {
        expect(d.kind, isNot(SourceTokenKind.text), reason: d.name);
      }
    });

    test('inserting places the cursor at the argument', () {
      expect(accept('{ti|', 'title'), '{title: |}');
      expect(accept('{ti|}', 'title'), '{title: |}');
      expect(accept('{soc|', 'soc'), '{soc}|');
      expect(accept('{start|}\n', 'start_of_chorus'), '{start_of_chorus}|\n');
      // The rest of the name after the cursor is replaced too.
      expect(accept('{ti|tl}', 'title'), '{title: |}');
      // An existing argument is kept.
      expect(accept('{art|: Me}', 'artist'), '{artist|: Me}');
    });

    test('nothing after the name or outside a directive', () {
      expect(complete('{title: |'), isNull);
      expect(complete('la {ti|'), isNull);
      expect(complete('{zzz|'), isNull);
      expect(complete('# {ti|'), isNull);
    });
  });

  group('chords', () {
    test('chords of the song and common chords in the key, sorted', () {
      const song = '{key: G}\n[Em]la [Em]li [D]lo [Bb7]x [F#m]y\n[|';
      expect(labels(song), [
        'Am',
        'Bb7',
        'Bm',
        'C',
        'D',
        'D7',
        'Em',
        'F#m',
        'G',
      ]);
    });

    test('filters by the typed prefix, ignoring case', () {
      expect(labels('{key: G}\n[Em]la [a|'), ['Am']);
      expect(labels('[C]x [D]y [D|'), ['D', 'Dm']);
    });

    test('keys with flats and minor keys', () {
      expect(commonChords(Key.tryParse('F')), [
        'F',
        'Gm',
        'Am',
        'Bb',
        'C',
        'Dm',
        'C7',
      ]);
      expect(commonChords(Key.tryParse('Am')), [
        'Am',
        'C',
        'Dm',
        'Em',
        'F',
        'G',
        'E7',
      ]);
      expect(commonChords(null).first, 'C');
    });

    test('the chord being edited is not suggested from the song', () {
      expect(labels('[Xm|]').contains('Xm'), isFalse);
    });

    test('inserting closes the bracket and puts the cursor after it', () {
      expect(accept('[A|', 'Am'), '[Am]|');
      expect(accept('[A|]la', 'Am'), '[Am]|la');
      expect(accept('[A|m7]la', 'Am'), '[Am]|la');
      expect(accept('{chord: [D|', 'Dm'), '{chord: [Dm]|');
    });

    test('no chords in comments, tabs, delegates or after \\[', () {
      expect(complete('# [|'), isNull);
      expect(complete('{sot}\ne|-[|'), isNull);
      expect(complete('{start_of_abc}\n[|'), isNull);
      expect(complete(r'\[|'), isNull);
      expect(complete('[C] la|'), isNull);
    });
  });

  test('a cursor at the start of the text suggests nothing', () {
    expect(completeChordPro(' b a', 0), isNull);
    expect(completeChordPro('', 0), isNull);
  });
}

void _chorusLabelTests() {
  group('section labels (#1977)', () {
    const song = '{sov: Verse 1}\na\n{eov}\n{sov: Rap}\nb\n{eov}\n';

    test('suggests the next numbers, labels of the song and names', () {
      final all = labels('$song{start_of_grid: label="|"}');
      expect(all.take(4), ['Verse 2', 'Chorus', 'Bridge', 'Rap']);
      expect(all, containsAll(['Intro', 'Solo', 'Outro']));
      expect(all, isNot(contains('Verse 1')));
      expect(labels('$song{sot label="so|"}'), ['Solo']);
      expect(labels('$song{sog: shape="4x4" label="r|'), ['Rap']);
    });

    test('replaces the value and stays in the quotes', () {
      expect(
        accept('{start_of_grid: label="So|x"}', 'Solo'),
        '{start_of_grid: label="Solo|"}',
      );
      expect(accept('{sog: label="So|', 'Solo'), '{sog: label="Solo|"}');
    });

    test('nothing for a complete name or outside the label', () {
      expect(labels('{sov: label="Solo|"}'), isEmpty);
      expect(labels('{sov: label="Solo"|}'), isEmpty);
      expect(labels('{title: label="So|"}'), isEmpty);
    });
  });

  group('chorus labels', () {
    const song =
        '{start_of_chorus label="Refrain"}\nla\n{end_of_chorus}\n'
        '{soc: Final chorus}\nlu\n{eoc}\n'
        '{chorus: Refrain}\n';

    test('suggests the labels of the choruses after {chorus: ', () {
      expect(labels('$song{chorus: |'), ['Refrain', 'Final chorus']);
      expect(labels('$song{chorus: f|'), ['Final chorus']);
      expect(complete('$song{chorus: |')!.kind, CompletionKind.label);
      expect(labels('$song{chorus |'), ['Refrain', 'Final chorus']);
    });

    test('accepting completes the value and the brace', () {
      expect(accept('$song{chorus: Re|', 'Refrain'), '$song{chorus: Refrain}|');
      expect(
        accept('$song{chorus: Re|xy}', 'Refrain'),
        '$song{chorus: Refrain}|',
      );
      expect(
        accept('$song{chorus label="|', 'Final chorus'),
        '$song{chorus label="Final chorus"}|',
      );
      expect(
        accept('$song{chorus label="F|"}', 'Final chorus'),
        '$song{chorus label="Final chorus"}|',
      );
    });

    test('nothing without chorus labels or when complete', () {
      expect(
        complete('{start_of_chorus}\n{end_of_chorus}\n{chorus: |'),
        isNull,
      );
      expect(complete('$song{chorus: Refrain|'), isNull);
      expect(complete('$song{chorus: x|'), isNull);
      expect(complete('$song{comment: |'), isNull);
    });

    test('chorusLabels lists each label once, in order', () {
      expect(chorusLabels(song), ['Refrain', 'Final chorus']);
      expect(chorusLabels('{start_of_verse label="V"}'), isEmpty);
    });
  });
}
