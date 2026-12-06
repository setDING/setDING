import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/l10n/generated/app_localizations_en.dart';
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

  // Stage 2: the server takes the request.
  group('where the server takes requests', () {
    const server = ServerConfig(
      registration: RegistrationMode.inviteOnly,
      operatorContact: 'orgs@example.test',
      organizationRequests: true,
    );
    const pendingTile = Key('settings-bands-org-request-pending');

    testWidgets('an account sends the request and sees it waiting', (
      tester,
    ) async {
      final app = await open(tester, server);
      await tester.tap(find.byKey(_tile));
      await tester.pumpAndSettle();
      // The account asks as itself: no name or address to enter.
      expect(find.byKey(const Key('org-request-person')), findsNothing);
      expect(find.byKey(const Key('org-request-email')), findsNothing);
      expect(find.textContaining('orgs@example.test'), findsNothing);
      await tester.enterText(
        find.byKey(const Key('org-request-name')),
        ' Music School ',
      );
      await tester.enterText(
        find.byKey(const Key('org-request-note')),
        'Three bands',
      );
      await tester.pump();
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();

      expect(launched, isEmpty);
      final sent = app.backend.organizationRequestsSent.single;
      expect(sent.name, 'Music School');
      expect(sent.note, 'Three bands');
      expect(sent.locale, 'en');
      expect(sent.requesterName, isNull);
      expect(sent.email, isNull);
      expect(find.byKey(const Key('org-request-dialog')), findsNothing);
      expect(
        find.text('Request sent. The answer comes by mail.'),
        findsOneWidget,
      );
      // The open request replaces the entry to ask.
      expect(find.text('Request: Music School'), findsOneWidget);
      expect(
        find.text('Sent on Sun, Mar 14. The answer comes by mail.'),
        findsOneWidget,
      );
      expect(find.byKey(_tile), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('an open request can be withdrawn', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
      app.backend
        ..config = server
        ..organizationRequest = OrganizationRequest(
          id: 'r1',
          name: 'Choir',
          requestedAt: DateTime.utc(2027, 3, 14, 12),
        );
      await tester.pumpWidget(app.build(home: _settings));
      await tester.pumpAndSettle();
      expect(find.byKey(pendingTile), findsOneWidget);

      // Cancel keeps it.
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      expect(find.textContaining('“Choir”'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(app.backend.organizationRequest, isNotNull);

      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-action')));
      await tester.pumpAndSettle();
      expect(app.backend.organizationRequest, isNull);
      expect(find.byKey(pendingTile), findsNothing);
      expect(find.byKey(_tile), findsOneWidget);
      expect(find.text('Request withdrawn'), findsOneWidget);
      await app.dispose(tester);
    });

    for (final (kind, text) in [
      (
        BackendErrorKind.orgRequestPending,
        'You already have an open request. Wait for the answer or withdraw '
            'it.',
      ),
      (
        BackendErrorKind.orgRequestsFull,
        'This server has too many open requests. Try again later.',
      ),
      (
        BackendErrorKind.orgRequestNotSent,
        'The request could not be sent. Try again later.',
      ),
      (BackendErrorKind.rateLimited, 'Too many attempts. Wait a minute'),
    ]) {
      testWidgets('a refusal (${kind.name}) is explained in the dialog', (
        tester,
      ) async {
        final app = await open(tester, server);
        app.backend.organizationRequestFailure = kind;
        await tester.tap(find.byKey(_tile));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('org-request-name')), 'X');
        await tester.pump();
        await tester.tap(find.text('Send request'));
        await tester.pumpAndSettle();
        // The dialog stays with what was entered, and says why.
        expect(find.byKey(const Key('org-request-dialog')), findsOneWidget);
        expect(find.textContaining(text), findsOneWidget);
        expect(app.backend.organizationRequestsSent, isEmpty);

        app.backend.organizationRequestFailure = null;
        await tester.tap(find.text('Send request'));
        await tester.pumpAndSettle();
        expect(app.backend.organizationRequestsSent.single.name, 'X');
        expect(find.byKey(const Key('org-request-dialog')), findsNothing);
        await app.dispose(tester);
      });
    }

    testWidgets('a person without an account gives name and mail address', (
      tester,
    ) async {
      final app = await open(
        tester,
        server,
        user: null,
        home: const SignInScreen(),
      );
      await tester.ensureVisible(find.byKey(const Key('account-request-org')));
      await tester.tap(find.byKey(const Key('account-request-org')));
      await tester.pumpAndSettle();
      final send = find.byKey(const Key('org-request-mail'));
      await tester.enterText(
        find.byKey(const Key('org-request-name')),
        'Choir',
      );
      await tester.pump();
      // Without name and address nobody could be answered.
      expect(tester.widget<FilledButton>(send).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('org-request-person')),
        'Cleo Graf',
      );
      await tester.enterText(
        find.byKey(const Key('org-request-email')),
        'not an address',
      );
      await tester.pump();
      expect(tester.widget<FilledButton>(send).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('org-request-email')),
        'cleo@example.test',
      );
      await tester.pump();
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();

      final sent = app.backend.organizationRequestsSent.single;
      expect(sent.name, 'Choir');
      expect(sent.requesterName, 'Cleo Graf');
      expect(sent.email, 'cleo@example.test');
      expect(launched, isEmpty);
      expect(
        find.text('Request sent. The answer comes by mail.'),
        findsOneWidget,
      );
      await app.dispose(tester);
    });

    testWidgets('without the flag the app stays at the mail', (tester) async {
      final app = await open(tester, _closed);
      await tester.tap(find.byKey(_tile));
      await tester.pumpAndSettle();
      expect(find.text('Write mail'), findsOneWidget);
      expect(find.text('Send request'), findsNothing);
      await app.dispose(tester);
    });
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
