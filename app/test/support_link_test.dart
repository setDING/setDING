import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/app.dart';
import 'package:setding/support/support_link.dart';
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/ui/theme.dart';
import 'package:setding/update/whats_new.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

/// The link to the support page and its one-time hint, outside the stores
/// only (ADR-0075).
void main() {
  group('supportLinkEnabledFor', () {
    bool enabled({
      bool web = false,
      bool buildFlag = true,
      TargetPlatform platform = TargetPlatform.android,
      bool googlePlay = false,
    }) => supportLinkEnabledFor(
      web: web,
      buildFlag: buildFlag,
      platform: platform,
      googlePlay: googlePlay,
    );

    test('the GitHub builds with the flag', () {
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.linux,
        TargetPlatform.windows,
        TargetPlatform.macOS,
      ]) {
        expect(enabled(platform: platform), isTrue, reason: '$platform');
      }
    });

    test('never without the flag, e.g. the Google Play bundle', () {
      expect(enabled(buildFlag: false), isFalse);
      expect(
        enabled(buildFlag: false, platform: TargetPlatform.linux),
        isFalse,
      );
    });

    test('never on iOS or from Google Play, even with the flag', () {
      expect(enabled(platform: TargetPlatform.iOS), isFalse);
      expect(enabled(googlePlay: true), isFalse);
    });

    test('always in the web client, which no store distributes', () {
      expect(enabled(web: true, buildFlag: false), isTrue);
    });

    test('this test build has no flag', () {
      expect(supportLinkBuildFlag, isFalse);
    });
  });

  test('the support page in the language of the app', () {
    expect(
      supportPageUrl(const Locale('de')).toString(),
      'https://setding.app/support/',
    );
    expect(
      supportPageUrl(const Locale('en')).toString(),
      'https://setding.app/en/support/',
    );
    // A language without its own pages gets the English one.
    expect(
      supportPageUrl(const Locale('fr')).toString(),
      'https://setding.app/en/support/',
    );
  });

  group('takeSupportHint', () {
    final start = DateTime(2026, 12, 1);

    Future<SharedPreferences> started(int times, {DateTime? from}) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      for (var i = 0; i < times; i++) {
        await countSupportStart(prefs, from ?? start);
      }
      return prefs;
    }

    test('due after enough starts and days, then never again', () async {
      final prefs = await started(supportHintMinStarts);
      final later = start.add(supportHintMinAge);
      expect(takeSupportHint(prefs, later), isTrue);
      expect(takeSupportHint(prefs, later), isFalse);
      await countSupportStart(prefs, later);
      expect(
        takeSupportHint(prefs, later.add(const Duration(days: 100))),
        isFalse,
      );
    });

    test('not before enough starts', () async {
      final prefs = await started(supportHintMinStarts - 1);
      expect(
        takeSupportHint(prefs, start.add(const Duration(days: 365))),
        isFalse,
      );
    });

    test('not before enough days since the first start', () async {
      final prefs = await started(50);
      expect(
        takeSupportHint(
          prefs,
          start.add(supportHintMinAge - const Duration(minutes: 1)),
        ),
        isFalse,
      );
    });

    test('the first start counts, not a later one', () async {
      final prefs = await started(1);
      for (var i = 1; i < supportHintMinStarts; i++) {
        await countSupportStart(prefs, start.add(supportHintMinAge));
      }
      expect(takeSupportHint(prefs, start.add(supportHintMinAge)), isTrue);
    });

    test('nothing without any start', () async {
      final prefs = await started(0);
      expect(takeSupportHint(prefs, start), isFalse);
    });
  });

  group('app', () {
    final hint = find.byKey(const Key('support-hint'));
    final tile = find.byKey(const Key('settings-support'));

    /// Prefs of an app that has been used long enough for the hint.
    Map<String, Object> due() => {
      'supportHint.firstStart': DateTime.now()
          .subtract(supportHintMinAge + const Duration(days: 1))
          .toIso8601String(),
      'supportHint.starts': supportHintMinStarts,
    };

    Widget build(TestApp app, {required bool enabled}) => ProviderScope(
      overrides: [
        ...app.overrides,
        clientVersionProvider.overrideWithValue('0.15.0'),
        supportLinkEnabledProvider.overrideWithValue(enabled),
      ],
      child: const SetdingApp(),
    );

    Future<TestApp> create(
      WidgetTester tester, {
      Map<String, Object> prefs = const {},
    }) {
      useTabletSize(tester);
      return TestApp.create(
        prefs: {'language': 'en', whatsNewSeenKey: '0.15.0', ...prefs},
      );
    }

    testWidgets('the hint comes once when it is due', (tester) async {
      final app = await create(tester, prefs: due());
      await tester.pumpWidget(build(app, enabled: true));
      await tester.pumpAndSettle();
      expect(hint, findsOneWidget);
      expect(
        find.text('Enjoying setDING? A tip helps keep it going.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('support-hint-action')), findsOneWidget);

      // The next start says nothing.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(build(app, enabled: true));
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('no hint before it is due', (tester) async {
      final app = await create(tester);
      await tester.pumpWidget(build(app, enabled: true));
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('neither hint nor entry in a store build', (tester) async {
      final app = await create(tester, prefs: due());
      await tester.pumpWidget(build(app, enabled: false));
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'about');
      expect(tile, findsNothing);
      // Not marked as shown: nothing was shown.
      expect(app.prefs.getBool('supportHint.shown'), isNull);
      await app.dispose(tester);
    });

    testWidgets('the entry in Storage & info outside the stores', (
      tester,
    ) async {
      final app = await create(tester);
      await tester.pumpWidget(build(app, enabled: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'about');
      await tester.ensureVisible(tile);
      expect(find.text('Support setDING'), findsOneWidget);
      // A red heart, so it is noticed (StatusColors.support).
      final heart = tester.widget<Icon>(
        find.descendant(of: tile, matching: find.byIcon(Icons.favorite)),
      );
      expect(heart.color, StatusColors.of(tester.element(tile)).support);
      await app.dispose(tester);
    });
  });
}
