import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

void main() {
  test('parses the custom directive x_sequence', () {
    final song = parseChordPro('{title: X}\n{x_sequence: C, V, C, PC, B}');
    expect(song.sequence.map((i) => i.code), ['C', 'V', 'C', 'PC', 'B']);
    expect(song.sequence.map((i) => i.part), [
      SequencePart.chorus,
      SequencePart.verse,
      SequencePart.chorus,
      SequencePart.preChorus,
      SequencePart.bridge,
    ]);
  });

  test('numbers, repeats and long or German names', () {
    final items = parseSequence(
      'I, V1, C x2, 2x R, Ref (3x), Strophe 2, Zw, Solo, O; Coda',
    );
    expect(items.map((i) => (i.part, i.number, i.repeat)), [
      (SequencePart.intro, null, null),
      (SequencePart.verse, 1, null),
      (SequencePart.chorus, null, 2),
      (SequencePart.chorus, null, 2),
      (SequencePart.chorus, null, 3),
      (SequencePart.verse, 2, null),
      (SequencePart.interlude, null, null),
      (SequencePart.solo, null, null),
      (SequencePart.outro, null, null),
      (SequencePart.other, null, null),
    ]);
    expect(items.last.code, 'Coda');
  });

  test('old one-letter codes and the new short words are read (#1377)', () {
    final items = parseSequence(
      'I, Intro, PC, PreC, PoC, PostC, Int, Inter, Inst, T, Tag, '
      'Turn, Turnaround 2, Break, Breakdown, O, Outro',
    );
    expect(items.map((i) => i.part), [
      SequencePart.intro,
      SequencePart.intro,
      SequencePart.preChorus,
      SequencePart.preChorus,
      SequencePart.postChorus,
      SequencePart.postChorus,
      SequencePart.interlude,
      SequencePart.interlude,
      SequencePart.instrumental,
      SequencePart.tag,
      SequencePart.tag,
      SequencePart.turnaround,
      SequencePart.turnaround,
      SequencePart.breakdown,
      SequencePart.breakdown,
      SequencePart.outro,
      SequencePart.outro,
    ]);
    expect(items[12].number, 2);
  });

  test('only verse, chorus and bridge have one-letter codes (#1377)', () {
    expect(
      sequenceAbbreviations.entries
          .where((e) => e.value.length == 1)
          .map((e) => e.key),
      unorderedEquals([
        SequencePart.verse,
        SequencePart.chorus,
        SequencePart.bridge,
      ]),
    );
    // Every code is read back as its own part, also with a number.
    for (final MapEntry(key: part, value: code)
        in sequenceAbbreviations.entries) {
      final item = parseSequence('${code}2').single;
      expect((item.part, item.number), (part, 2), reason: code);
    }
  });

  test('metadata substitution with %{x_sequence}', () {
    final song = parseChordPro('{x_sequence: V, C}\n{c: Order: %{x_sequence}}');
    expect(song.sequence.map((i) => i.code), ['V', 'C']);
    final comment = song.sections.single.lines.single as CommentLine;
    expect(comment.text, 'Order: V, C');
  });

  test('{sequence} without x_ is not a setDING directive', () {
    expect(parseChordPro('{sequence: V, C}').sequence, isEmpty);
  });

  test('no sequence', () {
    expect(parseChordPro('[C]x').sequence, isEmpty);
  });

  test('findSequence reads the raw value from the source', () {
    expect(
      findSequence('{title: X}\n  {x_sequence: V, C x2 }\n[C]la'),
      'V, C x2',
    );
    expect(findSequence('{title: X}'), isNull);
    expect(findSequence('{x_sequence: }'), isNull);
  });

  group('songParts', () {
    List<String> codes(String source) =>
        songParts(parseChordPro(source)).map((i) => i.code).toList();

    test('from section types, numbering repeated verses', () {
      expect(
        codes(
          '{sov}\na\n{eov}\n{soc}\nb\n{eoc}\n{sov}\nc\n{eov}\n'
          '{chorus}\n{sob}\nd\n{eob}',
        ),
        ['V1', 'C', 'V2', 'B'],
      );
    });

    test('from labels, custom sections and comment headings', () {
      expect(
        codes(
          '{start_of_verse: Intro}\na\n{end_of_verse}\n'
          '{start_of_verse: Verse 1\\nAll}\na\n{end_of_verse}\n'
          '{start_of_verse: Pre-Chorus}\na\n{end_of_verse}\n'
          '{start_of_chorus: Refrain}\na\n{end_of_chorus}\n'
          '{start_of_verse: Verse 1}\na\n{end_of_verse}\n'
          '{start_of_outro}\na\n{end_of_outro}\n'
          '{start_of_verse: Coda}\na\n{end_of_verse}\n'
          '{comment: Chorus 2}\n[C]x',
        ),
        ['Intro', 'V1', 'PreC', 'C', 'Outro', 'Coda', 'C2'],
      );
    });

    test('an outro labelled Ending keeps the code End (#1907)', () {
      const source =
          '{start_of_verse: Verse 1}\na\n{end_of_verse}\n'
          '{start_of_verse: label="Ending"}\na\n{end_of_verse}\n'
          '{start_of_verse: Schluss}\na\n{end_of_verse}\n'
          '{start_of_outro}\na\n{end_of_outro}';
      expect(codes(source), ['V1', 'End1', 'End2', 'Outro3']);
      expect(codes('{start_of_verse: label="Ending"}\na\n{end_of_verse}'), [
        'End',
      ]);
      final parts = songParts(parseChordPro(source));
      expect(parts[1].part, SequencePart.outro);
    });

    group('several names in one label (#1969)', () {
      String grid(String label) =>
          '{start_of_grid: label="$label"}\n| G . |\n{end_of_grid}\n';

      test('every known name is a part', () {
        expect(codes(grid('Intro / Instrumental')), ['Intro', 'Inst']);
        expect(codes(grid('Intro/Solo/Ending')), ['Intro', 'Solo', 'End']);
        expect(codes(grid(r'Intro\nInstrumental')), ['Intro', 'Inst']);
        expect(codes(grid('Verse 1 / Verse 3')), ['V1', 'V3']);
      });

      test('a label with an unknown name stays one part', () {
        expect(codes(grid('Guitar / Bass')), ['Guitar / Bass']);
        expect(codes(grid('Intro / Riff')), ['Intro / Riff']);
        expect(codes(grid('Verse 1/2')), ['Verse 1/2']);
        expect(codes(grid(r'Intro\n4 bars')), ['Intro']);
        expect(codes(grid(r'Intro / Solo\n4 bars')), ['Intro', 'Solo']);
      });

      test('names of the same part count once', () {
        expect(codes(grid('Refrain / Chorus')), ['C']);
        expect(codes(grid(r'Verse 1\nVerse')), ['V1']);
        expect(codes(grid('Verse / Strophe 2')), ['V2']);
      });

      test('each name is numbered with the other sections of its part', () {
        expect(codes(grid('Intro / Instrumental') + grid('Instrumental')), [
          'Intro',
          'Inst1',
          'Inst2',
        ]);
      });
    });

    test('tab and grid without label are no parts', () {
      expect(codes('{sot}\ne|--|\n{eot}\n{sog}\n| C |\n{eog}'), isEmpty);
    });
  });

  group('suggestSequence', () {
    String? suggest(String source) => suggestSequence(parseChordPro(source));

    test('parts in document order, a chorus recall plays the chorus', () {
      expect(
        suggest(
          '{start_of_verse: Intro}\na\n{end_of_verse}\n'
          '{sov}\na\n{eov}\n{soc}\nb\n{eoc}\n{sov}\nc\n{eov}\n'
          '{chorus}\n{sob}\nd\n{eob}\n{chorus}\n'
          '{start_of_outro}\na\n{end_of_outro}',
        ),
        'Intro, V1, C, V2, C, B, C, Outro',
      );
    });

    test('the same part twice in a row becomes a repetition', () {
      expect(
        suggest('{sov}\na\n{eov}\n{soc}\nb\n{eoc}\n{chorus}\n{chorus}'),
        'V, C x3',
      );
    });

    test('unknown labels are kept, tabs and grids are left out', () {
      expect(
        suggest(
          '{sov}\na\n{eov}\n{sot}\ne|--|\n{eot}\n'
          '{start_of_verse: Coda}\na\n{end_of_verse}',
        ),
        'V, Coda',
      );
    });

    test('no suggestion for fewer than two parts', () {
      expect(suggest('[C]just lyrics'), isNull);
      expect(suggest('{sov}\na\n{eov}'), isNull);
      expect(suggest('{soc}\na\n{eoc}\n{chorus}'), isNull);
    });
  });

  group('a section with several names (#1969)', () {
    final song = parseChordPro(
      '{start_of_grid: label="Intro / Instrumental"}\n| G . |\n{end_of_grid}\n'
      '{start_of_verse}\na\n{end_of_verse}\n'
      '{start_of_chorus}\nb\n{end_of_chorus}\n',
    );
    final block = song.sections.first;

    for (final sequence in [
      'Intro, V, C, Inst, C',
      'Intro / Instrumental, V, C, intro / instrumental, C',
    ]) {
      test('is played by $sequence', () {
        final items = parseSequence(sequence);
        final played = sequenceParts(song, items)!;
        expect(played[0].section, same(block));
        expect(played[3].section, same(block));
        expect(played[3].part.code, items[3].code);
        expect(filterBySequence(song, items).hidden, isEmpty);
        expect(
          filterBySequence(song, items, keepOutside: true).outside,
          isEmpty,
        );
      });
    }

    test('one of its names keeps it, none hides it once', () {
      expect(
        filterBySequence(song, parseSequence('Inst, V, C')).hidden,
        isEmpty,
      );
      expect(filterBySequence(song, parseSequence('V, C')).hidden, [
        'Intro / Inst',
      ]);
    });

    test('is played once in document order, by its first name', () {
      expect(suggestSequence(song), 'Intro, V, C');
      expect(printedSequence(song), 'Intro, V, C');
    });
  });

  group('filterBySequence', () {
    const source =
        '{c: Capo 2}\n'
        '{start_of_verse: Intro}\na\n{end_of_verse}\n'
        '{sov}\nv1\n{eov}\n'
        '{soc}\nc\n{eoc}\n'
        '{sov}\nv2\n{eov}\n'
        '{chorus}\n'
        '{sov}\nv3\n{eov}\n'
        '{sob}\nb\n{eob}\n'
        '{start_of_verse: Coda}\nx\n{end_of_verse}\n'
        '{sot}\ne|--|\n{eot}';

    List<String> shown(SequenceSelection s) => [
      for (final e in s.song.elements)
        switch (e) {
          Section(lines: [LyricLine l, ...]) => l.text,
          Section(lines: [CommentLine c, ...]) => c.text,
          Section(lines: [RawLine r, ...]) => r.text,
          ChorusRecall() => 'recall',
          _ => '?',
        },
    ];

    test('keeps only the parts of the sequence, in document order', () {
      final s = filterBySequence(
        parseChordPro(source),
        parseSequence('V1, C x2, V2, C, Coda'),
      );
      expect(shown(s), ['Capo 2', 'v1', 'c', 'v2', 'recall', 'x', 'e|--|']);
      expect(s.hidden, ['Intro', 'V3', 'B']);
    });

    test('a part without number matches all its numbers', () {
      final s = filterBySequence(parseChordPro(source), parseSequence('V'));
      expect(shown(s), ['Capo 2', 'v1', 'v2', 'v3', 'e|--|']);
      expect(s.hidden, ['Intro', 'C', 'B', 'Coda']);
    });

    test('unchanged without sequence or without any matching part', () {
      final song = parseChordPro(source);
      for (final sequence in ['', 'Foo, Bar', 'V1, V2, C, I, V3, B, Coda']) {
        final s = filterBySequence(song, parseSequence(sequence));
        expect(s.song, same(song), reason: sequence);
        expect(s.hidden, isEmpty, reason: sequence);
      }
    });

    test('keeps the meta data', () {
      final song = parseChordPro('{title: T}\n{key: G}\n$source');
      final s = filterBySequence(song, parseSequence('C'));
      expect(s.song.title, 'T');
      expect(s.song.keyName, 'G');
    });

    group('keepOutside', () {
      List<String> outsideTexts(SequenceSelection s) => [
        for (final e in s.song.elements)
          if (e is Section && s.isOutside(e))
            switch (e.lines) {
              [LyricLine l, ...] => l.text,
              _ => '?',
            },
      ];

      test('keeps the whole song and marks the parts outside', () {
        final song = parseChordPro(source);
        final s = filterBySequence(
          song,
          parseSequence('V1, C x2, V2, C, Coda'),
          keepOutside: true,
        );
        expect(s.song, same(song));
        expect(s.hidden, isEmpty);
        expect(s.outside, ['Intro', 'V3', 'B']);
        expect(outsideTexts(s), ['a', 'v3', 'b']);
      });

      test('marks copies of a section outside, too', () {
        final song = parseChordPro(
          '{sov}\n[G]v1\n{eov}\n{sov}\n[G]v2\n{eov}\n{sov}\n[G]v3\n{eov}',
        );
        final s = filterBySequence(
          song,
          parseSequence('V1, V2'),
          keepOutside: true,
        );
        // Later verses become copies without chords (#518).
        final copied = firstVerseChordsOnly(s.song);
        expect(copied.sections.last, isNot(same(song.sections.last)));
        expect(
          [for (final e in copied.sections) s.isOutside(e)],
          [false, false, true],
        );
      });

      test('nothing outside without sequence or matching part', () {
        final song = parseChordPro(source);
        for (final sequence in ['', 'Foo', 'V1, V2, C, I, V3, B, Coda']) {
          final s = filterBySequence(
            song,
            parseSequence(sequence),
            keepOutside: true,
          );
          expect(s.song, same(song), reason: sequence);
          expect(s.outside, isEmpty, reason: sequence);
          expect(song.sections.any(s.isOutside), isFalse, reason: sequence);
        }
      });
    });
  });
}
