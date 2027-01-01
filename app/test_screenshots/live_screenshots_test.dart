// Screenshots of live mode for drums, keyboard and freehand notes.
// See screenshot_support.dart.
import 'dart:async';
import 'dart:math' as math;

import 'package:chordpro/chordpro.dart' show Subdivision;

import 'package:setding/data/database.dart';
import 'package:setding/data/demo_song.dart';
import 'package:setding/midi/midi_output.dart';
import 'package:setding/platform/device_battery.dart';
import 'package:setding/ui/introduction/introduction.dart';
import 'package:setding/ui/live/live_clock.dart';
import 'package:setding/ui/live/live_beat.dart'
    show BeatBallPainter, BeatPiePainter;
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/render/song_header.dart';
import 'package:setding/ui/settings_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:flutter/services.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  // Live mode for drums (ADR-0026): the song map with drum notes instead of
  // the chord sheet, and on wide screens the beat panel with the set.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer live mode $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'clickStart': 'manual',
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          lang == 'de' ? _drumsDe : _drums,
          _drumsNext,
          demoSongSource,
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await shot(tester, '${lang}_11_live_drums');
      await app.dispose(tester);
    });
  }

  // Personal notes on the parts of the song map (ADR-0091): for one place
  // and for every chorus, and the dialog that writes them.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer part notes $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'clickStart': 'manual',
        },
      );
      final de = lang == 'de';
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          de ? _drumsDe : _drums,
          _drumsNext,
          demoSongSource,
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        await app.songs.updateOverlay(
          items.first.song!.id,
          (o) => o.copyWith(
            partNotes: Value(
              PartNotes({
                'verse|1|1': de
                    ? 'Break vor der letzten Zeile'
                    : 'Break before the last line',
                'chorus': de ? 'Betonung auf 2 und 4' : 'Accent on 2 and 4',
              }),
            ),
          ),
        );
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await shot(tester, '${lang}_11i_live_drums_notes');
      await tester.tap(find.byKey(const ValueKey('part-note-verse|1|1')));
      await shot(tester, '${lang}_11j_live_drums_note_dialog');
      await app.dispose(tester);
    });
  }

  // The control bar of the drummer view (#1757): no controls of the chord
  // sheet, and the font menu, which scales the set and the song map.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer font $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'clickStart': 'manual',
          'drumFontScale': 1.2,
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          lang == 'de' ? _drumsDe : _drums,
          _drumsNext,
          demoSongSource,
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pumpAndSettle();
      // The middle of the screen opens the controls.
      await tester.tapAt(tester.getCenter(find.byType(LiveScreen)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-font')));
      await shot(tester, '${lang}_11g_live_drums_font');
      await app.dispose(tester);
    });
  }

  // 6/8 (#1961): every eighth by default, the 1 and the 4 large; the
  // tempo names the dotted quarter. The 4 lit.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer compound meter $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'countInBars': 0,
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          (lang == 'de' ? _drumsDe : _drums)
              .replaceFirst(RegExp(r'\{tempo: \d+\}'), '{tempo: 58}')
              .replaceFirst('{time: 4/4}', '{time: 6/8}'),
          _drumsNext,
          demoSongSource,
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pump();
      await tester.pump();
      // 58 dotted quarters: the 4 at 1034 ms.
      final out = app.clickOutput;
      out.time = out.plays.last.at + const Duration(milliseconds: 1100);
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const Key('beat-dot-lit')), findsOneWidget);
      await shot(tester, '${lang}_11h_live_drums_compound', settle: false);
      await app.dispose(tester);
    });
  }

  // The subdivisions of the beat (#1743): small dots between the beats of
  // the large beat, the "and" of the 2 lit.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer subdivisions $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'countInBars': 0,
          'beatSubdivision': 'eighths',
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          lang == 'de' ? _drumsDe : _drums,
          _drumsNext,
          demoSongSource,
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pump();
      await tester.pump();
      // 118 BPM: the 2 at 508 ms, its "and" 254 ms later.
      final out = app.clickOutput;
      out.time = out.plays.last.at + const Duration(milliseconds: 790);
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const Key('beat-step-lit')), findsOneWidget);
      await shot(tester, '${lang}_11c_live_drums_subdivisions', settle: false);
      await app.dispose(tester);
    });
  }

  // The subdivisions as rings around the beat dots (#1744): sixteenths,
  // two rings, the inner one of the 2 lit on its "and".
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer subdivision rings $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'countInBars': 0,
          'beatSubdivision': 'sixteenths',
          'beatSubdivisionStyle': 'rings',
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          lang == 'de' ? _drumsDe : _drums,
          _drumsNext,
          demoSongSource,
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pump();
      await tester.pump();
      // 118 BPM: the 2 at 508 ms, its "and" 254 ms later.
      final out = app.clickOutput;
      out.time = out.plays.last.at + const Duration(milliseconds: 790);
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const Key('beat-ring-lit')), findsOneWidget);
      await shot(
        tester,
        '${lang}_11d_live_drums_subdivision_rings',
        settle: false,
      );
      await app.dispose(tester);
    });
  }

  // The subdivisions as pies (#1745): sixteenths, the pie of the 2 filled
  // up to its "and".
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer subdivision pie $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'countInBars': 0,
          'beatSubdivision': 'sixteenths',
          'beatSubdivisionStyle': 'pie',
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          lang == 'de' ? _drumsDe : _drums,
          _drumsNext,
          demoSongSource,
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pump();
      await tester.pump();
      // 118 BPM: the 2 at 508 ms, its "and" 254 ms later.
      final out = app.clickOutput;
      out.time = out.plays.last.at + const Duration(milliseconds: 790);
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        (tester
                    .widget<CustomPaint>(find.byKey(const Key('beat-pie-1')))
                    .painter!
                as BeatPiePainter)
            .filled,
        3,
      );
      await shot(
        tester,
        '${lang}_11e_live_drums_subdivision_pie',
        settle: false,
      );
      await app.dispose(tester);
    });
  }

  // The subdivisions as a bouncing ball (#1746): sixteenths, the ball on
  // its way from the 2 to the 3, past the "and".
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer subdivision ball $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'countInBars': 0,
          'beatSubdivision': 'sixteenths',
          'beatSubdivisionStyle': 'ball',
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          lang == 'de' ? _drumsDe : _drums,
          _drumsNext,
          demoSongSource,
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pump();
      await tester.pump();
      // 118 BPM: the 2 at 508 ms, its "and" 254 ms later; the ball a bit
      // past it.
      final out = app.clickOutput;
      out.time = out.plays.last.at + const Duration(milliseconds: 860);
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        (tester
                    .widget<CustomPaint>(find.byKey(const Key('beat-ball')))
                    .foregroundPainter!
                as BeatBallPainter)
            .litMarks,
        2,
      );
      await shot(
        tester,
        '${lang}_11f_live_drums_subdivision_ball',
        settle: false,
      );
      await app.dispose(tester);
    });
  }

  // A failed wake lock (#1469): said once when live mode starts, where the
  // band can still fix it; while playing only the icon in the info bar.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('wake lock notice $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      app.wakeLock.fail = true;
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        return [LiveItem.song((await app.songs.getSong(id))!)];
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live-wakelock-message')), findsOneWidget);
      expect(find.byKey(const Key('live-wakelock-notice')), findsOneWidget);
      await shot(tester, '${lang}_4h_live_wake_lock');
      // Once the message is gone, the icon in the info bar stays.
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live-wakelock-message')), findsNothing);
      await shot(tester, '${lang}_4i_live_wake_lock_icon');
      await app.dispose(tester);
    });
  }

  // Time of day and playing time in the info line (#1505).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('live clock $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'liveClock': true,
          'liveClockFormat': dark ? 'h12' : 'h24',
          'liveElapsed': true,
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          demoSongSource,
          '{title: Morning Light}\n[G]La',
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      var now = DateTime(2026, 12, 5, 20, 15);
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: LiveScreen(items: items!),
            extra: [liveNowProvider.overrideWithValue(() => now)],
          ),
        ),
      );
      await tester.pumpAndSettle();
      // 37 minutes into the gig.
      now = now.add(const Duration(minutes: 37));
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(find.byKey(const Key('live-clock')), findsOneWidget);
      expect(find.byKey(const Key('live-elapsed')), findsOneWidget);
      await shot(tester, '${lang}_4j_live_clock');
      await app.dispose(tester);
    });
  }

  // The battery level in the info line (#1515): low and not on the
  // charger, next to the playing time and the time of day.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('live battery $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'liveBattery': true,
          'liveClock': true,
          'liveClockFormat': dark ? 'h12' : 'h24',
          'liveElapsed': true,
        },
      );
      app.battery.reading = const BatteryReading(level: 18, onCharger: false);
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          demoSongSource,
          '{title: Morning Light}\n[G]La',
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      var now = DateTime(2026, 12, 5, 20, 15);
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: LiveScreen(items: items!),
            extra: [liveNowProvider.overrideWithValue(() => now)],
          ),
        ),
      );
      await tester.pumpAndSettle();
      now = now.add(const Duration(minutes: 52));
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(find.byKey(const Key('live-battery-low')), findsOneWidget);
      await shot(tester, '${lang}_4k_live_battery');
      await app.dispose(tester);
    });
  }

  // Drummer mode on a phone (#952): the beat above, the song map of the
  // current song below, switched from the set with the segmented button.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('drummer phone song map $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'clickStart': 'manual',
          'drumPanelView': 'songMap',
        },
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [lang == 'de' ? _drumsDe : _drums, _drumsNext]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await shot(tester, '${lang}_11b_live_drums_phone');
      await app.dispose(tester);
    });
  }

  // The grouping, subdivisions (#698) and accent on the 1 (#1666) of the
  // click per song: in the tempo row of the control bar, with the menu of
  // the accent open.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('click per song $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'clickStart': 'manual',
        },
      );
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: _oddMeter);
        await app.songs.updateOverlay(
          id,
          (o) => o.copyWith(
            clickSubdivision: const Value(Subdivision.sixteenths),
            clickAccent: const Value(false),
          ),
        );
        final next = await app.songs.createSong(source: _drumsNext);
        return [
          LiveItem.song((await app.songs.getSong(id))!),
          LiveItem.song((await app.songs.getSong(next))!),
        ];
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(find.byType(LiveScreen)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('click-accent-button')));
      await shot(tester, '${lang}_25_live_click');
      await app.dispose(tester);
    });
  }

  // The personal capo in the control bar (#1399), next to the key, with
  // its menu open: each fret with the key it is played in.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('capo in live mode $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        await app.songs.updateOverlay(
          id,
          (o) => o.copyWith(capoFret: const Value(2)),
        );
        return [LiveItem.song((await app.songs.getSong(id))!)];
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
      await tester.tap(find.byKey(const Key('live-capo')));
      await shot(tester, '${lang}_25b_live_capo');
      await app.dispose(tester);
    });
  }

  // The font size menu of the control bar (#1491): Smaller, Larger and Fit
  // to page.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('font menu in live mode $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        return [LiveItem.song((await app.songs.getSong(id))!)];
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
      await tester.tap(find.byKey(const Key('live-font')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-font-larger')));
      await shot(tester, '${lang}_25c_live_font_menu');
      await app.dispose(tester);
    });
  }

  // The chord diagrams of a song shown from the More menu (#1501): the
  // diagrams at the top and the menu with the entry that hides them again.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('diagrams menu in live mode $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        return [LiveItem.song((await app.songs.getSong(id))!)];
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
      await tester.tap(find.byKey(const Key('live-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-diagrams')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-more')));
      await shot(tester, '${lang}_25d_live_diagrams_menu');
      await app.dispose(tester);
    });
  }

  // Hidden parts (#1981): the chip in the header names them, and the More
  // menu has the entry that shows them.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('hidden parts in live mode $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'showOutsideSequence': false,
          'repeatedChorusOnce': true,
        },
      );
      const source =
          '{title: Morning Light}\n{artist: The Paper Boats}\n{key: G}\n'
          '{tempo: 96}\n{time: 4/4}\n{x_sequence: V1, C, V2, C}\n\n'
          '{start_of_verse: Verse 1}\n'
          '[G]Morning light is [D]on the sea\n'
          '[Em]Every wave is [C]calling me\n{end_of_verse}\n\n'
          '{start_of_chorus: Chorus}\n'
          '[G]Sail away, [D]sail away\n[C]To the edge of [G]day\n'
          '{end_of_chorus}\n\n'
          '{start_of_verse: Verse 2}\n'
          '[G]Paper boats and [D]silver rain\n'
          '[Em]Carry me back [C]home again\n{end_of_verse}\n\n'
          '{start_of_chorus: Chorus}\n'
          '[G]Sail away, [D]sail away\n[C]To the edge of [G]day\n'
          '{end_of_chorus}\n\n'
          '{start_of_bridge: Bridge}\n'
          '[Em]Hold the [C]line\n{end_of_bridge}\n';
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: source);
        return [LiveItem.song((await app.songs.getSong(id))!)];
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
      await tester.tap(find.byKey(const Key('live-more')));
      await shot(tester, '${lang}_25f_live_hidden_parts');
      await app.dispose(tester);
    });
  }

  // Freehand notes in live mode (ADR-0032): a highlighted line, a circled
  // chord, an arrow and a stamp, drawn with the stylus; once with the
  // toolbar of drawing mode, once while playing.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('freehand notes $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        return [LiveItem.song((await app.songs.getSong(id))!)];
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pumpAndSettle();
      final page = tester.getRect(find.byType(PageView));
      await tester.tapAt(page.center);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-annotations-draw')));
      await tester.pumpAndSettle();

      Future<void> stroke(List<Offset> points) async {
        final g = await tester.startGesture(
          page.topLeft + points.first,
          kind: PointerDeviceKind.stylus,
        );
        for (final p in points.skip(1)) {
          await g.moveTo(page.topLeft + p);
          await tester.pump();
        }
        await g.up();
        await tester.pumpAndSettle();
      }

      Future<void> pick(String key) async {
        // The colours are in a drop-up (#1412).
        if (key.startsWith('annotation-color-')) {
          await tester.tap(find.byKey(const Key('annotation-color')));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
      }

      List<Offset> ellipse(Offset c, double rx, double ry) => [
        for (var i = 0; i <= 26; i++)
          c +
              Offset(
                rx * math.cos(i * math.pi / 12 - 0.4),
                ry * math.sin(i * math.pi / 12 - 0.4),
              ),
      ];

      List<Offset> line(Offset from, Offset to) => [
        for (var i = 0; i <= 12; i++) Offset.lerp(from, to, i / 12)!,
      ];

      // Highlighter: the first line of the chorus, in yellow.
      await pick('annotation-tool-highlighter');
      await pick('annotation-color-6');
      await stroke(line(_noteSpots.highlightFrom, _noteSpots.highlightTo));
      // Pen: circle a chord, draw an arrow to it.
      await pick('annotation-tool-pen');
      await pick('annotation-color-0');
      await stroke(ellipse(_noteSpots.circle, 42, 20));
      await pick('annotation-color-1');
      final (from, to) = (_noteSpots.arrowFrom, _noteSpots.arrowTo);
      await stroke(line(from, to));
      final dir = (to - from) / (to - from).distance;
      final perp = Offset(-dir.dy, dir.dx);
      await stroke([to - dir * 22 + perp * 12, to, to - dir * 22 - perp * 12]);
      // Stamp: a fermata where the band holds.
      await pick('annotation-tool-stamp');
      await tester.tap(find.byKey(const Key('annotation-stamp-fermata')).last);
      await tester.pumpAndSettle();
      await stroke([_noteSpots.stamp]);
      await pick('annotation-tool-pen');
      await shot(tester, '${lang}_17_annotations');
      // The colours in their drop-up (#1412).
      await tester.tap(find.byKey(const Key('annotation-color')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_17c_annotations_colors');
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      // Two fingers zoom in to draw finely (#1790), on the circled chord.
      final centre = page.topLeft + _noteSpots.circle;
      final f1 = await tester.startGesture(
        centre - const Offset(40, 0),
        kind: PointerDeviceKind.touch,
      );
      final f2 = await tester.startGesture(
        centre + const Offset(40, 0),
        kind: PointerDeviceKind.touch,
      );
      for (var i = 1; i <= 10; i++) {
        await f1.moveTo(centre - Offset(40 + 6.0 * i, 0));
        await f2.moveTo(centre + Offset(40 + 6.0 * i, 0));
        await tester.pump();
      }
      await f1.up();
      await f2.up();
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_17e_annotations_zoom');
      await pick('annotation-zoom-reset');

      await pick('annotation-done');
      await shot(tester, '${lang}_17b_annotations_live');
      await app.dispose(tester);
    });
  }

  // The space for notes below the sequence (ADR-0082): a short song with a
  // large space, a handwritten note and a stamp in it, and the Font menu
  // with the sizes open.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('note space $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: _noteSpaceSong);
        await app.songs.saveOverlay(
          (await app.songs.getOverlay(id))
              .copyWith(noteSpace: const Value(NoteSpace.large)),
        );
        return [LiveItem.song((await app.songs.getSong(id))!)];
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pumpAndSettle();
      final page = tester.getRect(find.byType(PageView));
      await tester.tapAt(page.center);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-annotations-draw')));
      await tester.pumpAndSettle();

      Future<void> stroke(List<Offset> points) async {
        final g = await tester.startGesture(
          page.topLeft + points.first,
          kind: PointerDeviceKind.stylus,
        );
        for (final p in points.skip(1)) {
          await g.moveTo(page.topLeft + p);
          await tester.pump();
        }
        await g.up();
        await tester.pumpAndSettle();
      }

      // A handwritten "4x" in the space, circled, and an arrow from it
      // down to the verse.
      final top = tester.getRect(find.byType(SongHeader)).bottom - page.top;
      await tester.tap(find.byKey(const Key('annotation-tool-pen')));
      await tester.pumpAndSettle();
      List<Offset> path(Offset at, List<(double, double)> points) => [
        for (var i = 0; i < points.length - 1; i++)
          for (var t = 0; t < 6; t++)
            at +
                Offset.lerp(
                  Offset(points[i].$1, points[i].$2),
                  Offset(points[i + 1].$1, points[i + 1].$2),
                  t / 6,
                )!,
        at + Offset(points.last.$1, points.last.$2),
      ];
      final note = Offset(420, top + 40);
      // The 4: down and across, then the stem.
      await stroke(path(note, [(22, 0), (0, 34), (34, 34)]));
      await stroke(path(note, [(26, 14), (24, 54)]));
      // The x.
      await stroke(path(note, [(46, 24), (72, 54)]));
      await stroke(path(note, [(72, 24), (46, 54)]));
      // A loose circle around it.
      await stroke([
        for (var i = 0; i <= 28; i++)
          note +
              const Offset(37, 28) +
              Offset(
                58 * math.cos(i * math.pi / 13 - 0.3),
                40 * math.sin(i * math.pi / 13 - 0.3),
              ),
      ]);
      final (from, to) = (note + const Offset(70, 70), Offset(560, top + 190));
      await stroke([
        for (var i = 0; i <= 12; i++) Offset.lerp(from, to, i / 12)!,
      ]);
      final dir = (to - from) / (to - from).distance;
      final perp = Offset(-dir.dy, dir.dx);
      await stroke([to - dir * 22 + perp * 12, to, to - dir * 22 - perp * 12]);
      await tester.tap(find.byKey(const Key('annotation-done')));
      await tester.pumpAndSettle();

      // The sizes in the Font menu.
      if (find.byKey(const Key('live-font')).evaluate().isEmpty) {
        await tester.tapAt(page.center);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const Key('live-font')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-note-space')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_17d_note_space');
      await app.dispose(tester);
    });
  }

  // Keyboard (MIDI, ADR-0039) for the user documentation: the device
  // settings with a connected Nord Stage 3, live mode with the indicator and
  // "Send program again", the program sheet of live mode and the program
  // picker of a song.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('keyboard midi $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'keyboard',
          'midiEnabled': true,
          'midiOutputName': 'Nord Stage 3',
        },
      );
      app.midiOutput.ports = const [
        MidiPortInfo(id: 'usb-1', name: 'Nord Stage 3', connected: false),
      ];
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final midi = find.byKey(const Key('settings-category-midi'));
      await tester.ensureVisible(midi);
      await tester.pumpAndSettle();
      await tester.tap(midi);
      await shot(tester, '${lang}_22_settings_midi');

      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        await app.songs.setMidiProgram(
          id,
          'nordStage3',
          const MidiProgram(msb: 0, lsb: 0, program: 57),
          deviceProfile: 'nordStage3',
        );
        return [LiveItem.song((await app.songs.getSong(id))!)];
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getRect(find.byType(PageView)).center);
      await shot(tester, '${lang}_22b_live_midi');
      await tester.tap(find.byKey(const Key('live-midi-button')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_22c_live_midi_sheet');

      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SongScreen(songId: items.first.song!.id)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-personal-adjustments')));
      await tester.pumpAndSettle();
      final value = find.byKey(const Key('midi-program-value'));
      await tester.ensureVisible(value);
      await tester.pumpAndSettle();
      await tester.tap(value);
      await shot(tester, '${lang}_22d_midi_program_picker');
      await app.dispose(tester);
    });
  }

  // A five-string bass (#940): the choice in the musician settings and the
  // chord diagrams with the low B string, root and fifth on low strings.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('bass diagrams $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'bass',
          'bassStrings': 5,
          'diagrams': 'top',
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-musician')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('bassStrings')));
      await shot(tester, '${lang}_49_settings_bass');

      final song = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        return app.songs.getSong(id);
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: [LiveItem.song(song!)])),
        ),
      );
      await shot(tester, '${lang}_50_bass_diagrams');
      await app.dispose(tester);
    });
  }

  // The violin (#1495, #1499): a fretless fingerboard, G-D-A-E, with a
  // double stop per chord, or the full chord across the four strings.
  for (final (lang, dark, choice, file) in [
    ('de', false, 'doubleStop', '66_violin_diagrams'),
    ('en', true, 'doubleStop', '66_violin_diagrams'),
    ('de', false, 'fullChord', '66b_violin_full_chords'),
    ('en', true, 'fullChord', '66b_violin_full_chords'),
  ]) {
    screenshotTest('violin diagrams $choice $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'violin',
          'violinChords': choice,
          'diagrams': 'top',
        },
      );
      // The choice in the musician settings, once per language.
      if (choice == 'doubleStop') {
        await tester.pumpWidget(
          RepaintBoundary(
            key: UniqueKey(),
            child: app.build(home: const SettingsScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings-category-musician')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('violinChords')));
        await shot(tester, '${lang}_66c_settings_violin');
      }
      final song = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        return app.songs.getSong(id);
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: [LiveItem.song(song!)])),
        ),
      );
      await shot(tester, '${lang}_$file');
      await app.dispose(tester);
    });
  }

  // The chord tones (#1497): the notes of every chord below its name in
  // the chord diagrams.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('chord tones $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'guitar',
          'diagrams': 'top',
          'chordTones': true,
        },
      );
      final song = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        return app.songs.getSong(id);
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: [LiveItem.song(song!)])),
        ),
      );
      await shot(tester, '${lang}_67_chord_tones');
      await app.dispose(tester);
    });
  }

  // Holding on the progress bar of the set and dragging along it: the bar
  // grows and names the song under the finger (#979).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('set progress scrub $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          demoSongSource,
          for (final (title, key) in [
            ('Highway Lights', 'E'),
            ('Paper Moon Waltz', 'G'),
            ('Slow Rain', 'Am'),
            ('Last Call', 'D'),
          ])
            '{title: $title}\n{key: $key}\n[$key]La la la',
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!)),
        ),
      );
      await tester.pumpAndSettle();
      final bar = find.byKey(const Key('live-set-progress'));
      Offset item(int i) => tester
          .getRect(
            find.descendant(
              of: bar,
              matching: find.byKey(ValueKey('progress-item-$i')),
            ),
          )
          .center;
      final gesture = await tester.startGesture(item(1));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await gesture.moveTo(item(2));
      await tester.pump();
      expect(find.byKey(const Key('live-set-progress-label')), findsOneWidget);
      await shot(tester, '${lang}_4g_live_set_scrub');
      await gesture.cancel();
      await app.dispose(tester);
    });
  }

  // A song on two pages (#2180): the bar shows both pages with their numbers,
  // the bottom bar names what follows; with the control bar on top of it.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('song continues $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      String part(String kind, String label, int lines) =>
          '{start_of_$kind: $label}\n'
          '${[for (var i = 0; i < lines; i++) _continuedLines[i % _continuedLines.length]].join('\n')}\n'
          '{end_of_$kind}\n';
      final items = await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          '{title: Highway Lights}\n{key: E}\n[E]La la la',
          '{title: Morning Light}\n{key: G}\n{tempo: 92}\n{time: 4/4}\n'
              '{x_sequence: V1, C1, V2, C1, B, C2, Tag}\n'
              '${part('verse', 'Verse 1', 8)}${part('chorus', 'Chorus 1', 8)}'
              '${part('verse', 'Verse 2', 8)}${part('bridge', 'Bridge', 8)}'
              '${part('chorus', 'Chorus 2', 8)}${part('verse', 'Tag', 4)}',
          '{title: Paper Moon Waltz}\n{key: G}\n[G]La la la',
          '{title: Last Call}\n{key: D}\n[D]La la la',
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items!, initialIndex: 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live-continues')), findsOneWidget);
      await shot(tester, '${lang}_4q_live_continues');
      await tester.tapAt(tester.getCenter(find.byType(PageView)));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_4r_live_continues_controls');
      await app.dispose(tester);
    });
  }

  // Leaving live mode (#1657): a back of the system only says how, the
  // end of the set says so, and after leaving the set offers to resume.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('live exit $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final setId = (await tester.runAsync(() async {
        final first = await app.songs.createSong(source: demoSongSource);
        final second = await app.songs.createSong(
          source: '{title: Morning Light}\n{key: G}\n[G]Morning [C]light',
        );
        final setId = await app.sets.createSet(name: 'Jazz Club');
        await app.sets.addSongs(setId, [first, second]);
        return setId;
      }))!;
      final items = (await tester.runAsync(
        () async => [
          for (final v in await app.sets.getItems(setId))
            LiveItem.song(v.song!),
        ],
      ))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: SetScreen(setId: setId)),
        ),
      );
      await tester.pumpAndSettle();
      // Opened from the set, which the message after leaving shows on.
      unawaited(
        Navigator.of(tester.element(find.byType(SetScreen))).push(
          MaterialPageRoute<void>(
            builder: (_) => LiveScreen(items: items, onResume: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // A back of the system, like the Android back gesture.
      await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
      await tester.pump();
      expect(find.byKey(const Key('live-back-again')), findsOneWidget);
      await shot(tester, '${lang}_4l_live_back_again');

      // Through the pages of both songs to the end of the set.
      for (var i = 0; i < 10; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        if (find.byKey(const Key('live-end')).evaluate().isNotEmpty) break;
      }
      expect(find.byKey(const Key('live-end')), findsOneWidget);
      await shot(tester, '${lang}_4m_live_set_end');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live-ended')), findsOneWidget);
      await shot(tester, '${lang}_4n_live_resume');
      await app.dispose(tester);
    });
  }

  // The quick button of live mode, open, and its actions in the settings
  // (#2097).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('live quick button $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      final items = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: demoSongSource);
        return [LiveItem.song((await app.songs.getSong(id))!)];
      });
      Widget page(Widget home) => RepaintBoundary(
        key: UniqueKey(),
        child: app.build(home: home),
      );
      await tester.pumpWidget(page(LiveScreen(items: items!)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-quick-button')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_4o_live_quick_button');

      await tester.pumpWidget(page(const SettingsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-display')));
      await tester.pumpAndSettle();
      final actions = find.byKey(const Key('settings-live-quick-actions'));
      await tester.ensureVisible(actions);
      await tester.pumpAndSettle();
      await tester.tap(actions);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_4p_settings_live_quick');
      await app.dispose(tester);
    });
  }

  // The tap zones drawn with the first-visit hint of live mode (#1662).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('live tap zones $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await markIntroductionPending(app.prefs);
      final items = (await tester.runAsync(() async {
        final items = <LiveItem>[];
        for (final source in [
          demoSongSource,
          '{title: Morning Light}\n[G]La',
        ]) {
          final id = await app.songs.createSong(source: source);
          items.add(LiveItem.song((await app.songs.getSong(id))!));
        }
        return items;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: LiveScreen(items: items)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live-tap-zone-controls')), findsOneWidget);
      await shot(tester, '${lang}_4o_live_tap_zones');
      await app.dispose(tester);
    });
  }
}

