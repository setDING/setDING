import 'package:chordpro/chordpro.dart';
import 'package:test/test.dart';

void main() {
  /// [word] with a hyphen before each further syllable.
  String split(String word) {
    var out = word;
    for (final at in syllableStarts(word).reversed) {
      out = out.replaceRange(at, at, '-');
    }
    return out;
  }

  test('syllables of English and German words', () {
    for (final word in [
      'A-ma-zing',
      'won-der-ful',
      'glo-ry',
      'fa-ther',
      'sound',
      'I',
      'be-yond', //
      'Hal-le-lu-ja', 'Gna-de', 'Lie-be', 'wun-der-bar', 'Men-schen',
      'Him-mel', 'Se-gen', 'Wüs-te', 'e-wig', "don't", 'Je-sus', 're-quest',
    ]) {
      expect(split(word.replaceAll('-', '')), word);
    }
  });

  test('stops are words, syllables and the end of the line', () {
    const line = 'A[G]mazing «grace» hal-le';
    final marked = [for (final stop in chordStops(line)) line.substring(stop)];
    expect(marked, [
      'A[G]mazing «grace» hal-le',
      'mazing «grace» hal-le',
      'zing «grace» hal-le',
      '«grace» hal-le',
      'ce» hal-le',
      'hal-le',
      'le',
      '',
    ]);
  });

  test('an empty line and an unclosed bracket have stops', () {
    expect(chordStops(''), [0]);
    expect(chordStops('la [C'), [0, 3, 5]);
  });
}
