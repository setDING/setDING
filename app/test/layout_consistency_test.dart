import 'dart:io';

import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/settings/song_display.dart';
import 'package:setding/ui/render/chord_diagram.dart';
import 'package:setding/ui/render/song_view.dart';

/// The layout measurement (song_layout.dart) must match the rendered
/// widgets (song_view.dart), or fitting a song to the screen in live mode
/// goes wrong (code review B3). Both use SongSpacing; this test catches a
/// change on one side only.
String describe(SongBlock b) => b.delegate != null
    ? 'delegate ${b.delegate!.type.name}'
    : b.diagrams != null
    ? 'diagrams'
    : b.text != null
    ? 'notes'
    : b.isRecallLabel
    ? 'recall'
    : '${b.label}: ${{for (final l in b.lines) l.runtimeType}.join(',')}';

void main() {
  final songs = <String, String>{
    'demo': demoSongSource,
    'showcase': File('../docs/examples/feature-showcase.cho')
        .readAsStringSync(),
    'sizes':
        '{title: Sizes}\n{textsize: 30}\n{c: A comment}\n[C]Big [G]words\n'
        '{textsize: 12}\n{ci: small comment}\n[Am]small [F]words\n\n'
        '{soc}\n[C]Chorus [G]line\n{eoc}\n{chorus}\n'
        // An empty line inside a section.
        '{sov}\n[C]One\n\n[G]Two\n{eov}\n',
    // Section roles with their own styles in the presets (ADR-0033).
    'roles':
        '{title: Roles}\n{c: Intro}\n[G] [D]\n\n{c: Verse 1}\n[G]One [D]two\n\n'
        '{c: Pre-Chorus}\n[Am]Up we [C]go\n\n{soc: Chorus}\n[C]Sing a [G]long '
        'line that wraps in narrow columns\n{eoc}\n{chorus}\n\n'
        '{c: Solo}\n[Em] [C] [G] [D]\n\n{sob}\n[Am]Bridge\n{eob}\n\n'
        '{start_of_grid label="Intro grid"}\n| G . | D . |\n{end_of_grid}\n\n'
        '{c: Outro}\n[C] [G]\n',
  };
  // Stacked verses (#521): parsed and then stacked, see below.
  const stacked = {'stacked', 'stacked-partial'};
  songs['stacked'] =
      '{title: Stacked}\n{sov: Verse 1}\nUp [G]First [D]line of [Em]one\n'
      '[C] [D]\n[G]Second\n{eov}\n{soc}\n[C]Chorus\n{eoc}\n'
      '{sov: Verse 2}\nUp [G]Another [D]line of [Em]two\n[C] [D]\n'
      '[G]Second\n{eov}\n{sov: Verse 3}\nThird a\nThird b\n{eov}\n';
  // Verses that differ a little (#1913): a chord only verse 2 has, marked
  // `(A/C#)₂.`, and a line only verse 2 has.
  const partial = 'stacked-partial';
  songs[partial] =
      '{title: Partial}\n{sov: Verse 1}\nUp in the [D]sky [Em]one\n'
      '[G]Second\n{eov}\n{sov: Verse 2}\nUp [A/C#]there in [D]sky '
      '[Em]two\n[G]Second two\n[C]Extra [D]line\n{eov}\n';
  // Every preset changes labels, bars, indents, tints and chord sizes.
  final displays = [
    for (final p in SongDisplayPreset.values)
      if (p != SongDisplayPreset.custom) SongDisplay.preset(p),
    // The monospace font changes the width of every text.
    const SongDisplay.preset(
      SongDisplayPreset.colorCoded,
      font: SongFont.monospace,
    ),
  ];

  // Regression test: the chord diagrams wrap in rows like a Wrap; the
  // estimate from their total width was a row off for some counts.
  testWidgets('measured heights match the rendered chord diagrams', (
    tester,
  ) async {
    const chords = [
      'C', 'D', 'E', 'F', 'G', 'A', 'B', 'Cm', 'Dm', 'Em', 'Fm', 'Gm', //
      'Am', 'Bm', 'C7', 'D7', 'E7', 'G7', 'A7', 'B7', 'Cmaj7', 'Fmaj7', //
      'Am7', 'Dm7', 'Em7', 'Bm7', 'Dsus4', 'Asus4', 'Cadd9', 'Am7b5', //
    ];
    for (final width in [300.0, 520.0, 800.0, 1400.0]) {
      for (var n = 1; n <= chords.length; n++) {
        final line = [for (final c in chords.take(n)) '[$c]x'].join(' ');
        await checkSong(
          tester,
          '{title: Diagrams}\n$line\n',
          const SongDisplay.preset(SongDisplayPreset.classic),
          width: width,
          label: '$n chords, width $width',
          only: (b) => b.diagrams != null,
        );
      }
    }
  });

  // The line of chord tones is part of the measured diagram (#1497), also
  // for an instrument that shows the tones alone.
  testWidgets('measured heights match the diagrams with chord tones', (
    tester,
  ) async {
    const line =
        '[C]x [D/C]x [F#m7]x [Bbmaj7]x [E7#9]x [Cmaj13]x [G]x [Asus4]x '
        '[Dm7b5]x [Ab]x [B7]x [Em]x';
    for (final instrument in [
      DiagramInstrument.guitar,
      DiagramInstrument.keyboard,
      DiagramInstrument.none,
      // Fretless, with the row of finger numbers (#1499).
      DiagramInstrument.violin,
      DiagramInstrument.violinFullChord,
    ]) {
      for (final width in [300.0, 520.0, 1400.0]) {
        await checkSong(
          tester,
          '{title: Tones}\n$line\n',
          const SongDisplay.preset(SongDisplayPreset.classic),
          width: width,
          label: '$instrument, width $width',
          only: (b) => b.diagrams != null,
          instrument: instrument,
          chordTones: true,
        );
      }
    }
  });

  // Regression test: the notes wrap word by word; the estimate from their
  // total width was a line short in narrow columns.
  testWidgets('measured heights match the rendered notes', (tester) async {
    for (var width = 160.0; width <= 1400; width += 60) {
      await checkSong(
        tester,
        '{title: Notes}\n[C]x\n',
        const SongDisplay.preset(SongDisplayPreset.classic),
        width: width,
        label: 'width $width',
        only: (b) => b.text != null,
      );
    }
  });

  for (final MapEntry(key: name, value: source) in songs.entries) {
    for (final display in displays) {
      testWidgets('measured heights match the rendered blocks: $name, '
          '${display.preset.name}, ${display.font.name}', (tester) async {
        await checkSong(
          tester,
          source,
          display,
          stacked: stacked.contains(name),
        );
      });
    }
  }
}

