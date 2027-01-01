import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_beat.dart'
    show BeatToggleArea, LargeBeat, StageTempoControls;
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/widgets/key_picker.dart';
import 'package:setding/ui/render/song_header.dart'
    show SongHeader, SongSequenceView;

import 'test_app.dart';

/// Song map for drummers in live mode (ADR-0026, #336).
void main() {
  const first = '''
{title: One}
{tempo: 96}
{time: 6/8}
{x_sequence: I, V, C x2, V, C}
{start_of_verse: Intro}
{comment-drums: Toms, four bars}
{end_of_verse}
{start_of_verse}
[G]Amazing grace
{end_of_verse}
{start_of_chorus}
{comment-drums: Crash on 1}
[C]Through many dangers
{end_of_chorus}
{start_of_verse}
[G]Twas grace that taught
{end_of_verse}
''';
  const second = '{title: Two}\n{tempo: 100}\n{time: 4/4}\n[D]Two';

  const credited = '''
{title: Credited}
{subtitle: A subtitle}
{artist: Some Writer}
{key: D}
{capo: 2}
{tempo: 136}
{time: 4/4}
{start_of_verse}
[D]Amazing grace
{end_of_verse}
''';

  Future<TestApp> open(
    WidgetTester tester,
    Map<String, Object> prefs, {
    bool landscape = true,
    bool phone = false,
    List<String> sources = const [first, second],
  }) async {
    if (phone) {
      tester.view.physicalSize = landscape
          ? const Size(844, 390)
          : const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    } else {
      useTabletSize(tester, landscape: landscape);
    }
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final source in sources) {
        final id = await app.songs.createSong(source: source);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pump();
    await tester.pump();
    return app;
  }

  testWidgets('drums: the parts with cues and drum notes, no chords', (
    tester,
  ) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    });
    expect(find.byKey(const Key('song-map')), findsOneWidget);
    expect(find.text('Intro'), findsOneWidget);
    expect(find.text('Toms, four bars'), findsOneWidget);
    expect(find.text('Chorus ×2'), findsOneWidget);
    expect(find.text('„Amazing grace“'), findsOneWidget);
    expect(find.text('„Twas grace that taught“'), findsOneWidget);
    expect(find.text('Crash on 1'), findsNWidgets(2));
    // No chord sheet.
    expect(find.text('G'), findsNothing);
    // The next song with tempo and time signature.
    expect(find.textContaining('Two · 100 BPM · 4/4'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('not for other instruments, and switchable for drums', (
    tester,
  ) async {
    final guitar = await open(tester, {'instrument': 'guitar'});
    expect(find.byKey(const Key('song-map')), findsNothing);
    expect(find.textContaining('100 BPM'), findsNothing);
    await guitar.dispose(tester);

    final drums = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
      'songMap': false,
    });
    expect(find.byKey(const Key('song-map')), findsNothing);
    await drums.dispose(tester);
  });

  for (final (name, phone, landscape) in [
    ('phone in landscape', true, true),
    ('phone in portrait', true, false),
    ('tablet in landscape', false, true),
  ]) {
    testWidgets('$name: only the title above the song map, no key, capo or '
        'authors (#2176)', (tester) async {
      final app = await open(
        tester,
        {
          'instrument': 'drums',
          'clickStart': 'manual',
          'drumPanelView': 'songMap',
        },
        phone: phone,
        landscape: landscape,
        sources: [credited, second],
      );
      await tester.pump();
      expect(find.byKey(const Key('song-map')), findsOneWidget);
      final header = find.byType(SongHeader);
      final title = find.descendant(
        of: header,
        matching: find.text('Credited'),
      );
      expect(title, findsOneWidget);
      // Bold, to be read from the kit (#2178).
      expect(tester.widget<Text>(title).style!.fontWeight, FontWeight.w700);
      expect(
        find.descendant(of: header, matching: find.byType(Text)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('stage-key')), findsNothing);
      expect(find.byKey(const Key('stage-capo')), findsNothing);
      await app.dispose(tester);
    });
  }

  testWidgets('drums with the chord sheet: the header keeps key and authors '
      '(#2176)', (tester) async {
    final app = await open(
      tester,
      {'instrument': 'drums', 'clickStart': 'manual', 'songMap': false},
      sources: [credited, second],
    );
    expect(find.byKey(const Key('stage-key')), findsOneWidget);
    expect(find.textContaining('Some Writer'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('wide: the beat as a band on top, the set and the song map '
      'half and half below, a tap turns (#357, #1719)', (tester) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    });
    await tester.pump();
    final screen = tester.getRect(find.byType(LiveScreen));
    // The band across the whole width, a quarter of the stage high.
    final band = tester.getRect(find.byKey(const Key('drum-band')));
    expect(band.width, screen.width);
    expect(band.top, screen.top);
    expect(find.byKey(const Key('large-beat')), findsOneWidget);
    // Below it the set and the song map, half and half.
    final set = tester.getRect(find.byKey(const Key('drum-set-list')));
    final map = tester.getRect(find.byKey(const Key('song-map')));
    expect(set.top, greaterThan(band.bottom));
    expect(set.width, closeTo(screen.width / 2, 1));
    expect(map.left, greaterThanOrEqualTo(set.right));
    // The dots are large and in the band, not beside the title; the song
    // map's header leaves out tempo, time signature and sequence.
    final dots = find.descendant(
      of: find.byKey(const Key('large-beat')),
      matching: find.byKey(const Key('beat-dots')),
    );
    expect(dots, findsOneWidget);
    expect(tester.getSize(dots).height, greaterThan(72));
    expect(find.byKey(const Key('stage-tempo')), findsNothing);
    expect(find.byKey(const Key('stage-time')), findsNothing);
    expect(find.byType(SongSequenceView), findsNothing);
    // The set is large enough to be read from the drum kit.
    final title = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('drum-set-0')),
        matching: find.text('One'),
      ),
    );
    expect(title.style!.fontSize, greaterThanOrEqualTo(28));
    // The blocks of the song map: the part name beside its drum notes.
    final part = tester.getRect(find.text('Intro'));
    final note = tester.getRect(find.text('Toms, four bars'));
    expect(note.left, greaterThan(part.right));
    expect(note.top, lessThan(part.bottom));
    // The set with tempo and time signature; 6/8 at 96 BPM first.
    expect(
      find.descendant(
        of: find.byKey(const Key('drum-set-0')),
        matching: find.text('♩. = 96 · 6/8'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('drum-set-1')),
        matching: find.text('100 BPM · 4/4'),
      ),
      findsOneWidget,
    );
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('drum-set-1')));
    await tester.pump();
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(
      tester.widget<ListTile>(find.byKey(const Key('drum-set-1'))).selected,
      isTrue,
    );

    // The beat area starts the beat of the current song.
    await tester.tap(find.byKey(const Key('large-beat-toggle')));
    await tester.pump();
    await tester.pump();
    expect(app.clickOutput.loops, hasLength(1));
    await tester.pump(BeatToggleArea.guard);
    await tester.tap(find.byKey(const Key('large-beat-toggle')));
    await tester.pump(const Duration(milliseconds: 300));
    await app.dispose(tester);
  });

  testWidgets('tablet in portrait: the drum panel with the switch, the dots '
      'only in the large beat (#974)', (tester) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    }, landscape: false);
    await tester.pump();
    expect(find.byKey(const Key('drum-panel')), findsOneWidget);
    expect(find.byKey(const Key('drum-panel-view')), findsOneWidget);
    expect(find.byKey(const Key('drum-set-list')), findsOneWidget);
    expect(find.byKey(const Key('beat-dots')), findsOneWidget);
    // The beat a third of the height, the set two.
    final panel = tester.getRect(find.byKey(const Key('drum-panel')));
    final switchTop = tester
        .getRect(find.byKey(const Key('drum-panel-view')))
        .top;
    expect((switchTop - 8 - panel.top) / panel.height, closeTo(1 / 3, 0.01));
    // Beside the set the pedal turns songs.
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pump();
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);

    // The second song has no parts: the song map says so.
    await tester.tap(find.text('Song map'));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('song-map-empty')), findsOneWidget);
    expect(find.byKey(const Key('drum-set-list')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('tablet in portrait: the pedal scrolls a long song map, then '
      'turns (#974)', (tester) async {
    useTabletSize(tester, landscape: false);
    final app = await TestApp.create(
      prefs: {
        'language': 'en',
        'instrument': 'drums',
        'clickStart': 'manual',
        'drumPanelView': 'songMap',
      },
    );
    const long = """{title: Long}
{tempo: 100}
{x_sequence: V, C, V, C, V, C, V, C, V, C, V, C, V, C}
{start_of_verse}
{comment-drums: Hi-hat}
[G]Verse line
{end_of_verse}
{start_of_chorus}
{comment-drums: Ride}
[C]Chorus line
{end_of_chorus}
""";
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final source in [long, second]) {
        final id = await app.songs.createSong(source: source);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pump();
    await tester.pump();
    final map = find.byKey(const Key('song-map'));
    expect(map, findsOneWidget);
    final scrollable = find.descendant(
      of: map,
      matching: find.byType(Scrollable),
    );
    double offset() =>
        tester.state<ScrollableState>(scrollable.first).position.pixels;
    expect(offset(), 0);

    // The first press scrolls the song map, the song stays.
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(offset(), greaterThan(0));
    expect(find.text('1 / 2'), findsOneWidget);

    // At its end the pedal turns to the next song.
    for (var i = 0; i < 20 && find.text('1 / 2').evaluate().isNotEmpty; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
    }
    expect(find.text('2 / 2'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('wide: the tap zones are thirds of the whole screen (#363)', (
    tester,
  ) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    });
    await tester.pump();
    final screen = tester.getRect(find.byType(LiveScreen));
    final band = tester.getRect(find.byKey(const Key('drum-band')));
    final set = tester.getRect(find.byKey(const Key('drum-set-list')));
    expect(set.right, greaterThan(screen.width * 0.3));

    // The middle of the screen shows the control bar.
    await tester.tapAt(screen.center);
    await tester.pump();
    expect(find.byKey(const Key('live-exit')), findsOneWidget);
    await tester.tapAt(screen.center);
    await tester.pump();
    expect(find.byKey(const Key('live-exit')), findsNothing);

    // The right third turns forward: the song map scrolls first if it
    // does not fit (as a song does, ADR-0007), then the next song.
    for (var i = 0; i < 5 && find.text('2 / 2').evaluate().isEmpty; i++) {
      await tester.tapAt(Offset(screen.width * 0.85, screen.center.dy));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('2 / 2'), findsOneWidget);

    // The left third below the band turns back; the band itself does not
    // turn (#2010).
    await tester.tapAt(Offset(screen.left + 12, band.top + 12));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('2 / 2'), findsOneWidget);
    await tester.tapAt(Offset(screen.left + 12, set.bottom - 40));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('1 / 2'), findsOneWidget);

    // The set list keeps its taps.
    await tester.tap(find.byKey(const Key('drum-set-1')));
    await tester.pump();
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('phone portrait: beat above, the set below, no song map (#421)', (
    tester,
  ) async {
    final app = await open(
      tester,
      {'instrument': 'drums', 'clickStart': 'manual'},
      landscape: false,
      phone: true,
    );
    await tester.pump();
    expect(find.byKey(const Key('drum-panel')), findsOneWidget);
    expect(find.byKey(const Key('song-map')), findsNothing);
    final beat = tester.getRect(find.byKey(const Key('large-beat')));
    final set = tester.getRect(find.byKey(const Key('drum-set-list')));
    expect(beat.bottom, lessThanOrEqualTo(set.top));
    // The beat takes a third of the height, the set two (#965).
    final panel = tester.getRect(find.byKey(const Key('drum-panel')));
    final switchTop = tester
        .getRect(find.byKey(const Key('drum-panel-view')))
        .top;
    expect((switchTop - 8 - panel.top) / panel.height, closeTo(1 / 3, 0.01));
    // The panel is the whole stage.
    final screen = tester.getRect(find.byType(LiveScreen));
    expect(
      tester.getRect(find.byKey(const Key('drum-panel'))).width,
      screen.width,
    );
    // The dots only in the large beat.
    expect(find.byKey(const Key('beat-dots')), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    // Narrow: tempo and time signature below the title (#1719).
    final title = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('drum-set-0')),
        matching: find.text('One'),
      ),
    );
    final details = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('drum-set-0')),
        matching: find.text('♩. = 96 · 6/8'),
      ),
    );
    expect(details.top, greaterThanOrEqualTo(title.bottom));

    // A tap on a song of the set turns to it.
    await tester.tap(find.byKey(const Key('drum-set-1')));
    await tester.pump();
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);

    // The page turner turns songs, there is no song map to scroll.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.pump();
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pump();
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);

    // The middle of an empty area shows the control bar, to leave.
    await tester.tapAt(Offset(screen.center.dx, set.bottom - 40));
    await tester.pump();
    expect(find.byKey(const Key('live-exit')), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('phone landscape: beat left, the set right, no next line '
      '(#421)', (tester) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    }, phone: true);
    await tester.pump();
    expect(find.byKey(const Key('drum-panel')), findsOneWidget);
    expect(find.byKey(const Key('song-map')), findsNothing);
    final beat = tester.getRect(find.byKey(const Key('large-beat')));
    final set = tester.getRect(find.byKey(const Key('drum-set-list')));
    expect(beat.right, lessThanOrEqualTo(set.left));
    // The set shows what comes next: no line below.
    expect(find.byKey(const Key('live-info')), findsNothing);
    expect(find.textContaining('Next'), findsNothing);

    await tester.tap(find.byKey(const Key('drum-set-1')));
    await tester.pump();
    await tester.pump();
    expect(
      tester.widget<ListTile>(find.byKey(const Key('drum-set-1'))).selected,
      isTrue,
    );
    await app.dispose(tester);
  });
  testWidgets('phone portrait: the segmented button switches the set for the '
      'song map, the beat stays (#952)', (tester) async {
    final app = await open(
      tester,
      {'instrument': 'drums', 'clickStart': 'manual'},
      landscape: false,
      phone: true,
    );
    await tester.pump();
    // The set by default.
    expect(find.byKey(const Key('drum-panel-view')), findsOneWidget);
    expect(find.byKey(const Key('drum-set-list')), findsOneWidget);
    expect(find.byKey(const Key('song-map')), findsNothing);

    await tester.tap(find.text('Song map'));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('drum-set-list')), findsNothing);
    expect(find.byKey(const Key('song-map')), findsOneWidget);
    expect(find.text('„Amazing grace“'), findsOneWidget);
    expect(find.text('Toms, four bars'), findsOneWidget);
    // The beat stays above, its dots only there.
    final beat = tester.getRect(find.byKey(const Key('large-beat')));
    final map = tester.getRect(find.byKey(const Key('song-map')));
    expect(beat.bottom, lessThanOrEqualTo(map.top));
    expect(find.byKey(const Key('beat-dots')), findsOneWidget);
    // The beat takes a third of the height, the song map two (#961).
    final panel = tester.getRect(find.byKey(const Key('drum-panel')));
    final switchTop = tester
        .getRect(find.byKey(const Key('drum-panel-view')))
        .top;
    expect((switchTop - 8 - panel.top) / panel.height, closeTo(1 / 3, 0.01));
    // Remembered on the device.
    expect(app.prefs.getString('drumPanelView'), 'songMap');

    // The page turner still turns songs: the next song's map.
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pump();
    await tester.pump();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('„Amazing grace“'), findsNothing);

    // A tap in the middle of the song map shows the control bar.
    final screen = tester.getRect(find.byType(LiveScreen));
    await tester.tapAt(Offset(screen.center.dx, map.center.dy));
    await tester.pump();
    expect(find.byKey(const Key('live-exit')), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a small phone: the beat fits in its third (#961)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(
      prefs: {
        'language': 'en',
        'instrument': 'drums',
        'clickStart': 'manual',
        'drumPanelView': 'songMap',
      },
    );
    final items = (await tester.runAsync(() async {
      final id = await app.songs.createSong(source: first);
      return [LiveItem.song((await app.songs.getSong(id))!)];
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pump();
    await tester.pump();
    // No overflow (the test fails on one); the beat stays above the map.
    expect(find.byKey(const Key('large-beat-toggle')), findsOneWidget);
    final toggle = tester.getRect(find.byKey(const Key('large-beat-toggle')));
    final view = tester.getRect(find.byKey(const Key('drum-panel-view')));
    expect(toggle.bottom, lessThanOrEqualTo(view.top));
    await app.dispose(tester);
  });

  testWidgets('phone landscape: the song map right of the beat, its tap zones '
      'are thirds of the part beside the beat (#952, #2010)', (tester) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
      'drumPanelView': 'songMap',
    }, phone: true);
    await tester.pump();
    final beat = tester.getRect(find.byKey(const Key('large-beat')));
    final map = tester.getRect(find.byKey(const Key('song-map')));
    expect(beat.right, lessThanOrEqualTo(map.left));
    expect(find.byKey(const Key('drum-set-list')), findsNothing);
    // The right third of the stage turns forward, also on the song map.
    final screen = tester.getRect(find.byType(LiveScreen));
    await tester.tapAt(Offset(screen.width * 0.9, map.center.dy));
    await tester.pump();
    await tester.pump();
    expect(find.text('„Amazing grace“'), findsNothing);
    // The left third of that part turns back.
    await tester.tapAt(Offset(map.left + 20, map.center.dy));
    await tester.pump();
    await tester.pump();
    expect(find.text('„Amazing grace“'), findsOneWidget);
    // The middle of the song map: the controls.
    await tester.tapAt(map.center);
    await tester.pump();
    expect(find.byKey(const Key('live-exit')), findsOneWidget);
    // The bar at the top covers the switch while the controls are open
    // (#1657); a tap in the middle, above the control bar, closes them.
    await tester.tapAt(Offset(map.center.dx, map.top + 20));
    await tester.pump();
    expect(find.byKey(const Key('live-exit')), findsNothing);
    // Back to the set.
    await tester.tap(find.text('Set'));
    await tester.pump();
    expect(find.byKey(const Key('drum-set-list')), findsOneWidget);
    expect(find.byKey(const Key('song-map')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('wide screens keep the song map beside the panel, without the '
      'switch (#952)', (tester) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    });
    expect(find.byKey(const Key('song-map')), findsOneWidget);
    expect(find.byKey(const Key('drum-panel-view')), findsNothing);
    await app.dispose(tester);
  });

  // The control bar of the drummer view (#1757): the chord sheet is not
  // shown, so its controls are left out also on wide screens, and the font
  // changes the set list and the song map.
  Future<void> openControls(WidgetTester tester) async {
    final screen = tester.getRect(find.byType(LiveScreen));
    await tester.tapAt(screen.center);
    await tester.pump();
    expect(find.byKey(const Key('live-exit')), findsOneWidget);
  }

  double heightOf(WidgetTester tester, Finder text) =>
      tester.getRect(text).height;

  testWidgets('wide: no controls of the chord sheet in the control bar; the '
      'font scales the set and the song map (#1757)', (tester) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    });
    await tester.pump();
    final setTitle = find.descendant(
      of: find.byKey(const Key('drum-set-0')),
      matching: find.text('One'),
    );
    final cue = find.text('Toms, four bars');
    final setBefore = heightOf(tester, setTitle);
    final cueBefore = heightOf(tester, cue);
    await openControls(tester);
    // The chord sheet's controls.
    expect(find.byKey(const Key('live-chord-view')), findsNothing);
    expect(find.byKey(const Key('live-capo')), findsNothing);
    expect(find.byKey(const Key('verse-chords-button')), findsNothing);
    expect(find.byType(KeyPicker), findsNothing);
    expect(find.byKey(const Key('live-annotations-visible')), findsNothing);
    // The set and the tempo stay.
    expect(find.byTooltip('Set overview'), findsOneWidget);
    expect(find.byType(StageTempoControls), findsOneWidget);

    // The font menu without fitting and the space for notes.
    await tester.tap(find.byKey(const Key('live-font')));
    await tester.pump();
    expect(find.byKey(const Key('live-font-fit')), findsNothing);
    expect(find.byKey(const Key('live-note-space')), findsNothing);
    await tester.tap(find.byKey(const Key('live-font-larger')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('live-font-larger')));
    await tester.pump();
    expect(app.prefs.getDouble('drumFontScale'), closeTo(1.2, 0.001));
    expect(heightOf(tester, setTitle), greaterThan(setBefore * 1.1));
    expect(heightOf(tester, cue), greaterThan(cueBefore * 1.1));

    await app.dispose(tester);
  });

  testWidgets('phone: the font menu also beside the set (#1757)', (
    tester,
  ) async {
    final app = await open(
      tester,
      {'instrument': 'drums', 'clickStart': 'manual', 'drumFontScale': 0.8},
      landscape: false,
      phone: true,
    );
    await tester.pump();
    final setTitle = find.descendant(
      of: find.byKey(const Key('drum-set-0')),
      matching: find.text('One'),
    );
    final before = heightOf(tester, setTitle);
    await tester.tap(find.byKey(const Key('drum-panel-controls')));
    await tester.pump();
    expect(find.byType(KeyPicker), findsNothing);
    expect(find.byKey(const Key('live-capo')), findsNothing);
    await tester.tap(find.byKey(const Key('live-font')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('live-font-smaller')));
    await tester.pump();
    expect(app.prefs.getDouble('drumFontScale'), closeTo(0.7, 0.001));
    await tester.pump();
    expect(heightOf(tester, setTitle), lessThan(before));
    await app.dispose(tester);
  });

  // The whole beat area is the start and stop button (#2010).
  for (final (name, phone, landscape) in [
    ('wide', false, true),
    ('tablet in portrait', false, false),
    ('phone portrait', true, false),
    ('phone landscape', true, true),
  ]) {
    testWidgets('$name: a touch anywhere in the beat area starts and stops '
        'the beat and never turns (#2010)', (tester) async {
      final app = await open(
        tester,
        {'instrument': 'drums', 'clickStart': 'manual'},
        phone: phone,
        landscape: landscape,
      );
      await tester.pump();
      final area = tester.getRect(find.byKey(const Key('large-beat-toggle')));
      final screen = tester.getRect(find.byType(LiveScreen));
      // As large as the room of the beat: the band, a third or the half.
      expect(
        area.width * area.height,
        greaterThan(screen.width * screen.height * 0.2),
      );
      Finder running() => find.descendant(
        of: find.byKey(const Key('large-beat-toggle')),
        matching: find.text('Stop the beat'),
      );
      for (final point in [
        area.topLeft + const Offset(3, 3),
        area.topRight + const Offset(-3, 3),
        area.center,
        area.bottomRight + const Offset(-3, -3),
      ]) {
        for (final on in [true, false]) {
          await tester.tapAt(point);
          await tester.pump();
          expect(running(), on ? findsOneWidget : findsNothing);
          await tester.pump(BeatToggleArea.guard);
        }
      }
      // The first song is still on stage, without the controls.
      expect(
        find.descendant(of: find.byType(LargeBeat), matching: find.text('6/8')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('live-exit')), findsNothing);
      await app.dispose(tester);
    });
  }

  testWidgets('the beat area acts on touch down, also when the finger slips, '
      'and ignores a bounce (#2010)', (tester) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    });
    await tester.pump();
    final area = find.byKey(const Key('large-beat-toggle'));
    final stop = find.descendant(
      of: area,
      matching: find.text('Stop the beat'),
    );
    final finger = await tester.startGesture(tester.getCenter(area));
    await tester.pump();
    expect(stop, findsOneWidget);
    await finger.moveBy(const Offset(60, 10));
    await finger.up();
    await tester.pump(const Duration(milliseconds: 100));
    // A bounce does not stop it again.
    await tester.tap(area);
    await tester.pump();
    expect(stop, findsOneWidget);
    await tester.pump(BeatToggleArea.guard);
    await tester.tap(area);
    await tester.pump();
    expect(stop, findsNothing);
    await tester.pump(BeatToggleArea.guard);
    await app.dispose(tester);
  });

  testWidgets('phone landscape: holding the progress bar below the beat jumps, '
      'it does not start the beat (#2010)', (tester) async {
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    }, phone: true);
    await tester.pump();
    final area = tester.getRect(find.byKey(const Key('large-beat-toggle')));
    final finger = await tester.startGesture(
      area.bottomLeft + const Offset(30, -6),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('live-set-progress-scrub')), findsOneWidget);
    await finger.up();
    await tester.pump();
    expect(find.text('Stop the beat'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the beat area is one button for screen readers (#2010)', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final app = await open(tester, {
      'instrument': 'drums',
      'clickStart': 'manual',
    });
    await tester.pump();
    final node = find.semantics.byLabel(RegExp('^Start the beat'));
    expect(node, findsOne);
    tester.semantics.tap(node);
    await tester.pump();
    await tester.pump();
    expect(find.semantics.byLabel(RegExp('^Stop the beat')), findsOne);
    await tester.pump(BeatToggleArea.guard);
    semantics.dispose();
    await app.dispose(tester);
  });

  testWidgets('without a tempo a tap on the beat area does nothing (#2010)', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'instrument': 'drums'},
    );
    final items = (await tester.runAsync(() async {
      return [
        for (final source in ['{title: Free}\n[C]Free', second])
          LiveItem.song(
            (await app.songs.getSong(
              await app.songs.createSong(source: source),
            ))!,
          ),
      ];
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pump();
    await tester.pump();
    final band = tester.getRect(find.byKey(const Key('drum-band')));
    for (final x in [0.1, 0.5, 0.9]) {
      await tester.tapAt(Offset(band.width * x, band.center.dy));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.byKey(const Key('live-exit')), findsNothing);
    }
    expect(app.clickOutput.plays, isEmpty);
    await app.dispose(tester);
  });

  testWidgets('phone: the button beside the switch opens the controls, also '
      'with a set that fills the screen (#2010)', (tester) async {
    for (final landscape in [false, true]) {
      final app = await open(
        tester,
        {'instrument': 'drums', 'clickStart': 'manual'},
        phone: true,
        landscape: landscape,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('drum-panel-controls')));
      await tester.pump();
      expect(find.byKey(const Key('live-exit')), findsOneWidget);
      // The song on stage, tapped in the set, closes them.
      await tester.tap(find.byKey(const Key('drum-set-0')));
      await tester.pump();
      expect(find.byKey(const Key('live-exit')), findsNothing);
      await app.dispose(tester);
    }
  });

  testWidgets('other instruments keep the controls of the chord sheet '
      '(#1757)', (tester) async {
    final app = await open(tester, {'instrument': 'guitar'});
    final screen = tester.getRect(find.byType(LiveScreen));
    await tester.tapAt(screen.center);
    await tester.pump();
    expect(find.byKey(const Key('live-chord-view')), findsOneWidget);
    expect(find.byKey(const Key('live-capo')), findsOneWidget);
    expect(find.byType(KeyPicker), findsOneWidget);
    await tester.tap(find.byKey(const Key('live-font')));
    await tester.pump();
    expect(find.byKey(const Key('live-note-space')), findsOneWidget);
    await app.dispose(tester);
  });
}
