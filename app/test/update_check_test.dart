import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/app.dart';
import 'package:setding/settings/settings.dart' show serverUrlProvider;
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/update_check.dart';
import 'package:setding/ui/settings_screen.dart';
import 'package:setding/update/app_update.dart';
import 'package:setding/update/update_providers.dart';
import 'package:setding/util/semver.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

/// GitHub's list of releases with these [tags].
String _releases(List<String> tags) =>
    '[${tags.map((t) => '{"tag_name": "$t"}').join(',')}]';

/// Unobtrusive hint when a newer release exists (ADR-0036).
void main() {
  group('updateCheckEnabledFor', () {
    bool enabled({
      bool web = false,
      bool releaseMode = true,
      String packageName = 'app.setding',
      TargetPlatform platform = TargetPlatform.android,
    }) => updateCheckEnabledFor(
      web: web,
      releaseMode: releaseMode,
      packageName: packageName,
      platform: platform,
    );

    test('installed release builds look for new releases', () {
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.windows,
        TargetPlatform.linux,
        TargetPlatform.macOS,
      ]) {
        expect(enabled(platform: platform), isTrue, reason: '$platform');
      }
    });

    test('not the web client, debug builds or the Android beta build', () {
      expect(enabled(web: true), isFalse);
      expect(enabled(releaseMode: false), isFalse);
      expect(enabled(packageName: 'app.setding.beta'), isFalse);
    });

    // TestFlight and the App Store update the iOS app (ADR-0073); a hint
    // to a GitHub release would lead nowhere.
    test('not on iOS', () {
      expect(enabled(platform: TargetPlatform.iOS), isFalse);
    });
  });

  group('isUpdate', () {
    test('only newer versions', () {
      expect(isUpdate('0.7.0', '0.6.0'), isTrue);
      expect(isUpdate('0.6.0', '0.6.0'), isFalse);
      expect(isUpdate('0.5.0', '0.6.0'), isFalse);
    });

    test('pre-releases only for people running a pre-release', () {
      expect(isUpdate('1.0.0-beta.1', '0.6.0'), isFalse);
      expect(isUpdate('1.0.0-beta.2', '1.0.0-beta.1'), isTrue);
      expect(isUpdate('1.0.0', '1.0.0-beta.1'), isTrue);
    });

    test('pre-releases for people who want them', () {
      expect(isUpdate('1.0.0-beta.1', '0.6.0', prereleases: true), isTrue);
      expect(isUpdate('1.0.0-beta.1', '1.0.0', prereleases: true), isFalse);
    });

    test('isPrerelease', () {
      expect(isPrerelease('1.0.0-rc.1'), isTrue);
      expect(isPrerelease('1.0.0+3'), isFalse);
    });

    test('release page', () {
      expect(
        releasePageUrl('0.7.0').toString(),
        'https://github.com/setDING/setDING/releases/tag/v0.7.0',
      );
    });
  });

  group('fetchNewestRelease', () {
    Future<String?> fetch(String body, {int status = 200}) =>
        fetchNewestRelease(
          MockClient((request) async {
            expect(request.url, newestReleasesUrl);
            return http.Response(body, status);
          }),
        );

    test('the highest version, not the last published one', () async {
      expect(
        await fetch(
          _releases([
            'v0.7.1',
            'nightly',
            'v0.8.0-beta.10',
            'v0.8.0-beta.9',
            'v0.7.0',
          ]),
        ),
        '0.8.0-beta.10',
      );
      expect(await fetch(_releases(['v0.8.0-beta.1', 'v0.8.0'])), '0.8.0');
    });

    test('null without a release, throws on an error', () async {
      expect(await fetch('[]'), isNull);
      await expectLater(
        fetch('{}', status: 403),
        throwsA(isA<http.ClientException>()),
      );
    });
  });

  test('pre-releases can be chosen on Windows and Linux only', () {
    for (final platform in TargetPlatform.values) {
      expect(
        prereleaseUpdatesSupportedFor(updateCheck: true, platform: platform),
        platform == TargetPlatform.windows || platform == TargetPlatform.linux,
        reason: '$platform',
      );
    }
    expect(
      prereleaseUpdatesSupportedFor(
        updateCheck: false,
        platform: TargetPlatform.linux,
      ),
      isFalse,
    );
  });

  Widget build(TestApp app, {bool enabled = true, Widget? home}) =>
      ProviderScope(
        overrides: [
          ...app.overrides,
          clientVersionProvider.overrideWithValue('0.6.0'),
          updateCheckEnabledProvider.overrideWithValue(enabled),
        ],
        child: SetdingApp(home: home),
      );

  Future<TestApp> create(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1', ...prefs},
      user: _ann,
    );
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.config = const ServerConfig(latestClientVersion: '0.7.0');
    return app;
  }

  Future<void> afterStartDelay(WidgetTester tester) async {
    await tester.pump(UpdateCheck.startDelay);
    await tester.pumpAndSettle();
  }

  final snackbar = find.byKey(const Key('update-available-snackbar'));
  final dot = find.byKey(const Key('update-available-dot'));

  testWidgets('a newer release shows a dot, a one-time hint and a tile', (
    tester,
  ) async {
    final app = await create(tester);
    await tester.pumpWidget(build(app));
    await tester.pumpAndSettle();
    // Nothing right at the start.
    expect(snackbar, findsNothing);

    await afterStartDelay(tester);
    expect(snackbar, findsOneWidget);
    expect(
      find.descendant(
        of: snackbar,
        matching: find.text('setDING 0.7.0 is available'),
      ),
      findsOneWidget,
    );
    expect(find.text('Details'), findsOneWidget);
    expect(dot, findsWidgets);
    expect(app.prefs.getString('updateCheck.latest'), '0.7.0');
    expect(app.prefs.getInt('updateCheck.checkedAt'), isNotNull);
    expect(app.prefs.getString('updateCheck.notified'), '0.7.0');

    // The hint goes away by itself.
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(snackbar, findsNothing);

    // Described in the settings.
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    final about = find.byKey(const Key('settings-category-about'));
    await tester.scrollUntilVisible(
      about,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // Not the last category: it may be scrolled in only partly.
    await tester.ensureVisible(about);
    await tester.pumpAndSettle();
    await tester.tap(about);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-available')), findsOneWidget);
    expect(find.textContaining('Installed: 0.6.0.'), findsOneWidget);
    expect(find.textContaining('Obtainium'), findsOneWidget);

    // The next start: the dot stays, the hint is not repeated, and the
    // server is not asked again within a day.
    app.backend.config = const ServerConfig(latestClientVersion: '0.8.0');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(build(app));
    await afterStartDelay(tester);
    expect(dot, findsWidgets);
    expect(snackbar, findsNothing);
    expect(app.prefs.getString('updateCheck.latest'), '0.7.0');
    await app.dispose(tester);
  });

  testWidgets('asks again after a day and hints at the next version', (
    tester,
  ) async {
    final dayAgo = DateTime.now().subtract(UpdateCheck.interval);
    final app = await create(
      tester,
      prefs: {
        'updateCheck.latest': '0.7.0',
        'updateCheck.notified': '0.7.0',
        'updateCheck.checkedAt': dayAgo.millisecondsSinceEpoch,
      },
    );
    app.backend.config = const ServerConfig(latestClientVersion: '0.8.0');
    await tester.pumpWidget(build(app));
    await tester.pumpAndSettle();
    expect(dot, findsWidgets);
    expect(snackbar, findsNothing);

    await afterStartDelay(tester);
    expect(
      find.descendant(
        of: snackbar,
        matching: find.text('setDING 0.8.0 is available'),
      ),
      findsOneWidget,
    );
    await app.dispose(tester);
  });

  testWidgets('no hint while another screen is on top (e.g. live mode)', (
    tester,
  ) async {
    final app = await create(tester);
    await tester.pumpWidget(build(app));
    await tester.pumpAndSettle();
    // The root navigator, above the tabs' own (ADR-0065).
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Live')),
      ),
    );
    await tester.pumpAndSettle();

    await afterStartDelay(tester);
    expect(snackbar, findsNothing);
    // Shown on a later start instead.
    expect(app.prefs.getString('updateCheck.notified'), isNull);
    await app.dispose(tester);
  });

  testWidgets('silent when the server cannot be reached', (tester) async {
    final app = await create(tester);
    app.backend.failWith = BackendErrorKind.network;
    await tester.pumpWidget(build(app));
    await afterStartDelay(tester);
    expect(snackbar, findsNothing);
    expect(dot, findsNothing);
    expect(app.prefs.getInt('updateCheck.checkedAt'), isNull);
    await app.dispose(tester);
  });

  testWidgets('nothing when the server reports no newer release', (
    tester,
  ) async {
    final app = await create(tester);
    app.backend.config = const ServerConfig(latestClientVersion: '0.6.0');
    await tester.pumpWidget(build(app));
    await afterStartDelay(tester);
    expect(snackbar, findsNothing);
    expect(dot, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('off for the web client, debug and beta builds', (tester) async {
    final app = await create(tester);
    await tester.pumpWidget(build(app, enabled: false));
    await afterStartDelay(tester);
    expect(snackbar, findsNothing);
    expect(dot, findsNothing);
    expect(app.prefs.getInt('updateCheck.checkedAt'), isNull);
    await app.dispose(tester);
  });

  /// The update check by hand under Storage & info (#1354).
  group('check for update', () {
    final checkTile = find.byKey(const Key('check-update'));
    final result = find.byKey(const Key('check-update-result'));
    final updateTile = find.byKey(const Key('update-available'));

    // Checked a moment ago: the daily check does not ask again.
    Future<TestApp> createChecked(WidgetTester tester) => create(
      tester,
      prefs: {'updateCheck.checkedAt': DateTime.now().millisecondsSinceEpoch},
    );

    Future<void> openAbout(WidgetTester tester) async {
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      final about = find.byKey(const Key('settings-category-about'));
      await tester.scrollUntilVisible(
        about,
        300,
        scrollable: find
            .descendant(
              of: find.byType(SettingsScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(about);
      await tester.pumpAndSettle();
      await tester.tap(about);
      await tester.pumpAndSettle();
    }

    Future<void> tapCheck(WidgetTester tester) async {
      await tester.ensureVisible(checkTile);
      await tester.pumpAndSettle();
      await tester.tap(checkTile);
      await tester.pumpAndSettle();
    }

    testWidgets('finds a newer release at once and shows its tile', (
      tester,
    ) async {
      final app = await createChecked(tester);
      await tester.pumpWidget(build(app));
      await afterStartDelay(tester);
      await openAbout(tester);
      expect(updateTile, findsNothing);

      await tapCheck(tester);
      expect(
        find.descendant(
          of: result,
          matching: find.text('setDING 0.7.0 is available'),
        ),
        findsOneWidget,
      );
      expect(updateTile, findsOneWidget);
      expect(dot, findsWidgets);
      expect(app.prefs.getString('updateCheck.latest'), '0.7.0');
      // The answer is the hint: not shown again by the overview.
      expect(snackbar, findsNothing);
      expect(app.prefs.getString('updateCheck.notified'), '0.7.0');
      await app.dispose(tester);
    });

    testWidgets('says when setDING is up to date', (tester) async {
      final app = await createChecked(tester);
      app.backend.config = const ServerConfig(latestClientVersion: '0.6.0');
      await tester.pumpWidget(build(app));
      await afterStartDelay(tester);
      await openAbout(tester);

      await tapCheck(tester);
      expect(
        find.descendant(
          of: result,
          matching: find.text('setDING is up to date (0.6.0).'),
        ),
        findsOneWidget,
      );
      expect(updateTile, findsNothing);
      expect(app.prefs.getString('updateCheck.latest'), '0.6.0');
      await app.dispose(tester);
    });

    testWidgets('says when the server cannot be reached', (tester) async {
      final app = await createChecked(tester);
      app.backend.failWith = BackendErrorKind.network;
      await tester.pumpWidget(build(app));
      await afterStartDelay(tester);
      await openAbout(tester);

      await tapCheck(tester);
      expect(
        find.descendant(
          of: result,
          matching: find.text(
            'Could not check. Try again when you are online.',
          ),
        ),
        findsOneWidget,
      );
      expect(updateTile, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('not offered where the update check is off', (tester) async {
      final app = await createChecked(tester);
      await tester.pumpWidget(build(app, enabled: false));
      await afterStartDelay(tester);
      await openAbout(tester);
      expect(find.byKey(const Key('app-version')), findsOneWidget);
      expect(checkTile, findsNothing);
      await app.dispose(tester);
    });
  });

  /// Pre-releases by choice on Windows and Linux (#2156).
  group('beta versions', () {
    late int asked;
    late String? releases;
    setUp(() {
      asked = 0;
      releases = _releases(['v0.8.0-beta.1', 'v0.7.0']);
    });

    List<Override> overrides(
      TestApp app, {
      bool supported = true,
      String version = '0.7.0',
    }) => [
      ...app.overrides,
      clientVersionProvider.overrideWithValue(version),
      updateCheckEnabledProvider.overrideWithValue(true),
      prereleaseUpdatesSupportedProvider.overrideWithValue(supported),
      selfUpdateKindProvider.overrideWithValue(SelfUpdateKind.appImage),
      releasesHttpClientProvider.overrideWithValue(
        () => MockClient((_) async {
          asked++;
          return releases == null
              ? http.Response('', 503)
              : http.Response(releases!, 200);
        }),
      ),
    ];

    ProviderContainer container(
      TestApp app, {
      bool supported = true,
      String version = '0.7.0',
    }) {
      final container = ProviderContainer(
        overrides: overrides(app, supported: supported, version: version),
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<TestApp> createApp({Map<String, Object> prefs = const {}}) async {
      final app = await TestApp.create(
        prefs: {
          'updateCheck.checkedAt': DateTime.now().millisecondsSinceEpoch,
          ...prefs,
        },
      );
      app.backend.config = const ServerConfig(latestClientVersion: '0.7.0');
      return app;
    }

    Future<String?> check(ProviderContainer c) =>
        c.read(updateCheckProvider.notifier).checkNow();

    testWidgets('off by default: GitHub is never asked', (tester) async {
      final app = await createApp();
      final c = container(app);
      expect(await check(c), isNull);
      expect(asked, 0);
      await app.dispose(tester);
    });

    testWidgets('on: offered and installable; off: withdrawn', (tester) async {
      final app = await createApp();
      final c = container(app);
      await c.read(prereleaseUpdatesProvider.notifier).set(true);
      expect(await check(c), '0.8.0-beta.1');
      expect(c.read(updateCheckProvider), '0.8.0-beta.1');
      expect(c.read(installableUpdateProvider), '0.8.0-beta.1');

      await c.read(prereleaseUpdatesProvider.notifier).set(false);
      expect(c.read(updateCheckProvider), isNull);
      expect(c.read(installableUpdateProvider), isNull);
      await app.dispose(tester);
    });

    testWidgets('ignored where it cannot be chosen', (tester) async {
      final app = await createApp(prefs: {'updateCheck.prereleases': true});
      final c = container(app, supported: false);
      expect(await check(c), isNull);
      expect(asked, 0);
      await app.dispose(tester);
    });

    testWidgets('the newer one of the server and GitHub', (tester) async {
      final app = await createApp(prefs: {'updateCheck.prereleases': true});
      app.backend.config = const ServerConfig(latestClientVersion: '0.8.0');
      expect(await check(container(app)), '0.8.0');
      await app.dispose(tester);
    });

    testWidgets('one of them failing does not hide the other', (tester) async {
      final app = await createApp(prefs: {'updateCheck.prereleases': true});
      final checkedAt = app.prefs.getInt('updateCheck.checkedAt');
      final c = container(app);
      app.backend.failWith = BackendErrorKind.network;
      expect(await check(c), '0.8.0-beta.1');
      // Asked again at the next start.
      expect(app.prefs.getInt('updateCheck.checkedAt'), checkedAt);

      app.backend.failWith = null;
      app.backend.config = const ServerConfig(latestClientVersion: '0.9.0');
      releases = null;
      expect(await check(c), '0.9.0');
      await app.dispose(tester);
    });

    testWidgets('not "up to date" when GitHub does not answer', (tester) async {
      final app = await createApp(prefs: {'updateCheck.prereleases': true});
      releases = null;
      await expectLater(
        check(container(app)),
        throwsA(isA<http.ClientException>()),
      );
      await app.dispose(tester);
    });

    // A pre-release has the staging server as its default (ADR-0069).
    testWidgets('keeps the server of a final release', (tester) async {
      final app = await createApp();
      final c = container(app);
      final server = c.read(serverUrlProvider);
      await c.read(prereleaseUpdatesProvider.notifier).set(true);
      expect(app.prefs.getString('serverUrl'), server);
      await app.dispose(tester);
    });

    testWidgets('a pre-release does not pin its staging server', (
      tester,
    ) async {
      final app = await createApp();
      await app.prefs.remove('serverUrl');
      final c = container(app, version: '0.8.0-beta.1');
      await c.read(prereleaseUpdatesProvider.notifier).set(true);
      expect(app.prefs.getString('serverUrl'), isNull);
      await app.dispose(tester);
    });

    testWidgets('the switch looks for one at once', (tester) async {
      useTabletSize(tester);
      final app = await createApp(prefs: {'language': 'en'});
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides(app),
          child: const SetdingApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final about = find.byKey(const Key('settings-category-about'));
      await tester.scrollUntilVisible(
        about,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(about);
      await tester.pumpAndSettle();
      await tester.tap(about);
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-prerelease-updates'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(tile).value, isTrue);
      expect(
        find.descendant(
          of: find.byKey(const Key('check-update-result')),
          matching: find.text('setDING 0.8.0-beta.1 is available'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('update-available')),
          matching: find.text('Install'),
        ),
        findsOneWidget,
      );
      expect(asked, 1);
      await app.dispose(tester);
    });
  });
}