/// Renders [source] in a column of [width] and compares the measured
/// height of every block with the rendered one. The default width is wide
/// enough that no chord line wraps: fitSong chooses the font so that chord
/// lines fit the column, and the measurement relies on that.
Future<void> checkSong(
  WidgetTester tester,
  String source,
  SongDisplay display, {
  bool stacked = false,
  double width = 1400,
  double fontSize = 20,
  String label = '',
  bool Function(SongBlock block)? only,
  DiagramInstrument instrument = DiagramInstrument.guitar,
  bool chordTones = false,
}) async {
  tester.view.physicalSize = const Size(1600, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final parsed = parseChordPro(source);
  final song = stacked ? stackVerses(parsed) : parsed;
  if (stacked) expect(song, isNot(same(parsed)));
  final formatter = ChordFormatter.forSong(song);
  final resolver = DiagramResolver(
    song,
    formatter,
    instrument,
    showTones: chordTones,
  );
  late List<BlockMetrics> metrics;
  late List<SongBlock> blocks;
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Material(
        child: SingleChildScrollView(
          // Aligned, so the column really is [width] wide: the scroll view
          // forces its child to the full width of the view.
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: Builder(
                builder: (context) {
                  final options = SongRenderOptions(
                    formatter: formatter,
                    fontSize: fontSize,
                    notes:
                        'A personal note that is long enough to wrap '
                        'onto a second line in the card',
                    diagramResolver: resolver,
                    diagramsPosition: DiagramsPosition.bottom,
                    display: display,
                  );
                  blocks = buildSongBlocks(
                    song,
                    lyricsOnly: false,
                    labeler: sectionLabeler(AppLocalizations.of(context)),
                    notes: options.notes,
                    diagrams: options.songDiagrams,
                  );
                  metrics = measureBlocks(
                    blocks,
                    formatter: formatter,
                    lyricsOnly: false,
                    textScaler: MediaQuery.textScalerOf(context),
                    baseStyle: DefaultTextStyle.of(context).style,
                    diagramResolver: resolver,
                    display: display,
                  );
                  return SongBody(song: song, options: options);
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final report = <String>[];
  for (var i = 0; i < metrics.length; i++) {
    final rendered = tester
        .getSize(find.byKey(ValueKey(('song-block', i))))
        .height;
    if (only != null && !only(blocks[i])) continue;
    final measured = metrics[i].height(fontSize, width);
    // Never smaller than what is drawn, beyond the safety margin of
    // fitSong (text lines are rounded up to whole pixels when drawn);
    // a little generous is fine (wrapping is estimated).
    if (measured < rendered * fitSafety || measured > rendered * 1.15 + 4) {
      report.add(
        '$label block $i (${describe(blocks[i])}): '
        'measured $measured, rendered $rendered',
      );
    }
  }
  expect(report, isEmpty);
}
