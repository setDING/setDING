import 'dart:async';
import 'dart:io';

import 'package:chordpro/chordpro.dart' show DelegateType, SectionRole;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/pdf/page_setup.dart';
import 'package:setding/ui/pdf/pdf_branding.dart';
import 'package:setding/ui/pdf/song_pdf.dart';
import 'package:setding/ui/pdf/song_pdf_export.dart';

/// Song sheets as PDF (ADR-0074, #1359).
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const settings = AppSettings();

  SongEntry entry(String source, {String title = 'Song'}) => SongEntry(
    id: title,
    libraryId: 'l',
    chordproSource: source,
    title: title,
    chordproProblems: 0,
    chordproConversions: 0,
    revision: 0,
    updatedAt: DateTime(2026),
    deleted: false,
    purged: false,
  );

  SongPdfSong prepared(
    String source, {
    BandArrangement? arrangement,
    int setTranspose = 0,
    String? setSequence,
    SongOverlay? overlay,
  }) => songPdfSong(
    SongPdfSource(
      entry(source),
      arrangement: arrangement,
      setTranspose: setTranspose,
      setSequence: setSequence,
    ),
    l10n: l10n,
    settings: settings,
    overlay: overlay,
  );

  final texts = SongPdfTexts(
    madeWith: l10n.pdfMadeWith,
    delegatePlaceholder: (t) =>
        l10n.pdfNotationPlaceholder(t == DelegateType.abc ? 'ABC' : 'LilyPond'),
    imagePlaceholder: l10n.pdfImageMissing,
  );

  /// Renders [songs]; fails on characters the fonts cannot draw.
  Future<SongsPdf> render(
    WidgetTester tester,
    List<SongPdfSong> songs, {
    PdfPageSetup? setup,
  }) async {
    final missing = <String>[];
    final pdf = (await tester.runAsync(
      () => runZoned(
        () async =>
            songsPdf(songs, await PdfAssets.load(), setup: setup, texts: texts),
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            if (line.contains('Unable to find a font')) missing.add(line);
          },
        ),
      ),
    ))!;
    expect(missing, isEmpty);
    return pdf;
  }

  List<(int, int)> pageSizes(List<int> bytes) => [
    for (final m in RegExp(
      r'/MediaBox\s*\[\s*0 0 ([\d.]+) ([\d.]+)\s*\]',
    ).allMatches(String.fromCharCodes(bytes)))
      (double.parse(m[1]!).round(), double.parse(m[2]!).round()),
  ];

  const song = '''
{title: Morning Light}
{key: D}
{tempo: 96}
{copyright: 2020 Someone}
{x_ccli: 1234567}
{start_of_verse: Verse 1}
[D]Morning light on the [G]hill
{end_of_verse}
{start_of_chorus}
[G]Sing it [D]out
{end_of_chorus}
{start_of_verse: Verse 2}
[D]Coffee on the [G]sill
{end_of_verse}
{start_of_chorus}
[G]Sing it [D]out
{end_of_chorus}
{chorus}
''';

  group('prepared song', () {
    test('every part once, the order in the derived sequence (§11)', () {
      final s = prepared(song);
      final sections = [
        for (final b in s.blocks)
          if (b.section != null) b.label,
      ];
      expect(sections, ['Verse 1', 'Chorus', 'Verse 2']);
      // The recall is a label, not the lines again.
      expect(s.blocks.last.isRecallLabel, isTrue);
      expect(s.sequence, 'V1, C, V2, C, C');
    });

    test('the sequence of the set, the band or the song wins', () {
      expect(prepared('$song{x_sequence: V1, C}').sequence, 'V1, C');
      final band = BandArrangement(
        bandId: 'b',
        songId: 'Song',
        transpose: 0,
        sequence: 'V2, C',
        revision: 0,
        deleted: false,
      );
      expect(prepared(song, arrangement: band).sequence, 'V2, C');
      expect(
        prepared(song, arrangement: band, setSequence: 'C, C').sequence,
        'C, C',
      );
    });

    test('band and set transposition, without personal adjustments', () {
      final band = BandArrangement(
        bandId: 'b',
        songId: 'Song',
        transpose: 2,
        tempo: 120,
        revision: 0,
        deleted: false,
      );
      final s = prepared(song, arrangement: band, setTranspose: 1);
      expect(s.info, 'Key: F   120 BPM');
      expect(s.copyright, '2020 Someone · CCLI 1234567');
      final overlay = SongRepository.defaultOverlay('Song')
          .copyWith(transpose: 5, notes: const Value('Watch the drums'));
      // Adjustments only when given (the export option, §3).
      final own = prepared(song, overlay: overlay);
      expect(own.info, 'Key: G   96 BPM');
      expect(own.blocks.first.text, 'Watch the drums');
      expect(prepared(song).blocks.first.text, isNull);
      // With the band's key the personal key is ignored (#1406).
      expect(
        prepared(song, arrangement: band, overlay: overlay).info,
        'Key: E   120 BPM',
      );
    });
  });

  test('one section style for everyone: no background, a bar at the '
      'chorus only (ADR-0074 §5)', () {
    for (final role in SectionRole.values) {
      final style = pdfSectionStyle(role);
      expect(style.tint, isFalse, reason: role.name);
      expect(style.bar, role == SectionRole.chorus, reason: role.name);
    }
  });

  group('PDF', () {
    testWidgets('a short song fits one page in the largest size', (
      tester,
    ) async {
      final pdf = await render(tester, [prepared(song)]);
      expect(pdf.pages, 1);
      expect(pdf.layouts.single, (
        fontSize: songPdfMaxFontSize,
        columns: 1,
        onePage: true,
      ));
      // Portrait A4 by default (ADR-0074 §4), the song as a bookmark.
      expect(pageSizes(pdf.bytes), [(595, 842)]);
      expect(String.fromCharCodes(pdf.bytes), contains('/Outlines'));
    });

    testWidgets('two columns when they print larger', (tester) async {
      final lines = [
        for (var i = 1; i <= 24; i++)
          '{start_of_verse: Verse $i}\n[G]Line $i\n{end_of_verse}',
      ].join('\n');
      final pdf = await render(tester, [prepared('{title: Long}\n$lines')]);
      final layout = pdf.layouts.single;
      expect(layout.columns, 2);
      expect(layout.onePage, isTrue);
      expect(layout.fontSize, greaterThanOrEqualTo(songPdfMinFontSize));
    });

    testWidgets('a song too long for a page continues in one column', (
      tester,
    ) async {
      final lines = [
        for (var i = 1; i <= 90; i++)
          '{start_of_verse: Verse $i}\n[G]Line $i with [C]some more '
              'words\n[D]and a second [G]line\n{end_of_verse}',
      ].join('\n');
      final pdf = await render(tester, [prepared('{title: Epic}\n$lines')]);
      expect(pdf.layouts.single, (
        fontSize: songPdfLongFontSize,
        columns: 1,
        onePage: false,
      ));
      expect(pdf.pages, greaterThan(1));
    });

    testWidgets('several songs, each on a new page, on the chosen paper', (
      tester,
    ) async {
      final pdf = await render(
        tester,
        [prepared(song), prepared(song)],
        setup: const PdfPageSetup(
          paper: PaperSize.a5,
          orientation: PaperOrientation.landscape,
        ),
      );
      expect(pdf.pages, 2);
      expect(pageSizes(pdf.bytes), [(595, 420), (595, 420)]);
    });

    testWidgets('prints every feature of the showcase (ADR-0074 §2)', (
      tester,
    ) async {
      final showcase = File('../docs/examples/feature-showcase.cho')
          .readAsStringSync();
      final s = songPdfSong(
        SongPdfSource(entry(showcase, title: 'Showcase')),
        l10n: l10n,
        settings: settings.copyWith(diagrams: DiagramsPosition.bottom),
      );
      final pdf = await render(tester, [s]);
      expect(pdf.pages, greaterThan(0));
      expect(String.fromCharCodes(pdf.bytes), contains('/Outlines'));
    });
  });
}
