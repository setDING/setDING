// Screenshot of the tuner (ADR-0085). See screenshot_support.dart.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/tuner/tuner_screen.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('tuner $lang', (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': dark ? 'bass' : 'guitar',
          'bassStrings': 5,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const TunerScreen()),
        ),
      );
      await tester.pumpAndSettle();
      app.microphone.play(dark ? 55 : 108.6);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_60_tuner');
      await app.dispose(tester);
    });
  }
}
