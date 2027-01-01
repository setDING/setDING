// Screenshots of the song list and the song screen.
// See screenshot_support.dart.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:chordpro/chordpro.dart' show ChordView;
import 'package:drift/drift.dart' show Value;
import 'package:setding/data/song_attachments.dart';
import 'package:setding/ui/render/abc_view.dart';
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/ui/home_screen.dart';
import 'package:setding/ui/home_tab.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/data/backup.dart';
import 'package:setding/data/band_providers.dart';
import 'package:setding/data/band_view.dart';
import 'package:setding/data/org_storage_providers.dart';
import 'package:setding/data/import_export.dart';
import 'package:setding/data/song_archive.dart';
import 'package:setding/ui/songs/import_dialog.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:setding/ui/songs/song_list.dart';
import 'package:setding/ui/songs/songs_screen.dart';
import 'package:setding/ui/trash/trash_screen.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/pdf/pdf_branding.dart';
import 'package:setding/ui/pdf/song_pdf.dart';
import 'package:setding/ui/pdf/song_pdf_export.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/sync_ui_test.dart' show syncNow;
import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();
  songImportSkippedScreenshots();
  songsTrashPdfScreenshots();
  pdfCropScreenshots();

  // Songs with possible conversions (#798): the song list filtered from the
  // overview's To do card, with the icon and Convert all. The second song
  // only has German section labels, which are a conversion too (#1085).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('songs conversions $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final verse = lang == 'de' ? 'Strophe 1' : 'Verse 1';
      await tester.runAsync(() async {
        await app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '{ccli: 6016351}\n{ccli_license: 1375063}\n'
              '{start_of_verse: $verse}\n[D]Morning light on the hill\n'
              '{end_of_verse}\n',
        );
        await app.songs.createSong(
          source:
              '{title: Abendlied}\n{artist: Hausband}\n{key: E}\n'
              '{start_of_verse: label="Vers 1"}\n[E]Der Tag geht still\n'
              '{end_of_verse}\n{comment: Schluss}\n[A]Gute [E]Nacht\n',
        );
        await app.songs.createSong(source: demoSongSource);
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('overview-todo-conversions')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('songs-convert-all')), findsOneWidget);
      await shot(tester, '${lang}_38_songs_conversions');
      await app.dispose(tester);
    });
  }

  // The index bar beside the song list (#1901): a finger on M shows the
  // letter in a bubble, and the list has jumped to the songs with M.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song list index bar $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.runAsync(() async {
        for (final (title, artist, key) in [
          ('Abendlied', 'Hausband', 'E'),
          ('Amazing Grace', 'Traditional', 'G'),
          ('Blue Monday Groove', 'House Band', 'Bb'),
          ('Country Roads', 'Ann Trainor', 'A'),
          ('Dancing Queen Shuffle', 'House Band', 'A'),
          ('Ännchen von Tharau', 'Volkslied', 'D'),
          ('Evening Song', 'Hausband', 'F'),
          ('Freedom Train', 'Ann Trainor', 'C'),
          ('Golden Hour', 'House Band', 'D'),
          ('Hallelujah Road', 'Traditional', 'C'),
          ('Island Breeze', 'House Band', 'G'),
          ('Jolly Fellows', 'Volkslied', 'F'),
          ('Kingdom Come', 'Ann Trainor', 'Em'),
          ('Late Train Home', 'setDING Example', 'G'),
          ('Long Way Down', 'House Band', 'Am'),
          ('Midnight Blues', 'House Band', 'E'),
          ('Morning Light', 'House Band', 'D'),
          ('Mountain Song', 'Volkslied', 'G'),
          ('My Little Town', 'Ann Trainor', 'C'),
          ('Night Train', 'House Band', 'Dm'),
          ('Ocean Drive', 'Ann Trainor', 'Bb'),
          ('Open Road', 'House Band', 'A'),
          ('Promised Land', 'Traditional', 'E'),
          ('Quiet River', 'Hausband', 'D'),
          ('Rainy Day', 'House Band', 'G'),
          ('Silent Night', 'Traditional', 'Bb'),
          ('Sunday Morning', 'Ann Trainor', 'F'),
          ('Take Me Home', 'House Band', 'C'),
          ('Under the Bridge', 'Hausband', 'E'),
          ('Wonderful World', 'Traditional', 'F'),
          ('Yellow Moon', 'House Band', 'G'),
        ]) {
          await app.songs.createSong(
            source:
                '{title: $title}\n{artist: $artist}\n{key: $key}\n'
                '{x_sequence: V, C, V, C}\n',
          );
        }
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final bar = find.byKey(const ValueKey('song-index-bar'));
      final letter = find.descendant(of: bar, matching: find.text('M'));
      final gesture = await tester.startGesture(tester.getCenter(letter));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('song-index-bubble')), findsOneWidget);
      await shot(tester, '${lang}_3d_songs_index');
      await gesture.up();
      await app.dispose(tester);
    });
  }

  // The conversions in the song view (#1415): what can be converted and
  // the button that converts it, for someone who may edit the song.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song conversion banner $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.runAsync(
        () => app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '{ccli: 6016351}\n{ccli_license: 1375063}\n'
              '{start_of_verse: Verse 1}\n[D]Morning light on the [G]hill\n'
              '[A]Shining on the [D]road\n{end_of_verse}\n'
              '{start_of_chorus: Chorus}\n[G]Rise and [D]sing\n'
              '[A]All the [D]way back home\n{end_of_chorus}\n',
        ),
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Songs').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Morning Light'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('conversion-banner')), findsOneWidget);
      await shot(tester, '${lang}_38b_song_conversion_banner');
      await app.dispose(tester);
    });
  }

  // The tags of a song in the song view; a tap filters the song list
  // (#1556).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song view tags $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final tags = lang == 'de'
          ? ['Advent & Weihnachten', 'Aktuelle Songs']
          : ['Advent & Christmas', 'Current songs'];
      // On a line of its own above the artist (#2205).
      final subtitle = lang == 'de'
          ? 'nach der Aufnahme von House Band'
          : 'based on the recording by House Band';
      await tester.runAsync(
        () => app.songs.createSong(
          source:
              '{title: Starlight Carol}\n{subtitle: $subtitle}\n'
              '{artist: The Choir}\n{key: F}\n'
              '${[for (final t in tags) '{tag: $t}\n'].join()}\n'
              '{start_of_verse}\n'
              '[F]Starlight over [Bb]Bethle[F]hem\n'
              '[Dm]Sing a song of [C]peace\n'
              '{end_of_verse}\n',
        ),
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      await tester.tap(find.text('Starlight Carol'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('song-tags')), findsOneWidget);
      await shot(tester, '${lang}_42e_song_view_tags');
      await app.dispose(tester);
    });
  }

  // The tag filter (#816): one menu with several tags ticked, songs with
  // any of them; and the menu of the band's plays.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('songs tags $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final (christmas, communion, current, archive) = lang == 'de'
          ? ('Advent & Weihnachten', 'Abendmahl', 'Aktuelle Songs', 'Archiv')
          : ('Advent & Christmas', 'Communion', 'Current songs', 'Archive');
      await tester.runAsync(() async {
        for (final (title, artist, key, tags) in [
          ('Morning Light', 'Ann Trainor', 'D', [current]),
          ('Silent Snow', 'House Band', 'G', [christmas]),
          ('Bread and Wine', 'Ann Trainor', 'E', [communion, current]),
          ('Train to Nowhere', 'House Band', 'E', [archive]),
          ('Starlight Carol', 'The Choir', 'F', [christmas, archive]),
        ]) {
          await app.songs.createSong(
            source:
                '{title: $title}\n{artist: $artist}\n{key: $key}\n'
                '${[for (final t in tags) '{tag: $t}\n'].join()}'
                '[$key]Sing a song\n',
          );
        }
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      await tester.tap(find.byKey(const Key('songs-tags')));
      await tester.pumpAndSettle();
      for (final t in [christmas, communion]) {
        await tester.tap(find.byKey(ValueKey('songs-tag-$t')).first);
        await tester.pumpAndSettle();
      }
      expect(find.text('Train to Nowhere'), findsNothing);
      await shot(tester, '${lang}_42_songs_tags');

      // The band's plays (ADR-0046), the last filter: also a menu.
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('songs-played')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('songs-played-stale')), findsOneWidget);
      await shot(tester, '${lang}_42b_songs_played');
      await app.dispose(tester);
    });
  }

  // The song list with subtitle (#2202), key, tempo and tags (#1915,
  // #1968): each behind an icon, each tag as an outlined chip.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song list tags $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final (christmas, communion, current, worship) = lang == 'de'
          ? ('Advent & Weihnachten', 'Abendmahl', 'Aktuelle Songs', 'Anbetung')
          : ('Advent & Christmas', 'Communion', 'Current songs', 'Worship');
      // The recording or version a song follows (#2202).
      final subtitles = lang == 'de'
          ? {
              'Morning Light': 'nach der Aufnahme von The Choir',
              'Silent Snow': 'Deutsch: Ann Trainor',
            }
          : {
              'Morning Light': 'based on the recording by The Choir',
              'Silent Snow': 'English words: Ann Trainor',
            };
      await tester.runAsync(() async {
        for (final (title, artist, key, tempo, tags) in [
          ('Bread and Wine', 'Ann Trainor', 'E', 72, [communion, worship]),
          ('Morning Light', 'Ann Trainor', 'D', 120, [current]),
          ('Silent Snow', 'House Band', 'G', 66, [christmas, worship]),
          ('Starlight Carol', 'The Choir', 'F', 92, [christmas, current]),
          ('Train to Nowhere', 'House Band', 'E', 140, <String>[]),
        ]) {
          await app.songs.createSong(
            source:
                '{title: $title}\n'
                '${subtitles[title] == null ? '' : '{subtitle: ${subtitles[title]}}\n'}'
                '{artist: $artist}\n{key: $key}\n'
                '{tempo: $tempo}\n'
                '${[for (final t in tags) '{tag: $t}\n'].join()}'
                '[$key]Sing a song\n',
          );
        }
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      expect(find.byKey(ValueKey('song-tile-tag-$worship')), findsNWidgets(2));
      await shot(tester, '${lang}_42f_song_list_tags');
      await app.dispose(tester);
    });
  }

  // Managing the tags of the library (#1552): every tag with its number
  // of songs, to rename, merge or remove.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('tag manager $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final (christmas, communion, current, archive) = lang == 'de'
          ? ('Advent & Weihnachten', 'Abendmahl', 'Aktuelle Songs', 'Archiv')
          : ('Advent & Christmas', 'Communion', 'Current songs', 'Archive');
      await tester.runAsync(() async {
        for (final (title, artist, key, tags) in [
          ('Morning Light', 'Ann Trainor', 'D', [current]),
          ('Silent Snow', 'House Band', 'G', [christmas]),
          ('Bread and Wine', 'Ann Trainor', 'E', [communion, current]),
          ('Winter Star', 'House Band', 'A', [christmas, current]),
          ('Train to Nowhere', 'The Locals', 'Am', [archive]),
        ]) {
          await app.songs.createSong(
            source:
                '{title: $title}\n{artist: $artist}\n{key: $key}\n'
                '${[for (final t in tags) '{tag: $t}\n'].join()}'
                '[$key]Sing a song\n',
          );
        }
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      await tester.tap(find.byKey(const Key('songs-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('songs-manage-tags')));
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('manage-tag-$archive')), findsOneWidget);
      await shot(tester, '${lang}_42b_tag_manager');
      await app.dispose(tester);
    });
  }

  // Tags for several selected songs (#1553): add a tag to all of them or
  // remove one they have.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('tag selection $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final (christmas, communion, current, archive) = lang == 'de'
          ? ('Advent & Weihnachten', 'Abendmahl', 'Aktuelle Songs', 'Archiv')
          : ('Advent & Christmas', 'Communion', 'Current songs', 'Archive');
      await tester.runAsync(() async {
        for (final (title, artist, key, tags) in [
          ('Morning Light', 'Ann Trainor', 'D', [current]),
          ('Silent Snow', 'House Band', 'G', [christmas]),
          ('Bread and Wine', 'Ann Trainor', 'E', [communion, current]),
          ('Winter Star', 'House Band', 'A', <String>[]),
          ('Train to Nowhere', 'The Locals', 'Am', [archive]),
        ]) {
          await app.songs.createSong(
            source:
                '{title: $title}\n{artist: $artist}\n{key: $key}\n'
                '${[for (final t in tags) '{tag: $t}\n'].join()}'
                '[$key]Sing a song\n',
          );
        }
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      await tester.longPress(find.text('Silent Snow'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Winter Star'));
      await tester.tap(find.text('Bread and Wine'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('songs-tag-selected')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('tags-input')), 'a');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('tag-option-$christmas')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('tag-selection-remove-$current')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_42c_tag_selection');
      await app.dispose(tester);
    });
  }

  // The language of songs (ADR-0053, #805): tags and the language filter in
  // a library with songs in several languages, and the language of a song
  // set by hand.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('songs languages $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.runAsync(() async {
        await app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]I walk along the river and you are always there with me,\n'
              'when the wind is in the willows and the night is calling me.\n'
              'You are my light, and all the stars will shine for you.',
        );
        await app.songs.createSong(
          source:
              '{title: Morgenlicht}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]Ich gehe durch die Nacht und du bist immer bei mir,\n'
              'wenn der Wind über das Land zieht, singe ich mit dir.\n'
              'Du bist mein Licht, auch wenn die Sterne nicht mehr scheinen.',
        );
        await app.songs.createSong(
          source:
              '{title: Lumière du matin}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]Je marche dans la nuit et tu es toujours avec moi,\n'
              'quand le vent chante sur la mer, je pense à toi.\n'
              'Tu es ma lumière, et les étoiles brillent pour nous.',
        );
        final id = await app.songs.createSong(
          source:
              '{title: Morgeliecht}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]Mir sind hüt alli da und mir singed zäme es Lied,\n'
              'das chunnt vo ganzem Härze, wo mer nöd vergässed.',
        );
        await app.songs.setLanguage(id, 'gsw');
        await app.songs.createSong(
          source:
              '{title: Train to Nowhere}\n{artist: House Band}\n{key: E}\n'
              '[E]Waiting at the station for the train that never comes,\n'
              'and all the people there are counting all the hours.',
        );
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      expect(find.byKey(const ValueKey('song-language-tag')), findsNWidgets(5));
      await shot(tester, '${lang}_39_songs_languages');

      // The language filter: All languages and No language above the
      // languages (#834), No language only with a song without one (#843).
      await tester.runAsync(
        () => app.songs.createSong(
          source: '{title: Intro}\n{artist: House Band}\n{key: E}\n[E] [A] [B]',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('songs-language')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('songs-language-none')), findsOneWidget);
      await shot(tester, '${lang}_39a_songs_language_filter');
      await tester.tap(find.byKey(const ValueKey('songs-language-all')));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Morgeliecht'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('song-language')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('song-language-gsw')), findsOneWidget);
      await shot(tester, '${lang}_39b_song_language');
      await app.dispose(tester);
    });
  }

  // Versions of a song (ADR-0053, #806; ADR-0077, #1511): the versions
  // below its header, and the two-pane picker of the versions with their
  // labels (#851).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('language versions $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.runAsync(() async {
        final en = await app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '{start_of_verse}\n'
              '[D]I walk along the [G]river and you are [A]always there with me,\n'
              'when the [D]wind is in the [G]willows and the [A]night is calling me.\n'
              '{end_of_verse}\n{start_of_chorus}\n'
              'You are my [G]light, and [A]all the stars will [D]shine for you.\n'
              '{end_of_chorus}',
        );
        final de = await app.songs.createSong(
          source:
              '{title: Morgenlicht}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]Ich gehe durch die Nacht und du bist immer bei mir,\n'
              'wenn der Wind über das Land zieht, singe ich mit dir.\n'
              'Du bist mein Licht, auch wenn die Sterne nicht mehr scheinen.',
        );
        await app.songs.createSong(
          source:
              '{title: Lumière du matin}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]Je marche dans la nuit et tu es toujours avec moi,\n'
              'quand le vent chante sur la mer, je pense à toi.\n'
              'Tu es ma lumière, et les étoiles brillent pour nous.',
        );
        final ch = await app.songs.createSong(
          source:
              '{title: Morgeliecht}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]Mir sind hüt alli da und mir singed zäme es Lied,\n'
              'das chunnt vo ganzem Härze, wo mer nöd vergässed.',
        );
        await app.songs.setLanguage(ch, 'gsw');
        await app.songs.createSong(
          source:
              '{title: Train to Nowhere}\n{artist: House Band}\n{key: E}\n'
              '[E]Waiting at the station for the train that never comes,\n'
              'and all the people there are counting all the hours.',
        );
        // Another version in the same language, named by a label
        // (ADR-0077, #1511).
        final acoustic = await app.songs.createSong(
          source:
              '{title: Morning Light (unplugged)}\n{artist: Ann Trainor}\n'
              '{key: C}\n'
              '[C]I walk along the river and you are always there with me,\n'
              'when the wind is in the willows and the night is calling me.\n'
              'You are my light, and all the stars will shine for you.',
        );
        await app.songs.setVersionLabel(
          acoustic,
          lang == 'de' ? 'Akustik' : 'Acoustic',
        );
        await app.songs.linkLanguageVersions(en, de);
        await app.songs.linkLanguageVersions(en, ch);
        await app.songs.linkLanguageVersions(en, acoustic);
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      // The song list: the label of a version as a tag, and the icon of
      // songs with other versions (#1512).
      expect(
        find.byKey(const ValueKey('song-version-label-tag')),
        findsOneWidget,
      );
      await shot(tester, '${lang}_40c_version_label_list');
      // The first of the two songs with this title, not the unplugged one.
      await tester.tap(find.textContaining('Morning Light').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('language-versions')), findsOneWidget);
      expect(
        find.byKey(const Key('language-version-self')),
        findsNothing,
        reason: 'the song view, not the picker',
      );
      await shot(tester, '${lang}_40_language_versions');

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('song-link-version')));
      await tester.pumpAndSettle();
      // Three versions linked, another one ticked (#851).
      await tester.tap(find.textContaining('Lumière du matin'));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_40b_language_version_picker');
      await app.dispose(tester);
    });
  }

  // Create version … in the song menu (ADR-0077, #1516): the dialog that
  // asks for the label of the new version.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('create version $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.runAsync(
        () => app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '{start_of_verse}\n'
              '[D]I walk along the [G]river and you are [A]always there with me,\n'
              'when the [D]wind is in the [G]willows and the [A]night is calling me.\n'
              '{end_of_verse}\n{start_of_chorus}\n'
              'You are my [G]light, and [A]all the stars will [D]shine for you.\n'
              '{end_of_chorus}',
        ),
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      await tester.tap(find.textContaining('Morning Light').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('song-create-version')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        lang == 'de' ? 'Akustik' : 'Acoustic',
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_40d_create_version');
      await app.dispose(tester);
    });
  }

  // The sources of a song (`{x_link}`) with the SongSelect page of its
  // CCLI number (`{x_ccli}`, #1035) first.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song sources $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.runAsync(
        () => app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '{x_ccli: 7114209}\n'
              '{x_link: https://www.youtube.com/watch?v=abc | Live 2009}\n'
              '{x_link: https://open.spotify.com/track/1}\n'
              '{start_of_verse}\n'
              '[D]I walk along the [G]river and you are [A]always there with me,\n'
              'when the [D]wind is in the [G]willows and the [A]night is calling me.\n'
              '{end_of_verse}',
        ),
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await openTab(tester, HomeTab.songs);
      await tester.tap(find.textContaining('Morning Light'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-song-links')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('song-select-link')), findsOneWidget);
      await shot(tester, '${lang}_56_song_sources');
      await app.dispose(tester);
    });
  }

  // On a phone the panel buttons move into the ⋮ menu (#838).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song phone menu $lang', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final song = (await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        await app.songs.updateOverlay(id, (o) => o.copyWith(transpose: 2));
        return id;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: song)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('open-personal-adjustments')), findsNothing);
      await tester.tap(find.byKey(const Key('app-bar-menu')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('open-personal-adjustments-menu')),
        findsOneWidget,
      );
      await shot(tester, '${lang}_42c_song_phone_menu');
      await app.dispose(tester);
    });
  }

  // The attachment menu with Save (#1025).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song attachment menu $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final (song, horns) = (await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        final horns = await app.songs.addAttachment(
          id,
          name: lang == 'de' ? 'Bläser' : 'Horns',
          bytes: Uint8List(184320),
          pages: 2,
        );
        await app.songs.addAttachment(
          id,
          name: 'Piano',
          bytes: Uint8List(262144),
          pages: 3,
        );
        return (id, horns);
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: song)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-attachments')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('attachment-menu-$horns')));
      await tester.pumpAndSettle();
      expect(find.text(lang == 'de' ? 'Speichern' : 'Save'), findsOneWidget);
      await shot(tester, '${lang}_55_song_attachment_menu');
      await app.dispose(tester);
    });
  }

  // An attachment the server refused: only on this device, with the
  // reason (#1225).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song attachment refused $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final song = (await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        final horns = await app.songs.addAttachment(
          id,
          name: lang == 'de' ? 'Bläser' : 'Horns',
          bytes: Uint8List(184320),
          pages: 2,
        );
        await app.songs.addAttachment(
          id,
          name: 'Piano',
          bytes: Uint8List(262144),
          pages: 3,
        );
        await (app.db.update(
          app.db.attachments,
        )..where((a) => a.id.equals(horns))).write(
          const AttachmentsCompanion(
            uploadRefused: Value(UploadRefusal.notAllowed),
          ),
        );
        return id;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: song)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-attachments')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('attachment-only-here')), findsOneWidget);
      await shot(tester, '${lang}_55b_song_attachment_refused');
      await app.dispose(tester);
    });
  }

  // The maximum size and the free storage before a file is picked, with
  // the warning from 90 %, and an attachment refused because the
  // organization's storage is full (ADR-0070).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song attachment storage $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final songs = TestApp.songsIn(app, 'o1', userId: 'ann');
      final song = (await tester.runAsync(() async {
        final id = await songs.createSong(source: demoSongSource);
        await songs.addAttachment(
          id,
          name: 'Piano',
          bytes: Uint8List(262144),
          pages: 3,
        );
        final horns = await songs.addAttachment(
          id,
          name: lang == 'de' ? 'Bläser' : 'Horns',
          bytes: Uint8List(593920),
          pages: 4,
        );
        // Images for {image} are synced and counted too (#1227).
        await songs.addAttachment(
          id,
          name: 'logo.png',
          bytes: _onePixelPng,
          extension: 'png',
        );
        await (app.db.update(
          app.db.attachments,
        )..where((a) => a.id.equals(horns))).write(
          const AttachmentsCompanion(
            uploadRefused: Value(UploadRefusal.storageFull),
          ),
        );
        return id;
      }))!;
      const mb = 1024 * 1024;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SongScreen(songId: song),
            extra: [
              libraryProvider.overrideWith(
                (ref, id) => LibraryView(
                  id: id,
                  name: 'Music School',
                  orgRole: OrgRole.librarian,
                  userId: 'ann',
                ),
              ),
              orgStorageProvider.overrideWith(
                (ref, id) async => const OrgStorage(
                  usedBytes: 24 * mb + 600 * 1024,
                  limitBytes: 25 * mb,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-attachments')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('attachment-limit-hint')), findsOneWidget);
      expect(find.byKey(const Key('attachment-only-here')), findsOneWidget);
      await shot(tester, '${lang}_55c_song_attachment_storage');
      await app.dispose(tester);
    });
  }

  // "My PDFs" below the band's attachments: a PDF only its owner sees,
  // chosen for live mode, with the limits and the own storage (ADR-0083).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('my pdfs $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
        user: const AuthUser(id: 'leo', email: 'leo@example.test', name: 'Leo'),
      );
      app.db.outboxUser = 'leo';
      final songs = TestApp.songsIn(app, 'o1', userId: 'leo');
      final song = (await tester.runAsync(() async {
        final id = await songs.createSong(source: demoSongSource);
        await songs.addAttachment(
          id,
          name: lang == 'de' ? 'Bläser' : 'Horns',
          bytes: Uint8List(262144),
          pages: 3,
        );
        final mine = await songs.addAttachment(
          id,
          name: lang == 'de'
              ? 'Meine Stimme mit Notizen'
              : 'My part with notes',
          bytes: Uint8List(419840),
          pages: 2,
          ownerId: 'leo',
        );
        await songs.updateOverlay(id, (o) => o.copyWith(liveView: Value(mine)));
        return id;
      }))!;
      const mb = 1024 * 1024;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SongScreen(songId: song),
            extra: [
              libraryProvider.overrideWith(
                (ref, id) => LibraryView(
                  id: id,
                  name: 'Music School',
                  orgRole: OrgRole.member,
                  userId: 'leo',
                ),
              ),
              personalStorageProvider.overrideWith(
                (ref, id) async =>
                    const OrgStorage(usedBytes: 1258291, limitBytes: 5 * mb),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-attachments')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('my-pdfs')), findsOneWidget);
      await shot(tester, '${lang}_55e_my_pdfs');
      await app.dispose(tester);
    });
  }

  // The offer to copy the adjustments of another language version
  // (ADR-0053, #808).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('adjustment offer $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final de = (await tester.runAsync(() async {
        final en = await app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '{start_of_verse}\n[D]I walk along the [G]river\n{end_of_verse}\n',
        );
        final de = await app.songs.createSong(
          source:
              '{title: Morgenlicht}\n{artist: Ann Trainor}\n{key: D}\n'
              '{start_of_verse}\n[D]Ich gehe durch die [G]Nacht\n'
              '{end_of_verse}\n{start_of_chorus}\n'
              '[G]Du bist mein [A]Licht\n{end_of_chorus}\n',
        );
        await app.songs.setLanguage(en, 'en');
        await app.songs.setLanguage(de, 'de');
        await app.songs.linkLanguageVersions(en, de);
        await app.songs.updateOverlay(
          en,
          (o) => o.copyWith(transpose: -2, capoFret: const Value(2)),
        );
        return de;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: de)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('adjustment-offer')), findsOneWidget);
      await shot(tester, '${lang}_42_adjustment_offer');
      await app.dispose(tester);
    });
  }

  // One song in the three chord views and the menu of the per-song chord
  // view (ADR-0055).
  const chordViewSong =
      '{title: Evening Streets}\n{artist: setDING}\n{key: C}\n'
      '{start_of_verse: label="Verse"}\n'
      '[Cmaj7]Evening falls on [Am7]quiet streets\n'
      '[Dm7]Lights come on a[G7]long the way\n'
      '[Em7]Someone hums a [A7]song I know\n'
      '[Dm7]Stay a little [G7]longer, [C/E]stay\n'
      '{end_of_verse}\n'
      '{start_of_bridge}\n'
      '[Fmaj7]Rain on the [Bb7]window\n'
      '[Bm7b5]Minor de[E7]tour to[Am]night\n'
      '[D7]Back a[G7sus4]gain, back [G7]home\n'
      '{end_of_bridge}\n';
  // A chord grid whose held beats (`.`) show as dots (#1090).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('chord grid $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final song = await tester.runAsync(
        () => app.songs.createSong(source: _chordGrid),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: song!)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('.'), findsWidgets);
      await shot(tester, '${lang}_57_chord_grid');
      await app.dispose(tester);
    });
  }

  // A hyphen joins the syllables a chord pulls apart (#1542).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('chord hyphen $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final song = await tester.runAsync(
        () => app.songs.createSong(source: _chordHyphen),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: song!)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('-'), findsWidgets);
      await shot(tester, '${lang}_58_chord_hyphen');
      await app.dispose(tester);
    });
  }

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    for (final view in ChordView.values) {
      screenshotTest('chord view ${view.name} $lang', (tester) async {
        useTabletSize(tester);
        final app = await TestApp.create(
          prefs: {
            'language': lang,
            'themeMode': dark ? 'dark' : 'light',
            'chordView': view.name,
          },
        );
        final song = await tester.runAsync(
          () => app.songs.createSong(source: chordViewSong),
        );
        await tester.pumpWidget(
          RepaintBoundary(
            key: UniqueKey(),
            child: app.build(home: SongScreen(songId: song!)),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(switch (view) {
            ChordView.chords => 'Cmaj7',
            ChordView.nashville => '1maj7',
            ChordView.numerals => 'IΔ7',
          }),
          findsOneWidget,
        );
        await shot(tester, '${lang}_46_chord_view_${view.name}');
        if (view != ChordView.numerals) return app.dispose(tester);
        // The menu of the per-song chord view in the personal panel.
        await tester.tap(find.byKey(const Key('open-personal-adjustments')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('chord-view-button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('chord-view-nashville')), findsOneWidget);
        await shot(tester, '${lang}_46b_chord_view_menu');
        await app.dispose(tester);
      });
    }
    // Numerals spelled with the chord symbol (ADR-0059).
    screenshotTest('chord view numerals chord symbol $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'chordView': 'numerals',
          'numeralSpelling': 'chordSymbol',
          'chordStyle': 'standard',
        },
      );
      final song = await tester.runAsync(
        () => app.songs.createSong(source: chordViewSong),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: song!)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Imaj7'), findsOneWidget);
      expect(find.text('VIm7'), findsOneWidget);
      await shot(tester, '${lang}_46c_chord_view_numerals_symbol');
      await app.dispose(tester);
    });
  }

  screenshotTest('song list search hits', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'de'});
    await tester.runAsync(() async {
      await app.songs.createSong(source: demoSongSource);
      await app.songs.createSong(
        source:
            '{title: Train to Nowhere}\n{artist: House Band}\n{key: E}\n'
            '[E]Waiting at the station\n[A]For the train that never comes',
      );
      await app.songs.createSong(
        source:
            '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
            '[D]Morning light on the hill\n[G]The last train leaves at dawn',
      );
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: UniqueKey(),
        child: app.build(home: const SongsScreen()),
      ),
    );
    await tester.enterText(find.byType(SearchBar), 'train');
    await tester.pump(songSearchDelay);
    await shot(tester, 'de_3_songs_search');
    await app.dispose(tester);
  });

  // Verses with the same chords stacked line by line (#521), in live mode.
  screenshotTest('stacked verses', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'de'});
    final song = await tester.runAsync(() async {
      final id = await app.songs.createSong(
        source:
            '{title: Amazing Grace}\n{key: G}\n'
            '{start_of_verse: Strophe 1}\n'
            'A[G]mazing [G7]grace, how [C]sweet the [G]sound\n'
            'That saved a wretch like [D]me\n'
            'I [G]once was [G7]lost, but [C]now am [G]found\n'
            'Was [Em]blind, but [D]now I [G]see\n{end_of_verse}\n'
            '{start_of_verse: Strophe 2}\n'
            '\'Twas [G]grace that [G7]taught my [C]heart to [G]fear\n'
            'And grace my fears re[D]lieved\n'
            'How [G]precious [G7]did that [C]grace ap[G]pear\n'
            'The [Em]hour I [D]first be[G]lieved\n{end_of_verse}\n'
            '{start_of_verse: Strophe 3}\n'
            'Through many dangers, toils and snares\n'
            'I have already come\n'
            '\'Tis grace hath brought me safe thus far\n'
            'And grace will lead me home\n{end_of_verse}\n',
      );
      final overlay = await app.songs.getOverlay(id);
      await app.songs.saveOverlay(
        overlay.copyWith(verseChords: const Value(VerseChords.stacked)),
      );
      return (await app.songs.getSong(id))!;
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: UniqueKey(),
        child: app.build(home: LiveScreen(items: [LiveItem.song(song!)])),
      ),
    );
    await shot(tester, 'de_4e_live_stacked_verses');
    await app.dispose(tester);
  });

  // Stacked choruses next to stacked verses (#953), in live mode with the
  // menu that turns them on.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('stacked choruses $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final source = File('../docs/examples/personal-$lang.cho')
          .readAsStringSync();
      final song = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: source);
        final overlay = await app.songs.getOverlay(id);
        await app.songs.saveOverlay(
          overlay.copyWith(
            verseChords: const Value(VerseChords.stacked),
            stackedChoruses: const Value(true),
          ),
        );
        return (await app.songs.getSong(id))!;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: [LiveItem.song(song!)])),
        ),
      );
      await tester.pumpAndSettle();
      // The control bar, then the menu.
      await tester.tapAt(tester.getCenter(find.byType(PageView)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('verse-chords-button')));
      await tester.pumpAndSettle();
      expect(find.byType(CheckboxMenuButton), findsOneWidget);
      await shot(tester, '${lang}_4f_live_stacked_choruses');
      await app.dispose(tester);
    });
  }

  // Light and dark: the conflict icon (error colour) next to the gig icon
  // (primary colour) must stay apart with every palette (#269).
  for (final dark in [false, true]) {
    screenshotTest('song list status icons ${dark ? 'dark' : 'light'}', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'de', 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.runAsync(() async {
        final a = await app.songs.createSong(source: demoSongSource);
        await app.songs.createSong(title: 'Hallelujah (Noten)');
        final c = await app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: House Band}\n{key: D}\n[D]x',
        );
        await app.db
            .into(app.db.songConflicts)
            .insert(
              SongConflictsCompanion.insert(
                songId: c,
                title: 'Morning Light',
                chordproSource: '{title: Morning Light}',
                revision: 2,
                detectedAt: DateTime.now(),
              ),
            );
        final set = await app.sets.createSet(
          name: 'Summer Festival',
          gigDate: DateTime.now().add(const Duration(days: 3)),
        );
        await app.sets.addSongs(set, [a, c]);
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongsScreen()),
        ),
      );
      await shot(tester, 'de_3_songs_status${dark ? '_dark' : ''}');
      await app.dispose(tester);
    });
  }

  screenshotTest('song list sorted by key', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'de', 'songSort': 'key'},
    );
    await tester.runAsync(() async {
      for (final (title, artist, key) in [
        ('Late Train Home', 'setDING Example', 'G'),
        ('Ännchen von Tharau', 'Volkslied', 'D'),
        ('Blue Monday Groove', 'House Band', 'Bb'),
        ('Morning Light', 'House Band', 'D'),
        ('Open Road', null, null),
      ]) {
        await app.songs.createSong(
          source:
              '{title: $title}\n${artist == null ? '' : '{artist: $artist}\n'}'
              '${key == null ? '' : '{key: $key}\n'}{x_sequence: V, C, V, C}\n',
        );
      }
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: UniqueKey(),
        child: app.build(home: const SongsScreen()),
      ),
    );
    await shot(tester, 'de_3_songs_by_key');
    await tester.tap(find.byKey(const Key('songs-sort')));
    await shot(tester, 'de_3_songs_sort_menu');
    await app.dispose(tester);
  });

  // The order by the band's key next to the song's own (#1965).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('songs by band key $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'currentBandId': 'b1',
          'songSort': 'bandKey',
        },
        user: ann,
      );
      app.backend.addBand('b1', 'Rock', admin: ann, organizationId: 'o1');
      await tester.runAsync(() async {
        final songs = TestApp.songsIn(app, 'o1');
        final arrangements = ArrangementRepository(app.db);
        for (final (title, artist, key, transpose) in [
          ('Late Train Home', 'setDING Example', 'G', 2),
          ('Morning Light', 'Ann Trainor', 'D', 0),
          ('Blue Monday Groove', 'House Band', 'Bb', -1),
          ('Silent Snow', 'House Band', 'C', 2),
          ('Bread and Wine', 'Ann Trainor', 'E', 0),
        ]) {
          final id = await songs.createSong(
            source:
                '{title: $title}\n{artist: $artist}\n{key: $key}\n'
                '[$key]Sing a song\n',
          );
          if (transpose != 0) {
            await arrangements.save('b1', id, transpose: transpose);
          }
        }
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SongsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('songs-sort')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('songs-sort-bandKey')), findsOne);
      await shot(tester, '${lang}_3e_songs_band_key');
      await app.dispose(tester);
    });
  }

  screenshotTest('song list with a band arrangement', (tester) async {
    useTabletSize(tester);
    const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: ann,
    );
    app.backend.addBand('b1', 'Rock', admin: ann, organizationId: 'o1');
    await tester.runAsync(() async {
      final songs = TestApp.songsIn(app, 'o1');
      final id = await songs.createSong(source: demoSongSource);
      await songs.createSong(
        source:
            '{title: Blue Monday Groove}\n{artist: House Band}\n{key: Bb}\n'
            '{tempo: 92}\n{tag: Blues}\n{x_sequence: Intro, V, C, V, C x2, Outro}\n',
      );
      await ArrangementRepository(app.db)
          .save('b1', id, transpose: 2, sequence: 'I, V, C, C, O', tempo: 104);
    });
    await tester.pumpWidget(
      RepaintBoundary(
        key: UniqueKey(),
        child: app.build(home: const SongsScreen()),
      ),
    );
    await shot(tester, 'en_3_songs_band');
    await app.dispose(tester);
  });

  // Lilypond notation drawn as notes with chord names and lyrics (#725).
  for (final lang in ['de', 'en']) {
    screenshotTest('lilypond $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': lang == 'de' ? 'light' : 'dark'},
      );
      final id = await tester.runAsync(
        () => app.songs.createSong(source: _lilypond),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: id!)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AbcView), findsOneWidget);
      await shot(tester, '${lang}_29_lilypond');
      await app.dispose(tester);
    });
  }

  // The hint when someone else changed the open song (#691).
  for (final lang in ['de', 'en']) {
    screenshotTest('sync hint $lang', (tester) async {
      useTabletSize(tester);
      const ben = AuthUser(id: 'ben', email: 'ben@example.test', name: 'Ben');
      const anna = AuthUser(
        id: 'anna',
        email: 'anna@example.test',
        name: 'Anna',
      );
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': lang == 'de' ? 'light' : 'dark',
          'currentBandId': 'b1',
        },
        user: ben,
      );
      RemoteSong song(String line) => RemoteSong(
        id: 's1',
        organizationId: 'o1',
        title: 'Morning Light',
        chordpro:
            '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
            '{start_of_verse}\n[D]Morning light on the [G]hill\n'
            '[A]$line\n{end_of_verse}\n',
      );
      app.backend
        ..addBand('b1', 'Rock', admin: anna, organizationId: 'o1')
        ..addMember('b1', ben, BandRole.member)
        ..putSong(song('The last train leaves at dawn'), by: 'anna');
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await syncNow(tester);
      final home = tester.element(find.byType(HomeScreen));
      ScaffoldMessenger.of(home).removeCurrentSnackBar();
      Navigator.of(home).push(
        MaterialPageRoute<void>(builder: (_) => const SongScreen(songId: 's1')),
      );
      await tester.pumpAndSettle();
      app.backend.putSong(
        song('The [D]first bus leaves at [A]dawn'),
        by: 'anna',
      );
      await syncNow(tester);
      expect(find.byKey(const Key('sync-hint-songChanged')), findsOneWidget);
      await shot(tester, '${lang}_26_sync_hint');
      await app.dispose(tester);
    });
  }

  // The export of a song in an organization offers the person's own PDFs,
  // off by default (ADR-0083, #1723).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song export my pdfs $lang', (tester) async {
      useTabletSize(tester);
      const leo = AuthUser(id: 'leo', email: 'leo@example.test', name: 'Leo');
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'currentBandId': 'b1',
        },
        user: leo,
      );
      app.backend.addBand(
        'b1',
        'Rock',
        admin: const AuthUser(
          id: 'ann',
          email: 'ann@example.test',
          name: 'Ann',
        ),
        organizationId: 'o1',
      );
      app.backend.addMember('b1', leo, BandRole.member);
      app.db.outboxUser = leo.id;
      final pdf = Uint8List.fromList('%PDF-1.4 my part'.codeUnits);
      final songs = TestApp.songsIn(app, 'o1', userId: leo.id);
      final id = (await tester.runAsync(() async {
        final id = await songs.createSong(source: demoSongSource);
        await songs.addAttachment(id, name: 'Horns', bytes: pdf, pages: 1);
        await songs.addAttachment(
          id,
          name: lang == 'de' ? 'Meine Stimme' : 'My part',
          bytes: pdf,
          pages: 1,
          ownerId: leo.id,
        );
        return id;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: id)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(PopupMenuButton<String>),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('song-export-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('export-format-archive')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('song-export-my-pdfs')), findsOneWidget);
      await shot(tester, '${lang}_37f_song_export_my_pdfs');
      await app.dispose(tester);
    });
  }

  // Song archive (ADR-0043 §1c, #792): the export options and the preview
  // of an import that adds a new song and completes an existing one.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song archive $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final pdf = Uint8List.fromList('%PDF-1.4 lead sheet'.codeUnits);
      final (morning, zip) = (await tester.runAsync(() async {
        final morning = await app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]Morning light on the [G]hill\n',
        );
        await app.songs.addAttachment(
          morning,
          name: 'Lead sheet',
          bytes: pdf,
          pages: 1,
        );
        final train = await app.songs.createSong(
          source:
              '{title: Late Train Home}\n{artist: Ann Trainor}\n{key: E}\n'
              '[E]The last train leaves at [A]dawn\n',
        );
        await app.songs.addAttachment(
          train,
          name: 'Horns',
          bytes: pdf,
          pages: 1,
        );
        final zip = await SongArchiveService(BackupService(app.db, app.storage))
            .export([morning, train]);
        // Here the lead sheet is missing and the other song is gone: the
        // import adds both again.
        for (final a in await app.songs.getAttachments(morning)) {
          await app.songs.deleteAttachment(a);
        }
        await app.songs.deleteSong(train);
        return (morning, zip);
      }))!;

      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: morning)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(PopupMenuButton<String>),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('song-export-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('export-format-archive')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('song-export')), findsOneWidget);
      await shot(tester, '${lang}_37_song_export');
      // Song sheets as PDF (ADR-0074): the page and the adjustments.
      await tester.tap(find.byKey(const Key('export-format-songPdf')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pdf-paper')), findsOneWidget);
      await shot(tester, '${lang}_37d_song_export_pdf');

      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => showImportDialog(
                      context,
                      pick: ({extensions}) async => [
                        ImportFile('songs.zip', zip),
                      ],
                    ),
                    child: const Text('import'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'de' ? 'Dateien auswählen' : 'Choose files'),
      );
      // The preview reads the database outside the fake clock.
      final added = find.byIcon(Icons.attach_file);
      for (var i = 0; i < 100 && added.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(added, findsOneWidget);
      await shot(tester, '${lang}_37b_song_import');
      await app.dispose(tester);
    });
  }
  // The trash (ADR-0043, #866): grouped by deletion time with the days
  // left, and the menu of an entry with Delete permanently.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('songs trash $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final now = DateTime.now();
      await tester.runAsync(() async {
        for (final (title, artist, days) in [
          ('Morning Light', 'Ann Trainor', 0),
          ('Train to Nowhere', 'House Band', 3),
          ('Amazing Grace', 'John Newton', 12),
          ('Old Rugged Cross', 'George Bennard', 28),
        ]) {
          final id = await app.songs.createSong(
            source: '{title: $title}\n{artist: $artist}\n[G]Hello',
          );
          await app.songs.deleteSong(id);
          await (app.db.update(
            app.db.songs,
          )..where((s) => s.id.equals(id))).write(
            SongsCompanion(
              deletedAt: Value(now.subtract(Duration(days: days))),
            ),
          );
        }
        await app.songs.createSong(source: demoSongSource);
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Songs').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('songs-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('songs-trash')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_45_songs_trash');
      await tester.tap(
        find.byTooltip(
          lang == 'de'
              ? 'Aktionen für «Old Rugged Cross»'
              : 'Actions for "Old Rugged Cross"',
        ),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_45b_songs_trash_menu');
      await app.dispose(tester);
    });
  }
}

