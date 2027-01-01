// Screenshots of the organization, band and settings screens.
// See screenshot_support.dart.

import 'package:chordpro/chordpro.dart' show SectionRole;
import 'package:setding/data/auto_backup.dart';
import 'package:setding/data/backup.dart';
import 'package:setding/data/database.dart' show localBandId;
import 'package:setding/data/song_repository.dart';
import 'package:setding/ui/account/sign_in_screen.dart';
import 'package:setding/ui/backup/backup_actions.dart';
import 'package:setding/ui/bands/band_screen.dart';
import 'package:setding/ui/bands/bands_settings.dart';
import 'package:setding/ui/bands/join_screen.dart';
import 'package:setding/ui/bands/organization_screen.dart';
import 'package:setding/platform/input_devices.dart';
import 'package:setding/ui/live/page_turner.dart';
import 'package:setding/ui/settings_screen.dart';
import 'package:setding/support/support_link.dart';
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/update_check.dart';
import 'package:setding/update/app_menu_entry.dart';
import 'package:setding/update/app_update.dart';
import 'package:setding/update/update_providers.dart';
import 'package:setding/update/whats_new.dart';
import 'package:setding/ui/home_tab.dart';
import 'package:setding/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/sync_ui_test.dart' show syncNow;
import '../test/test_app.dart';

import 'screenshot_support.dart';

