// The introduction on the first start (ADR-0076, #1444).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/platform/web_client.dart';
import 'package:setding/settings/settings_providers.dart';
import 'package:setding/ui/home_tab.dart';
import 'package:setding/ui/introduction/introduction.dart';
import 'package:setding/ui/introduction/introduction_screen.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';
import 'package:setding/update/whats_new.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'test_app.dart';

void main() {
  group('state', () {
    Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      return SharedPreferences.getInstance();
    }

    test('a new installation shows the welcome pages until done', () async {
      final prefs = await prefsWith({});
      await markIntroductionPending(prefs);
      expect(introductionDue(prefs), isTrue);
      // Asking does not mark them as done (#1457).
      expect(introductionDue(prefs), isTrue);
      await completeIntroduction(prefs);
      expect(introductionDue(prefs), isFalse);
    });

    test('an updated installation never shows it', () async {
      final prefs = await prefsWith({'language': 'de'});
      expect(introductionDue(prefs), isFalse);
      for (final hint in FirstVisitHint.values) {
        expect(takeFirstVisitHint(prefs, hint), isFalse);
      }
    });

    test('each first-visit hint once, again after a reset', () async {
      final prefs = await prefsWith({});
      await markIntroductionPending(prefs);
      expect(takeFirstVisitHint(prefs, FirstVisitHint.live), isTrue);
      expect(takeFirstVisitHint(prefs, FirstVisitHint.live), isFalse);
      expect(takeFirstVisitHint(prefs, FirstVisitHint.editor), isTrue);
      await resetFirstVisitHints(prefs);
      expect(takeFirstVisitHint(prefs, FirstVisitHint.live), isTrue);
    });
  });

  test('the pictures are the website screenshots', () {
    for (final (wide, phone) in introductionPictures.values) {
      for (final shotName in [wide, phone]) {
        for (final language in ['en', 'de']) {
          final asset = introductionAsset(shotName, language);
          final shot = File('../docs/screenshots/${asset.split('/').last}')
              .readAsBytesSync();
          expect(
            File(asset).readAsBytesSync(),
            shot,
            reason: '$asset differs: run tool/copy-screenshots.sh',
          );
        }
      }
    }
  });

  test('phone pictures on narrow screens, wide ones otherwise', () {
    expect(
      introductionPicture('set', 'de', phone: true),
      'assets/introduction/set_phone_de.png',
    );
    expect(
      introductionPicture('live', 'fr', phone: true),
      'assets/introduction/live_phone.png',
    );
    expect(
      introductionPicture('editor', 'en'),
      'assets/introduction/editor.png',
    );
    // The join page was a portrait phone picture on tablets too (#1455).
    expect(
      introductionPicture('join', 'en'),
      'assets/introduction/join_scan_tablet.png',
    );
    expect(
      introductionPicture('join', 'de', phone: true),
      'assets/introduction/join_scan_de.png',
    );
  });

  group('app', () {
    final intro = find.byType(IntroductionScreen);

    for (final (size, join, sets) in [
      (
        const Size(1280, 800),
        'assets/introduction/join_scan_tablet.png',
        'assets/introduction/set.png',
      ),
      (
        const Size(420, 900),
        'assets/introduction/join_scan.png',
        'assets/introduction/set_phone.png',
      ),
    ]) {
      testWidgets('the pictures match the layout at ${size.width}', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final app = await TestApp.create(
          prefs: {'language': 'en', whatsNewSeenKey: '0.15.0'},
        );
        await tester.pumpWidget(app.build(home: const IntroductionScreen()));
        await tester.pumpAndSettle();
        String shownOn(String page) {
          final image = tester.widget<Image>(
            find.descendant(
              of: find.byKey(Key('introduction-page-$page')),
              matching: find.byType(Image),
            ),
          );
          return (image.image as AssetImage).assetName;
        }

        await tester.tap(find.byKey(const Key('introduction-next')));
        await tester.pumpAndSettle();
        expect(shownOn('join'), join);
        await tester.tap(find.byKey(const Key('introduction-next')));
        await tester.pumpAndSettle();
        expect(shownOn('sets'), sets);
        await app.dispose(tester);
      });
    }

    Future<TestApp> create(WidgetTester tester, {bool pending = true}) {
      useTabletSize(tester);
      return TestApp.create(
        prefs: {
          'language': 'en',
          whatsNewSeenKey: '0.15.0',
          if (pending) introductionPendingKey: true,
        },
      );
    }

    Future<void> next(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('introduction-next')));
      await tester.pumpAndSettle();
    }

    testWidgets('a new installation starts with the welcome pages, once', (
      tester,
    ) async {
      final app = await create(tester);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(intro, findsOneWidget);
      expect(find.text('Welcome to setDING'), findsOneWidget);

      // The instrument first, stored in the personal settings.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Drums'));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(intro),
        listen: false,
      );
      expect(container.read(settingsProvider).instrument, 'drums');

      for (final page in ['join', 'sets', 'editor', 'live']) {
        await next(tester);
        expect(
          find.byKey(Key('introduction-page-$page')),
          findsOneWidget,
          reason: page,
        );
      }
      expect(find.byKey(const Key('introduction-skip')), findsNothing);
      await tester.tap(find.byKey(const Key('introduction-done')));
      await tester.pumpAndSettle();
      expect(intro, findsNothing);
      expect(container.read(homeTabProvider), HomeTab.overview);

      // The next start goes straight to the overview.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(intro, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('skip closes it for good', (tester) async {
      final app = await create(tester);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('introduction-skip')));
      await tester.pumpAndSettle();
      expect(intro, findsNothing);
      expect(app.prefs.getBool(introductionPendingKey), isNull);
      await app.dispose(tester);
    });

    // Regression test (#1457): the flag was removed as soon as the pages
    // opened, so an app closed during them never showed them again.
    testWidgets('an interrupted introduction comes again', (tester) async {
      final app = await create(tester);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(intro, findsOneWidget);
      await next(tester);
      expect(app.prefs.getBool(introductionPendingKey), isTrue);

      // The app is closed while the pages are open, and started again.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(intro, findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('back closes it for good', (tester) async {
      final app = await create(tester);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      final navigator = tester.state<NavigatorState>(
        find.ancestor(of: intro, matching: find.byType(Navigator)).first,
      );
      await navigator.maybePop();
      await tester.pumpAndSettle();
      expect(intro, findsNothing);
      expect(app.prefs.getBool(introductionPendingKey), isNull);
      await app.dispose(tester);
    });

    testWidgets('not after an update', (tester) async {
      final app = await create(tester, pending: false);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(intro, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('no page about joining a band on web', (tester) async {
      final app = await create(tester);
      await tester.pumpWidget(app.build(home: const IntroductionScreen()));
      await tester.pumpAndSettle();
      await next(tester);
      expect(find.byKey(const Key('introduction-page-join')), findsOneWidget);
      await app.dispose(tester);

      // Only the page list differs on web: the web client itself needs a
      // signed-in band member.
      final web = await create(tester);
      await tester.pumpWidget(
        web.build(
          home: ProviderScope(
            overrides: [webClientProvider.overrideWithValue(true)],
            child: const IntroductionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await next(tester);
      expect(find.byKey(const Key('introduction-page-join')), findsNothing);
      expect(find.byKey(const Key('introduction-page-sets')), findsOneWidget);
      await web.dispose(tester);
    });

    testWidgets('the settings show it again, with the hints', (tester) async {
      final app = await create(tester, pending: false);
      await app.prefs.setBool(firstVisitHintKey(FirstVisitHint.live), true);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'about');
      await tester.ensureVisible(
        find.byKey(const Key('settings-introduction')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-introduction')));
      await tester.pumpAndSettle();
      expect(intro, findsOneWidget);
      expect(app.prefs.getBool(firstVisitHintKey(FirstVisitHint.live)), false);
      await app.dispose(tester);
    });
  });

  group('first-visit hints', () {
    testWidgets('live mode explains turning pages once', (tester) async {
      final app = await TestApp.create(prefs: {'language': 'en'});
      await markIntroductionPending(app.prefs);
      final song = await tester.runAsync(() async {
        final id = await app.songs.createSong(source: '{title: One}\n[C]la');
        return app.songs.getSong(id);
      });
      Future<void> open() async {
        await tester.pumpWidget(
          app.build(home: LiveScreen(items: [LiveItem.song(song!)])),
        );
        await tester.pump();
        await tester.pump();
      }

      await open();
      expect(find.byKey(const Key('first-visit-hint-live')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await open();
      expect(find.byKey(const Key('first-visit-hint-live')), findsNothing);
      await app.dispose(tester);
    });

    group('the tap zones of live mode (#1662)', () {
      Future<TestApp> openLive(WidgetTester tester) async {
        useTabletSize(tester);
        final app = await TestApp.create(prefs: {'language': 'en'});
        await markIntroductionPending(app.prefs);
        final items = (await tester.runAsync(() async {
          final items = <LiveItem>[];
          for (final title in ['One', 'Two']) {
            final id = await app.songs.createSong(
              source: '{title: $title}\n[C]la',
            );
            items.add(LiveItem.song((await app.songs.getSong(id))!));
          }
          return items;
        }))!;
        await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
        await tester.pump();
        await tester.pump();
        return app;
      }

      const previous = Key('live-tap-zone-previous');
      const controls = Key('live-tap-zone-controls');
      const next = Key('live-tap-zone-next');

      testWidgets('show with the hint, in their real widths', (tester) async {
        final app = await openLive(tester);
        expect(find.byKey(const Key('first-visit-hint-live')), findsOneWidget);
        expect(find.text('Previous page'), findsOneWidget);
        expect(find.text('Controls'), findsOneWidget);
        expect(find.text('Next page'), findsOneWidget);
        final stage = tester.getRect(find.byType(PageView));
        final left = tester.getRect(find.byKey(previous));
        final middle = tester.getRect(find.byKey(controls));
        final right = tester.getRect(find.byKey(next));
        // 30 / 40 / 30 % of the stage, with a small margin around each.
        expect(left.right, closeTo(stage.width * 0.3, 6));
        expect(middle.left, closeTo(stage.width * 0.3, 6));
        expect(middle.right, closeTo(stage.width * 0.7, 6));
        expect(right.left, closeTo(stage.width * 0.7, 6));

        // They go with the hint.
        await tester.pumpAndSettle();
        expect(find.byKey(controls), findsOneWidget);
        await tester.tap(find.byKey(const Key('first-visit-hint-live-ok')));
        await tester.pumpAndSettle();
        // The hint tells it is gone after its last frame.
        await tester.pump();
        expect(find.byKey(controls), findsNothing);
        await app.dispose(tester);
      });

      testWidgets('take no taps and go at the first turn', (tester) async {
        final app = await openLive(tester);
        expect(find.byKey(next), findsOneWidget);
        final stage = tester.getRect(find.byType(PageView));
        await tester.tapAt(Offset(stage.width * 0.9, stage.center.dy));
        await tester.pumpAndSettle();
        expect(find.text('2 / 2'), findsOneWidget);
        expect(find.byKey(next), findsNothing);
        await app.dispose(tester);
      });

      testWidgets('go when the hint times out', (tester) async {
        final app = await openLive(tester);
        expect(find.byKey(controls), findsOneWidget);
        // The time of the hint counts once it is in.
        await tester.pumpAndSettle();
        await tester.pump(firstVisitHintDuration);
        await tester.pumpAndSettle();
        await tester.pump();
        expect(find.byKey(const Key('first-visit-hint-live')), findsNothing);
        expect(find.byKey(controls), findsNothing);
        await app.dispose(tester);
      });

      testWidgets('not without the hint', (tester) async {
        useTabletSize(tester);
        final app = await TestApp.create(prefs: {'language': 'en'});
        final song = (await tester.runAsync(() async {
          final id = await app.songs.createSong(source: '{title: One}\n[C]la');
          return app.songs.getSong(id);
        }))!;
        await tester.pumpWidget(
          app.build(home: LiveScreen(items: [LiveItem.song(song)])),
        );
        await tester.pump();
        await tester.pump();
        expect(find.byKey(controls), findsNothing);
        await app.dispose(tester);
      });
    });

    testWidgets('the editor explains ChordPro once', (tester) async {
      final app = await TestApp.create(prefs: {'language': 'en'});
      await markIntroductionPending(app.prefs);
      Future<void> open() async {
        await tester.pumpWidget(
          app.build(
            home: const SongEditorScreen(initialSource: '{title: Song}\nla'),
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      await open();
      expect(find.byKey(const Key('first-visit-hint-editor')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await open();
      expect(find.byKey(const Key('first-visit-hint-editor')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('nothing on an installation from before', (tester) async {
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(
        app.build(
          home: const SongEditorScreen(initialSource: '{title: Song}\nla'),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('first-visit-hint-editor')), findsNothing);
      await app.dispose(tester);
    });
  });
}