/// A PDF deleted on its own in the trash of an organization's library,
/// with the menu to delete it permanently (ADR-0070).
void songsTrashPdfScreenshots() {
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('songs trash pdf $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final songs = TestApp.songsIn(app, 'o1', userId: 'ann');
      final now = DateTime.now();
      final horns = (await tester.runAsync(() async {
        final song = await songs.createSong(
          source: '{title: Morning Light}\n{artist: Ann Trainor}\n[G]Hello',
        );
        final horns = await songs.addAttachment(
          song,
          name: lang == 'de' ? 'Bläser' : 'Horns',
          bytes: Uint8List(593920),
          pages: 4,
        );
        final old = await songs.createSong(
          source: '{title: Amazing Grace}\n{artist: John Newton}\n[G]Hello',
        );
        await songs.deleteSong(old);
        await (app.db.update(
          app.db.songs,
        )..where((s) => s.id.equals(old))).write(
          SongsCompanion(
            deletedAt: Value(now.subtract(const Duration(days: 12))),
          ),
        );
        // On the server, deleted on its own two days ago.
        await (app.db.update(
          app.db.attachments,
        )..where((a) => a.id.equals(horns))).write(
          AttachmentsCompanion(
            revision: const Value(1),
            deleted: const Value(true),
            deletedAt: Value(now.subtract(const Duration(days: 2))),
          ),
        );
        return horns;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const TrashScreen.songs(libraryId: 'o1')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('trash-menu-$horns')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_45c_songs_trash_pdf');
      await app.dispose(tester);
    });
  }

  // A song sheet as PDF (ADR-0074): every part once, the repeated chorus as
  // a label, the order in the sequence and the footer with the copyright.
  for (final lang in ['de', 'en']) {
    screenshotTest('song pdf page $lang', (tester) async {
      final cache = Directory.systemTemp.createTempSync('setding_pdfrx');
      addTearDown(() => cache.deleteSync(recursive: true));
      Pdfrx.cacheDirectoryPath = cache.path;
      final l10n = lookupAppLocalizations(Locale(lang));
      const source = '''
{title: Morning Light}
{artist: Ann Trainor}
{key: D}
{tempo: 96}
{time: 4/4}
{copyright: 2024 Ann Trainor Music}
{x_ccli: 7654321}
{start_of_verse: Verse 1}
[D]Morning light on the [G]hill, the [A]world is waking [D]still
[Bm]Birds are singing [G]soft and [A]low, the [D]river [A]slow
{end_of_verse}
{start_of_chorus}
[G]Sing it [D]out, [A]sing it [Bm]loud
[G]Morning [A]light above the [D]crowd
{end_of_chorus}
{start_of_verse: Verse 2}
[D]Coffee steaming [G]on the sill, the [A]town is lying [D]still
[Bm]Footsteps on the [G]wooden [A]floor, the [D]open [A]door
{end_of_verse}
{start_of_chorus}
[G]Sing it [D]out, [A]sing it [Bm]loud
[G]Morning [A]light above the [D]crowd
{end_of_chorus}
{start_of_bridge}
[Em]Every day a [G]brand new [A]start
[Em]Every song a [G]beating [A]heart
{end_of_bridge}
{chorus}
''';
      final song = SongEntry(
        id: 'morning',
        libraryId: 'l',
        chordproSource: source,
        title: 'Morning Light',
        artist: 'Ann Trainor',
        chordproProblems: 0,
        chordproConversions: 0,
        revision: 0,
        updatedAt: DateTime(2026),
        deleted: false,
        purged: false,
      );
      final image = (await tester.runAsync(() async {
        final pdf = await songsPdf(
          [
            songPdfSong(
              SongPdfSource(song),
              l10n: l10n,
              settings: const AppSettings(),
            ),
          ],
          await PdfAssets.load(),
          texts: SongPdfTexts(
            madeWith: l10n.pdfMadeWith,
            delegatePlaceholder: (_) => '',
            imagePlaceholder: l10n.pdfImageMissing,
          ),
        );
        final doc = await PdfDocument.openData(pdf.bytes);
        final page = doc.pages.first;
        const width = 794;
        final height = (width * page.height / page.width).round();
        final rendered = await page.render(
          fullWidth: width.toDouble(),
          fullHeight: height.toDouble(),
          backgroundColor: 0xffffffff,
        );
        final image = await rendered!.createImage();
        rendered.dispose();
        await doc.dispose();
        return image;
      }))!;
      tester.view.physicalSize = Size(image.width + 48, image.height + 48);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          child: Container(
            color: const Color(0xff8a8f98),
            alignment: Alignment.center,
            child: RawImage(image: image),
          ),
        ),
      );
      await shot(tester, '${lang}_37e_song_pdf_page');
      image.dispose();
    });
  }
}

