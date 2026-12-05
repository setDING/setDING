import 'package:chordpro/chordpro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/render/line_pieces.dart';

List<LinePiece> piecesOf(String source) => chordLinePieces(
  parseChordPro(source).sections.first.lines.first as LyricLine,
  const ChordFormatter(),
);

void main() {
  // Regression test for #1379.
  group('a chord over a space', () {
    test('shares its piece with the next word, indented by the root', () {
      final pieces = piecesOf('[Am7b5] Es [G]isch');
      expect(pieces.map((p) => p.text), [' Es ', 'isch']);
      expect(pieces.first.chord, 'Am7b5');
      expect(pieces.first.root, 'A');
      expect(pieces.first.leadText, ' ');
      expect(pieces.first.runs.map((r) => r.text).join(), 'Es ');
      expect(pieces.last.root, isNull);
    });

    test('keeps a lone space when the next chord follows directly', () {
      final pieces = piecesOf('[Am] [G]Wer');
      expect(pieces.map((p) => p.text), [' ', 'Wer']);
      expect(pieces.first.root, isNull);
    });

    test('a chord on a word is unchanged', () {
      final pieces = piecesOf('[F#m7]Säg wer');
      expect(pieces.map((p) => p.text), ['Säg ', 'wer']);
      expect(pieces.first.root, isNull);
      expect(pieces.first.lead, isEmpty);
    });
  });

  group('a chord inside a word (#1542)', () {
    test('marks the syllable in front of it', () {
      final pieces = piecesOf('[C]wür[A/C#]dig, [Dm]ja');
      expect(pieces.map((p) => p.text), ['wür', 'dig, ', 'ja']);
      expect(pieces.map((p) => p.joinsNext), [true, false, false]);
    });

    test('only the last word of a segment joins the next one', () {
      final pieces = piecesOf('[C]Du bisch wür[G]dig');
      expect(pieces.map((p) => p.joinsNext), [false, false, true, false]);
    });

    test('not at a hyphen, punctuation or the end of the line', () {
      expect(piecesOf('[C]wür-[G]dig').first.joinsNext, isFalse);
      expect(piecesOf('[C]wür[G]-dig').first.joinsNext, isFalse);
      expect(piecesOf('[C]ja,[G]ja').first.joinsNext, isFalse);
      expect(piecesOf('[C]wür[G]').first.joinsNext, isFalse);
    });

    test('markup around the syllables does not hide the word', () {
      final pieces = piecesOf('[C]<b>wür</b>[G]dig');
      expect(pieces.first.joinsNext, isTrue);
    });
  });

  group('the hyphen in the gap (#1542)', () {
    test('is centred between the syllable and the end of the piece', () {
      expect(
        hyphenOffset(pieceWidth: 50, textWidth: 20, hyphenWidth: 6, padding: 2),
        32,
      );
    });

    test('needs room for itself and its padding', () {
      double? at(double piece) => hyphenOffset(
        pieceWidth: piece,
        textWidth: 20,
        hyphenWidth: 6,
        padding: 2,
      );
      expect(at(30), 22);
      expect(at(29.9), isNull);
      // The syllable is wider than its chord.
      expect(at(15), isNull);
    });
  });
}
