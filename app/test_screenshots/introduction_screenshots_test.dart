// Screenshots of the welcome pages on the first start (ADR-0076).
// See screenshot_support.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/introduction/introduction_screen.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('introduction $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const IntroductionScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_65_introduction');

      // The page about sets, with its picture loaded.
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(const Key('introduction-next')));
        await tester.pumpAndSettle();
      }
      final context = tester.element(find.byType(IntroductionScreen));
      await tester.runAsync(
        () => precacheImage(
          AssetImage(introductionPicture('set', lang)),
          context,
        ),
      );
      await shot(tester, '${lang}_65b_introduction_sets');
      await app.dispose(tester);
    });
  }
}
