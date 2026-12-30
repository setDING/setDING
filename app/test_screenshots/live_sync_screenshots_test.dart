// Screenshot of *Sync now* in live mode (ADR-0089). See screenshot_support.dart.
import 'package:setding/data/demo_song.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('sync in live mode $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'currentBandId': 'b1',
        },
        user: _bob,
      );
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, BandRole.member);
      await tester.pumpWidget(app.build(home: const SizedBox()));
      await tester.pumpAndSettle();
      final items = await tester.runAsync(() async {
        final songs = TestApp.songsIn(app, 'o1');
        final ids = [
          await songs.createSong(source: demoSongSource),
          for (final (title, key) in [
            ('Long Road Home', 'G'),
            ('Summer Rain', 'D'),
            ('Last Call', 'E'),
          ])
            await songs.createSong(
              source: '{title: $title}\n{key: $key}\n[$key]Line',
            ),
        ];
        final sets = SetRepository(app.db, app.storage, bandId: 'b1');
        final set = await sets.createSet(name: 'Gig');
        await sets.addSongs(set, ids);
        return [
          for (final (i, v) in (await sets.getItems(set)).indexed)
            LiveItem.song(v.song!, setItemId: v.item.id, setPosition: i),
        ];
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: LiveScreen(items: items!, reload: () async => items),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getRect(find.byType(PageView)).center);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-more')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live-sync-now')), findsOneWidget);
      await shot(tester, '${lang}_70d_live_sync');
      await app.dispose(tester);
    });
  }
}
