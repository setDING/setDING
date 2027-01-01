import 'package:chordpro/chordpro.dart' show Subdivision;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// Beat and click settings of the drummer mode (ADR-0026, #334).
void main() {
  group('defaults follow the instrument', () {
    test('drums: beat, click, edge flash, song map, automatic start', () {
      const s = AppSettings(instrument: 'drums');
      expect(s.isDrums, isTrue);
      expect(s.showBeat, isTrue);
      expect(s.playClick, isTrue);
      expect(s.showEdgeFlash, isTrue);
      expect(s.showSongMap, isTrue);
      expect(s.beatStart, ClickStart.automatic);
      expect(s.beatEnabled, isTrue);
      expect(AppSettings.instruments, contains('drums'));
    });

    test('other instruments: off, manual start, no drum-only features', () {
      const s = AppSettings(instrument: 'guitar');
      expect(s.showBeat, isFalse);
      expect(s.playClick, isFalse);
      expect(s.beatStart, ClickStart.manual);
      expect(s.beatEnabled, isFalse);
      final on = s.copyWith(
        beatDisplay: true,
        click: true,
        edgeFlash: true,
        songMap: true,
      );
      expect(on.showBeat, isTrue);
      expect(on.playClick, isTrue);
      expect(on.showEdgeFlash, isFalse);
      expect(on.showSongMap, isFalse);
    });

    test('a choice made for drums can switch a default off', () {
      final s = const AppSettings(
        instrument: 'Drums ',
      ).copyWith(click: false, songMap: false, clickStart: ClickStart.manual);
      expect(s.playClick, isFalse);
      expect(s.showSongMap, isFalse);
      expect(s.beatStart, ClickStart.manual);
    });
  });

  test('stored as JSON; unset choices stay unset', () {
    final unset = const AppSettings(instrument: 'drums').toJson();
    expect(unset.containsKey('click'), isFalse);
    expect(unset.containsKey('clickStart'), isFalse);
    expect(
      AppSettings.fromJson(unset).clickInBackground,
      ClickInBackground.stop,
    );

    final json = const AppSettings(instrument: 'drums')
        .copyWith(
          click: false,
          clickStart: ClickStart.manual,
          clickDuration: ClickDuration.countIn,
          clickInBackground: ClickInBackground.keepPlaying,
          countInBars: 1,
          clickVolume: 0.5,
          clickAccent: false,
          clickSound: ClickSound.woodblock,
          clickSubdivision: Subdivision.sixteenths,
          audioLatencyMs: 180,
          songMap: false,
        )
        .toJson();
    final loaded = AppSettings.fromJson(json);
    expect(loaded.playClick, isFalse);
    expect(loaded.beatStart, ClickStart.manual);
    expect(loaded.clickDuration, ClickDuration.countIn);
    expect(loaded.clickInBackground, ClickInBackground.keepPlaying);
    expect(loaded.countInBars, 1);
    expect(loaded.clickVolume, 0.5);
    expect(loaded.clickAccent, isFalse);
    expect(loaded.clickSound, ClickSound.woodblock);
    expect(loaded.clickSubdivision, Subdivision.sixteenths);
    expect(json['clickSubdivision'], 'sixteenths');
    expect(loaded.audioLatencyMs, 180);
    expect(loaded.showSongMap, isFalse);
    expect(loaded.beatDisplay, isNull);
    expect(loaded.showBeat, isTrue);
  });

  test('the pitch of the click stays within an octave (#2185)', () {
    expect(AppSettings.fromJson(const {}).clickPitch, 0);
    for (final (sound, key) in [
      (ClickSound.click, 'pitchClick'),
      (ClickSound.woodblock, 'pitchWoodblock'),
      (ClickSound.beep, 'pitchBeep'),
    ]) {
      int pitch(Object? v) =>
          AppSettings.fromJson({'clickSound': sound.name, key: v}).clickPitch;
      expect(pitch('high'), 0);
      expect(pitch(7), 7);
      expect(pitch(40), 12);
      expect(pitch(-40), -12);
    }
  });

  test('every click sound has its own pitch (#2185)', () {
    var s = const AppSettings();
    for (final (i, sound) in ClickSound.values.indexed) {
      s = s.withPitch(sound, i + 1);
    }
    for (final (i, sound) in ClickSound.values.indexed) {
      expect(s.copyWith(clickSound: sound).clickPitch, i + 1);
    }
  });

  test('the subdivision of older versions was a boolean (#698)', () {
    expect(
      AppSettings.fromJson({'clickSubdivision': true}).clickSubdivision,
      Subdivision.eighths,
    );
    expect(
      AppSettings.fromJson({'clickSubdivision': false}).clickSubdivision,
      Subdivision.standard,
    );
    expect(
      AppSettings.fromJson({'clickSubdivision': 'quintuplets'})
          .clickSubdivision,
      Subdivision.standard,
    );
  });

  test('a stored "off" is the standard, main beats only stays (#1966)', () {
    expect(const AppSettings().clickSubdivision, Subdivision.standard);
    // `off` was the default and stored without being chosen.
    expect(
      AppSettings.fromJson({'clickSubdivision': 'off'}).clickSubdivision,
      Subdivision.standard,
    );
    for (final s in Subdivision.values) {
      final json = AppSettings(clickSubdivision: s).toJson();
      expect(json['clickSubdivision'], isNot('off'));
      expect(AppSettings.fromJson(json).clickSubdivision, s, reason: s.name);
    }
  });

  test('subdivisions of the beat display: stored, resolved (#1743)', () {
    const s = AppSettings(instrument: 'drums');
    expect(s.beatSubdivision, BeatSubdivision.off);
    final shown = s.copyWith(beatSubdivision: BeatSubdivision.asClick);
    final loaded = AppSettings.fromJson(shown.toJson());
    expect(loaded.beatSubdivision, BeatSubdivision.asClick);
    expect(shown.toJson()['beatSubdivision'], 'asClick');
    expect(AppSettings.scopes['beatSubdivision'], SettingSyncScope.personal);
    expect(
      AppSettings.fromJson({'beatSubdivision': 'quintuplets'}).beatSubdivision,
      BeatSubdivision.off,
    );
    // As the click: the click's subdivision of the song; else a fixed one.
    expect(
      BeatSubdivision.asClick.resolve(Subdivision.triplets),
      Subdivision.triplets,
    );
    expect(BeatSubdivision.off.resolve(Subdivision.eighths), Subdivision.off);
    expect(
      BeatSubdivision.sixteenths.resolve(Subdivision.off),
      Subdivision.sixteenths,
    );
    // The song's subdivision is offered when it is shown, even without
    // the click.
    final quiet = shown.copyWith(click: false);
    expect(quiet.usesClickSubdivision, isTrue);
    expect(
      quiet
          .copyWith(beatSubdivision: BeatSubdivision.eighths)
          .usesClickSubdivision,
      isFalse,
    );
  });

  test('style of the subdivisions: stored, dots by default (#1744)', () {
    const s = AppSettings();
    expect(s.beatSubdivisionStyle, BeatSubdivisionStyle.dots);
    final rings = s.copyWith(beatSubdivisionStyle: BeatSubdivisionStyle.rings);
    expect(rings.toJson()['beatSubdivisionStyle'], 'rings');
    expect(
      AppSettings.fromJson(rings.toJson()).beatSubdivisionStyle,
      BeatSubdivisionStyle.rings,
    );
    expect(
      AppSettings.scopes['beatSubdivisionStyle'],
      SettingSyncScope.personal,
    );
    expect(
      AppSettings.fromJson({'beatSubdivisionStyle': 'stars'})
          .beatSubdivisionStyle,
      BeatSubdivisionStyle.dots,
    );
  });

  test('the pie: a style, filled in steps by default (#1745)', () {
    const s = AppSettings(beatSubdivisionStyle: BeatSubdivisionStyle.pie);
    expect(s.beatPieFlowing, isFalse);
    final flowing = AppSettings.fromJson(
      s.copyWith(beatPieFlowing: true).toJson(),
    );
    expect(flowing.beatSubdivisionStyle, BeatSubdivisionStyle.pie);
    expect(flowing.beatPieFlowing, isTrue);
    expect(AppSettings.scopes['beatPieFlowing'], SettingSyncScope.personal);
  });

  test('the bouncing ball: a style (#1746)', () {
    const s = AppSettings(beatSubdivisionStyle: BeatSubdivisionStyle.ball);
    expect(
      AppSettings.fromJson(s.toJson()).beatSubdivisionStyle,
      BeatSubdivisionStyle.ball,
    );
  });

  test('personal, except volume and audio delay (ADR-0027)', () {
    expect(AppSettings.scopes['click'], SettingSyncScope.personal);
    expect(AppSettings.scopes['clickStart'], SettingSyncScope.personal);
    expect(AppSettings.scopes['songMap'], SettingSyncScope.personal);
    expect(AppSettings.scopes['clickVolume'], SettingSyncScope.device);
    // Above 100 % is kept (#1789).
    expect(AppSettings.fromJson({'clickVolume': 1.5}).clickVolume, 1.5);
    expect(AppSettings.scopes['audioLatencyMs'], SettingSyncScope.device);
  });

  test('out-of-range or wrong values give the defaults', () {
    final loaded = AppSettings.fromJson({
      'countInBars': 9,
      'clickVolume': 3.0,
      'audioLatencyMs': 5000,
      'clickStart': 'sometimes',
      'click': 'yes',
    });
    expect(loaded.countInBars, 2);
    expect(loaded.clickVolume, AppSettings.maxClickVolume);
    expect(loaded.audioLatencyMs, AppSettings.maxAudioLatencyMs);
    expect(loaded.clickStart, isNull);
    expect(loaded.click, isNull);
  });

  testWidgets('beat and click among the musician settings, volume and '
      'delay on the device', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'instrument': 'guitar'},
    );
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();

    Future<void> category(String name) => tapSettingsCategory(tester, name);

    Future<void> show(String key, {double delta = 200}) async {
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        delta,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
    }

    await category('musician');
    await show('settings-click');
    expect(find.byKey(const Key('settings-song-map')), findsNothing);
    expect(find.byKey(const Key('settings-edge-flash')), findsNothing);
    await tester.tap(find.byKey(const Key('settings-click')));
    await tester.pumpAndSettle();
    expect(app.personal()['click'], isTrue);

    await category('live');
    await show('settings-audio-latency');
    expect(find.byKey(const Key('settings-click-volume')), findsOneWidget);
    expect(find.text('0 ms'), findsOneWidget);

    await category('musician');
    await tester.tap(find.text('Drums'));
    await tester.pumpAndSettle();
    expect(app.personal()['instrument'], 'drums');
    await show('settings-song-map');
    await show('settings-edge-flash', delta: -200);
    expect(find.byKey(const Key('settings-edge-flash')), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('Space for the beat: offered with a beat, kept on the device '
      '(#969)', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'instrument': 'guitar'},
    );
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    await tapSettingsCategory(tester, 'live');
    expect(find.byKey(const Key('settings-space-starts-beat')), findsNothing);

    await tapSettingsCategory(tester, 'musician');
    await tester.tap(find.text('Drums'));
    await tester.pumpAndSettle();
    await tapSettingsCategory(tester, 'live');
    final tile = find.byKey(const Key('settings-space-starts-beat'));
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(app.prefs.getBool('spaceStartsBeat'), isTrue);
    expect(app.personal().containsKey('spaceStartsBeat'), isFalse);
    await app.dispose(tester);
  });

  /// Opens the settings and starts measuring the audio delay.
  Future<TestApp> openCalibration(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'instrument': 'drums'},
    );
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    await tapSettingsCategory(tester, 'live');
    await tester.pumpAndSettle();
    final measure = find.byKey(const Key('settings-audio-latency-measure'));
    await tester.scrollUntilVisible(
      measure,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    // Built with its section, maybe still below the screen.
    await tester.ensureVisible(measure);
    await tester.pumpAndSettle();
    await tester.tap(measure);
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('the audio delay is measured by tapping along (#332)', (
    tester,
  ) async {
    final app = await openCalibration(tester);
    final out = app.clickOutput;
    final start = out.plays.single.at;
    expect(out.plays.single.until, isNull);
    // 100 BPM: a beat every 600 ms; the taps come 120 ms after the beats.
    for (var i = 1; i <= 10; i++) {
      out.time = start + Duration(milliseconds: i * 600 + 120);
      await tester.tap(find.byKey(const Key('latency-tap')));
      await tester.pump();
    }
    expect(find.text('Measured: 120 ms'), findsOneWidget);
    await tester.tap(find.byKey(const Key('latency-apply')));
    await tester.pumpAndSettle();
    expect(app.prefs.getInt('audioLatencyMs'), 120);
    expect(out.stops, isNotEmpty);
    await app.dispose(tester);
  });

  // Regression test for #2019: the dialog read the clock of the audio
  // engine only at the taps, so its offset was taken from a handful of
  // readings and the delay came out too small.
  testWidgets('the calibration keeps the clock of the click measured', (
    tester,
  ) async {
    final app = await openCalibration(tester);
    final out = app.clickOutput;
    expect(out.awake, isTrue);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(out.awake, isFalse);
    await app.dispose(tester);
  });

  // Regression test for #2013: the tap counted when the finger was lifted,
  // so the time it stayed down was added to the delay.
  testWidgets('a tap of the calibration counts when it touches', (
    tester,
  ) async {
    final app = await openCalibration(tester);
    final out = app.clickOutput;
    final start = out.plays.single.at;
    final button = find.byKey(const Key('latency-tap'));
    for (var i = 1; i <= 10; i++) {
      out.time = start + Duration(milliseconds: i * 600 + 120);
      final finger = await tester.startGesture(tester.getCenter(button));
      await tester.pump();
      // Counted once, at the touch; held for 80 ms.
      expect(find.text('$i taps'), i < 10 ? findsAny : findsNothing);
      out.time = out.time + const Duration(milliseconds: 80);
      await finger.up();
      await tester.pump();
    }
    expect(find.text('Measured: 120 ms'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the calibration can be tapped with the keyboard (#2013)', (
    tester,
  ) async {
    final app = await openCalibration(tester);
    final out = app.clickOutput;
    final start = out.plays.single.at;
    final button = find.byKey(const Key('latency-tap'));
    // A touch that slides off the button is a tap, too, and does not
    // swallow the next key.
    out.time = start + const Duration(milliseconds: 720);
    final finger = await tester.startGesture(tester.getCenter(button));
    await finger.moveBy(const Offset(0, 300));
    await finger.up();
    await tester.pump();
    Focus.of(
      tester.element(find.descendant(of: button, matching: find.byType(Text))),
    ).requestFocus();
    await tester.pump();
    for (var i = 2; i <= 10; i++) {
      out.time = start + Duration(milliseconds: i * 600 + 120);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
    }
    expect(find.text('Measured: 120 ms'), findsOneWidget);
    await app.dispose(tester);
  });
}