/// The summary of a song archive import that skipped a PDF and an image
/// over 1 MB, with their song, size and the limit (ADR-0070), and an image
/// whose content is not its type (#1227).
void songImportSkippedScreenshots() {
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song import skipped $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final zip = (await tester.runAsync(() async {
        final song = await app.songs.createSong(
          source: '{title: Morning Light}\n{artist: Ann Trainor}\n[G]Hello',
        );
        await app.songs.addAttachment(
          song,
          name: lang == 'de' ? 'Bläser' : 'Horns',
          bytes: Uint8List.fromList('%PDF-1.4 horns'.codeUnits),
          pages: 1,
        );
        final big = Uint8List(2516582)..setAll(0, '%PDF-1.4'.codeUnits);
        await app.storage.write('scan.pdf', big);
        await app.db
            .into(app.db.attachments)
            .insert(
              AttachmentsCompanion.insert(
                id: 'scan',
                songId: song,
                name: lang == 'de' ? 'Partitur (Scan)' : 'Full score (scan)',
                fileName: 'scan.pdf',
                sizeBytes: big.length,
                updatedAt: DateTime.now(),
              ),
            );
        // Images are synced since #1227: one too large, one whose content
        // is not its type.
        Future<void> addOld(String id, String name, Uint8List bytes) async {
          await app.storage.write(id, bytes);
          await app.db
              .into(app.db.attachments)
              .insert(
                AttachmentsCompanion.insert(
                  id: id,
                  songId: song,
                  name: name,
                  fileName: id,
                  sizeBytes: bytes.length,
                  updatedAt: DateTime.now(),
                ),
              );
        }

        await addOld(
          'photo.jpg',
          lang == 'de' ? 'Bandfoto.jpg' : 'Band photo.jpg',
          Uint8List(1887437)..setAll(0, const [0xFF, 0xD8, 0xFF, 0xE0]),
        );
        await addOld('logo.svg', 'logo.svg', _onePixelPng);
        final zip = await SongArchiveService(BackupService(app.db, app.storage))
            .export([song]);
        await app.songs.deleteSong(song);
        return zip;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => showImportDialog(
                      context,
                      pick: ({extensions}) async => [
                        ImportFile('songs.zip', zip),
                      ],
                    ),
                    child: const Text('import'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('import'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'de' ? 'Dateien auswählen' : 'Choose files'),
      );
      Future<void> waitFor(Key key) async {
        for (var i = 0; i < 500 && find.byKey(key).evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(find.byKey(key), findsOneWidget);
      }

      await waitFor(const Key('song-import-start'));
      // The preview is read outside the fake clock before the start works.
      for (var i = 0; i < 25; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('song-import-start')));
      await waitFor(const Key('song-import-result'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('import-skipped-files')), findsOneWidget);
      await shot(tester, '${lang}_37c_song_import_skipped');
      await app.dispose(tester);
    });
  }
}

