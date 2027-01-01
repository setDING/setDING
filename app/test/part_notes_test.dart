import 'package:chordpro/chordpro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/part_notes.dart';

/// The personal notes on the parts of a song (ADR-0091, #2173).
void main() {
  const second = PartAnchor(SequencePart.chorus, time: 2);
  final every = second.every;
  final song = parseChordPro('{soc}\nLa\n{eoc}\n{sov}\nLo\n{eov}\n{chorus}\n');

  test('a note for this place and one for every part are kept apart', () {
    final notes = const PartNotes().put(second, ' Break ')!.put(every, 'Ride')!;
    expect((notes[second], notes[every]), ('Break', 'Ride'));
    expect(notes.put(second, '  ')![second], isNull);
    expect(notes.put(second, '')!.put(every, ''), isNull);
  });

  test('notes whose part is not played are found', () {
    final notes = const PartNotes()
        .put(second, 'Break')!
        .put(every, 'Ride')!
        .put(const PartAnchor(SequencePart.bridge), 'Toms')!;
    List<String> lost(String sequence) => [
      for (final (_, text) in notes.without(
        songMap(song, parseSequence(sequence)),
      ))
        text,
    ];
    expect(lost(''), ['Toms']);
    // A set that plays the chorus once.
    expect(lost('V, C'), ['Toms', 'Break']);
  });

  test('stored and sent: a key for each note, anything else is left out', () {
    final notes = const PartNotes().put(second, 'Break')!;
    expect(notes.toData(), {'part_note:chorus||2': 'Break'});
    expect(
      PartNotes.fromData({...notes.toData(), 'transpose': 1, 'notes': 'x'}),
      notes,
    );
    expect(PartNotes.fromData({'part_note:chorus': null}), isNull);
    expect(PartNotes.fromJson(notes.toJson()), notes);
    expect(PartNotes.fromJson({'chorus': 1, 'verse': ' '}), isNull);
    expect(PartNotes.fromJson('Break'), isNull);
  });

  test('a note moved to another scope is joined with the one there', () {
    final notes = const PartNotes().put(second, 'Break')!.put(every, 'Ride')!;
    expect(
      notes.move(from: second, to: every, text: 'Break!'),
      const PartNotes().put(every, 'Ride\nBreak!'),
    );
    expect(
      notes.move(from: second, to: second, text: 'Stop'),
      const PartNotes().put(second, 'Stop')!.put(every, 'Ride'),
    );
    expect(
      notes.move(from: second, to: every, text: ' '),
      const PartNotes().put(every, 'Ride'),
    );
  });

  test('a full song takes no further place', () {
    PartNotes? notes;
    for (var i = 1; i <= PartNotes.maxNotes; i++) {
      expect(notes?.isFull ?? false, isFalse);
      notes = (notes ?? const PartNotes()).put(
        PartAnchor(SequencePart.verse, number: i, time: 1),
        'x',
      );
    }
    expect(notes!.isFull, isTrue);
  });
}
