import 'package:chordpro/chordpro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/live/live_chordpro_page.dart';
import 'package:setding/ui/render/song_blocks.dart';

/// The parts on each page of a song, named in the bottom bar of live mode
/// (#2180).
void main() {
  const source = '''
{title: Parts}
{start_of_verse: Verse 1}
[C]One
{end_of_verse}
{start_of_verse: Verse 2}
[C]Two
{end_of_verse}
{start_of_chorus: Chorus 1}
[F]La
{end_of_chorus}
{start_of_bridge: Bridge}
[G]Oh
{end_of_bridge}
{chorus}
{start_of_tab}
e|--0--|
{end_of_tab}
''';
  final song = parseChordPro(source);
  List<SongBlock> blocksOf(Song song) => buildSongBlocks(
    song,
    lyricsOnly: false,
    labeler: (_) => null,
    collapseRecalls: true,
  );

  test('names the parts as the sequence does, a repeated chorus too', () {
    final blocks = blocksOf(song);
    expect(pageParts(song, blocks, [2, blocks.length]), ['V1, V2', 'C1, B']);
    expect(
      pageParts(song, blocks, [4, blocks.length]).last,
      'C1',
      reason: 'the tab is no part',
    );
  });

  test('names every verse of a stack', () {
    final blocks = blocksOf(stackVerses(song));
    expect(pageParts(song, blocks, [1, blocks.length]), ['V1, V2', 'C1, B']);
  });

  test('leaves out the parts outside the sequence', () {
    final blocks = blocksOf(song);
    expect(
      pageParts(song, blocks, [
        2,
        blocks.length,
      ], outside: (s) => s.kind == SectionKind.bridge),
      ['V1, V2', 'C1'],
    );
  });
}
