// Screenshot of an order for now in the set overview of live mode, for
// those who may not edit the set (#1732). See screenshot_support.dart.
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
    screenshotTest('temporary order in live mode $lang', (tester) async {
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
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getRect(find.byType(PageView)).center);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.format_list_numbered));
      await tester.pumpAndSettle();

      // A member moves the last song up to second place in the rehearsal.
      final handles = find.byIcon(Icons.drag_handle);
      final height = tester.getSize(find.byType(ListTile).first).height;
      final gesture = await tester.startGesture(
        tester.getCenter(handles.at(3)),
      );
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, -height * 2 / 10));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live-order-temporary')), findsOneWidget);
      await shot(tester, '${lang}_70c_live_temporary_order');
      await app.dispose(tester);
    });
  }
}
