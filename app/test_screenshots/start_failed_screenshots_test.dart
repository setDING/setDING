// Screenshot of the screen shown when the app could not start (#2043). See
// screenshot_support.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart' show NewerDatabaseException;
import 'package:setding/ui/start_failed.dart';

import '../test/test_app.dart';
import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  for (final lang in ['de', 'en']) {
    screenshotTest('start failed $lang', (tester) async {
      useTabletSize(tester);
      tester.platformDispatcher.localesTestValue = [Locale(lang)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(
        const RepaintBoundary(
          child: StartFailedApp(
            error: 'SqliteException(13): database or disk is full',
          ),
        ),
      );
      await shot(tester, '${lang}_73_start_failed');
    });

    screenshotTest('start failed newer data $lang', (tester) async {
      useTabletSize(tester);
      tester.platformDispatcher.localesTestValue = [Locale(lang)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(
        const RepaintBoundary(
          child: StartFailedApp(error: NewerDatabaseException(70, 68)),
        ),
      );
      await shot(tester, '${lang}_75_start_failed_newer');
    });
  }
}