/// The lines of the song on two pages.
const _continuedLines = [
  '[G]Morning light is [D]on the window',
  '[Em]Coffee steam and [C]quiet songs',
  '[G]All the night is [D]far behind us',
  '[Am7]Sing it low and [D]sing it long',
];

/// Where the freehand notes screenshot draws, relative to the live page.
const _noteSpots = (
  highlightFrom: Offset(36, 485),
  highlightTo: Offset(362, 485),
  circle: Offset(292, 123),
  arrowFrom: Offset(489, 177),
  arrowTo: Offset(344, 132),
  stamp: Offset(392, 629),
);

/// A short song with a sequence for the space for notes (ADR-0082).
const _noteSpaceSong = '''{title: Morning Light}
{artist: House Band}
{key: G}
{tempo: 92}
{x_sequence: Verse, Chorus, Verse, Chorus}
{start_of_verse: Verse}
[G]Morning light on the [D]window pane
[Em]Coffee warm and the [C]streets are rain
{end_of_verse}
{start_of_chorus: Chorus}
[C]Sing it [G]out, [D]sing it [Em]loud
[C]Lift it [G]up a[D]bove the crowd
{end_of_chorus}
''';

/// A song with drum notes for the drummer screenshot.
const _drums = '''{title: Highway Lights}
{artist: House Band}
{key: E}
{tempo: 118}
{time: 4/4}
{x_sequence: Intro, V1, PreC, C, V2, PreC, C x2, B, Outro}
{start_of_verse: Intro}
{comment-drums: Toms, four bars, then full groove}
{end_of_verse}
{start_of_verse: Verse 1}
[E]Headlights on the [A]empty road
{comment-drums: Rim click, hi-hat closed}
{end_of_verse}
{start_of_verse: Pre-Chorus}
[C#m]Hold on, [B]hold on
{comment-drums: Build on the floor tom}
{end_of_verse}
{start_of_chorus: Chorus}
[A]We ride the [E]highway lights
{comment-drums: Crash on 1, ride cymbal}
{end_of_chorus}
{start_of_verse: Verse 2}
[E]Radio plays our [A]favourite song
{end_of_verse}
{start_of_bridge}
[F#m]Half time [B]here
{comment-drums: Half time, snare on 3}
{end_of_bridge}
{start_of_verse: Outro}
{comment-drums: Big ending on the cue}
{end_of_verse}
''';