void main() {
  setUpScreenshots();

  // Request an organization on an invite-only server (ADR-0079): the dialog
  // that prepares the mail to the operator.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('request organization $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(
        id: 'ann',
        email: 'ann@example.test',
        name: 'Ann Keller',
        firstName: 'Ann',
        lastName: 'Keller',
      );
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
        user: ann,
      );
      app.backend.config = const ServerConfig(
        registration: RegistrationMode.inviteOnly,
        operatorContact: 'organizations@example.org',
      );
      app.backend.addBand('b1', 'Rock Band', admin: ann, organizationId: 'o1');
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: Scaffold(
              appBar: AppBar(
                title: Text(
                  lang == 'de'
                      ? 'Organisation & Bands'
                      : 'Organization & bands',
                ),
              ),
              body: const SingleChildScrollView(child: BandsSettings()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-bands-request-org')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('org-request-name')),
        lang == 'de' ? 'Musikschule Bern' : 'Music School',
      );
      await tester.enterText(
        find.byKey(const Key('org-request-note')),
        lang == 'de'
            ? 'Drei Bands, rund 20 Leute.'
            : 'Three bands, about 20 people.',
      );
      await tester.pump();
      await shot(tester, '${lang}_12c_request_organization');
      await app.dispose(tester);
    });
  }

  // A request the server took (ADR-0079, stage 2) waits for the operator:
  // shown in the settings, where it can be withdrawn.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('request organization pending $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(
        id: 'ann',
        email: 'ann@example.test',
        name: 'Ann Keller',
        firstName: 'Ann',
        lastName: 'Keller',
      );
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
        user: ann,
      );
      app.backend
        ..config = const ServerConfig(
          registration: RegistrationMode.inviteOnly,
          operatorContact: 'organizations@example.org',
          organizationRequests: true,
        )
        ..organizationRequest = OrganizationRequest(
          id: 'r1',
          name: lang == 'de' ? 'Musikschule Bern' : 'Music School',
          requestedAt: DateTime.utc(2027, 3, 14, 12),
        );
      app.backend.addBand('b1', 'Rock Band', admin: ann, organizationId: 'o1');
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: Scaffold(
              appBar: AppBar(
                title: Text(
                  lang == 'de'
                      ? 'Organisation & Bands'
                      : 'Organization & bands',
                ),
              ),
              body: const SingleChildScrollView(child: BandsSettings()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('settings-bands-org-request-pending')),
        findsOneWidget,
      );
      await shot(tester, '${lang}_12d_request_organization_pending');
      await app.dispose(tester);
    });
  }

  // Organization, band and invitation screens for the user documentation
  // (website, ADR-0030), signed in as the organization admin.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('organization and band $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(
        id: 'ann',
        email: 'ann@example.test',
        name: 'Ann Keller',
      );
      const people = [
        AuthUser(
          id: 'ben',
          email: 'ben@example.test',
          name: 'Ben Frei',
          firstName: 'Ben',
          lastName: 'Frei',
        ),
        AuthUser(id: 'cara', email: 'cara@example.test', name: 'Cara Meier'),
        AuthUser(id: 'dan', email: 'dan@example.test', name: 'Dan Huber'),
        AuthUser(id: 'eva', email: 'eva@example.test', name: 'Eva Graf'),
      ];
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
        user: ann,
      );
      final school = lang == 'de' ? 'Musikschule Bern' : 'Music School';
      app.backend.addOrganization('o1', school, admin: ann);
      app.backend.addBand('b1', 'Rock Band', admin: ann, organizationId: 'o1');
      app.backend.addBand('b2', 'Jazz Combo', admin: ann, organizationId: 'o1');
      final librarian = app.backend.addOrgMember(
        'o1',
        people[0],
        OrgRole.librarian,
      );
      app.backend.addMember('b1', people[1], BandRole.planner);
      app.backend.addMember('b1', people[2], BandRole.member);
      app.backend.addMember('b2', people[3], BandRole.member);

      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const OrganizationScreen(organizationId: 'o1'),
          ),
        ),
      );
      await shot(tester, '${lang}_12_organization');

      // Admins correct the name of a person of the organization (#1575).
      await tester.tap(find.byKey(Key('person-menu-${librarian.id}')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(lang == 'de' ? 'Name bearbeiten' : 'Edit name'),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_12a_person_name');
      await tester.tap(find.text(lang == 'de' ? 'Abbrechen' : 'Cancel'));
      await tester.pumpAndSettle();

      // *Invite* in the header of the people (#1568); the dialog of the
      // link says the person joins no band yet (issue #893).
      await tester.tap(find.byKey(const Key('invite-create')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_13_invite');

      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const BandScreen(bandId: 'b1')),
        ),
      );
      await shot(tester, '${lang}_14_band');
      // The band's link says the role it gives (issue #901).
      await tester.tap(find.byKey(const Key('invite-create')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_14a_invite_band_hint');

      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await shot(tester, '${lang}_15_settings');
      // The musician settings: instrument, voice, diagrams, beat.
      await tester.tap(find.text(lang == 'de' ? 'Musiker' : 'Musician'));
      await shot(tester, '${lang}_16_settings_musician');
      // On a wide screen the sections flow into two columns (#774).
      tester.view.physicalSize = const Size(1680, 900);
      await tester.tap(find.byKey(const Key('settings-category-general')));
      await shot(tester, '${lang}_18_settings_general');
      useTabletSize(tester);
      await tester.pumpAndSettle();
      // Song display styles (ADR-0033) with a preset of colours.
      await tester.tap(find.byKey(const Key('settings-category-songDisplay')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('song-display-preset-colorCoded')));
      await shot(tester, '${lang}_20_settings_song_display');
      // The editor: controls next to the preview (#478); tapping a section
      // in the preview selects its type and frames it (#1040).
      await tester.tap(find.byKey(const Key('song-display-customise')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey(('role-target', SectionRole.chorus))).first,
      );
      await shot(tester, '${lang}_21_song_display_editor');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      // Not every category fits on a landscape tablet.
      final live = find.byKey(const Key('settings-category-live'));
      await tester.ensureVisible(live);
      await tester.pumpAndSettle();
      await tester.tap(live);
      await shot(tester, '${lang}_19_settings_live');
      await app.dispose(tester);
    });
  }

  // Joining on a phone (#1103): paste the link or scan its QR code.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('join scan $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
        user: const AuthUser(
          id: 'ben',
          email: 'ben@example.test',
          name: 'Ben Frei',
        ),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const JoinScreen()),
        ),
      );
      await shot(tester, '${lang}_13b_join_scan');
      // The same on a landscape tablet: the picture of the welcome page
      // about joining on wide screens (ADR-0076, #1455).
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const JoinScreen()),
        ),
      );
      await shot(tester, '${lang}_13c_join_scan_tablet');
      await app.dispose(tester);
    });
  }

  // Managing the own account (issue #779): the account category with
  // name and password, and the password dialog.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('account $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
        user: const AuthUser(
          id: 'ann',
          email: 'ann@example.test',
          name: 'Ann Keller',
        ),
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.account);
      await shot(tester, '${lang}_35_account');
      await tester.tap(find.byKey(const Key('account-change-password')));
      await shot(tester, '${lang}_35b_change_password');
      await tester.tap(find.text(lang == 'de' ? 'Abbrechen' : 'Cancel'));
      await tester.pumpAndSettle();
      // Deleting the account (ADR-0052).
      await tester.ensureVisible(find.byKey(const Key('account-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-delete')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('delete-account-password')),
        'password-123',
      );
      await shot(tester, '${lang}_36_delete_account');
      await app.dispose(tester);
    });
  }

  // Several accounts on a shared device (ADR-0078, #1591): the account
  // switch on the overview, the accounts in the settings and the question
  // before an account is removed.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('account switch $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(
        id: 'ann',
        email: 'ann@example.test',
        name: 'Ann Keller',
      );
      const bob = AuthUser(
        id: 'bob',
        email: 'bob@example.test',
        name: 'Bob Meier',
      );
      final de = lang == 'de';
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
        user: bob,
      );
      app.backend
        ..addOrganization('o1', de ? 'Kirchgemeinde' : 'Parish', admin: ann)
        ..addBand(
          'b1',
          de ? 'Lobpreis' : 'Worship',
          admin: ann,
          organizationId: 'o1',
        )
        ..addBand(
          'b2',
          de ? 'Jugendband' : 'Youth band',
          admin: bob,
          organizationId: 'o1',
        )
        ..remembered.add(ann);
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      // Each person has loaded their bands once; Bob has a change that is
      // not sent yet.
      await syncNow(tester);
      await SongRepository(
        app.db,
        app.storage,
        libraryId: 'o1',
      ).createSong(source: '{title: Morning Light}');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      await container.read(authProvider.notifier).switchAccount('ann');
      await tester.pumpAndSettle();
      await syncNow(tester);

      await tester.tap(find.byKey(const Key('account-switcher')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_35i_account_switch');
      await tester.tap(find.byKey(const Key('account-switcher-manage')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('account-add')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_35j_accounts');
      await tester.tap(find.byKey(const Key('account-remove-bob')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_35k_remove_account');
      await app.dispose(tester);
    });
  }

  // The warning before plain http to a server that is not local (#1199).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('http server warning $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.account);
      await tester.tap(find.textContaining(defaultServerUrl));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'http://chords.example.com',
      );
      await tester.tap(find.text(lang == 'de' ? 'Speichern' : 'Save'));
      await shot(tester, '${lang}_35f_http_server_warning');
      await app.dispose(tester);
    });
  }

  // First name, last name and nickname (ADR-0062, #1039): signing up,
  // changing the name and how other people's names are shown.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('person names $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(
        id: 'ann',
        email: 'ann@example.test',
        name: 'Annie',
        firstName: 'Ann',
        lastName: 'Keller',
        nickname: 'Annie',
      );
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SignInScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(
          lang == 'de'
              ? 'Noch kein Konto? Konto erstellen'
              : 'No account yet? Create one',
        ),
      );
      await tester.pumpAndSettle();
      for (final (key, value) in [
        ('account-first-name', 'Ann'),
        ('account-last-name', 'Keller'),
        ('account-nickname', 'Annie'),
        ('account-email', 'ann@example.test'),
      ]) {
        await tester.enterText(find.byKey(Key(key)), value);
      }
      await shot(tester, '${lang}_35d_sign_up');

      app.backend.user = ann;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.account);
      await tester.tap(find.byKey(const Key('account-change-name')));
      await shot(tester, '${lang}_35c_change_name');
      await tester.tap(find.text(lang == 'de' ? 'Abbrechen' : 'Cancel'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.bands);
      await tester.tap(find.byKey(const Key('settings-name-format')));
      await shot(tester, '${lang}_35e_name_format');
      await app.dispose(tester);
    });
  }

  // Signing in while the server's rate limit refuses this address (#1324).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('too many attempts $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SignInScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('account-email')),
        'ann@example.test',
      );
      await tester.enterText(
        find.byKey(const Key('account-password')),
        'password-123',
      );
      app.backend.failWith = BackendErrorKind.rateLimited;
      await tester.tap(find.byKey(const Key('account-submit')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_35g_too_many_attempts');
      await app.dispose(tester);
    });
  }

  // Signing in when a proxy or firewall answers instead of the server, e.g.
  // Zscaler blocking a newly registered domain (#1335).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('foreign response $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SignInScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('account-email')),
        'ann@example.test',
      );
      await tester.enterText(
        find.byKey(const Key('account-password')),
        'password-123',
      );
      app.backend.failWith = BackendErrorKind.foreignResponse;
      await tester.tap(find.byKey(const Key('account-submit')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_35h_foreign_response');
      await app.dispose(tester);
    });
  }

  // The automatic backup of the local library (ADR-0054), its own
  // section of *Storage & info*: folder, the last backup, backups kept,
  // device name.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('auto backup $lang', (tester) async {
      useTabletSize(tester);
      final lastAt = DateTime(2026, 11, 22, 18, 30).toIso8601String();
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          AutoBackupController.enabledKey: true,
          AutoBackupController.locationKey: 'content://nextcloud/setDING',
          // The storage and the path of the folder (#889).
          AutoBackupController.folderNameKey: 'Documents/Band/setDING-Backup',
          AutoBackupController.folderPlaceKey: lang == 'de'
              ? 'Interner gemeinsamer Speicher'
              : 'Internal shared storage',
          AutoBackupController.deviceKey: lang == 'de'
              ? 'Tablet Probe'
              : 'Rehearsal tablet',
          AutoBackupController.keepKey: 7,
          AutoBackupController.lastAtKey: lastAt,
          // The automatic backup counts as the last backup.
          lastBackupKey: lastAt,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      await tester.scrollUntilVisible(
        find.byKey(const Key('auto-backup-device')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      // The section from its heading on.
      await tester.ensureVisible(
        find.text(lang == 'de' ? 'Automatische Sicherung' : 'Automatic backup'),
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_43_settings_auto_backup');
      await app.dispose(tester);
    });
  }

  // Connecting the app to an own server (self-hosting docs, ADR-0063):
  // the Server dialog under Account & sync with another address.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('self-hosted server $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.account);
      await tester.tap(find.byIcon(Icons.dns_outlined));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      expect(field, findsOneWidget);
      await tester.enterText(field, 'https://setding.example.org');
      await shot(tester, '${lang}_60_self_hosted_server');
      await app.dispose(tester);
    });
  }

  // In-app help (#993): the book icon next to the title of a category and
  // the user guide entry under Help & info.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings help $lang', (tester) async {
      // Upright, so the title with its help button and the entry at the
      // end of the category fit together.
      useTabletSize(tester, landscape: false);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      expect(find.byKey(const Key('settings-category-docs')), findsOneWidget);
      expect(find.byKey(const Key('settings-docs')), findsOneWidget);
      await shot(tester, '${lang}_51_settings_help');
      await app.dispose(tester);
    });
  }

  // Support setDING (ADR-0075), outside the stores only: the entry under
  // *Storage & info → Help* and the one-time hint at a start.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings support $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          whatsNewSeenKey: '0.15.0',
          'supportHint.firstStart': DateTime.now()
              .subtract(supportHintMinAge + const Duration(days: 1))
              .toIso8601String(),
          'supportHint.starts': supportHintMinStarts,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            extra: [
              clientVersionProvider.overrideWithValue('0.15.0'),
              supportLinkEnabledProvider.overrideWithValue(true),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('support-hint')), findsOneWidget);
      // The hint covers the navigation entry: switch the tab directly.
      ProviderScope.containerOf(tester.element(find.byType(SetdingApp)))
          .read(homeTabProvider.notifier)
          .select(HomeTab.settings);
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'about');
      final tile = find.byKey(const Key('settings-support'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('support-hint')), findsOneWidget);
      await shot(tester, '${lang}_64_settings_support');
      await app.dispose(tester);
    });
  }

  // The application menu entry of the Linux AppImage (#1006) under
  // *Storage & info → This device*.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings app menu entry $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SettingsScreen(),
            extra: [appMenuEntryProvider.overrideWithValue(_MenuEntry())],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      await tester.ensureVisible(find.byKey(const Key('app-menu-entry')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_52_settings_app_menu_entry');
      await app.dispose(tester);
    });
  }

  // The update hint of a Google Play install (ADR-0067) under *Storage &
  // info*: update in Google Play, not in Obtainium.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings update google play $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'updateCheck.latest': '0.24.0',
          'updateCheck.notified': '0.24.0',
          'updateCheck.checkedAt': DateTime.now().millisecondsSinceEpoch,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SettingsScreen(),
            extra: [
              clientVersionProvider.overrideWithValue('0.23.1'),
              updateCheckEnabledProvider.overrideWithValue(true),
              installedFromGooglePlayProvider.overrideWithValue(true),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      final tile = find.byKey(const Key('update-available'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: tile, matching: find.textContaining('Google Play')),
        findsOneWidget,
      );
      await shot(tester, '${lang}_62_settings_update_google_play');
      await app.dispose(tester);
    });
  }

  // The update hint of an app that installs the new version itself, here
  // the macOS app (ADR-0072, #1349); the same on Windows and Linux.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings update install $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'updateCheck.latest': '0.25.0',
          'updateCheck.notified': '0.25.0',
          'updateCheck.checkedAt': DateTime.now().millisecondsSinceEpoch,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SettingsScreen(),
            extra: [
              clientVersionProvider.overrideWithValue('0.24.0'),
              updateCheckEnabledProvider.overrideWithValue(true),
              selfUpdateKindProvider.overrideWithValue(SelfUpdateKind.macos),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      final tile = find.byKey(const Key('update-available'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: tile,
          matching: find.text(lang == 'de' ? 'Installieren' : 'Install'),
        ),
        findsOneWidget,
      );
      await shot(tester, '${lang}_62b_settings_update_install');
      await app.dispose(tester);
    });
  }

  // Checking for an update by hand (#1354) under *Storage & info*: the
  // answer when setDING is up to date.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings check update $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'updateCheck.checkedAt': DateTime.now().millisecondsSinceEpoch,
        },
      );
      app.backend.config = const ServerConfig(latestClientVersion: '0.25.0');
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SettingsScreen(),
            extra: [
              clientVersionProvider.overrideWithValue('0.25.0'),
              updateCheckEnabledProvider.overrideWithValue(true),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      final tile = find.byKey(const Key('check-update'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('check-update-result')), findsOneWidget);
      await shot(tester, '${lang}_62c_settings_check_update');
      await app.dispose(tester);
    });
  }

  // Pre-releases by choice on Windows and Linux (#2156): the switch and the
  // pre-release it found.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings beta versions $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'updateCheck.prereleases': true,
          'updateCheck.latest': '0.24.0',
          'updateCheck.newestRelease': '0.25.0-beta.1',
          'updateCheck.notified': '0.25.0-beta.1',
          'updateCheck.checkedAt': DateTime.now().millisecondsSinceEpoch,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SettingsScreen(),
            extra: [
              clientVersionProvider.overrideWithValue('0.24.0'),
              updateCheckEnabledProvider.overrideWithValue(true),
              prereleaseUpdatesSupportedProvider.overrideWithValue(true),
              selfUpdateKindProvider.overrideWithValue(SelfUpdateKind.appImage),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      final tile = find.byKey(const Key('settings-prerelease-updates'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('update-available')), findsOneWidget);
      await shot(tester, '${lang}_62e_settings_beta_versions');
      await app.dispose(tester);
    });
  }

  // The server is older than the app (#1947), e.g. a pre-release from
  // Google Play on the production server (ADR-0069): the entry under
  // *Storage & info*.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings older server $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          // The one-time hint was shown already.
          'olderServer.notified': '0.24.2/0.25.0-beta.1',
        },
        user: ann,
      );
      app.backend.config = const ServerConfig(serverVersion: '0.24.2');
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: const SettingsScreen(),
            extra: [clientVersionProvider.overrideWithValue('0.25.0-beta.1')],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      final tile = find.byKey(const Key('older-server'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(tile, findsOneWidget);
      await shot(tester, '${lang}_62d_settings_older_server');
      await app.dispose(tester);
    });
  }

  // Restoring by replacing the local library (ADR-0054): the choice in the
  // import of a backup of the local library and the preview with the
  // safety backup.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('replace local library $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          AutoBackupController.enabledKey: true,
          AutoBackupController.locationKey: 'content://nextcloud/setDING',
          AutoBackupController.folderNameKey: 'Nextcloud › setDING',
        },
      );
      final zip = (await tester.runAsync(() async {
        final titles = lang == 'de'
            ? ['Hallelujah', 'Rocky Road', 'Sternennacht']
            : ['Hallelujah', 'Rocky Road', 'Starry Night'];
        final ids = [
          for (final t in titles)
            await app.songs.createSong(source: '{title: $t}'),
        ];
        final set = await app.sets.createSet(
          name: lang == 'de' ? 'Sommerfest' : 'Summer party',
        );
        await app.sets.addSongs(set, ids);
        final zip = await BackupService(app.db, app.storage).export(
          localBandId,
          libraryName: lang == 'de' ? 'Auf diesem Gerät' : 'On this device',
          device: lang == 'de' ? 'Tablet Probe' : 'Rehearsal tablet',
          now: DateTime(2026, 11, 20, 21, 15),
        );
        await app.songs.createSong(source: '{title: Demo}');
        return zip;
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => importBackup(context, zip),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      for (var i = 0; i < 100; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        if (find
            .byKey(const Key('backup-mode-replace'))
            .evaluate()
            .isNotEmpty) {
          break;
        }
      }
      await tester.tap(find.byKey(const Key('backup-mode-replace')));
      await shot(tester, '${lang}_44_backup_replace_choice');
      await tester.tap(find.byKey(const Key('backup-import-start')));
      for (var i = 0; i < 100; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        if (find.byKey(const Key('backup-replace')).evaluate().isNotEmpty) {
          break;
        }
      }
      await shot(tester, '${lang}_44b_backup_replace');
      await app.dispose(tester);
    });
  }
  // Hiding the local library (ADR-0054): the setting in *Storage & backup*
  // and the hint after switching it off.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('hide local library $lang', (tester) async {
      useTabletSize(tester);
      const ann = AuthUser(
        id: 'ann',
        email: 'ann@example.test',
        name: 'Ann Keller',
      );
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          // Nothing runs on the settings screen alone.
          AutoBackupController.enabledKey: true,
          AutoBackupController.locationKey: 'content://nextcloud/setDING',
          AutoBackupController.folderNameKey: 'Nextcloud › setDING',
        },
        user: ann,
      );
      app.backend.addBand('b1', 'Rock Band', admin: ann);
      await tester.runAsync(() async {
        for (final t in ['Hallelujah', 'Rocky Road', 'Demo']) {
          await app.songs.createSong(source: '{title: $t}');
        }
        await app.sets.createSet(name: lang == 'de' ? 'Probe' : 'Rehearsal');
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.about);
      final tile = find.byKey(const Key('settings-show-local-library'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await shot(tester, '${lang}_45_hide_local_library');
      await app.dispose(tester);
    });
  }

  // The subdivisions of the beat display (#1743), below the beat display
  // in the beat and click settings of a drummer.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings beat subdivision $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'beatSubdivision': 'asClick',
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-musician')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-beat-subdivision'));
      await tester.scrollUntilVisible(tile, 200);
      // The beat display above it in view, for context.
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 200));
      await shot(tester, '${lang}_19d_settings_beat_subdivision');
      await app.dispose(tester);
    });
  }

  // The subdivisions of the click (#1966): the choices of the open menu
  // with the standard.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings click subdivision $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-musician')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-click-subdivision'));
      await tester.scrollUntilVisible(tile, 200);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await shot(tester, '${lang}_19f_settings_click_subdivision');
      await app.dispose(tester);
    });
  }

  // The sound of the click with the button that plays a sample (#2074) and its
  // pitch (#2185).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings click sound $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'pitchClick': 3,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-musician')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-click-sound'));
      await tester.scrollUntilVisible(tile, 200);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_19g_settings_click_sound');
      await app.dispose(tester);
    });
  }

  // Space starts the beat instead of turning (#969), switched on, in the
  // controls of the live settings of a drummer.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings space beat $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'spaceStartsBeat': true,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-live')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-space-starts-beat'));
      await tester.scrollUntilVisible(tile, 200);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_19c_settings_space_beat');
      await app.dispose(tester);
    });
  }

  // The click volume above 100 % (#1789), in the device settings of live
  // mode of a drummer.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings click volume $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'drums',
          'clickVolume': 1.5,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-live')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-click-volume'));
      await tester.scrollUntilVisible(tile, 200);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_19e_settings_click_volume');
      await app.dispose(tester);
    });
  }

  // The language drop-down of the general settings, open (#983).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings language $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-general')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-language')));
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_18b_settings_language');
      await app.dispose(tester);
    });
  }

  // The first day of the week of the calendars (#1837), set to the day the
  // language does not start with.
  for (final (lang, dark, day) in [
    ('de', false, 'sunday'),
    ('en', true, 'monday'),
  ]) {
    screenshotTest('settings first day of week $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'firstDayOfWeek': day,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-general')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings-first-day-of-week')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_18c_settings_first_day_of_week');
      await app.dispose(tester);
    });
  }

  // The font size of the editor (#1891).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings editor $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'editorFontSize': 20.0,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-general')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings-editor-typing-aids')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_18d_settings_editor');
      await app.dispose(tester);
    });
  }

  // The paired page turner in the live settings (ADR-0057, #913), connected.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings page turner $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const pedal = InputDeviceInfo(
        name: 'AirTurn DUO',
        vendorId: 0x1234,
        productId: 0x5678,
      );
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          PairedPageTurnerNotifier.nameKey: pedal.name,
          PairedPageTurnerNotifier.vendorKey: pedal.vendorId,
          PairedPageTurnerNotifier.productKey: pedal.productId,
        },
      );
      app.inputDevices.connected.add(pedal);
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-live')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-page-turner'));
      await tester.scrollUntilVisible(tile, 200);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings-page-turner-paired')), findsOne);
      await shot(tester, '${lang}_19b_settings_page_turner');
      await app.dispose(tester);
    });
  }

  // An instrument entered as voice or role gets a hint (#939).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings voice hint $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'instrument': 'guitar',
          'userName': 'bass',
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-musician')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-voice'));
      await tester.scrollUntilVisible(tile, 200);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_16a_settings_voice_hint');
      await app.dispose(tester);
    });
  }

  // A chorus written out again shown only once (#955): the switch in the
  // display settings.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings chorus once $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'repeatedChorusOnce': true,
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-display')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-repeated-chorus-once'));
      await tester.scrollUntilVisible(tile, 200);
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_17b_settings_chorus_once');
      await app.dispose(tester);
    });
  }

  // The default of the device for the chords in verses and stacked
  // choruses (#1493), in the settings of the screen.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings verse chords $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'verseChords': 'first',
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      final live = find.byKey(const Key('settings-category-live'));
      await tester.ensureVisible(live);
      await tester.pumpAndSettle();
      await tester.tap(live);
      await tester.pumpAndSettle();
      // The choice at the top, the switch for the choruses below it.
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings-verse-chords')),
        200,
      );
      await tester.pumpAndSettle();
      await shot(tester, '${lang}_19b_settings_verse_chords');
      await app.dispose(tester);
    });
  }

  // The spelling of Roman numerals (ADR-0059) in the display settings.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings numeral spelling $lang', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(
        prefs: {
          'language': lang,
          'themeMode': dark ? 'dark' : 'light',
          'chordView': 'numerals',
          'numeralSpelling': 'chordSymbol',
          'chordStyle': 'standard',
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(key: UniqueKey(), child: app.build()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-category-display')));
      await tester.pumpAndSettle();
      // The chord view above the spelling, so both are in the picture.
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings-chord-view')),
        200,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('settings-numeral-spelling')).hitTestable(),
        findsOneWidget,
      );
      await shot(tester, '${lang}_17c_settings_numeral_spelling');
      await app.dispose(tester);
    });
  }

  // The search finds an option in any category (#1462).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('settings search $lang', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': lang, 'themeMode': dark ? 'dark' : 'light'},
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: UniqueKey(),
          child: app.build(home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('settings-search')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        lang == 'de' ? 'schrift' : 'font',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          Key(
            'settings-search-option-live-'
            '${lang == 'de' ? 'Schriftgrösse' : 'Font size'}',
          ),
        ),
        findsOneWidget,
      );
      await shot(tester, '${lang}_17d_settings_search');
      await app.dispose(tester);
    });
  }
}

/// An AppImage not yet in the application menu (#1006).
class _MenuEntry implements AppMenuEntry {
  @override
  Future<AppMenuEntryState> state() async => AppMenuEntryState.missing;

  @override
  Future<void> install() async {}

  @override
  Future<void> remove() async {}

  @override
  Future<bool> repairIfMoved() async => false;
}
