import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/band_providers.dart';
import 'package:setding/data/band_view.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/data/band_role.dart';
import 'package:setding/propresenter/propresenter_client.dart';
import 'package:setding/propresenter/propresenter_matches.dart';
import 'package:setding/propresenter/propresenter_playlist.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/sets/propresenter_export_screen.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/settings/propresenter_settings.dart';
import 'package:setding/ui/settings_screen.dart';

import 'propresenter_fake.dart';
import 'test_app.dart';

/// The export of a set to ProPresenter (ADR-0086, #1996).
void main() {
  const connected = {
    'language': 'en',
    'proPresenterEnabled': true,
    'proPresenterAddress': '192.168.1.50:1025',
  };

  test('switch and address stay on the device', () {
    const s = AppSettings(
      proPresenterEnabled: true,
      proPresenterAddress: '192.168.1.50:1025',
    );
    final read = AppSettings.fromJson(s.toJson());
    expect(read.proPresenterEnabled, isTrue);
    expect(read.proPresenterAddress, '192.168.1.50:1025');
    expect(const AppSettings().proPresenterEnabled, isFalse);
    for (final key in ['proPresenterEnabled', 'proPresenterAddress']) {
      expect(AppSettings.scopes[key], SettingSyncScope.device, reason: key);
    }
  });

  test('the stored address is read again as the same', () {
    for (final typed in ['192.168.1.50', 'pro.local:80', '[fe80::1]:1025']) {
      final uri = localProPresenterAddress(typed)!;
      expect(
        localProPresenterAddress(storedProPresenterAddress(uri)),
        uri,
        reason: typed,
      );
    }
    expect(localProPresenterAddress('8.8.8.8'), isNull);
  });

  group('match', () {
    const list = [
      (uuid: 'P1', name: 'Amazing Grace', index: 0),
      (uuid: 'P2', name: 'Other', index: 1),
    ];

    test('the choice by hand wins over the title', () {
      expect(matchPresentation('Amazing Grace', null, list)?.uuid, 'P1');
      expect(matchPresentation('Amazing Grace', 'P2', list)?.uuid, 'P2');
      expect(
        matchPresentation('Amazing Grace', proPresenterPlaceholder, list),
        isNull,
      );
    });

    test('a chosen presentation that is gone is ignored', () {
      expect(matchPresentation('Amazing Grace', 'gone', list)?.uuid, 'P1');
    });
  });

  group('playlist', () {
    const entries = [
      PlaylistEntry.marker('Welcome'),
      PlaylistEntry.song('Amazing Grace', (
        uuid: 'P1',
        name: 'Amazing Grace',
        index: 0,
      )),
      PlaylistEntry.song('Unknown', null),
    ];

    Future<PlaylistExport> run(FakeProPresenter pro) => exportPlaylist(
      ProPresenterClient(pro.client, Uri.parse('http://192.168.1.50:1025')),
      'Sunday',
      entries,
    );

    List<Object?> types(FakeProPresenter pro) => [
      for (final i in pro.playlists['new']!) (i! as Map)['type'],
    ];

    test('is written in one request, others stay', () async {
      final pro = FakeProPresenter()..playlists['sunday'] = ['untouched'];
      final result = await run(pro);
      expect(pro.createdName, 'Sunday');
      expect(types(pro), ['header', 'presentation', 'placeholder']);
      expect(pro.sentItems, hasLength(1));
      expect(pro.playlists['sunday'], ['untouched']);
      expect(result.stored, 3);
      expect(result.attention.map((e) => (e.$1.name, e.$2)), [
        ('Unknown', ExportedAs.placeholder),
      ]);
    });

    test('a missing song becomes a header without placeholders', () async {
      final pro = FakeProPresenter()..refused = {'placeholder'};
      final result = await run(pro);
      expect(types(pro), ['header', 'presentation', 'header']);
      expect(result.attention.single.$2, ExportedAs.placeholder);
    });

    test('a refused entry is left out and reported', () async {
      final pro = FakeProPresenter()..refusedNames = {'Amazing Grace'};
      final result = await run(pro);
      expect(types(pro), ['header', 'placeholder']);
      expect(result.stored, 2);
      expect(result.attention.map((e) => (e.$1.name, e.$2)), [
        ('Amazing Grace', ExportedAs.refused),
        ('Unknown', ExportedAs.placeholder),
      ]);
    });
  });

  Future<(TestApp, FakeProPresenter)> openSet(
    WidgetTester tester, {
    Map<String, Object> prefs = connected,
    bool web = false,
    http.Client Function()? client,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: prefs, web: web);
    final set = await app.sets.createSet(
      name: 'Sunday',
      gigDate: DateTime(2026, 12, 24),
    );
    final song = await app.songs.createSong(source: '{title: Amazing Grace}');
    final other = await app.songs.createSong(source: '{title: Unknown}');
    await app.sets.addMarker(set, MarkerIcons.announcement, 'Welcome');
    await app.sets.addSongs(set, [song, other]);
    final pro = FakeProPresenter();
    await tester.pumpWidget(
      app.build(
        home: SetScreen(setId: set),
        extra: [
          proPresenterHttpProvider.overrideWithValue(
            client ?? () => pro.client,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    return (app, pro);
  }

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('set-export-menu')));
    await tester.pumpAndSettle();
  }

  final format = find.byKey(const Key('export-format-proPresenter'));

  Future<void> openExport(WidgetTester tester) async {
    await openDialog(tester);
    await tester.tap(format);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('set-export-start')));
    await tester.pumpAndSettle();
    expect(find.byType(ProPresenterExportScreen), findsOneWidget);
  }

  group('the format in the export dialog', () {
    testWidgets('is missing until switched on', (tester) async {
      final (app, _) = await openSet(tester, prefs: {'language': 'en'});
      await openDialog(tester);
      expect(format, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('is there for who may edit the set', (tester) async {
      final (app, _) = await openSet(tester);
      await openDialog(tester);
      expect(format, findsOneWidget);
      await app.dispose(tester);
    });

    for (final (role, offered) in [
      (BandRole.member, false),
      (BandRole.planner, true),
      (BandRole.admin, true),
    ]) {
      testWidgets('${role.name}: ${offered ? 'offered' : 'not offered'}', (
        tester,
      ) async {
        final app = await TestApp.create(prefs: connected);
        final container = ProviderContainer(
          overrides: [
            ...app.overrides,
            currentBandProvider.overrideWithValue(
              BandView(id: 'b', name: 'Band', organizationId: 'o', role: role),
            ),
          ],
        );
        expect(container.read(proPresenterExportProvider), offered);
        // The session restores in the background.
        await tester.pump(const Duration(seconds: 1));
        container.dispose();
        await app.dispose(tester);
      });
    }

    testWidgets('not offered in the browser', (tester) async {
      final app = await TestApp.create(prefs: connected, web: true);
      final container = ProviderContainer(overrides: app.overrides);
      expect(container.read(proPresenterExportProvider), isFalse);
      await tester.pump(const Duration(seconds: 1));
      container.dispose();
      await app.dispose(tester);
    });
  });

  group('the export', () {
    testWidgets('previews the set, creates the playlist and reports', (
      tester,
    ) async {
      final (app, pro) = await openSet(
        tester,
        prefs: {...connected, 'proPresenterPlaylistName': '{yyyy}-{mm}-{name}'},
      );
      await openExport(tester);
      expect(find.text('1 of 2 songs found'), findsOneWidget);
      expect(find.text('2026-12-Sunday'), findsOneWidget);
      expect(find.text('Not found, becomes a placeholder'), findsOneWidget);
      // Nothing is written before the button.
      expect(pro.requests, everyElement(startsWith('GET')));

      await tester.tap(find.byKey(const Key('propresenter-export')));
      await tester.pumpAndSettle();
      expect(pro.createdName, '2026-12-Sunday');
      expect(find.text('Playlist “2026-12-Sunday” created'), findsOneWidget);
      expect(find.text('3 of 3 items accepted'), findsOneWidget);
      expect(find.text('Check in ProPresenter'), findsOneWidget);
      expect(find.text('Unknown'), findsOneWidget);
      expect(find.text('Amazing Grace'), findsNothing);

      await tester.tap(find.byKey(const Key('propresenter-done')));
      await tester.pumpAndSettle();
      expect(find.byType(ProPresenterExportScreen), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('is named like the set without a pattern', (tester) async {
      final (app, pro) = await openSet(tester);
      await openExport(tester);
      await tester.tap(find.byKey(const Key('propresenter-export')));
      await tester.pumpAndSettle();
      expect(pro.createdName, 'Sunday');
      await app.dispose(tester);
    });

    testWidgets('a presentation chosen by hand is remembered', (tester) async {
      final (app, pro) = await openSet(tester);
      await openExport(tester);
      await tester.tap(find.byKey(const Key('propresenter-entry-2')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('propresenter-search')),
        'franz grosser',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Amazing Grace'),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Grosser Gott (Franz)'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 songs found'), findsOneWidget);
      expect(app.prefs.getString('proPresenterMatches'), contains('P2'));

      await tester.tap(find.byKey(const Key('propresenter-export')));
      await tester.pumpAndSettle();
      expect((pro.playlists['new']![2]! as Map)['id'], {
        'uuid': 'P2',
        'name': 'Unknown',
        'index': 2,
      });
      expect(find.text('Check in ProPresenter'), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('a wrong match can become a placeholder', (tester) async {
      final (app, _) = await openSet(tester);
      await openExport(tester);
      await tester.tap(find.byKey(const Key('propresenter-entry-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('propresenter-use-placeholder')));
      await tester.pumpAndSettle();
      expect(find.text('0 of 2 songs found'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('says when ProPresenter cannot be reached, and retries', (
      tester,
    ) async {
      var on = false;
      final pro = FakeProPresenter();
      final (app, _) = await openSet(
        tester,
        client: () => on
            ? pro.client
            : MockClient((_) => throw http.ClientException('refused')),
      );
      await openExport(tester);
      expect(
        find.textContaining('cannot be reached at 192.168.1.50:1025'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('propresenter-export')), findsNothing);
      on = true;
      await tester.tap(find.byKey(const Key('propresenter-retry')));
      await tester.pumpAndSettle();
      expect(find.text('1 of 2 songs found'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('an export that breaks off is reported', (tester) async {
      final pro = FakeProPresenter();
      final (app, _) = await openSet(
        tester,
        client: () => MockClient(
          (r) async => r.method == 'POST'
              ? http.Response('full', 500)
              : await pro.client.get(r.url),
        ),
      );
      await openExport(tester);
      await tester.tap(find.byKey(const Key('propresenter-export')));
      await tester.pumpAndSettle();
      expect(find.text('The export was interrupted'), findsOneWidget);
      expect(find.byKey(const Key('propresenter-export')), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('asks for the address when there is none', (tester) async {
      final (app, pro) = await openSet(
        tester,
        prefs: {'language': 'en', 'proPresenterEnabled': true},
      );
      await openExport(tester);
      expect(pro.requests, isEmpty);
      await tester.tap(find.byKey(const Key('propresenter-enter-address')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '10.0.0.5:1025');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(app.prefs.getString('proPresenterAddress'), '10.0.0.5:1025');
      expect(find.text('1 of 2 songs found'), findsOneWidget);
      await app.dispose(tester);
    });
  });

  group('the settings', () {
    Future<(TestApp, FakeProPresenter)> open(
      WidgetTester tester, {
      Map<String, Object> prefs = connected,
      http.Client Function()? client,
      bool web = false,
    }) async {
      useTabletSize(tester);
      tester.view.physicalSize = const Size(1280, 5000);
      final app = await TestApp.create(prefs: prefs, web: web);
      final pro = FakeProPresenter();
      await tester.pumpWidget(
        app.build(
          home: const SettingsScreen(),
          extra: [
            proPresenterHttpProvider.overrideWithValue(
              client ?? () => pro.client,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'live');
      return (app, pro);
    }

    final button = find.byKey(
      const Key('settings-propresenter-connection-test'),
    );

    testWidgets('are off, then ask for a local address', (tester) async {
      final (app, _) = await open(tester, prefs: {'language': 'en'});
      expect(button, findsNothing);
      await tester.tap(find.byKey(const Key('settings-propresenter-enabled')));
      await tester.pumpAndSettle();
      expect(tester.widget<OutlinedButton>(button).onPressed, isNull);

      await tester.tap(find.byKey(const Key('settings-propresenter-address')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '8.8.8.8');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(app.prefs.getString('proPresenterAddress') ?? '', isEmpty);
      await tester.enterText(find.byType(TextField).last, '192.168.1.50');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('192.168.1.50:50001'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
      await app.dispose(tester);
    });

    testWidgets('test the connection without writing anything', (tester) async {
      final (app, pro) = await open(tester);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.text('ProPresenter 7.8\nPresentations: 2, libraries: 1'),
        findsOneWidget,
      );
      expect(pro.requests, everyElement(startsWith('GET')));
      await app.dispose(tester);
    });

    testWidgets('say when the connection fails', (tester) async {
      final (app, _) = await open(
        tester,
        client: () => MockClient((_) => throw http.ClientException('refused')),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.text('ProPresenter cannot be reached at 192.168.1.50:1025.'),
        findsOneWidget,
      );
      await app.dispose(tester);
    });
  });
}
