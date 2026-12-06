import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/l10n/generated/app_localizations_en.dart';
import 'package:setding/sync/server_invites.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/account/sign_in_screen.dart';
import 'package:setding/ui/bands/bands_settings.dart';
import 'package:setding/ui/bands/request_organization.dart';

import 'test_app.dart';

const _ann = AuthUser(
  id: 'ann',
  email: 'ann@example.test',
  name: 'Annie',
  firstName: 'Ann',
  lastName: 'Miller',
);

const _closed = ServerConfig(
  registration: RegistrationMode.inviteOnly,
  operatorContact: 'orgs@example.test',
);

const _settings = Scaffold(body: SingleChildScrollView(child: BandsSettings()));
const _tile = Key('settings-bands-request-org');

/// Request an organization (ADR-0079, stage 1).
void main() {
  /// The URLs the app asked the platform to open, and what it answers.
  late List<String> launched;
  late bool mailApp;

  setUp(() {
    launched = [];
    mailApp = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/url_launcher'),
          (call) async {
            if (call.method == 'launch') {
              launched.add((call.arguments as Map)['url'] as String);
            }
            return mailApp;
          },
        );
  });

  Future<TestApp> open(
    WidgetTester tester,
    ServerConfig config, {
    AuthUser? user = _ann,
    Widget home = _settings,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: user);
    app.backend.config = config;
    await tester.pumpWidget(app.build(home: home));
    await tester.pumpAndSettle();
    return app;
  }

  group('the prepared mail', () {
    final l10n = AppLocalizationsEn();

    test('names the organization, the note and who asks', () {
      final mail = organizationRequestMail(
        l10n,
        name: 'Music School',
        note: 'Three bands',
        user: _ann,
      );
      expect(mail.subject, 'setDING: new organization “Music School”');
      expect(
        mail.body,
        'I would like to set up an organization of my own on this setDING '
        'server.\n'
        '\n'
        'Name of the organization: Music School\n'
        'Note: Three bands\n'
        'Requested by: Ann Miller',
      );
    });

    test('leaves out an empty note and an unknown person', () {
      final mail = organizationRequestMail(l10n, name: 'Choir');
      expect(mail.body, isNot(contains('Note')));
      expect(mail.body, isNot(contains('Requested by')));
      expect(mail.body, endsWith('Name of the organization: Choir'));
    });

    test('falls back to the display name of an older account', () {
      const old = AuthUser(id: 'o', email: 'o@example.test', name: 'Olga');
      final mail = organizationRequestMail(l10n, name: 'Choir', user: old);
      expect(mail.body, endsWith('Requested by: Olga'));
    });
  });

  group('in the settings', () {
    testWidgets('opens a mail to the operator, sending nothing to the server', (
      tester,
    ) async {
      final app = await open(tester, _closed);
      final organizations = Map.of(app.backend.organizations);
      await tester.tap(find.byKey(_tile));
      await tester.pumpAndSettle();
      expect(find.textContaining('orgs@example.test'), findsOneWidget);

      // No name: nothing to send.
      final button = find.byKey(const Key('org-request-mail'));
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('org-request-name')),
        '  Music School ',
      );
      await tester.enterText(
        find.byKey(const Key('org-request-note')),
        'Three bands',
      );
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('org-request-dialog')), findsNothing);
      final uri = Uri.parse(launched.single);
      expect(uri.scheme, 'mailto');
      expect(uri.path, 'orgs%40example.test');
      expect(
        Uri.decodeComponent(launched.single),
        allOf(
          contains('subject=setDING: new organization “Music School”'),
          contains('Name of the organization: Music School\n'),
          contains('Note: Three bands\n'),
          contains('Requested by: Ann Miller'),
        ),
      );
      expect(app.backend.organizations, organizations);
      await app.dispose(tester);
    });

    testWidgets('cancel opens nothing', (tester) async {
      final app = await open(tester, _closed);
      await tester.tap(find.byKey(_tile));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('org-request-name')), 'X');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(launched, isEmpty);
      await app.dispose(tester);
    });

    testWidgets('without a mail app the text is copied and the address shown', (
      tester,
    ) async {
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
      mailApp = false;
      final app = await open(tester, _closed);
      await tester.tap(find.byKey(_tile));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('org-request-name')),
        'Choir',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('org-request-mail')));
      await tester.pumpAndSettle();
      expect(copied, contains('Name of the organization: Choir'));
      expect(
        find.text(
          'No mail app found. The text is copied: send it to '
          'orgs@example.test.',
        ),
        findsOneWidget,
      );
      await app.dispose(tester);
    });

    for (final (reason, config) in [
      (
        'an open server',
        const ServerConfig(operatorContact: 'orgs@example.test'),
      ),
      (
        'an unknown registration mode (#829)',
        const ServerConfig(
          registration: RegistrationMode.unknown,
          operatorContact: 'orgs@example.test',
        ),
      ),
      (
        'no operator contact',
        const ServerConfig(registration: RegistrationMode.inviteOnly),
      ),
    ]) {
      testWidgets('not offered with $reason', (tester) async {
        final app = await open(tester, config);
        expect(find.byKey(const Key('settings-bands-join')), findsOneWidget);
        expect(find.byKey(_tile), findsNothing);
        await app.dispose(tester);
      });
    }
  });

  group('on the sign-in screen', () {
    const button = Key('account-request-org');

    testWidgets('a person without an account asks without a name', (
      tester,
    ) async {
      final app = await open(
        tester,
        _closed,
        user: null,
        home: const SignInScreen(),
      );
      await tester.ensureVisible(find.byKey(button));
      await tester.tap(find.byKey(button));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('org-request-name')),
        'Choir',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('org-request-mail')));
      await tester.pumpAndSettle();
      final text = Uri.decodeComponent(launched.single);
      expect(text, startsWith('mailto:orgs@example.test?'));
      expect(text, isNot(contains('Requested by')));
      await app.dispose(tester);
    });

    testWidgets('not offered without an operator contact', (tester) async {
      final app = await open(
        tester,
        const ServerConfig(registration: RegistrationMode.inviteOnly),
        user: null,
        home: const SignInScreen(),
      );
      expect(find.byKey(const Key('account-open-join')), findsOneWidget);
      expect(find.byKey(button), findsNothing);
      await app.dispose(tester);
    });
  });
}
