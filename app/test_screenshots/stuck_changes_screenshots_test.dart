// Screenshot of the changes the server keeps failing on (#2060). See
// screenshot_support.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/settings_screen.dart';

import '../test/sync_ui_test.dart' show syncNow;
import '../test/test_app.dart';

import 'screenshot_support.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('stuck changes $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'currentBandId': 'b1',
        },
        user: _ann,
      );
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await syncNow(tester);
      final song = (await tester.runAsync(() async {
        final id = await TestApp.songsIn(
          app,
          'o1',
        ).createSong(source: '{title: Morning Light}');
        await SetRepository(
          app.db,
          app.storage,
          bandId: 'b1',
        ).createSet(name: lang == 'de' ? 'Sommerfest' : 'Summer party');
        await app.db.customStatement(
          "UPDATE sync_outbox SET failures = 5, last_error = 'server'",
        );
        return id;
      }))!;
      await openSettingsCategory(tester, SettingsCategory.account);
      final menu = find.byKey(ValueKey('stuck-menu-songs-$song'));
      await tester.scrollUntilVisible(
        menu,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(menu);
      await shot(tester, '${lang}_74_stuck_changes');
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await app.dispose(tester);
    });
  }
}