/// [_drums] with the drum notes in German.
final _drumsDe = {
  'Toms, four bars, then full groove': 'Toms, vier Takte, dann voller Groove',
  'Rim click, hi-hat closed': 'Rimclick, Hi-Hat geschlossen',
  'Build on the floor tom': 'Aufbau auf der Floor Tom',
  'Crash on 1, ride cymbal': 'Crash auf 1, dann Ride',
  'Half time, snare on 3': 'Halftime, Snare auf 3',
  'Big ending on the cue': 'Grosser Schluss auf Zeichen',
}.entries.fold(_drums, (s, e) => s.replaceAll(e.key, e.value));

/// A song in an odd meter for the screenshot of the click per song.
const _oddMeter = '''{title: Seven Steps}
{tempo: 168}
{time: 7/8}
{x_time_grouping: 2+2+3}

{start_of_verse: Intro}
[Am]Da da [G]da
{end_of_verse}
{start_of_verse}
[Am]Seven steps [G]up the [F]hill
{comment-drums: Kick on every group}
{end_of_verse}
{start_of_chorus: Chorus}
[C]Count them [G]all again
{end_of_chorus}
''';

/// The song after [_drums]; the footer shows its tempo and time signature.
const _drumsNext =
    '{title: Blue Monday Groove}\n{tempo: 84}\n{time: 12/8}\n[Bb7]Blues [Eb7]line\n';