/// A 1×1 PNG.
final _onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// A Lilypond lead sheet for the notation screenshot (#725).
const _lilypond = r'''{title: Morning Light}
{artist: Ann Trainor}
{key: G}
{time: 3/4}

{start_of_ly label="Melody"}
<<
  \chords { s4 | g2. | c2 d4:7 | g2. | g }
  \relative c' {
    \key g \major \time 3/4 \partial 4
    d4 | \repeat volta 2 { g4( a) b | c2 e,8[ fis] }
    \alternative { { g2 d4 } { g2. } }
  }
  \addlyrics { Morn -- ing light, on the hill a -- gain }
>>
{end_of_ly}
''';

/// A song whose chords pull words apart, for the hyphen screenshot (#1542).
const _chordHyphen = r'''{title: Morning Light}
{artist: Ann Trainor}
{key: C}

{start_of_verse: label="Verse 1"}
[C]Morning light on the [Am7/G]hill[F]side, [Gsus4]o[G]ver the [C]town
[C]Every [Em7/B]win[Am]dow [Fmaj7]o[G]pen, the [F]night laid [C]down
{end_of_verse}
''';

/// A song with a chord grid for the grid screenshot (#1090).
const _chordGrid = r'''{title: Morning Light}
{artist: Ann Trainor}
{key: B}

{start_of_verse: label="Verse 1"}
[B]Morning light on the [E]hill a[F#]gain
{end_of_verse}

{start_of_grid shape="1+4x4+1" label="Outro"}
A || B . B . | E F# B . | E . F# . | G#m . G#m . || x2
B || E . F# . | E . F# . | B . . . | B . . . |.
{end_of_grid}
''';

