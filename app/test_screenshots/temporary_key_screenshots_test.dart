// Screenshot of a key for now in live mode, for those who may not edit the
// set (#1602). See screenshot_support.dart.
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/widgets/key_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('temporary key in live mode $lang', (tester) async {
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
        final songId = await TestApp.songsIn(
          app,
          'o1',
        ).createSong(source: demoSongSource);
        await ArrangementRepository(app.db).save('b1', songId, transpose: 2);
        final sets = SetRepository(app.db, app.storage, bandId: 'b1');
        final set = await sets.createSet(name: 'Gig');
        await sets.addSongs(set, [songId]);
        final item = (await sets.getItems(set)).single.item.id;
        return [
          LiveItem.song(
            (await app.songs.getSong(songId))!,
            arrangement: await ArrangementRepository(app.db).get('b1', songId),
            setItemId: item,
          ),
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

      // A member tries the key the song is written in: marked on the stage
      // and at the key of the control bar.
      await tester.tap(find.byType(KeyPicker));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('key-picker-name--2')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('stage-key-note')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('scope-badge-personal')),
        findsOneWidget,
      );
      await shot(tester, '${lang}_70_live_temporary_key');

      // The list names the key of the set, one tap leads back.
      await tester.tap(find.byType(KeyPicker));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('key-picker-name-0')), findsOneWidget);
      await shot(tester, '${lang}_70b_live_temporary_key_menu');
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await app.dispose(tester);
    });
  }
}
