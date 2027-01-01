import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

/// Song map of the drummer mode (ADR-0026, #336).
void main() {
  const source = '''
{title: Map}
{start_of_verse: Intro}
{comment-drums: Toms, four bars}
{end_of_verse}
{start_of_verse}
[G]Amazing <b>grace</b>, how [D]sweet
the sound
{end_of_verse}
{start_of_chorus}
{comment: Crash on 1}
[C]Through many dangers
{end_of_chorus}
{start_of_verse}
[G]Twas grace that taught
{end_of_verse}
{chorus}
''';

  List<String> codes(List<SongMapEntry> map) => [
    for (final e in map) e.part.code,
  ];

  test('without a sequence: the parts in document order', () {
    final song = parseChordPro(
      source,
      selectors: const SelectorContext(instrument: 'drums'),
    );
    final map = songMap(song, const []);
    expect(codes(map), ['Intro', 'V1', 'C', 'V2', 'C']);
    expect(map[0].notes, ['Toms, four bars']);
    expect(map[1].cue, 'Amazing grace, how sweet');
    expect(map[2].notes, ['Crash on 1']);
    expect(map[2].cue, 'Through many dangers');
    // The chorus recall repeats the chorus with its cue and notes.
    expect(map[4].cue, 'Through many dangers');
    expect(map[4].notes, ['Crash on 1']);
  });

  test('drum comments only for the drums', () {
    final song = parseChordPro(
      source,
      selectors: const SelectorContext(instrument: 'guitar'),
    );
    expect(songMap(song, const []).first.notes, isEmpty);
  });

  test('with a sequence: its order, repetitions and the next verse', () {
    final song = parseChordPro(source);
    final map = songMap(song, parseSequence('I, V, C x2, V, C, O'));
    expect(codes(map), ['I', 'V', 'C x2', 'V', 'C', 'O']);
    expect(map[1].cue, 'Amazing grace, how sweet');
    expect(map[2].part.repeat, 2);
    expect(map[3].cue, 'Twas grace that taught');
    // A part the song does not have: no cue.
    expect(map[5].cue, isNull);
    expect(map[5].part.part, SequencePart.outro);
  });

  group('places of personal notes (ADR-0091)', () {
    List<String> places(Song song, String sequence) => [
      for (final e in songMap(song, parseSequence(sequence))) e.anchor.key,
    ];

    test('part, number of its section and which time it is played', () {
      final song = parseChordPro(source);
      expect(places(song, ''), [
        'intro||1',
        'verse|1|1',
        'chorus||1',
        'verse|2|1',
        'chorus||2',
      ]);
      // V and V1 are the same place, and C x2 is one time.
      expect(places(song, 'V, C x2, V, C, V1, O'), [
        'verse|1|1',
        'chorus||1',
        'verse|2|1',
        'chorus||2',
        'verse|1|2',
        'outro||1',
      ]);
    });

    test('a part with a name of its own', () {
      final song = parseChordPro(
        '{sov: Coda}\nLa\n{eov}\n{sov: A | B}\nLa\n{eov}\n',
      );
      expect(places(song, ''), ['other:coda||1', 'other:a   b||1']);
      expect(places(song, 'CODA, Coda x2'), ['other:coda||1', 'other:coda||2']);
      final anchor = songMap(song, const []).first.anchor;
      expect(anchor.item.code, 'Coda');
      expect(anchor.every.key, 'other:coda');
    });

    test('keys are read back; others are none', () {
      for (final key in [
        'chorus',
        'chorus||2',
        'verse|2|1',
        'other:coda',
        'other:coda||1',
      ]) {
        expect(PartAnchor.parse(key)?.key, key);
      }
      for (final key in [
        '',
        'other:',
        'other',
        'riff',
        'chorus|2',
        'chorus|x|1',
        'chorus||0',
        'chorus||',
      ]) {
        expect(PartAnchor.parse(key), isNull, reason: key);
      }
      expect(
        PartAnchor.parse('chorus||2')!.every,
        const PartAnchor(SequencePart.chorus),
      );
      expect(PartAnchor.parse('verse|2|1')!.item.code, 'V2');
    });
  });

  test('numbered parts and a sequence that matches nothing', () {
    final song = parseChordPro(source);
    expect(songMap(song, parseSequence('V2, V1')).map((e) => e.cue), [
      'Twas grace that taught',
      'Amazing grace, how sweet',
    ]);
    expect(codes(songMap(song, parseSequence('X, Y'))), [
      'Intro',
      'V1',
      'C',
      'V2',
      'C',
    ]);
  });
}