/// Live mode without the white margin of a PDF (#1578): the switch in the
/// attachments of the song, and two pages of sheet music whose content
/// fills the screen.
void pdfCropScreenshots() {
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('pdf crop $lang', (tester) async {
      useTabletSize(tester);
      final cache = Directory.systemTemp.createTempSync('setding_pdfrx');
      addTearDown(() => cache.deleteSync(recursive: true));
      Pdfrx.cacheDirectoryPath = cache.path;
      final l10n = lookupAppLocalizations(Locale(lang));
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      // Two song sheets on A4 as the sheet music, with their page margins.
      final song = (await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        final entry = (await app.songs.getSong(id))!;
        final sheet = songPdfSong(
          SongPdfSource(entry),
          l10n: l10n,
          settings: const AppSettings(),
        );
        final pdf = await songsPdf(
          [sheet, sheet],
          await PdfAssets.load(),
          texts: SongPdfTexts(
            madeWith: l10n.pdfMadeWith,
            delegatePlaceholder: (_) => '',
            imagePlaceholder: l10n.pdfImageMissing,
          ),
        );
        final sheetId = await app.songs.addAttachment(
          id,
          name: lang == 'de' ? 'Noten' : 'Sheet music',
          bytes: pdf.bytes,
          pages: 2,
        );
        await app.songs.updateOverlay(
          id,
          (o) => o.copyWith(liveView: Value(sheetId)),
        );
        return (await app.songs.getSong(id))!;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: song.id)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-attachments')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pdf-crop-margin')), findsOneWidget);
      await shot(tester, '${lang}_55d_song_pdf_crop');

      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: [LiveItem.song(song)])),
        ),
      );
      // The pages are rendered outside the test's fake time.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('pdf-spread-page-2')), findsOneWidget);
      await shot(tester, '${lang}_25e_live_pdf_cropped');
      await app.dispose(tester);
    });
  }
}
