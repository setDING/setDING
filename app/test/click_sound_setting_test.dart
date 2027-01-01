import 'dart:async';

import 'package:chordpro/chordpro.dart' hide Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/audio/click_sound.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/settings/click_sound_setting.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// The sample of the click sound in the settings (ADR-0026, #2074).
void main() {
  Future<TestApp> open(WidgetTester tester) async {
    final app = await TestApp.create(
      prefs: {
        'language': 'en',
        'instrument': 'drums',
        'clickVolume': 0.5,
        'clickAccent': false,
        'clickSubdivision': 'eighths',
      },
    );
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    final category = find.byKey(const Key('settings-category-musician'));
    await tester.tap(category);
    await tester.pumpAndSettle();
    final listen = find.byKey(const Key('settings-click-sound-listen'));
    await tester.scrollUntilVisible(
      listen,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    // The whole tile, with the choices above the button.
    await tester.ensureVisible(find.byKey(const Key('settings-click-sound')));
    await tester.pumpAndSettle();
    return app;
  }

  // The bar as live mode plays it with these settings.
  List<int> barOf(ClickSound sound, {int pitch = 0}) => renderClickBar(
    Meter.common,
    120,
    sound: sound,
    pitch: pitch,
    accent: false,
    subdivision: Subdivision.eighths,
  );

  testWidgets('a tapped sound plays one bar, the button repeats it', (
    tester,
  ) async {
    final app = await open(tester);
    final out = app.clickOutput;
    expect(out.plays, isEmpty);

    await tester.tap(find.text('Woodblock'));
    await tester.pump();
    final play = out.plays.single;
    expect(out.wavOf(play), barOf(ClickSound.woodblock));
    expect(play.volume, 0.5);
    expect(play.until! - play.at, const Duration(seconds: 2));

    // Freed after the bar, without anybody asking for the position.
    await tester.pump(const Duration(seconds: 3));
    expect(out.unloaded, [play.bar]);

    await tester.tap(find.byKey(const Key('settings-click-sound-listen')));
    await tester.pump();
    expect(out.plays, hasLength(2));
    expect(out.wavOf(out.plays.last), barOf(ClickSound.woodblock));
    await tester.pump(const Duration(seconds: 3));
    expect(out.unloaded, hasLength(2));
    await app.dispose(tester);
  });

  testWidgets('the pitch is stored and plays when the slider is released', (
    tester,
  ) async {
    final app = await open(tester);
    final out = app.clickOutput;
    final tile = find.byKey(const Key('settings-click-pitch'));
    final slider = find.descendant(of: tile, matching: find.byType(Slider));
    final reset = find.byKey(const Key('settings-click-pitch-reset'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    int stored() => tester
        .widget<ClickSoundSetting>(find.byType(ClickSoundSetting))
        .settings
        .clickPitch;
    expect(tester.widget<IconButton>(reset).onPressed, isNull);

    final drag = await tester.startGesture(tester.getCenter(slider));
    await drag.moveBy(const Offset(1000, 0));
    await tester.pump();
    expect(find.descendant(of: tile, matching: find.text('+12')), findsWidgets);
    expect(stored(), 0);
    expect(out.plays, isEmpty);
    await drag.up();
    await tester.pump();
    expect(stored(), 12);
    expect(out.wavOf(out.plays.single), barOf(ClickSound.click, pitch: 12));
    await tester.pump(const Duration(seconds: 3));

    // Another sound has its own pitch.
    await tester.ensureVisible(find.text('Woodblock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Woodblock'));
    await tester.pump();
    expect(out.wavOf(out.plays.last), barOf(ClickSound.woodblock));
    expect(stored(), 0);
    expect(tester.widget<IconButton>(reset).onPressed, isNull);
    await tester.pump(const Duration(seconds: 3));

    // The first sound has kept its pitch.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('settings-click-sound')),
        matching: find.text('Click'),
      ),
    );
    await tester.pump();
    expect(stored(), 12);
    expect(out.wavOf(out.plays.last), barOf(ClickSound.click, pitch: 12));
    await tester.pump(const Duration(seconds: 3));

    await tester.ensureVisible(reset);
    await tester.pumpAndSettle();
    await tester.tap(reset);
    await tester.pump();
    expect(stored(), 0);
    expect(out.wavOf(out.plays.last), barOf(ClickSound.click));
    await tester.pump(const Duration(seconds: 3));
    await app.dispose(tester);
  });

  testWidgets('another sound stops the running sample', (tester) async {
    final app = await open(tester);
    final out = app.clickOutput;
    await tester.tap(find.text('Woodblock'));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.tap(find.text('Beep'));
    await tester.pump();
    expect(out.stops.single.at, Duration.zero);
    expect(out.wavOf(out.plays.last), barOf(ClickSound.beep));
    // The end of the first sample does not cut the second one.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(out.stops, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    expect(out.stops, hasLength(2));
    await app.dispose(tester);
  });

  testWidgets('of several sounds while one loads only the last plays', (
    tester,
  ) async {
    final app = await open(tester);
    final out = app.clickOutput;
    final loading = out.loading = Completer<void>();
    await tester.tap(find.text('Woodblock'));
    await tester.pump();
    await tester.tap(find.text('Beep'));
    await tester.pump();
    loading.complete();
    await tester.pump();
    expect(out.wavOf(out.plays.single), barOf(ClickSound.beep));
    await tester.pump(const Duration(seconds: 3));
    expect(out.unloaded, hasLength(2));
    await app.dispose(tester);
  });

  testWidgets('leaving the settings stops the sample', (tester) async {
    final app = await open(tester);
    final out = app.clickOutput;
    await tester.tap(find.text('Woodblock'));
    await tester.pump();
    expect(out.stops, isEmpty);
    await tester.pumpWidget(app.build(home: const SizedBox()));
    await tester.pumpAndSettle();
    expect(out.stops, hasLength(1));
    await app.dispose(tester);
  });

  testWidgets('nothing plays after leaving while the sample loads', (
    tester,
  ) async {
    final app = await open(tester);
    final out = app.clickOutput;
    final loading = out.loading = Completer<void>();
    await tester.tap(find.text('Woodblock'));
    await tester.pump();
    await tester.pumpWidget(app.build(home: const SizedBox()));
    await tester.pumpAndSettle();
    loading.complete();
    await tester.pumpAndSettle();
    // It was loading, then freed unplayed.
    expect(out.loaded, hasLength(1));
    expect(out.unloaded, hasLength(1));
    expect(out.plays, isEmpty);
    await app.dispose(tester);
  });

  testWidgets('says so without an audio output', (tester) async {
    final app = await open(tester);
    app.clickOutput.available = false;
    await tester.tap(find.byKey(const Key('settings-click-sound-listen')));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('no audio output'), findsOneWidget);
    expect(app.clickOutput.plays, isEmpty);
    await app.dispose(tester);
  });
}
