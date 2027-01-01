// Screenshots of the band arrangement panel, which marks what differs from
// the song (#2195). See screenshot_support.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/songs/song_screen.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('band arrangement panel $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'currentBandId': 'b1',
        },
        user: ann,
      );
      app.backend.addBand('b1', 'Rock', admin: ann, organizationId: 'o1');
      final id = await tester.runAsync(() async {
        final id = await TestApp.songsIn(app, 'o1').createSong(
          source: '$demoSongSource\n{x_sequence: V1, C, V2, C, B, C}',
        );
        await ArrangementRepository(
          app.db,
        ).save('b1', id, transpose: 2, sequence: 'I, V1, C, V2, C, B, C, C, O');
        return id;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: id!)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-band-arrangement')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('band-arrangement')), findsOneWidget);
      await shot(tester, '${lang}_70_band_arrangement');
      await app.dispose(tester);
    });
  }
}
