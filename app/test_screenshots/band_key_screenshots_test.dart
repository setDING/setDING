// Screenshots of making the key chosen in a set the band's key (#1592).
// See screenshot_support.dart.
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/widgets/key_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('band key from a set $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final set = await tester.runAsync(() async {
        final song = await app.songs.createSong(source: demoSongSource);
        await ArrangementRepository(app.db)
            .save(localBandId, song, transpose: 2);
        final set = await app.sets.createSet(
          name: lang == 'de' ? 'Probe' : 'Rehearsal',
        );
        await app.sets.addSongs(set, [song]);
        final item = (await app.sets.getItems(set)).single.item.id;
        await app.sets.setItemTranspose(item, 2);
        // Two more sets of the band with the song.
        for (final name in ['Sommerfest', 'Open Air']) {
          await app.sets.addSongs(await app.sets.createSet(name: name), [song]);
        }
        return set;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: set!)),
        ),
      );
      await tester.pumpAndSettle();

      // Below the keys: make the key of this set the band's key.
      await tester.tap(find.byType(KeyPicker));
      await tester.pumpAndSettle();
      final entry = find.byKey(const Key('key-picker-use-for-band'));
      expect(entry, findsOneWidget);
      // The band's key and the song's own key are named (#1594).
      expect(find.text('Band'), findsOneWidget);
      await shot(tester, '${lang}_69_band_key_menu');

      // The app asks first and says how many other sets change.
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirm-action')), findsOneWidget);
      await shot(tester, '${lang}_69b_band_key_confirm');
      await tester.tap(find.byKey(const Key('confirm-action')));
      await tester.pumpAndSettle();

      // Afterwards the message offers Undo (#1932).
      expect(find.byType(SnackBarAction), findsOneWidget);
      await shot(tester, '${lang}_69c_band_key_undo');
      await app.dispose(tester);
    });
  }
}
