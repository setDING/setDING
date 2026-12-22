import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/app.dart';
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/settings/settings_category.dart';
import 'package:setding/util/semver.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');

/// A hint when the server is older than the app (#1947): a pre-release on
/// Google Play talks to the production server (ADR-0069).
void main() {
  group('isServerBehind', () {
    test('an older minor or major version', () {
      expect(isServerBehind('0.31.0', '0.32.0-beta.1'), isTrue);
      expect(isServerBehind('0.31.2', '0.32.0'), isTrue);
      expect(isServerBehind('0.31.0', '1.0.0'), isTrue);
    });

    test('not for a patch release or the same version', () {
      expect(isServerBehind('0.31.0', '0.31.1'), isFalse);
      expect(isServerBehind('0.32.0', '0.32.0'), isFalse);
      expect(isServerBehind('0.32.0-beta.2', '0.32.0'), isFalse);
      expect(isServerBehind('0.32.0-dev+abc1234', '0.32.0-beta.1'), isFalse);
    });

    test('not for a newer server or one that cannot be read', () {
      expect(isServerBehind('0.33.0', '0.32.0'), isFalse);
      expect(isServerBehind('unknown', '0.32.0'), isFalse);
      expect(isServerBehind('', '0.32.0'), isFalse);
    });
  });

  // Versions without notes in whats_new.json, so no "What's new" dialog.
  Widget build(TestApp app, {String version = '0.99.0-beta.1'}) =>
      ProviderScope(
        overrides: [
          ...app.overrides,
          clientVersionProvider.overrideWithValue(version),
        ],
        child: const SetdingApp(),
      );

  Future<TestApp> create(
    WidgetTester tester, {
    String? serverVersion = '0.98.3',
    AuthUser? user = _ann,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: user,
    );
    if (user != null) {
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    }
    app.backend.config = ServerConfig(serverVersion: serverVersion);
    return app;
  }

  final snackbar = find.byKey(const Key('older-server-snackbar'));
  final tile = find.byKey(const Key('older-server'));

  testWidgets('an older server: a one-time hint and a tile in the settings', (
    tester,
  ) async {
    final app = await create(tester);
    await tester.pumpWidget(build(app));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: snackbar,
        matching: find.text(
          'The server still runs setDING 0.98.3. New features of this app '
          'work only after its update.',
        ),
      ),
      findsOneWidget,
    );
    expect(app.prefs.getString('olderServer.notified'), '0.98.3/0.99.0-beta.1');
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(snackbar, findsNothing);

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await openSettingsCategory(tester, SettingsCategory.about);
    await tester.ensureVisible(tile);
    expect(
      find.descendant(
        of: tile,
        matching: find.text('The server runs setDING 0.98.3'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('This app is 0.99.0-beta.1.'), findsOneWidget);

    // The next start of the same app version: no second hint.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(build(app));
    await tester.pumpAndSettle();
    expect(snackbar, findsNothing);

    // After the next app update, with the server still behind: again.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(build(app, version: '0.99.0-beta.2'));
    await tester.pumpAndSettle();
    expect(snackbar, findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });

  testWidgets('nothing for a server of the same minor version', (tester) async {
    final app = await create(tester, serverVersion: '0.99.0-beta.1');
    await tester.pumpWidget(build(app, version: '0.99.0'));
    await tester.pumpAndSettle();
    expect(snackbar, findsNothing);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await openSettingsCategory(tester, SettingsCategory.about);
    expect(tile, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('nothing when the server does not say its version', (
    tester,
  ) async {
    final app = await create(tester, serverVersion: null);
    await tester.pumpWidget(build(app));
    await tester.pumpAndSettle();
    expect(snackbar, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('nothing without signing in', (tester) async {
    final app = await create(tester, user: null);
    await tester.pumpWidget(build(app));
    await tester.pumpAndSettle();
    expect(snackbar, findsNothing);
    await app.dispose(tester);
  });
}
