// Screenshot of the tuner (ADR-0085). See screenshot_support.dart.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

    screenshotTest('tuner_reference $lang', (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'guitar',
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const TunerScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tuner-reference')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '432');
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_60b_tuner_reference');
      await app.dispose(tester);
    });
  }

  // The menu of tunings with an own one, and the editor of a tuning (#1835).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    final own = jsonEncode([
      {
        'id': 'custom-low-g',
        'name': dark ? 'Ukulele, low G' : 'Ukulele, tiefes G',
        'strings': [55, 60, 64, 69],
      },
    ]);
    Future<TestApp> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'guitar',
          'customTunings': own,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const TunerScreen()),
        ),
      );
      await tester.pumpAndSettle();
      return app;
    }

    screenshotTest('tuner tunings $lang', (tester) async {
      final app = await open(tester);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      // The end of the menu: the own tuning and the entry to edit them.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('tuner-tuning-edit')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_60c_tuner_tunings');
      await app.dispose(tester);
    });

    screenshotTest('tuner tuning editor $lang', (tester) async {
      final app = await open(tester);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      // The menu builds its entries lazily: scroll it to the end.
      final edit = find.byKey(const ValueKey('tuner-tuning-edit'));
      await tester.scrollUntilVisible(
        edit,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tuning-custom-low-g')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_60d_tuner_tuning_editor');
      await app.dispose(tester);
    });
  }
}
