import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

/// Chords in the gap between two words (#1887).
void main() {
  test('stops with gaps', () {
    expect(chordStops('Du bisch da', gaps: true), [0, 2, 3, 8, 9, 11]);
    // After the chord that is there already; none at the ends.
    expect(chordStops('Du [G] bisch', gaps: true), [0, 6, 7, 12]);
    expect(chordStops(' Du  ', gaps: true), [1, 5]);
  });

  test('set, change and delete a chord in a gap', () {
    const text = 'Dini Güeti';
    final spot = chordSpotAt(text, 0, 4)!;
    expect(spot, const ChordSpot(4, 4));
    expect(spot.isGapIn(text), isTrue);
    final (set, at) = setChord(text, spot, 'G')!;
    expect(set, 'Dini [G] Güeti');
    expect(at.nameIn(set), 'G');
    // Either space around it leads to the chord.
    expect(chordSpotAt(set, 0, 4), at);
    expect(chordSpotAt(set, 0, 5), at);
    final (changed, spot2) = setChord(set, at, 'Am')!;
    expect(changed, 'Dini [Am] Güeti');
    expect(removeChord(changed, spot2), (text, spot));
  });

  test('the selected gap is the space, a word goes without it', () {
    const text = 'Dini da';
    expect(chordSpotText(text, const ChordSpot(4, 4)), (
      line: 0,
      start: 4,
      end: 5,
      nth: 0,
    ));
    expect(chordSpotText(text, const ChordSpot(5, 5)).end, 7);
  });

  test('drag into a gap and out of it', () {
    const text = '[G]Dini Hand da';
    final gap = chordSpotAt(text, 0, 4)!;
    final (moved, at) = moveChordTo(text, const ChordSpot(0, 3), gap)!;
    expect(moved, 'Dini [G] Hand da');
    expect(at.nameIn(moved), 'G');
    final (right, at2) = moveChordTo(moved, at, chordSpotAt(moved, 0, 11)!)!;
    expect(right, 'Dini Hand [G]da');
    expect(at2.nameIn(right), 'G');
    final (left, at3) = moveChordTo(moved, at, chordSpotAt(moved, 0, 0)!)!;
    expect(left, text);
    expect(at3.nameIn(left), 'G');
  });

  test('moving step by step stops at gaps and leaves no spaces behind', () {
    final seen = <String>[];
    var text = '[G]Du bisch da';
    var at = 1;
    for (var i = 0; i < 5; i++) {
      final edit = moveChords(text, at, at, right: true)!;
      (text, at) = (edit.text, edit.extent);
      seen.add(text);
    }
    expect(seen, [
      'Du [G] bisch da',
      'Du [G]bisch da',
      'Du bisch [G] da',
      'Du bisch [G]da',
      'Du bisch da[G]',
    ]);
    for (final expected in [...seen.reversed.skip(1), '[G]Du bisch da']) {
      final edit = moveChords(text, at, at, right: false)!;
      (text, at) = (edit.text, edit.extent);
      expect(text, expected);
    }
  });

  test('several selected chords move together, also through gaps', () {
    const text = '[G]Du bisch [C]da';
    final edit = moveChords(text, 0, text.length, right: false)!;
    expect(edit.text, '[G]Du bisch [C] da');
    final back = moveChords(edit.text, 0, edit.text.length, right: true)!;
    expect(back.text, 'Du [G] bisch [C]da');
  });

  test('copied chords stay in the gap', () {
    expect(
      copyChordsToLine('Du [G] bisch [C]da', 'I sing now'),
      'I [G] sing [C]now',
    );
  });
}
