import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:setding/data/change_log.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/home_tab.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/overview/overview_screen.dart';
import 'package:setding/ui/overview/recent_changes.dart';
import 'package:setding/ui/sets/repertoire_screen.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// The overview as the start screen (ADR-0045).
void main() {
  const broken = '{title: Washed}\n{c: Chorus} (first time a cappella)\n[G]la';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  final nextSet = find.byKey(const Key('overview-next-set'));
  final todo = find.byKey(const Key('overview-todo'));

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('opens on the overview, the first of four tabs', (tester) async {
    usePhoneSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
    expect(
      [for (final d in bar.destinations.cast<NavigationDestination>()) d.label],
      ['Overview', 'Sets', 'Songs', 'Settings'],
    );
    expect(find.byType(OverviewScreen), findsOneWidget);
    // Nothing to show but the footer: no sets, no songs to fix.
    expect(nextSet, findsNothing);
    expect(todo, findsNothing);
    expect(find.byKey(const Key('overview-footer')), findsOneWidget);

    await openTab(tester, HomeTab.sets);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    expect(find.text('New set'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the next set starts live on its first song', (tester) async {
    usePhoneSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      final a = await app.songs.createSong(source: '{title: Opener}\n[C]One');
      final b = await app.songs.createSong(source: '{title: Closer}\n[G]Two');
      final past = await app.sets.createSet(
        name: 'Last night',
        gigDate: today.subtract(const Duration(days: 1)),
      );
      await app.sets.addSongs(past, [a]);
      await app.sets.createSet(name: 'Rehearsal');
      final later = await app.sets.createSet(
        name: 'Later gig',
        gigDate: today.add(const Duration(days: 10)),
      );
      await app.sets.addSongs(later, [b]);
      final next = await app.sets.createSet(
        name: 'Tomorrow gig',
        gigDate: today.add(const Duration(days: 1)),
        venue: 'Club',
      );
      await app.sets.addMarker(next, MarkerIcons.announcement, 'Welcome');
      await app.sets.addSongs(next, [a, b]);
    });
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: nextSet, matching: find.text('Next set')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: nextSet, matching: find.text('Tomorrow gig')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: nextSet,
        matching: find.textContaining('Tomorrow · Club · 2 songs'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('overview-start-live')));
    await tester.pumpAndSettle();
    final live = tester.widget<LiveScreen>(find.byType(LiveScreen));
    // The text item before it is skipped.
    expect(live.items.length, 3);
    expect(live.initialIndex, 1);
    expect(live.items[1].song?.title, 'Opener');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    // Leaving live mode returns to the overview.
    expect(find.byType(OverviewScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('overview-open-set')));
    await tester.pumpAndSettle();
    expect(tester.widget<SetScreen>(find.byType(SetScreen)).setId, isNotEmpty);
    expect(find.text('Tomorrow gig'), findsWidgets);
    Navigator.of(tester.element(find.byType(SetScreen))).pop();
    await tester.pumpAndSettle();

    // A tap on the card next to the buttons opens the set too (#693).
    await tester.tap(
      find.descendant(
        of: nextSet,
        matching: find.textContaining('Tomorrow · Club · 2 songs'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SetScreen), findsOneWidget);
    expect(find.byType(LiveScreen), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('without a next gig, the most recently edited set', (
    tester,
  ) async {
    usePhoneSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      final old = await app.sets.createSet(name: 'Old');
      final recent = await app.sets.createSet(
        name: 'Recent',
        gigDate: today.subtract(const Duration(days: 30)),
      );
      final song = await app.songs.createSong(source: '{title: A}\n[C]x');
      await app.sets.addSongs(recent, [song]);
      for (final (id, days) in [(old, 5), (recent, 1)]) {
        await (app.db.update(
          app.db.setlists,
        )..where((s) => s.id.equals(id))).write(
          SetlistsCompanion(
            updatedAt: Value(now.subtract(Duration(days: days))),
          ),
        );
      }
    });
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: nextSet, matching: find.text('Last edited set')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: nextSet, matching: find.text('Recent')),
      findsOneWidget,
    );

    // A tap on the card itself opens the set, not only *Open set* (#693).
    await tester.tap(
      find.descendant(of: nextSet, matching: find.text('Recent')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SetScreen), findsOneWidget);
    expect(find.byType(OverviewScreen), findsNothing);
    await app.dispose(tester);
  });

  test('overviewSet: next gig first, then the last edited set', () {
    SetSummary summary(String id, {DateTime? gig, required int edited}) =>
        SetSummary(
          SetlistEntry(
            id: id,
            bandId: 'local',
            name: id,
            gigDate: gig,
            revision: 0,
            updatedAt: DateTime(2026, 1, edited),
            deleted: false,
            purged: false,
            lineup: const [],
            lineupContacts: const [],
            extraDates: const [],
            lineupCustom: false,
          ),
          0,
        );
    final day = DateTime(2026, 6, 10);
    expect(overviewSet(const [], day), isNull);
    final past = summary('past', gig: DateTime(2026, 6, 9), edited: 9);
    final undated = summary('undated', edited: 3);
    expect(overviewSet([past, undated], day)!.summary.set.id, 'past');
    expect(overviewSet([past, undated], day)!.upcoming, isFalse);
    final todayGig = summary('today', gig: day, edited: 1);
    final later = summary('later', gig: DateTime(2026, 7, 1), edited: 1);
    final shown = overviewSet([later, past, todayGig, undated], day)!;
    expect(shown.summary.set.id, 'today');
    expect(shown.upcoming, isTrue);
  });

  testWidgets('to do: each line opens the song list filtered', (tester) async {
    usePhoneSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      await app.songs.createSong(source: broken);
      await app.songs.createSong(source: '{title: Fine}\n[C]x');
      await app.songs.createSong(title: 'Sheet');
    });
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(todo, findsOneWidget);
    expect(find.text('1 song with ChordPro problems'), findsOneWidget);
    expect(find.text('1 song with sheet music (PDF) only'), findsOneWidget);
    expect(find.byKey(const ValueKey('overview-todo-conflicts')), findsNothing);
    // Fine has chords but no key; Washed (broken) has chords too.
    expect(find.byKey(const ValueKey('overview-todo-noKey')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('overview-todo-problems')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    final chip = find.byKey(const ValueKey('songs-attention-problems'));
    expect(tester.widget<FilterChip>(chip).selected, isTrue);
    expect(find.text('Washed'), findsOneWidget);
    expect(find.text('Fine'), findsNothing);
    expect(find.text('Sheet'), findsNothing);

    // Removing the filter shows all songs again.
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chip).selected, isFalse);
    expect(find.text('Fine'), findsOneWidget);
    expect(find.text('Sheet'), findsOneWidget);

    // The other line, from the overview again.
    await openTab(tester, HomeTab.overview);
    await tester.tap(
      find.byKey(const ValueKey('overview-todo-sheetMusicOnly')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sheet'), findsOneWidget);
    expect(find.text('Washed'), findsNothing);

    // Songs with chords but without a key (#919).
    await openTab(tester, HomeTab.overview);
    await tester.tap(find.byKey(const ValueKey('overview-todo-noKey')));
    await tester.pumpAndSettle();
    expect(find.text('Fine'), findsOneWidget);
    expect(find.text('Sheet'), findsNothing);
    await app.dispose(tester);
  });

  for (final (user, role, shown) in [
    (_ann, 'an organization admin', true),
    (_bob, 'a member', false),
  ]) {
    testWidgets('to do for $role: ${shown ? 'shown' : 'hidden'}', (
      tester,
    ) async {
      usePhoneSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'currentBandId': 'b1'},
        user: user,
      );
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, BandRole.member);
      await tester.runAsync(
        () => TestApp.songsIn(
          app,
          'o1',
          userId: 'ann',
        ).createSong(source: broken),
      );
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(find.byType(OverviewScreen), findsOneWidget);
      expect(todo, shown ? findsOneWidget : findsNothing);
      await app.dispose(tester);
    });
  }

  testWidgets('one column on phones, two from 720 px', (tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.runAsync(() async {
      final song = await app.songs.createSong(source: broken);
      final set = await app.sets.createSet(
        name: 'Gig',
        gigDate: today.add(const Duration(days: 3)),
      );
      await app.sets.addSongs(set, [song]);
    });
    final columns = find.byKey(const Key('overview-two-columns'));

    usePhoneSize(tester);
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    expect(nextSet, findsOneWidget);
    expect(todo, findsOneWidget);
    expect(columns, findsNothing);
    expect(
      tester.getTopLeft(todo).dy,
      greaterThan(tester.getBottomLeft(nextSet).dy - 1),
    );

    useTabletSize(tester);
    await tester.pumpAndSettle();
    expect(columns, findsOneWidget);
    // The second card, whether this device is ready to play (#911), sits
    // next to the first.
    final readiness = find.byKey(const Key('overview-readiness'));
    expect(tester.getTopLeft(readiness).dy, tester.getTopLeft(nextSet).dy);
    expect(
      tester.getTopLeft(readiness).dx,
      greaterThan(tester.getTopRight(nextSet).dx),
    );
    await app.dispose(tester);
  });

  testWidgets('the footer shows the version', (tester) async {
    usePhoneSize(tester);
    PackageInfo.setMockInitialValues(
      appName: 'setDING',
      packageName: 'app.setding',
      version: '0.1.1',
      buildNumber: '3',
      buildSignature: '',
    );
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    expect(find.text('Version 0.1.1 (3)'), findsOneWidget);
    // No newer release known.
    expect(find.byKey(const Key('overview-update-install')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the footer sits at the bottom of the screen (#896)', (
    tester,
  ) async {
    usePhoneSize(tester);
    PackageInfo.setMockInitialValues(
      appName: 'setDING',
      packageName: 'app.setding',
      version: '0.1.1',
      buildNumber: '3',
      buildSignature: '',
    );
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    final version = find.byKey(const Key('overview-version'));
    final footer = find.byKey(const Key('overview-footer'));
    final list = find.descendant(
      of: find.byType(OverviewScreen),
      matching: find.byType(Scrollable),
    );
    // No cards: not under the app bar, but at the bottom edge.
    expect(
      tester.getBottomLeft(footer).dy,
      moreOrLessEquals(tester.getBottomLeft(list.first).dy - 24),
    );
    expect(
      tester.getBottomLeft(version).dy,
      greaterThan(tester.getBottomLeft(list.first).dy - 80),
    );
    await app.dispose(tester);
  });

  group('recent changes', () {
    final recent = find.byKey(const Key('overview-recent-changes'));
    final lastShown = now.subtract(const Duration(hours: 2));

    Future<TestApp> bandApp() async {
      final app = await TestApp.create(
        prefs: {
          'language': 'en',
          'currentBandId': 'b1',
          OverviewLastShownNotifier.key: lastShown.millisecondsSinceEpoch,
        },
        user: _ann,
      );
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, BandRole.member);
      return app;
    }

    /// The song or set of a change: only those on the device are listed
    /// (#701).
    Future<void> onDevice(
      TestApp app,
      ChangeKind kind,
      String record, {
      String scope = 'o1',
    }) async {
      final db = app.db;
      if (kind.isSet) {
        // The band as the app stores it from the server.
        await BandService(db, app.backend).refresh();
        await db
            .into(db.setlists)
            .insert(
              SetlistsCompanion.insert(
                id: record,
                bandId: scope,
                name: 'Title $record',
                updatedAt: now,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      } else {
        await db
            .into(db.songs)
            .insert(
              SongsCompanion.insert(
                id: record,
                libraryId: scope,
                title: 'Title $record',
                updatedAt: now,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }

    Future<void> logChange(
      TestApp app,
      ChangeKind kind,
      String record, {
      String scope = 'o1',
      Duration ago = const Duration(hours: 1),
      ChangeDetails details = const ChangeDetails(),
      String? user = 'bob',
      bool create = true,
    }) async {
      final db = app.db;
      if (create) await onDevice(app, kind, record, scope: scope);
      await ChangeLogRepository(db).add(
        kind: kind,
        scopeId: scope,
        recordId: record,
        title: 'Title $record',
        userId: user,
        details: details,
        at: now.subtract(ago),
      );
    }

    String subtitleOf(WidgetTester tester, String record) =>
        (tester
                    .widget<ListTile>(
                      find.byKey(ValueKey('recent-change-$record')),
                    )
                    .subtitle!
                as Text)
            .data!;

    testWidgets('shows the changes of the band and its organization since '
        'the overview was last shown, until it is left', (tester) async {
      usePhoneSize(tester);
      final app = await bandApp();
      await tester.runAsync(() async {
        await logChange(app, ChangeKind.songAdded, 'new');
        await logChange(
          app,
          ChangeKind.songChanged,
          'pdf',
          ago: const Duration(minutes: 50),
          details: const ChangeDetails(pdf: true),
          user: 'stranger',
        );
        await logChange(
          app,
          ChangeKind.setChanged,
          'set',
          scope: 'b1',
          ago: const Duration(minutes: 40),
          details: const ChangeDetails(added: 2, removed: 1, sequences: ['A']),
        );
        await logChange(app, ChangeKind.songAdded, 'other', scope: 'o2');
        await logChange(
          app,
          ChangeKind.songAdded,
          'seen',
          ago: const Duration(hours: 3),
        );
        // Changed later, while the overview is open (writing the song then
        // would wait for the queries of the fake clock).
        await onDevice(app, ChangeKind.songAdded, 'later');
      });
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();

      expect(recent, findsOneWidget);
      expect(
        tester
            .widgetList<RecentChangeTile>(
              find.descendant(
                of: recent,
                matching: find.byType(RecentChangeTile),
              ),
            )
            .map((t) => t.change.recordId),
        ['set', 'pdf', 'new'],
      );
      expect(
        subtitleOf(tester, 'set'),
        '2 songs added, 1 removed, sequence of "A" changed · by Bob',
      );
      // A person not known on this device is not named. A PDF or an image
      // (#1248).
      expect(subtitleOf(tester, 'pdf'), 'Attachment changed');
      expect(subtitleOf(tester, 'new'), 'New song · by Bob');

      // Show all: also the changes seen before, with their date.
      await tester.ensureVisible(
        find.byKey(const Key('overview-recent-changes-all')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('overview-recent-changes-all')));
      await tester.pumpAndSettle();
      expect(find.byType(RecentChangesScreen), findsOneWidget);
      expect(find.byType(RecentChangeTile), findsNWidgets(4));
      expect(find.text('Title seen'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Still shown after coming back.
      expect(recent, findsOneWidget);

      // Leaving the overview marks it as shown.
      await openTab(tester, HomeTab.sets);
      expect(
        app.prefs.getInt(OverviewLastShownNotifier.key),
        greaterThan(lastShown.millisecondsSinceEpoch),
      );
      await openTab(tester, HomeTab.overview);
      expect(recent, findsNothing);

      // A new change shows up live.
      await tester.runAsync(() async {
        // After the overview was left (`now` is when the tests began).
        await logChange(
          app,
          ChangeKind.songAdded,
          'later',
          ago: const Duration(hours: -1),
          create: false,
        );
        // The query of the stream runs outside the fake clock.
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(recent, findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('at most ten entries; hiding the app marks the overview as '
        'shown', (tester) async {
      usePhoneSize(tester);
      final app = await bandApp();
      await tester.runAsync(() async {
        for (var i = 0; i < 12; i++) {
          await logChange(
            app,
            ChangeKind.songChanged,
            'song$i',
            ago: Duration(minutes: 60 - i),
            details: const ChangeDetails(text: true),
          );
        }
      });
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: recent, matching: find.byType(RecentChangeTile)),
        findsNWidgets(recentChangesOnCard),
      );
      expect(find.text('Title song11'), findsOneWidget);
      expect(find.text('Title song0'), findsNothing);
      expect(subtitleOf(tester, 'song11'), 'Text changed · by Bob');

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(recent, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('a song or set deleted after its change was logged leaves '
        'the card and Show all (#701)', (tester) async {
      usePhoneSize(tester);
      final app = await bandApp();
      await tester.runAsync(() async {
        await logChange(app, ChangeKind.songAdded, 'gone');
        await logChange(app, ChangeKind.songAdded, 'kept');
        await logChange(
          app,
          ChangeKind.setAdded,
          'old-set',
          scope: 'b1',
          ago: const Duration(minutes: 30),
        );
      });
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      List<String> listed() => tester
          .widgetList<RecentChangeTile>(find.byType(RecentChangeTile))
          .map((t) => t.change.recordId)
          .toList();
      expect(listed(), ['old-set', 'kept', 'gone']);

      // Deleted on another device, applied by the sync.
      final db = app.db;
      await (db.update(db.songs)..where((s) => s.id.equals('gone'))).write(
        SongsCompanion(deleted: const Value(true), deletedAt: Value(now)),
      );
      await (db.update(
        db.setlists,
      )..where((s) => s.id.equals('old-set'))).write(
        SetlistsCompanion(deleted: const Value(true), deletedAt: Value(now)),
      );
      await tester.pumpAndSettle();
      expect(listed(), ['kept']);

      await tester.tap(find.byKey(const Key('overview-recent-changes-all')));
      await tester.pumpAndSettle();
      expect(find.byType(RecentChangesScreen), findsOneWidget);
      expect(listed(), ['kept']);
      await app.dispose(tester);
    });

    testWidgets('a new installation starts empty', (tester) async {
      usePhoneSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(recent, findsNothing);
      await app.dispose(tester);
    });

    test('a new set reads New set (#674)', () {
      RecentChange change(ChangeKind kind) => RecentChange(
        kind: kind,
        recordId: 'set',
        title: 'Gig',
        at: DateTime(2026, 11, 20),
        details: const ChangeDetails(removed: 1),
      );
      expect(
        describeChange(
          lookupAppLocalizations(const Locale('en')),
          change(ChangeKind.setAdded),
        ),
        'New set',
      );
      expect(
        describeChange(
          lookupAppLocalizations(const Locale('de')),
          change(ChangeKind.setAdded),
        ),
        'Neues Set',
      );
      expect(change(ChangeKind.setAdded).kind.isSet, isTrue);
    });
  });

  group('more cards (#868)', () {
    testWidgets('more sets lists the upcoming sets after the next one', (
      tester,
    ) async {
      usePhoneSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.runAsync(() async {
        for (final days in [1, 3, 5, 7, 9]) {
          await app.sets.createSet(
            name: 'Gig $days',
            gigDate: today.add(Duration(days: days)),
            venue: days == 3 ? 'Hall' : null,
          );
        }
        await app.sets.createSet(name: 'Undated');
      });
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();

      final card = find.byKey(const Key('overview-more-sets'));
      expect(
        find.descendant(of: card, matching: find.text('More sets')),
        findsOneWidget,
      );
      // The next set has its own card; at most three after it.
      for (final (name, shown) in [
        ('Gig 1', false),
        ('Gig 3', true),
        ('Gig 5', true),
        ('Gig 7', true),
        ('Gig 9', false),
        ('Undated', false),
      ]) {
        expect(
          find.descendant(of: card, matching: find.text(name)),
          shown ? findsOneWidget : findsNothing,
          reason: name,
        );
      }
      expect(
        find.descendant(of: card, matching: find.textContaining('· Hall')),
        findsOneWidget,
      );

      await tester.tap(find.descendant(of: card, matching: find.text('Gig 5')));
      await tester.pumpAndSettle();
      expect(find.byType(SetScreen), findsOneWidget);
      expect(find.text('Gig 5'), findsWidgets);
      await app.dispose(tester);
    });

    testWidgets('newest songs lists the songs created last', (tester) async {
      usePhoneSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.runAsync(() async {
        for (var i = 1; i <= 7; i++) {
          final id = await app.songs.createSong(
            source: '{title: Song $i}\n{artist: Band $i}\n{key: G}',
          );
          await (app.db.update(
            app.db.songs,
          )..where((s) => s.id.equals(id))).write(
            SongsCompanion(
              createdAt: Value(now.subtract(Duration(days: 10 - i))),
            ),
          );
          // The newest one is in the trash.
          if (i == 7) await app.songs.deleteSong(id);
        }
      });
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();

      final card = find.byKey(const Key('overview-newest-songs'));
      await tester.scrollUntilVisible(card, 200);
      expect(
        find.descendant(of: card, matching: find.text('Newest songs')),
        findsOneWidget,
      );
      final titles = [
        for (final t in tester.widgetList<ListTile>(
          find.descendant(of: card, matching: find.byType(ListTile)),
        ))
          (t.title! as Text).data,
      ];
      expect(titles, ['Song 6', 'Song 5', 'Song 4', 'Song 3', 'Song 2']);
      expect(
        find.descendant(of: card, matching: find.text('Band 6 · G')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: card, matching: find.text('Song 4')),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<SongScreen>(find.byType(SongScreen)).songId,
        isNotEmpty,
      );
      await app.dispose(tester);
    });

    testWidgets('songs not played for a while, with the repertoire', (
      tester,
    ) async {
      usePhoneSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.runAsync(() async {
        final old = await app.songs.createSong(source: '{title: Dusty}');
        final recent = await app.songs.createSong(source: '{title: Fresh}');
        final longAgo = await app.sets.createSet(
          name: 'Long ago',
          gigDate: DateTime(today.year - 1, today.month, today.day),
        );
        await app.sets.addSongs(longAgo, [old, recent]);
        final lastWeek = await app.sets.createSet(
          name: 'Last week',
          gigDate: today.subtract(const Duration(days: 7)),
        );
        await app.sets.addSongs(lastWeek, [recent]);
      });
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();

      final card = find.byKey(const Key('overview-not-played'));
      await tester.scrollUntilVisible(card, 200);
      expect(
        find.descendant(
          of: card,
          matching: find.text('Not played for a while'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Dusty')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Fresh')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining('Last played on'),
        ),
        findsOneWidget,
      );

      // Past the navigation bar: the card is the last one on the page.
      await tester.scrollUntilVisible(
        find.byKey(const Key('overview-not-played-all')),
        200,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('overview-not-played-all')));
      await tester.pumpAndSettle();
      expect(find.byType(RepertoireScreen), findsOneWidget);
      await app.dispose(tester);
    });

    test('moreSets: upcoming sets after the next one, at most three', () {
      SetSummary summary(String id, DateTime? gig) => SetSummary(
        SetlistEntry(
          id: id,
          bandId: 'b',
          name: id,
          gigDate: gig,
          revision: 0,
          updatedAt: today,
          deleted: false,
          purged: false,
          lineup: const [],
          lineupContacts: const [],
          extraDates: const [],
          lineupCustom: false,
        ),
        0,
      );
      final sets = [
        summary('past', today.subtract(const Duration(days: 1))),
        summary('undated', null),
        for (final d in [4, 0, 3, 1, 2])
          summary('in $d', today.add(Duration(days: d))),
      ];
      expect(
        [for (final s in moreSets(sets, today)) s.set.id],
        ['in 1', 'in 2', 'in 3'],
      );
      expect(moreSets([summary('only', today)], today), isEmpty);
    });
  });
}
