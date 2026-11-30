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
}
