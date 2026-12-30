import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/sync/sync_backend.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

/// The sync on the overview (#2085): the button in the app bar shows how it
/// stands and starts one, as does the one at the warning of *Ready to play*.
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final button = find.byKey(const Key('overview-sync'));
  final warningButton = find.byKey(const Key('overview-readiness-sync-now'));

  Finder iconOf(IconData icon) =>
      find.descendant(of: button, matching: find.byIcon(icon));

  Future<TestApp> setup(
    WidgetTester tester, {
    AuthUser? user = _ann,
    bool web = false,
    Size size = const Size(400, 860),
    String band = 'Rock',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: user,
      web: web,
    );
    app.backend.addBand('b1', band, admin: _ann, organizationId: 'o1');
    return app;
  }

  /// Runs [work] to the end with the app on screen: the database needs real
  /// time, its stream queries the fake time of the test.
  Future<void> drive(WidgetTester tester, Future<void> Function() work) async {
    var done = false;
    unawaited(work().whenComplete(() => done = true));
    for (var i = 0; i < 500 && !done; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    expect(done, isTrue, reason: 'did not finish');
    await tester.pumpAndSettle();
  }

  /// Taps [target] and lets the sync run to its message (database work
  /// needs real time, the widgets fake time).
  Future<void> tapAndSync(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    for (var i = 0; i < 500 && find.byType(SnackBar).evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('shows the waiting changes; a tap sends them and says so', (
    tester,
  ) async {
    final app = await setup(tester);
    await tester.runAsync(
      () => TestApp.songsIn(app, 'o1').createSong(source: '{title: New}'),
    );
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    final waiting = find.descendant(of: button, matching: find.text('1'));
    expect(waiting, findsOneWidget);
    // Never synced: a warning.
    expect(iconOf(Icons.sync_problem), findsOneWidget);
    expect(
      tester.widget<IconButton>(button).tooltip,
      allOf(
        contains(l10n.syncNow),
        contains(l10n.syncNever),
        contains(l10n.syncPending(1)),
      ),
    );

    await tapAndSync(tester, button);
    expect(app.backend.songs, hasLength(1));
    expect(find.text(l10n.syncPending(0)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(iconOf(Icons.cloud_done_outlined), findsOneWidget);
    expect(waiting, findsNothing);

    // A change after a good sync waits, without a warning.
    await drive(
      tester,
      () => TestApp.songsIn(app, 'o1').createSong(source: '{title: Next}'),
    );
    await tester.pumpAndSettle();
    expect(iconOf(Icons.cloud_upload_outlined), findsOneWidget);
    expect(waiting, findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('offline and a failing server look different', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    app.backend.failWith = BackendErrorKind.network;
    await tapAndSync(tester, button);
    expect(find.text(l10n.syncOffline), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(iconOf(Icons.cloud_off_outlined), findsOneWidget);

    app.backend.failWith = BackendErrorKind.foreignResponse;
    await tapAndSync(tester, button);
    expect(find.text(l10n.accountErrorForeignResponse), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(iconOf(Icons.sync_problem), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a conflict is a warning and is named after a sync', (
    tester,
  ) async {
    final app = await setup(tester);
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await tapAndSync(tester, button);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(iconOf(Icons.cloud_done_outlined), findsOneWidget);

    // A song of the local library, which the sync leaves alone.
    await drive(tester, () async {
      final id = await app.songs.createSong(source: '{title: Both}');
      await app.db
          .into(app.db.songConflicts)
          .insert(
            SongConflictsCompanion.insert(
              songId: id,
              title: 'Both',
              chordproSource: '{title: Theirs}',
              revision: 2,
              detectedAt: DateTime(2026),
            ),
          );
    });
    await tester.pumpAndSettle();
    expect(iconOf(Icons.sync_problem), findsOneWidget);
    await tapAndSync(tester, button);
    expect(find.text(l10n.syncConflicts(1)), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the warning of Ready to play syncs right there', (tester) async {
    final app = await setup(tester);
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    expect(warningButton, findsOneWidget);

    await tapAndSync(tester, warningButton);
    expect(find.text(l10n.syncPending(0)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(warningButton, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('no button while signed out or in the web client', (
    tester,
  ) async {
    final signedOut = await setup(tester, user: null);
    await tester.pumpWidget(signedOut.build());
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    await signedOut.dispose(tester);

    final web = await setup(tester, web: true);
    await tester.pumpWidget(web.build());
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    await web.dispose(tester);
  });

  for (final width in [320.0, 360.0, 400.0]) {
    testWidgets('the app bar fits ${width.toInt()} px with a long band name', (
      tester,
    ) async {
      final app = await setup(
        tester,
        size: Size(width, 700),
        band: 'The Very Long Named Rhythm and Blues Orchestra',
      );
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      // Loads the band.
      await tapAndSync(tester, button);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final band = find.byKey(const Key('band-switcher'));
      expect(
        find.descendant(of: band, matching: find.textContaining('The Very')),
        findsOneWidget,
      );
      expect(tester.getTopRight(band).dx, lessThanOrEqualTo(width));
      expect(tester.getTopLeft(button).dx, greaterThanOrEqualTo(0));
      await app.dispose(tester);
    });
  }
}
