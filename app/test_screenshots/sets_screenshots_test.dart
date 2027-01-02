// Screenshots of the splash screen, the set list, its offline status and
// the set archive.
// See screenshot_support.dart.

import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/band_view.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/data/set_archive.dart';
import 'package:setding/data/backup.dart';
import 'package:setding/data/import_export.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/home_tab.dart';
import 'package:setding/ui/widgets/export_file.dart' show saveFileProvider;
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/sets/repertoire_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/sets/sets_screen.dart';
import 'package:setding/ui/songs/import_dialog.dart';
import 'package:setding/ui/songs/song_list.dart'
    show SongSearchBar, SongTile, songSearchDelay;
import 'package:setding/ui/widgets/logo.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/ui/pdf/pdf_branding.dart';
import 'package:setding/ui/sets/set_list.dart';
import 'package:setding/ui/sets/set_list_pdf.dart';
import 'package:setding/ui/pdf/song_pdf_export.dart';
import 'package:setding/settings/settings.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/sync_ui_test.dart' show syncNow;
import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  for (final dark in [false, true]) {
    screenshotTest('sets grouped by gig date ${dark ? 'dark' : 'light'}', (
      tester,
    ) async {
      useTabletSize(tester, landscape: false);
      final app = await TestApp.create(
        // Past sets expanded, to show all three sections.
        prefs: {
          'language': 'de',
          'themeMode': dark ? 'dark' : 'light',
          'pastSetsCollapsed': false,
        },
      );
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      await tester.runAsync(() async {
        for (final (name, venue, days) in [
          ('Sommerfest', 'Bern', 3),
          ('Hochzeit Meier', 'Thun', 17),
          ('Probe', null, null),
          ('Jazznacht', 'Biel', -12),
          ('Weihnachtskonzert', 'Luzern', -200),
        ]) {
          await app.sets.createSet(
            name: name,
            venue: venue,
            gigDate: days == null ? null : today.add(Duration(days: days)),
          );
        }
      });
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await shot(tester, 'de_1_sets_grouped${dark ? '_dark' : ''}');
      await app.dispose(tester);
    });
  }

  // Repertoire in the set list's app bar, the trash at the end of the list
  // (#853, #882).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('sets repertoire and trash $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      await tester.runAsync(() async {
        for (final (name, days) in [('Sommerfest', 3), ('Jazznacht', -12)]) {
          await app.sets.createSet(
            name: name,
            gigDate: today.add(Duration(days: days)),
          );
        }
        // A deleted set, so the trash link shows (#888).
        await app.sets.deleteSet(
          await app.sets.createSet(name: lang == 'de' ? 'Probe' : 'Rehearsal'),
        );
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SetsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sets-repertoire')), findsOneWidget);
      expect(find.byKey(const Key('sets-trash')), findsOneWidget);
      await shot(tester, '${lang}_2c_sets_tools');
      await app.dispose(tester);
    });
  }

  // The repertoire of the whole organization in one year, with the menu of
  // the periods open (#1802).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('repertoire of the organization $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'currentBandId': 'b1',
          'currentLibraryId': 'o1',
        },
        user: ann,
      );
      final year = DateTime.now().year - 1;
      await tester.runAsync(() async {
        await app.db
            .into(app.db.organizations)
            .insert(
              OrganizationsCompanion.insert(id: 'o1', name: 'Musikschule'),
            );
        await app.db
            .into(app.db.bands)
            .insert(
              BandsCompanion.insert(
                id: 'b1',
                name: 'Rockband',
                organizationId: const Value('o1'),
              ),
            );
        final songs = TestApp.songsIn(app, 'o1');
        for (final (title, rock, jazz) in [
          ('Amazing Grace', 7, 4),
          ('House of the Rising Sun', 6, 2),
          ('Scarborough Fair', 2, 5),
          ('Greensleeves', 0, 6),
          ('Oh When the Saints', 1, 3),
          ('Wayfaring Stranger', 2, 0),
          ('Danny Boy', 0, 1),
          ('Shenandoah', 0, 0),
          ('Auld Lang Syne', 0, 0),
        ]) {
          final id = await songs.createSong(source: '{title: $title}');
          for (final (band, name, count) in [
            ('b1', 'Rockband', rock),
            ('b2', 'Jazzensemble', jazz),
          ]) {
            if (count == 0) continue;
            final dates = [
              for (var i = count; i > 0; i--) DateTime(year, i + 3, 12),
              DateTime(year - 1, 6, 12),
            ];
            await app.db
                .into(app.db.orgPlays)
                .insert(
                  OrgPlaysCompanion.insert(
                    organizationId: 'o1',
                    songId: id,
                    bandId: band,
                    bandName: name,
                    playCount: dates.length,
                    lastPlayed: dates.first,
                    playDates: Value(dates),
                  ),
                );
          }
        }
        await app.db
            .into(app.db.syncCursors)
            .insert(
              SyncCursorsCompanion.insert(
                scope: 'o1',
                collection: SyncCollection.orgPlays,
                revision: Value(DateTime.now().millisecondsSinceEpoch ~/ 1000),
              ),
            );
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const RepertoireScreen(
              band: BandView(
                id: 'b1',
                name: 'Rockband',
                organizationId: 'o1',
                organizationName: 'Musikschule',
                role: BandRole.member,
                orgRole: OrgRole.member,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('repertoire-scope')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(MenuItemButton).first);
      await tester.pumpAndSettle();
      final period = find.byKey(const Key('repertoire-period'));
      await tester.tap(period);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, '$year'));
      await tester.pumpAndSettle();
      await tester.tap(period);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_2e_repertoire');
      await app.dispose(tester);
    });
  }

  // The plays of one song by the whole organization (#2196).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song history of the organization $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'currentBandId': 'b1',
          'currentLibraryId': 'o1',
        },
        user: ann,
      );
      app.backend.addOrganization('o1', 'Musikschule', admin: ann);
      app.backend.addBand('b1', 'Rockband', admin: ann, organizationId: 'o1');
      final year = DateTime.now().year - 1;
      final song = (await tester.runAsync(() async {
        final id = await TestApp.songsIn(app, 'o1').createSong(
          source:
              '{title: Amazing Grace}\n{key: G}\n\n'
              '[G]Amazing grace, how [C]sweet the [G]sound\n'
              'That saved a wretch like [D]me',
        );
        for (final (band, name, key, dates) in [
          (
            'b1',
            'Rockband',
            'G',
            [DateTime(year, 11, 8), DateTime(year, 6, 14), DateTime(year, 2)],
          ),
          (
            'b2',
            'Jazzensemble',
            'Bb',
            [DateTime(year, 12, 6), DateTime(year, 9, 20)],
          ),
          ('b3', 'Jugendchor', 'F', [DateTime(year - 1, 12, 20)]),
        ]) {
          await app.db
              .into(app.db.orgPlays)
              .insert(
                OrgPlaysCompanion.insert(
                  organizationId: 'o1',
                  songId: id,
                  bandId: band,
                  bandName: name,
                  playCount: dates.length,
                  lastPlayed: dates.first,
                  playedKey: Value(key),
                  playDates: Value(dates),
                ),
              );
        }
        await app.db
            .into(app.db.syncCursors)
            .insert(
              SyncCursorsCompanion.insert(
                scope: 'o1',
                collection: SyncCollection.orgPlays,
                revision: Value(DateTime.now().millisecondsSinceEpoch ~/ 1000),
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
      await tester.tap(find.byKey(const Key('app-bar-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-play-history')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('arrangement-band')));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .text(lang == 'de' ? 'Ganze Organisation' : 'Whole organization')
            .last,
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_2e2_song_history_organization');
      await app.dispose(tester);
    });
  }

  // The versions of a song summed up as a tree in the repertoire (#1974).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('repertoire versions $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final now = DateTime.now();
      await tester.runAsync(() async {
        // Title, language, plays and how many weeks ago the last one was.
        Future<String> song(
          String title,
          String language,
          int plays, [
          int weeks = 1,
        ]) async {
          final id = await app.songs.createSong(source: '{title: $title}');
          await app.songs.setLanguage(id, language);
          for (var i = 0; i < plays; i++) {
            final set = await app.sets.createSet(
              name: '$title $i',
              gigDate: DateTime(
                now.year,
                now.month,
                now.day - 7 * (weeks + i * 2),
              ),
            );
            await app.sets.addSongs(set, [id]);
          }
          return id;
        }

        final grace = await song('Amazing Grace', 'en', 3, 2);
        await app.songs.linkLanguageVersions(
          grace,
          await song('Wunderbari Gnad', 'gsw', 7),
        );
        await song('House of the Rising Sun', 'en', 6);
        final silent = await song('Silent Night', 'en', 1, 3);
        await app.songs.linkLanguageVersions(
          silent,
          await song('Stille Nacht', 'de', 4, 2),
        );
        await song('Scarborough Fair', 'en', 2);
        final saints = await song('Oh When the Saints', 'en', 2, 45);
        await app.songs.linkLanguageVersions(
          saints,
          await song('Wenn die Heiligen', 'de', 0),
        );
        await song('Shenandoah', 'en', 0);
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SetsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sets-repertoire')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_2e1_repertoire_versions');
      await app.dispose(tester);
    });
  }

  // The set dialog with a date and a time of day (#1838) and a second date
  // (ADR-0088, #1840): two services on a Sunday.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('set dialog time $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final id = (await tester.runAsync(
        () => app.sets.createSet(
          name: lang == 'de' ? 'Gottesdienst' : 'Sunday service',
          venue: lang == 'de' ? 'Kirche' : 'Church',
          gigDate: DateTime(2027, 1, 3, 9, 30),
          extraDates: [DateTime(2027, 1, 3, 11)],
        ),
      ))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: id)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-set')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('set-dialog-time')), findsOneWidget);
      await shot(tester, '${lang}_2d1_set_dialog_time');
      await app.dispose(tester);
    });
  }

  // Importing a set from the "New set" dialog (#882).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('new set dialog import $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SetsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('set-dialog-import')), findsOneWidget);
      await shot(tester, '${lang}_2d_new_set_import');
      await app.dispose(tester);
    });
  }

  // The song picker of a set, built like the song list: filters, sections
  // and two columns (#884).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('set song picker $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final setId = await tester.runAsync(() async {
        final ids = <String>[];
        for (final (title, artist, key, tag) in [
          ('All of Me', 'Gerald Marks', 'C', 'Jazz'),
          ('Autumn Leaves', 'Joseph Kosma', 'Gm', 'Jazz'),
          ('Blue Moon', 'Richard Rodgers', 'Eb', 'Ballad'),
          ('Bye Bye Blackbird', 'Ray Henderson', 'F', 'Jazz'),
          ('Fly Me to the Moon', 'Bart Howard', 'C', 'Swing'),
          ('Georgia on My Mind', 'Hoagy Carmichael', 'F', 'Ballad'),
          ('Misty', 'Erroll Garner', 'Eb', 'Ballad'),
          ('Moondance', 'Van Morrison', 'Am', 'Swing'),
        ]) {
          ids.add(
            await app.songs.createSong(
              source:
                  '{title: $title}\n{artist: $artist}\n{key: $key}\n'
                  '{tag: $tag}\n[$key]x',
            ),
          );
        }
        final now = DateTime.now();
        final past = await app.sets.createSet(
          name: 'Jazznacht',
          gigDate: now.subtract(const Duration(days: 30)),
        );
        await app.sets.addSongs(past, [ids[1], ids[6]]);
        return app.sets.createSet(
          name: 'Sommerfest',
          gigDate: now.add(const Duration(days: 3)),
        );
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: setId!)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'de' ? 'Songs hinzufügen' : 'Add songs'),
      );
      await tester.pumpAndSettle();
      // The tiles have a line for tempo and tags (#1919): scroll the list
      // until a song is built and in view before tapping it.
      final songList = find
          .ancestor(
            of: find.byType(SongTile).first,
            matching: find.byType(Scrollable),
          )
          .first;
      Future<void> scrollTo(String title) async {
        // From the top: scrollUntilVisible only scrolls down.
        tester.state<ScrollableState>(songList).position.jumpTo(0);
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text(title),
          100,
          scrollable: songList,
        );
        await tester.pumpAndSettle();
      }

      for (final title in ['Misty', 'All of Me']) {
        await scrollTo(title);
        await tester.tap(find.text(title));
      }
      await tester.pumpAndSettle();
      // Misty once more as the last song (#1903).
      await scrollTo('Misty');
      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('Misty'),
            matching: find.byType(SongTile),
          ),
          matching: find.byIcon(Icons.add),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1, 3'), findsOneWidget);
      expect(find.byKey(const Key('songs-tags')), findsOneWidget);
      await shot(tester, '${lang}_2e_song_picker');
      await app.dispose(tester);
    });
  }

  // The song picker searching only the titles (#1930): "moon" finds the
  // songs with it in the title, not the one that only sings of it.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('set song picker title search $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final setId = await tester.runAsync(() async {
        for (final (title, artist, key, lyrics) in [
          ('Blue Moon', 'Richard Rodgers', 'Eb', 'you saw me standing alone'),
          ('Fly Me to the Moon', 'Bart Howard', 'C', 'let me play'),
          ('Moondance', 'Van Morrison', 'Am', 'a marvelous night'),
          ('Harvest', 'Neil Young', 'G', 'under the harvest moon'),
          ('Misty', 'Erroll Garner', 'Eb', 'look at me'),
        ]) {
          await app.songs.createSong(
            source:
                '{title: $title}\n{artist: $artist}\n{key: $key}\n'
                '[$key]$lyrics',
          );
        }
        return app.sets.createSet(
          name: 'Sommerfest',
          gigDate: DateTime.now().add(const Duration(days: 3)),
        );
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: setId!)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'de' ? 'Songs hinzufügen' : 'Add songs'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('song-search-title-only')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(SongSearchBar),
          matching: find.byType(TextField),
        ),
        'moon',
      );
      await tester.pump(songSearchDelay * 2);
      await tester.pumpAndSettle();
      expect(find.byType(SongTile), findsNWidgets(3));
      await shot(tester, '${lang}_2e1_song_picker_titles');
      await app.dispose(tester);
    });
  }

  for (final dark in [false, true]) {
    screenshotTest('splash ${dark ? 'dark' : 'light'}', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 2.5;
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: SplashScreen(),
          ),
        ),
      );
      await shot(tester, '0_splash_${dark ? 'dark' : 'light'}');
    });
  }

  // Switching a set item to another language version (ADR-0053, #807).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('set language version $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final setId = (await tester.runAsync(() async {
        final en = await app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '{start_of_verse}\n[D]I walk along the river\n{end_of_verse}\n'
              '{start_of_chorus}\n[G]You are my light\n{end_of_chorus}\n',
        );
        final de = await app.songs.createSong(
          source:
              '{title: Morgenlicht}\n{artist: Ann Trainor}\n{key: E}\n'
              '{start_of_verse}\n[E]Ich gehe durch die Nacht\n{end_of_verse}\n'
              '{start_of_chorus}\n[A]Du bist mein Licht\n{end_of_chorus}\n',
        );
        final ch = await app.songs.createSong(
          source:
              '{title: Morgeliecht}\n{artist: Ann Trainor}\n{key: D}\n'
              '{start_of_verse}\n[D]Mir sind hüt alli da\n{end_of_verse}\n',
        );
        await app.songs.setLanguage(en, 'en');
        await app.songs.setLanguage(de, 'de');
        await app.songs.setLanguage(ch, 'gsw');
        await app.songs.linkLanguageVersions(en, de);
        await app.songs.linkLanguageVersions(en, ch);
        final grace = await app.songs.createSong(
          source: '{title: Amazing Grace}\n{key: G}\n[G]Amazing grace\n',
        );
        final set = await app.sets.createSet(
          name: lang == 'de' ? 'Sommerfest' : 'Summer party',
          gigDate: DateTime(2027, 6, 21),
          venue: 'Bern',
        );
        await app.sets.addSongs(set, [en, grace]);
        return set;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: setId)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .byWidgetPredicate((w) => '${w.key}'.contains('set-item-menu-'))
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('set-item-action-version')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_41_set_language_version');
      await app.dispose(tester);
    });
  }

  // Set archive (ADR-0043 §1b, #707): the export options, the preview of an
  // import that finds the set again and the report.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    // A marker with a text to read out (ADR-0087): the symbol in the set and
    // the notes in the dialog.
    screenshotTest('marker notes $lang', (tester) async {
      useTabletSize(tester);
      final de = lang == 'de';
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final title = de ? 'Lesung Psalm 23' : 'Reading Psalm 23';
      final setId = (await tester.runAsync(() async {
        final songs = [
          for (final (name, key) in [
            ('Morning Light', 'D'),
            ('Amazing Grace', 'G'),
          ])
            await app.songs.createSong(
              source: '{title: $name}\n{key: $key}\n[$key]La\n',
            ),
        ];
        final set = await app.sets.createSet(
          name: de ? 'Gottesdienst' : 'Sunday service',
          gigDate: DateTime(2027, 6, 20),
          venue: 'Bern',
        );
        await app.sets.addSongs(set, [songs.first]);
        await app.sets.addMarker(
          set,
          MarkerIcons.microphone,
          title,
          details: de
              ? 'Der HERR ist mein Hirte;\nmir wird nichts mangeln.\n\n'
                    'Er weidet mich auf einer grünen Aue\n'
                    'und führet mich zum frischen Wasser.'
              : 'The LORD is my shepherd;\nI shall not want.\n\n'
                    'He maketh me to lie down in green pastures:\n'
                    'he leadeth me beside the still waters.',
        );
        await app.sets.addSongs(set, [songs.last]);
        return set;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: setId)),
        ),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_2f_set_marker_notes');
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_2g_marker_notes');
      // The notes on stage.
      final live = (await tester.runAsync(
        () async => [
          for (final v in await app.sets.getItems(setId))
            v.song == null
                ? LiveItem.marker(
                    v.item.icon,
                    v.item.note,
                    details: v.item.details,
                  )
                : LiveItem.song(v.song!),
        ],
      ))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: live, initialIndex: 1)),
        ),
      );
      await shot(tester, '${lang}_4d_live_marker_notes');
      await app.dispose(tester);
    });

    screenshotTest('set archive $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final (setId, zip) = (await tester.runAsync(() async {
        final morning = await app.songs.createSong(
          source:
              '{title: Morning Light}\n{artist: Ann Trainor}\n{key: D}\n'
              '[D]Morning light on the [G]hill\n',
        );
        final grace = await app.songs.createSong(
          source: '{title: Amazing Grace}\n{key: G}\n[G]Amazing grace\n',
        );
        await ArrangementRepository(app.db)
            .save(localBandId, morning, transpose: 2, sequence: 'V1, C, V2, C');
        final set = await app.sets.createSet(
          name: lang == 'de' ? 'Sommerfest' : 'Summer party',
          gigDate: DateTime(2027, 6, 21),
          venue: 'Bern',
        );
        await app.sets.addSongs(set, [morning]);
        await app.sets.addMarker(set, MarkerIcons.breakIcon, '');
        await app.sets.addSongs(set, [grace]);
        final zip = await SetArchiveService(BackupService(app.db, app.storage))
            .export(set);
        // Gone from the library since: the import adds it again.
        await app.songs.deleteSong(grace);
        return (set, zip);
      }))!;

      var pdfSaved = false;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: SetScreen(setId: setId),
            extra: [
              saveFileProvider.overrideWithValue((
                name,
                bytes, {
                mimeType = '',
              }) async {
                pdfSaved = true;
                return true;
              }),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> openSetMenu() async {
        await tester.tap(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byType(PopupMenuButton<String>),
          ),
        );
        await tester.pumpAndSettle();
      }

      // The set list PDF with its paper size and orientation (ADR-0074 §4).
      // After the PDF export, the message offers "Open" (#721).
      await openSetMenu();
      await tester.tap(find.byKey(const Key('set-export-menu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pdf-paper')), findsOneWidget);
      // The songs attached after the set list (ADR-0074 §7).
      await tester.tap(find.byKey(const Key('set-export-attach-songs')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_28b_set_export_pdf');
      await tester.tap(find.byKey(const Key('set-export-start')));
      // The PDF is built outside the fake clock (fonts, isolates).
      for (var i = 0; i < 200 && !pdfSaved; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(find.byType(SnackBarAction), findsOneWidget);
      await shot(tester, '${lang}_28_set_pdf_exported');
      ScaffoldMessenger.of(tester.element(find.byType(SetScreen)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();

      await openSetMenu();
      await tester.tap(find.byKey(const Key('set-export-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('export-format-archive')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('set-export')), findsOneWidget);
      await shot(tester, '${lang}_27_set_export');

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
                        ImportFile('set.zip', zip),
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
      Future<void> waitFor(Finder finder) async {
        for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(finder, findsOneWidget);
      }

      await waitFor(find.byKey(const Key('set-import-replace')));
      // As a copy: the preview shows the copy name (#719).
      await tester.tap(find.byKey(const Key('set-import-copy')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('set-import-new-name')), findsOneWidget);
      await shot(tester, '${lang}_27b_set_import');
      await tester.tap(find.byKey(const Key('set-import-start')));
      await waitFor(find.byKey(const Key('set-import-result')));
      await shot(tester, '${lang}_27c_set_import_result');
      await app.dispose(tester);
    });
  }

  // The offline status (ADR-0001, #744): a set with a song that is not on
  // the device, and the warning when the last sync is too long ago.
  for (final lang in ['de', 'en']) {
    screenshotTest('offline status $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': lang == 'de' ? 'light' : 'dark',
          'currentBandId': 'b1',
        },
        user: ann,
      );
      app.backend.addBand('b1', 'Rock', admin: ann, organizationId: 'o1');
      // The data comes from the server, as on a member's device.
      RemoteSong song(String id, String title, String key) => RemoteSong(
        id: id,
        organizationId: 'o1',
        title: title,
        chordpro: '{title: $title}\n{key: $key}',
      );
      RemoteSetItem item(String id, String songId) =>
          RemoteSetItem(id: id, type: SetItemType.song, songId: songId);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      app.backend
        ..putSong(song('s1', 'Morning Light', 'D'))
        ..putSong(song('s2', 'Late Train Home', 'E'))
        ..putAttachment(
          const RemoteAttachment(
            id: 'a1',
            organizationId: 'o1',
            songId: 's2',
            name: 'Lead sheet',
            pages: 1,
            sizeBytes: 3,
          ),
          // No file: the download fails, so the PDF is not on this device.
        )
        ..putSet(
          RemoteSet(
            id: 'set1',
            bandId: 'b1',
            name: 'Sommerfest',
            venue: 'Bern',
            gigDate: today.add(const Duration(days: 3)),
            items: [item('i1', 's1'), item('i2', 's2')],
          ),
        );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await syncNow(tester);
      app.backend.putSet(
        RemoteSet(
          id: 'set2',
          bandId: 'b1',
          name: 'Probe',
          items: [item('i3', 's1')],
        ),
      );
      await syncNow(tester);
      // The last sync was three days ago.
      final synced = TestApp.defaultSyncClock!();
      app.syncClock = () => synced.add(const Duration(days: 3));
      app.syncClockMoved(tester);
      await openTab(tester, HomeTab.sets);
      // The file check is real I/O.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
      }
      expect(find.byKey(const Key('sync-stale-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('offline-missing')), findsOneWidget);
      await shot(tester, '${lang}_34_offline_status');
      await app.dispose(tester);
    });
  }

  // An organization without a band of the user (#856): band and song
  // library are one selection, so the sets tab shows a hint instead of the
  // sets of another band.
  for (final lang in ['de', 'en']) {
    screenshotTest('no band $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      const bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': lang == 'de' ? 'light' : 'dark',
          'currentBandId': '',
          'currentLibraryId': 'o2',
        },
        user: ann,
      );
      app.backend
        ..addBand('b1', 'Rock', admin: ann, organizationId: 'o1')
        ..addOrganization(
          'o2',
          lang == 'de' ? 'Kirchenchor' : 'Church Choir',
          admin: bob,
        )
        ..addOrgMember('o2', ann, OrgRole.member);
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await syncNow(tester);
      await openTab(tester, HomeTab.sets);
      expect(find.byKey(const Key('no-band-hint')), findsOneWidget);
      await shot(tester, '${lang}_43_no_band');
      await app.dispose(tester);
    });
  }

  // The band switcher of the sets tab, grouped by organization (#864).
  for (final lang in ['de', 'en']) {
    screenshotTest('band switcher $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      const bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');
      final de = lang == 'de';
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': de ? 'light' : 'dark',
          'currentBandId': 'b2',
          'currentLibraryId': 'o1',
        },
        user: ann,
      );
      app.backend
        ..addOrganization('o1', de ? 'Musikschule' : 'Music School', admin: ann)
        ..addBand('b1', 'Rockband', admin: ann, organizationId: 'o1')
        ..addBand('b2', 'Jazz Combo', admin: ann, organizationId: 'o1')
        ..addOrganization('o2', de ? 'Kirchgemeinde' : 'Parish', admin: bob)
        ..addBand(
          'b3',
          de ? 'Lobpreis' : 'Worship',
          admin: bob,
          organizationId: 'o2',
        )
        ..addMember('b3', ann, BandRole.member)
        // A long name takes two lines next to the role below it (#1664).
        ..addBand(
          'b4',
          de
              ? 'Lobpreis-Team Abendgottesdienst Sonntag'
              : 'Evening Service Worship Team Sunday',
          admin: bob,
          organizationId: 'o1',
        );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await syncNow(tester);
      await openTab(tester, HomeTab.sets);
      await tester.tap(find.byKey(const Key('band-switcher')).first);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.domain), findsNWidgets(2));
      await shot(tester, '${lang}_43b_band_switcher');
      await app.dispose(tester);
    });
  }

  // Copying a set into another band: the bands grouped by organization,
  // also across organizations (#1378).
  for (final lang in ['de', 'en']) {
    screenshotTest('set copy to band $lang', (tester) async {
      useTabletSize(tester, landscape: false);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      const bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');
      final de = lang == 'de';
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': de ? 'light' : 'dark',
          'currentBandId': 'b1',
        },
        user: ann,
      );
      app.backend
        ..addOrganization('o1', de ? 'Musikschule' : 'Music School', admin: ann)
        ..addBand('b1', 'Rockband', admin: ann, organizationId: 'o1')
        ..addBand('b2', 'Jazz Combo', admin: ann, organizationId: 'o1')
        ..addOrganization('o2', de ? 'Kirchgemeinde' : 'Parish', admin: bob)
        ..addBand(
          'b3',
          de ? 'Lobpreis' : 'Worship',
          admin: bob,
          organizationId: 'o2',
        )
        ..addMember('b3', ann, BandRole.planner);
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await syncNow(tester);
      final id = await SetRepository(
        app.db,
        app.storage,
        bandId: 'b1',
        userId: 'ann',
      ).createSet(name: de ? 'Sommerkonzert' : 'Summer concert');
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: id)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(de ? 'In Band kopieren' : 'Copy to band'));
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      await shot(tester, '${lang}_43c_set_copy_to_band');
      await app.dispose(tester);
    });
  }

  // A page of the set list PDF: one column in landscape (the default, #1650)
  // with key, tempo and sequence on one line per song (#1648), the setDING footer and the QR code to the set (ADR-0074 §4,
  // §10; the tempo #1571).
  for (final lang in ['de', 'en']) {
    screenshotTest('set list pdf page $lang', (tester) async {
      final cache = Directory.systemTemp.createTempSync('setding_pdfrx');
      addTearDown(() => cache.deleteSync(recursive: true));
      Pdfrx.cacheDirectoryPath = cache.path;
      final l10n = lookupAppLocalizations(Locale(lang));
      final de = lang == 'de';
      const titles = [
        ('Morning Light', 'E', 96, 'V1, C, V2, C'),
        ('Amazing Grace', 'G', 72, 'V1, V2, V3'),
        ('Blue Horizon', 'Am', 118, 'I, V1, C, V2, C, O'),
        ('City Lights', 'D', 124, 'V1, PC, C, V2, PC, C, B, C'),
        ('River Song', 'C', 88, 'V1, C, V2, C, C'),
        ('Golden Hour', 'F', null, 'I, V1, V2, C, O'),
        ('Long Road Home', 'Bb', 104, 'V1, C, V2, C, B, C'),
        ('Northern Star', 'A', 132, 'V1, V2, C, V3, C'),
        ('Summer Rain', 'G', 92, 'I, V1, C, V2, C, O'),
        ('Wildflower', 'D', 110, 'V1, C, V2, C'),
        ('Last Dance', 'E', 126, 'V1, C, V2, C, C'),
        ('Goodnight', 'C', 68, 'V1, C'),
      ];
      final list = SetList(
        de ? 'Sommerfest' : 'Summer party',
        '21.6.2027 · Bern',
        [
          for (final (i, (title, key, tempo, sequence)) in titles.indexed) ...[
            SetListSong(
              i + 1,
              title,
              key: key,
              tempo: tempo == null ? null : l10n.bpm(tempo),
              sequence: sequence,
            ),
            if (i == 5)
              SetListMarker(
                de ? 'Pause' : 'Break',
                icon: MarkerIcons.breakIcon,
              ),
          ],
          SetListMarker(de ? 'Zugabe' : 'Encore', icon: MarkerIcons.breakIcon),
        ],
      );
      final image = (await tester.runAsync(() async {
        // The songs attached, so the list names their pages (§7).
        final songs = [
          for (final (i, (title, key, _, sequence)) in titles.indexed)
            (
              i + 1,
              songPdfSong(
                SongPdfSource(
                  SongEntry(
                    id: title,
                    libraryId: 'l',
                    chordproSource:
                        '{title: $title}\n{key: $key}\n'
                        '{start_of_verse: Verse 1}\n[$key]$title\n'
                        '{end_of_verse}',
                    title: title,
                    chordproProblems: 0,
                    chordproConversions: 0,
                    revision: 0,
                    updatedAt: DateTime(2026),
                    deleted: false,
                    purged: false,
                  ),
                  setSequence: sequence,
                ),
                l10n: l10n,
                settings: const AppSettings(),
              ),
            ),
        ];
        final pdf = await setListPdf(
          list,
          await PdfAssets.load(),
          songs: SetListSongs(
            songs,
            texts: songPdfTexts(l10n),
            pageLabel: l10n.pdfPageRef,
          ),
          footer: PdfFooterTexts(
            madeWith: l10n.pdfMadeWith,
            left: l10n.pdfAsOf(de ? '30.11.2026' : 'Nov 30, 2026'),
          ),
          qr: (
            link: 'https://app.setding.app/sets/k3x9q2m7p1z8w4t',
            label: l10n.pdfQrOpenSet,
          ),
        );
        final doc = await PdfDocument.openData(pdf.bytes);
        final page = doc.pages.first;
        const width = 900;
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
      await shot(tester, '${lang}_28c_set_list_pdf_page');
      image.dispose();
    });
  }
}
