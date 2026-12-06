// Screenshots of the marks that tell whom an option applies to (#1581).
// See screenshot_support.dart.
import 'dart:typed_data';

import 'package:setding/data/demo_song.dart';
import 'package:setding/data/song_attachments.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:setding/ui/widgets/scope_info.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

/// Bytes that stand in for a PDF; the set view does not render it.
final _pdf = Uint8List.fromList('%PDF-1.4\n%%EOF'.codeUnits);

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('scope marks $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final ids = await tester.runAsync(() async {
        final song = await app.songs.createSong(source: demoSongSource);
        await app.songs.addAttachment(
          song,
          name: lang == 'de' ? 'Noten' : 'Lead sheet',
          bytes: _pdf,
          pages: 2,
        );
        final other = await app.songs.createSong(
          source: '{title: Harbour Lights}\n{key: D}\n[D]Line',
        );
        final set = await app.sets.createSet(
          name: lang == 'de' ? 'Sommerfest' : 'Summer party',
        );
        await app.sets.addSongs(set, [song, other]);
        return (song: song, set: set);
      });
      Future<void> show(Widget screen) async {
        await tester.pumpWidget(
          RepaintBoundary(
            key: UniqueKey(),
            child: app.build(home: screen),
          ),
        );
        await tester.pumpAndSettle();
      }

      // A side panel says below its title whom it applies to.
      await show(SongScreen(songId: ids!.song));
      await tester.tap(find.byKey(const Key('open-personal-adjustments')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('scope-line-personal')), findsOneWidget);
      await shot(tester, '${lang}_68_scope_panel');

      // In a row of the set, the choice of what live mode shows is the one
      // that is personal: it carries the badge of the person.
      await show(SetScreen(setId: ids.set));
      expect(
        find.byKey(const ValueKey('scope-badge-personal')),
        findsOneWidget,
      );
      await shot(tester, '${lang}_68b_scope_set_row');

      // In live mode the key of a song in a set changes the set for the
      // whole band: it carries the badge of the set.
      final song = await tester.runAsync(() => app.songs.getSong(ids.song));
      await show(
        LiveScreen(items: [LiveItem.song(song!, setItemId: 'item-1')]),
      );
      await tester.tapAt(tester.getRect(find.byType(PageView)).center);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('scope-badge-set')), findsOneWidget);
      expect(find.byType(ScopeBadge), findsOneWidget);
      await shot(tester, '${lang}_68c_scope_live_key');
      await app.dispose(tester);
    });
  }
}
