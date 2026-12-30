import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:setding/sync/backend_errors.dart';
import 'package:setding/util/app_version.dart';
import 'package:setding/ui/settings_screen.dart';
import 'package:setding/util/log.dart';

import 'test_app.dart';

void main() {
  setUp(Log.clear);

  test('keeps the recent entries with level and area', () {
    const log = Log('sync');
    log.info('started');
    log.warning('Attachment a1 not downloaded', 'offline');
    expect(Log.recent.map((e) => (e.level, e.name)), [
      (LogLevel.info, 'sync'),
      (LogLevel.warning, 'sync'),
    ]);
    expect(
      Log.export(),
      contains('WARNING [sync] Attachment a1 not downloaded: offline'),
    );

    for (var i = 0; i < Log.capacity + 10; i++) {
      log.info('entry $i');
    }
    expect(Log.recent, hasLength(Log.capacity));
    expect(Log.recent.last.message, 'entry ${Log.capacity + 9}');
  });

  test('keeps no tokens of URLs in failed requests', () {
    const log = Log('sync');
    final file = Uri.parse(
      'https://api.example.org/api/files/attachments/a1/x.pdf?token=eyJ0.a-b_c',
    );
    log.warning(
      'Attachment a1 not downloaded',
      BackendException(
        BackendErrorKind.network,
        http.ClientException('Connection closed', file),
      ),
    );
    log.error(
      'Invitation',
      http.ClientException(
        'Failed host lookup',
        Uri.parse(
          'https://api.example.org/api/setding/invites/AbC123xyz/redeem',
        ),
      ),
    );
    log.info('Link setding://invite/AbC123xyz opened');
    final text = Log.export();
    expect(text, isNot(contains('eyJ0')));
    expect(text, isNot(contains('a-b_c')));
    expect(text, isNot(contains('AbC123xyz')));
    expect(text, contains('/api/files/attachments/a1/x.pdf?token=…'));
    expect(text, contains('/api/setding/invites/…/redeem'));
  });

  test('formats the app version with its build number', () {
    expect(formatAppVersion('0.1.1', '3'), '0.1.1 (3)');
    expect(formatAppVersion('0.1.1', ''), '0.1.1');
    expect(formatAppVersion('0.1.1', '0.1.1'), '0.1.1');
  });

  test('formats the version of a beta build with its commit', () {
    expect(
      formatAppVersion('0.1.1', '1', beta: true, commit: '39f2c1b'),
      '0.1.1 (beta, 39f2c1b)',
    );
    expect(formatAppVersion('0.1.1', '', beta: true), '0.1.1 (beta)');
    expect(
      formatAppVersion('0.1.1', '', commit: '39f2c1b-dirty'),
      '0.1.1 (39f2c1b-dirty)',
    );
  });

  testWidgets('the settings show the version and copy the diagnostic log', (
    tester,
  ) async {
    useTabletSize(tester, landscape: false);
    PackageInfo.setMockInitialValues(
      appName: 'setDING',
      packageName: 'app.setding',
      version: '0.1.1',
      buildNumber: '3',
      buildSignature: '',
    );
    const Log('sync').warning('Sync stopped', 'network');
    final app = await TestApp.create(prefs: {'language': 'en'});
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-category-about')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('copy-log')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('app-version')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Version 0.1.1 (3)'), findsOneWidget);
    // Back up to the tile, wherever the version left it (#1444).
    await tester.ensureVisible(find.byKey(const Key('copy-log')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('copy-log')));
    await tester.pumpAndSettle();
    expect(copied, startsWith('setDING 0.1.1 (3)\n'));
    expect(copied, contains('[sync] Sync stopped: network'));
    expect(find.text('Diagnostic log copied'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the settings show the beta build as beta', (tester) async {
    useTabletSize(tester, landscape: false);
    PackageInfo.setMockInitialValues(
      appName: 'setDING Beta',
      packageName: betaPackageName,
      version: '0.1.1',
      buildNumber: '1',
      buildSignature: '',
    );
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-category-about')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('app-version')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    // No commit: the tests are not built by make android-install.
    expect(find.text('Version 0.1.1 (beta)'), findsOneWidget);
    await app.dispose(tester);
  });
}
