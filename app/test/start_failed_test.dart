// Regression tests for #2043: errors nobody catches are in the log, and a
// start that fails says so.

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:setding/data/database.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/main.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/sync/session_store.dart';
import 'package:setding/ui/start_failed.dart';
import 'package:setding/ui/widgets/logo.dart';
import 'package:setding/util/log.dart';
import 'package:setding/util/uncaught_errors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'test_app.dart';

void main() {
  /// Runs [body] with the handlers of the app and puts the test's back.
  Future<void> withHandlers(Future<void> Function() body) async {
    final flutter = FlutterError.onError;
    final platform = PlatformDispatcher.instance.onError;
    // The test's own handler would fail the test.
    FlutterError.onError = (_) {};
    try {
      await body();
    } finally {
      FlutterError.onError = flutter;
      PlatformDispatcher.instance.onError = platform;
    }
  }

  setUp(Log.clear);

  test(
    'an uncaught error is in the log',
    () => withHandlers(() async {
      logUncaughtErrors();
      final handled = PlatformDispatcher.instance.onError!(
        StateError('future nobody awaits'),
        StackTrace.current,
      );
      expect(handled, isTrue);
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: StateError('layout'),
          stack: StackTrace.current,
        ),
      );
      expect(Log.recent.map((e) => e.level), everyElement(LogLevel.error));
      expect(Log.export(), contains('future nobody awaits'));
      expect(Log.export(), contains('layout'));
      // Where it comes from.
      expect(Log.export(), contains('start_failed_test.dart'));
    }),
  );

  test(
    'an error that comes back with every frame fills one entry',
    () => withHandlers(() async {
      logUncaughtErrors();
      final stack = StackTrace.current;
      for (var i = 0; i < 500; i++) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: 'overflow', stack: stack),
        );
      }
      expect(Log.recent, hasLength(1));
    }),
  );

  testWidgets('a failing upgrade of the database shows the screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'demoSeeded': true});
    PackageInfo.setMockInitialValues(
      appName: 'setDING',
      packageName: 'app.setding',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    // An old version number on a database without its tables.
    final raw = sqlite.sqlite3.openInMemory()..userVersion = 40;
    addTearDown(raw.close);
    final db = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);
    final app = await TestApp.create();

    await withHandlers(() async {
      await tester.runAsync(
        () => startSetding(
          open: () async => (
            db: db,
            storage: app.storage,
            sessionStore: MemorySessionStore(),
          ),
        ),
      );
    });
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(StartFailedApp), findsOneWidget);
    expect(find.text('setDING could not start'), findsOneWidget);
    expect(find.textContaining('no such table'), findsOneWidget);

    await tester.tap(find.byKey(const Key('start-failed-copy-log')));
    await tester.pumpAndSettle();
    expect(copied.single, contains('The app could not start'));
    expect(find.text('Diagnostic log copied'), findsOneWidget);
  });

  testWidgets('a database of a newer version says to install the newest one '
      '(#2047)', (tester) async {
    await tester.pumpWidget(
      const StartFailedApp(error: NewerDatabaseException(69, 68)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('a newer version of setDING'), findsOneWidget);
    expect(find.textContaining('schema 69'), findsOneWidget);
  });

  testWidgets('the screen fits a small phone with large text in every '
      'language', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 480)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final locale in supportedUiLocales) {
      tester.platformDispatcher.localesTestValue = [locale];
      final l10n = await AppLocalizations.delegate.load(locale);
      for (final error in ['x' * 400, const NewerDatabaseException(69, 68)]) {
        await tester.pumpWidget(
          StartFailedApp(key: ValueKey((locale, error)), error: error),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.startFailedTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });
}
