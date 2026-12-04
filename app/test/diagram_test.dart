import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/render/chord_diagram.dart';
import 'package:setding/ui/render/song_view.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/settings/settings.dart';

import 'test_app.dart';

DiagramResolver resolver(
  String source, {
  int transpose = 0,
  DiagramInstrument instrument = DiagramInstrument.guitar,
  bool showTones = false,
  ChordNotation notation = ChordNotation.international,
}) {
  final song = parseChordPro(source);
  return DiagramResolver(
    song,
    ChordFormatter.forSong(song, transpose: transpose, notation: notation),
    instrument,
    showTones: showTones,
  );
}

void main() {
  group('DiagramResolver', () {
    test('all chords in order, unique, as played', () {
      final r = resolver(
        '[C]a [G]b [C]c\n{start_of_grid}\n| Am . | F . |\n{end_of_grid}',
        transpose: 2,
      );
      expect(r.allChords().map((d) => d.name), ['D', 'A', 'Bm', 'G']);
    });

    test('a {define} is used when the chord is shown as written', () {
      const source =
          '{define: Am base-fret 5 frets 1 3 3 1 1 1}\n{define: Dsus diagram off}\n'
          '[Am]x [Dsus]y';
      final asWritten = resolver(source).allChords();
      expect(asWritten.single.name, 'Am'); // Dsus has "diagram off"
      expect(asWritten.single.shape!.baseFret, 5);
      // Transposed: the definition no longer matches, a fingering is made.
      final transposed = resolver(source, transpose: 2).allChords();
      expect(transposed.first.name, 'Bm');
      expect(transposed.first.shape!.frets, hasLength(6));
    });

    test('copy and display', () {
      final r = resolver(
        '{define: Hm base-fret 2 frets x 1 3 3 2 1}\n'
        '{define: X copy Hm display B minor}\n{chord: X}',
      );
      final line = r.song.sections.single.lines.single as ChordDiagramLine;
      final data = r.forDefinition(line.definition)!;
      expect(data.name, 'B minor');
      expect(data.shape!.baseFret, 2);
    });

    test('ukulele, keyboard and vocals', () {
      expect(
        resolver(
          '[C]x',
          instrument: DiagramInstrument.ukulele,
        ).allChords().single.shape!.frets,
        [0, 0, 0, 3],
      );
      expect(
        resolver(
          '[C]x',
          instrument: DiagramInstrument.keyboard,
        ).allChords().single.keys,
        [60, 64, 67],
      );
      expect(
        resolver('[C]x', instrument: DiagramInstrument.none).allChords(),
        isEmpty,
      );
    });

    test('violin: generated and defined shapes with four strings (#1495)', () {
      const full = DiagramInstrument.violinFullChord;
      final generated = resolver('[G]x', instrument: full).allChords().single;
      expect(generated.shape!.frets, [0, 0, 2, 3]);
      expect(generated.fretless, isTrue);
      // A shape for four strings is used, one for the guitar is not.
      final defined = resolver(
        '{define: G base-fret 1 frets 4 5 2 3}\n[G]x',
        instrument: full,
      ).allChords().single;
      expect(defined.shape!.frets, [4, 5, 2, 3]);
      final guitarShape = resolver(
        '{define: G base-fret 1 frets 3 2 0 0 0 3}\n[G]x',
        instrument: full,
      ).allChords().single;
      expect(guitarShape.shape!.frets, [0, 0, 2, 3]);
    });

    test('violin: a double stop on a fretless fingerboard (#1499)', () {
      const violin = DiagramInstrument.violin;
      // B on the A string (first finger) and G on the E string (second).
      final g = resolver('[G]x', instrument: violin).allChords().single;
      expect(g.shape!.frets, [null, null, 2, 3]);
      expect(g.shape!.baseFret, 1);
      expect(g.fretless, isTrue);
      expect(g.firstPosition, isTrue);
      expect(g.fingers, [null, null, 1, 2]);
      // The row of finger numbers makes the diagram higher than a fret grid.
      final guitar = resolver('[G]x').allChords().single;
      expect(guitar.fretless, isFalse);
      expect(guitar.fingers, isEmpty);
      expect(
        g.heightUnits,
        closeTo(guitar.heightUnits + DiagramData.fingerRowHeight, 1e-9),
      );
      // A finger stops the string where the note is, not between frets: the
      // third finger (five semitones) on its guide line.
      expect(g.fretlessStop(5), 5 / DiagramData.fretlessSemitones);
      // As played: transposed chords get their own double stop.
      final a = resolver(
        '[G]x',
        instrument: violin,
        transpose: 2,
      ).allChords().single;
      expect(a.name, 'A');
      expect(a.shape!.frets, [null, null, 4, 5]);
      expect(a.fingers, [null, null, 2, 3]);
      // A {define} for four strings wins, with its own fingers and position.
      final defined = resolver(
        '{define: G base-fret 3 frets 3 3 1 1 fingers 3 4 1 1}\n[G]x',
        instrument: violin,
      ).allChords().single;
      expect(defined.shape!.frets, [3, 3, 1, 1]);
      expect(defined.firstPosition, isFalse);
      expect(defined.fingers, [3, 4, 1, 1]);
      expect(defined.fretlessStop(1), 0.5 / DiagramData.frets);
      // Without fingers in a higher position none are guessed.
      final high = resolver(
        '{define: G base-fret 3 frets 3 3 1 1}\n[G]x',
        instrument: violin,
      ).allChords().single;
      expect(high.fingers, [null, null, null, null]);
    });

    test('instrument names map to diagram instruments', () {
      expect(diagramInstrumentFor('guitar'), DiagramInstrument.guitar);
      expect(diagramInstrumentFor('E-Gitarre'), DiagramInstrument.guitar);
      expect(
        diagramInstrumentFor('Bariton-Ukulele'),
        DiagramInstrument.ukulele,
      );
      expect(diagramInstrumentFor('bass'), DiagramInstrument.bass);
      expect(
        diagramInstrumentFor('bass', bassStrings: 5),
        DiagramInstrument.bass5,
      );
      expect(
        diagramInstrumentFor('guitar', bassStrings: 5),
        DiagramInstrument.guitar,
      );
      expect(diagramInstrumentFor('Piano'), DiagramInstrument.keyboard);
      expect(diagramInstrumentFor('violin'), DiagramInstrument.violin);
      expect(diagramInstrumentFor('Geige'), DiagramInstrument.violin);
      expect(diagramInstrumentFor('Fiddle'), DiagramInstrument.violin);
      expect(diagramInstrumentFor('Violon'), DiagramInstrument.violin);
      expect(diagramInstrumentFor('Violoncello'), DiagramInstrument.none);
      // The setting chooses what a violin shows (#1499).
      expect(
        diagramInstrumentFor('Geige', violinChords: ViolinChords.fullChord),
        DiagramInstrument.violinFullChord,
      );
      expect(
        diagramInstrumentFor('guitar', violinChords: ViolinChords.fullChord),
        DiagramInstrument.guitar,
      );
      expect(diagramInstrumentFor('vocals'), DiagramInstrument.none);
    });

    test('chord tones as note names of the chord as played (#1497)', () {
      // Off by default.
      expect(resolver('[D]x').allChords().single.tones, isEmpty);
      final guitar = resolver('[D]x [Cm7]y', showTones: true).allChords();
      expect(guitar.map((d) => d.tonesText), ['D F# A', 'C Eb G Bb']);
      expect(guitar.first.shape, isNotNull);
      // Transposed, in German notation.
      final played = resolver(
        '[D]x [Em]y',
        transpose: 3,
        notation: ChordNotation.german,
        showTones: true,
        instrument: DiagramInstrument.keyboard,
      ).allChords();
      expect(played.map((d) => d.name), ['F', 'Gm']);
      expect(played.map((d) => d.tonesText), ['F A C', 'G B D']);
      expect(played.first.keys, isNotNull);
      // A {define} keeps its shape and gets the tones of its chord.
      final defined = resolver(
        '{define: Am base-fret 5 frets 1 3 3 1 1 1}\n[Am]x',
        showTones: true,
      ).allChords().single;
      expect(defined.shape!.baseFret, 5);
      expect(defined.tonesText, 'A C E');
    });

    test('an instrument without a diagram shows the tones alone (#1497)', () {
      final data = resolver(
        '[G7]x',
        instrument: DiagramInstrument.none,
        showTones: true,
      ).allChords().single;
      expect(data.shape, isNull);
      expect(data.keys, isNull);
      expect(data.tonesText, 'G B D F');
      expect(data.drawingHeightUnits, 0);
      expect(
        data.heightUnits,
        DiagramData.nameHeight + DiagramData.tonesHeight,
      );
      // The line of tones makes a diagram higher, and wider when needed.
      final plain = resolver('[Cmaj9]x').allChords().single;
      final withTones = resolver(
        '[Cmaj9]x',
        showTones: true,
      ).allChords().single;
      expect(
        withTones.heightUnits,
        plain.heightUnits + DiagramData.tonesHeight,
      );
      expect(withTones.widthUnits, greaterThanOrEqualTo(plain.widthUnits));
    });

    test('a five-string bass gets diagrams with five strings (#940)', () {
      final four = resolver('[C]x', instrument: DiagramInstrument.bass);
      final five = resolver('[C]x', instrument: DiagramInstrument.bass5);
      expect(four.allChords().single.shape!.frets, hasLength(4));
      final shape = five.allChords().single.shape!;
      expect(shape.frets, hasLength(5));
      // A {define} for a four-string bass does not fit five strings.
      final defined = resolver(
        '{define: C base-fret 1 frets x 3 5 x}\n[C]x',
        instrument: DiagramInstrument.bass5,
      );
      expect(defined.allChords().single.shape!.frets, hasLength(5));
    });

    test('song directive wins over the setting', () {
      expect(
        diagramsPosition(null, DiagramsPosition.off),
        DiagramsPosition.off,
      );
      expect(
        diagramsPosition('on', DiagramsPosition.off),
        DiagramsPosition.bottom,
      );
      expect(
        diagramsPosition('on', DiagramsPosition.top),
        DiagramsPosition.top,
      );
      expect(
        diagramsPosition('off', DiagramsPosition.top),
        DiagramsPosition.off,
      );
      expect(
        diagramsPosition('right', DiagramsPosition.off),
        DiagramsPosition.bottom,
      );
    });

    test('the personal choice wins over the song and the setting (#1501)', () {
      const off = DiagramsPosition.off;
      const top = DiagramsPosition.top;
      const bottom = DiagramsPosition.bottom;
      // Hidden, whatever the song and the device say.
      expect(diagramsPosition('top', bottom, choice: false), off);
      expect(diagramsPosition(null, top, choice: false), off);
      // Shown where the song or the setting puts them.
      expect(diagramsPosition(null, bottom, choice: true), bottom);
      expect(diagramsPosition('top', off, choice: true), top);
      expect(diagramsPosition('on', off, choice: true), bottom);
      // The song turns them off: the position of the setting.
      expect(diagramsPosition('off', bottom, choice: true), bottom);
      // No position anywhere: at the top.
      expect(diagramsPosition(null, off, choice: true), top);
      expect(diagramsPosition('off', off, choice: true), top);

      // What the song and the device show anyway is no choice.
      expect(diagramsChoice(shown: true, written: off), isTrue);
      expect(diagramsChoice(shown: false, written: off), isNull);
      expect(diagramsChoice(shown: false, written: top), isFalse);
      expect(diagramsChoice(shown: true, written: bottom), isNull);
    });

    test('diagrams are offered where the song has some to show (#1501)', () {
      final song = parseChordPro('{title: X}\n[C]one [G]two');
      final plain = parseChordPro('{title: X}\nno chords');
      expect(
        hasDiagrams(song, DiagramInstrument.guitar, showTones: false),
        isTrue,
      );
      expect(
        hasDiagrams(plain, DiagramInstrument.guitar, showTones: false),
        isFalse,
      );
      // An instrument without diagrams shows the chord tones only.
      expect(
        hasDiagrams(song, DiagramInstrument.none, showTones: false),
        isFalse,
      );
      expect(
        hasDiagrams(song, DiagramInstrument.none, showTones: true),
        isTrue,
      );
    });
  });

  testWidgets('song screen shows diagrams of all chords when enabled', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'diagrams': 'bottom'},
    );
    final id = await tester.runAsync(
      () => app.songs.createSong(source: '{title: D}\n[C]one [G]two [Am]three'),
    );
    await tester.pumpWidget(app.build(home: SongScreen(songId: id!)));
    await tester.pumpAndSettle();
    expect(find.byType(ChordDiagramView), findsNWidgets(3));
    await app.dispose(tester);
  });

  testWidgets('chord tones below the chord names, also for vocals (#1497)', (
    tester,
  ) async {
    useTabletSize(tester);
    for (final instrument in ['guitar', 'vocals']) {
      final app = await TestApp.create(
        prefs: {
          'language': 'en',
          'diagrams': 'bottom',
          'chordTones': true,
          'instrument': instrument,
          // Vocals hide the chords otherwise.
          'displayMode': 'lyricsAndChords',
        },
      );
      final id = await tester.runAsync(
        () => app.songs.createSong(source: '{title: D}\n[D]one [Em7]two'),
      );
      await tester.pumpWidget(app.build(home: SongScreen(songId: id!)));
      await tester.pumpAndSettle();
      expect(
        find.byType(ChordDiagramView),
        findsNWidgets(2),
        reason: instrument,
      );
      expect(find.text('D F# A'), findsOneWidget, reason: instrument);
      expect(find.text('E G B D'), findsOneWidget, reason: instrument);
      expect(tester.takeException(), isNull);
      await app.dispose(tester);
    }
  });

  testWidgets('violin diagrams are painted for both choices (#1499)', (
    tester,
  ) async {
    useTabletSize(tester);
    for (final choice in ['doubleStop', 'fullChord']) {
      final app = await TestApp.create(
        prefs: {
          'language': 'en',
          'diagrams': 'bottom',
          'instrument': 'violin',
          'violinChords': choice,
        },
      );
      final id = await tester.runAsync(
        () => app.songs.createSong(
          source:
              '{title: V}\n{define: Bb base-fret 3 frets 3 3 1 1 fingers 3 4 1 1}\n'
              '[G]one [D7]two [F#m]three [Bb]four',
        ),
      );
      await tester.pumpWidget(app.build(home: SongScreen(songId: id!)));
      await tester.pumpAndSettle();
      expect(find.byType(ChordDiagramView), findsNWidgets(4), reason: choice);
      expect(tester.takeException(), isNull, reason: choice);
      await app.dispose(tester);
    }
  });

  testWidgets(
    '{chord} shows an inline diagram, {diagrams: off} hides the list',
    (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'diagrams': 'top'},
      );
      final id = await tester.runAsync(
        () => app.songs.createSong(
          source: '{title: D}\n{diagrams: off}\n{chord: Am}\n[C]one [G]two',
        ),
      );
      await tester.pumpWidget(app.build(home: SongScreen(songId: id!)));
      await tester.pumpAndSettle();
      expect(find.byType(ChordDiagramView), findsOneWidget);
      await app.dispose(tester);
    },
  );

  // Regression test for #1499: the cached layout of live mode and of the
  // song screen was keyed by the instrument name alone, so a change of what
  // the diagrams show (chord tones, #1497; violin chords; bass strings) kept
  // the old diagrams until something else changed.
  for (final live in [true, false]) {
    testWidgets('changing a diagram setting redraws the diagrams '
        '(${live ? 'live mode' : 'song screen'})', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'diagrams': 'top', 'instrument': 'violin'},
      );
      final song = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: '{title: V}\n[G]one');
        return app.songs.getSong(id);
      });
      await tester.pumpWidget(
        app.build(
          home: live
              ? LiveScreen(items: [LiveItem.song(song!)])
              : SongScreen(songId: song!.id),
        ),
      );
      await tester.pumpAndSettle();
      DiagramData shown() =>
          tester.widget<ChordDiagramView>(find.byType(ChordDiagramView)).data;
      expect(shown().shape!.frets, [null, null, 2, 3]);
      expect(shown().tones, isEmpty);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChordDiagramView)),
      );
      Future<void> change(AppSettings Function(AppSettings) update) async {
        await tester.runAsync(
          () => container.read(settingsProvider.notifier).update(update),
        );
        await tester.pumpAndSettle();
      }

      await change((s) => s.copyWith(violinChords: ViolinChords.fullChord));
      expect(shown().shape!.frets, [0, 0, 2, 3]);
      await change((s) => s.copyWith(chordTones: true));
      expect(shown().tonesText, 'G B D');
      await app.dispose(tester);
    });
  }

  testWidgets('live mode fits a song with diagrams exactly', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'diagrams': 'bottom'},
    );
    final song = await tester.runAsync(() async {
      final source = StringBuffer('{title: Many}\n');
      for (var i = 0; i < 4; i++) {
        source.writeln('{start_of_verse}');
        source.writeln('[C]one [G/B]two [Am]three [F]four [Dm7]five');
        source.writeln('[E7]six [Bb]seven [Cmaj7]eight [Gsus4]nine');
        source.writeln('{end_of_verse}');
      }
      final id = await app.songs.createSong(source: source.toString());
      return app.songs.getSong(id);
    });
    await tester.pumpWidget(
      app.build(home: LiveScreen(items: [LiveItem.song(song!)])),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChordDiagramView), findsNWidgets(9));
    expect(find.byType(SingleChildScrollView), findsNothing);
    final body = tester.getSize(find.byType(SongBody));
    final box = tester.getSize(find.byType(FittedBox));
    expect(body.height, lessThanOrEqualTo(box.height));
    await app.dispose(tester);
  });
}
