import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/database.dart' show localBandId;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/bands/bands_screen.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_providers.dart';
import 'package:setding/ui/live/live_play_button.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/sets/sets_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:setding/ui/widgets/section_header.dart';

import 'sync_ui_test.dart' show syncNow;
import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

void main() {
  Future<TestApp> start(
    WidgetTester tester, {
    AuthUser? user,
    void Function(TestApp app)? server,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: user);
    server?.call(app);
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    return app;
  }

  Future<void> openSongs(WidgetTester tester) async {
    await tester.tap(find.text('Songs').first);
    await tester.pumpAndSettle();
  }

  Future<void> switchTo(WidgetTester tester, String band) async {
    await tester.tap(find.byKey(const Key('band-switcher')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(band).last);
    await tester.pumpAndSettle();
  }

  Future<void> switchLibrary(WidgetTester tester, String library) async {
    await tester.tap(find.byKey(const Key('library-switcher')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(library).last);
    await tester.pumpAndSettle();
  }

  testWidgets('signed out, the app looks like the single-device MVP', (
    tester,
  ) async {
    final app = await start(tester);
    await openSongs(tester);
    expect(find.byKey(const Key('library-switcher')), findsNothing);
    expect(find.text('New song'), findsOneWidget);
    await app.dispose(tester);
  });

  Future<void> openSets(WidgetTester tester) async {
    await tester.tap(find.text('Sets').first);
    await tester.pumpAndSettle();
  }

  testWidgets('the songs tab switches libraries, and the band follows (#856)', (
    tester,
  ) async {
    final app = await start(
      tester,
      user: _ann,
      server: (app) {
        app.backend.addOrganization('o1', 'School', admin: _ann);
        app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
        app.backend.addBand('b2', 'Jazz', admin: _ann, organizationId: 'o1');
      },
    );
    await app.songs.createSong(source: '{title: Local song}');
    await openSongs(tester);
    expect(find.text('Local song'), findsOneWidget);
    expect(find.byKey(const Key('band-switcher')), findsNothing);

    // One entry per organization, no bands.
    await tester.tap(find.byKey(const Key('library-switcher')));
    await tester.pumpAndSettle();
    expect(find.text('School'), findsOneWidget);
    expect(find.text('Rock'), findsNothing);
    expect(find.text('Jazz'), findsNothing);
    await tester.tap(find.text('School').last);
    await tester.pumpAndSettle();
    expect(find.text('Local song'), findsNothing);
    expect(app.prefs.getString('currentLibraryId'), 'o1');
    // The sets tab shows the first band of that organization.
    expect(app.prefs.getString('currentBandId'), 'b2');
    await openSets(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('band-switcher')),
        matching: find.text('Jazz'),
      ),
      findsOneWidget,
    );

    await openSongs(tester);
    await switchLibrary(tester, 'On this device');
    expect(find.text('Local song'), findsOneWidget);
    expect(app.prefs.getString('currentBandId'), localBandId);
    await app.dispose(tester);
  });

  testWidgets('the band and the song library are chosen together (#856)', (
    tester,
  ) async {
    final app = await start(
      tester,
      user: _ann,
      server: (app) {
        app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
        app.backend.addBand('b2', 'Jazz', admin: _ann, organizationId: 'o1');
      },
    );
    await app.songs.createSong(source: '{title: Local song}');
    await TestApp.songsIn(app, 'o1').createSong(source: '{title: Org song}');

    // Choosing a band shows its organization's songs.
    await switchTo(tester, 'Rock');
    await openSongs(tester);
    expect(find.text('Org song'), findsOneWidget);
    expect(app.prefs.getString('currentLibraryId'), 'o1');

    // Choosing the local library chooses the local band ...
    await switchLibrary(tester, 'On this device');
    expect(find.text('Local song'), findsOneWidget);
    expect(find.text('Org song'), findsNothing);
    expect(app.prefs.getString('currentBandId'), localBandId);

    // ... and the organization again its band last chosen there.
    await tester.tap(find.byKey(const Key('library-switcher')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.domain).last);
    await tester.pumpAndSettle();
    expect(find.text('Org song'), findsOneWidget);
    expect(app.prefs.getString('currentBandId'), 'b1');

    // Choosing the local band on the sets tab shows the local songs.
    await openSets(tester);
    await switchTo(tester, 'On this device');
    await openSongs(tester);
    expect(find.text('Local song'), findsOneWidget);
    expect(app.prefs.getString('currentLibraryId'), localBandId);

    // Sets pick their songs from the band's library.
    await openSets(tester);
    await switchTo(tester, 'Jazz');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SetsScreen)),
    );
    final picker = container.listen(
      bandSongsProvider((query: '', tags: const {})),
      (_, _) {},
    );
    await tester.runAsync(
      () =>
          container.read(bandSongsProvider((query: '', tags: const {})).future),
    );
    expect(picker.read().value!.map((s) => s.title), ['Org song']);
    picker.close();
    await app.dispose(tester);
  });

  testWidgets('the band switcher groups bands by organization (#864)', (
    tester,
  ) async {
    final app = await start(
      tester,
      user: _ann,
      server: (app) {
        app.backend.addOrganization('o1', 'School', admin: _ann);
        app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
        app.backend.addBand('b2', 'Jazz', admin: _ann, organizationId: 'o1');
        app.backend.addOrganization('o2', 'Church', admin: _ann);
        app.backend.addBand('b3', 'Choir', admin: _ann, organizationId: 'o2');
      },
    );
    await switchTo(tester, 'Rock');
    await tester.tap(find.byKey(const Key('band-switcher')).first);
    await tester.pumpAndSettle();

    // Each organization is a header with the organization icon.
    for (final org in ['School', 'Church']) {
      final header = find.ancestor(
        of: find.text(org),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: header.first, matching: find.byIcon(Icons.domain)),
        findsOneWidget,
      );
    }
    // The chosen band keeps its icon and carries the check at the end.
    final rock = find.ancestor(
      of: find.text('Rock').last,
      matching: find.byType(ListTile),
    );
    final tile = tester.widget<ListTile>(rock);
    expect(tile.selected, isTrue);
    expect(
      find.descendant(of: rock, matching: find.byIcon(Icons.groups)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: rock, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
    // The role is the second line of the row (#1664).
    expect(tile.subtitle, isA<Text>());
    expect((tile.subtitle! as Text).data, 'Leader');
    expect(find.byType(PopupMenuDivider), findsNWidgets(3));
    await app.dispose(tester);
  });

  testWidgets('a long band name keeps its width in the band switcher (#1664)', (
    tester,
  ) async {
    const long = 'N3S (Niu 3rd Sandei) Lobpreis-Team Abendgottesdienst';
    final app = await start(
      tester,
      user: _ann,
      server: (app) {
        app.backend.addOrganization('o1', 'Church', admin: _ann);
        app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
        app.backend.addBand('b2', long, admin: _bob, organizationId: 'o1');
      },
    );
    await switchTo(tester, 'Rock');
    await tester.tap(find.byKey(const Key('band-switcher')).first);
    await tester.pumpAndSettle();

    // The name used to share its row with the role and wrapped letter by
    // letter; now it spans the row and takes at most two lines.
    final name = find.text(long).last;
    final row = tester.getSize(
      find.ancestor(of: name, matching: find.byType(ListTile)),
    );
    expect(tester.getSize(name).width, greaterThan(row.width * 0.6));
    final text = tester.widget<Text>(name);
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.text('Organization admin'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('an organization without own bands is a song library', (
    tester,
  ) async {
    final app = await start(
      tester,
      user: _ann,
      server: (app) {
        app.backend.addOrganization('o2', 'Choir', admin: _bob);
        app.backend.addOrgMember('o2', _ann, OrgRole.member);
      },
    );
    await app.sets.createSet(name: 'Local set');
    await TestApp.songsIn(app, 'o2').createSong(source: '{title: Hymn}');
    await openSongs(tester);
    await switchLibrary(tester, 'Choir');
    expect(find.text('Hymn'), findsOneWidget);
    // Plain organization members may not edit songs.
    expect(find.text('New song'), findsNothing);

    // The sets tab has no band of that organization, so it shows a hint
    // instead of the sets of the band chosen before (#856).
    await openSets(tester);
    expect(find.byKey(const Key('no-band-hint')), findsOneWidget);
    expect(find.text('Local set'), findsNothing);
    expect(find.text('New set'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('band-switcher')),
        matching: find.text('No band'),
      ),
      findsOneWidget,
    );

    // Choosing a band leaves the hint and its library follows.
    await switchTo(tester, 'On this device');
    expect(find.byKey(const Key('no-band-hint')), findsNothing);
    expect(find.text('Local set'), findsWidgets);
    await openSongs(tester);
    expect(find.text('Hymn'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('members without edit rights only read songs and sets', (
    tester,
  ) async {
    final app = await start(
      tester,
      user: _bob,
      server: (app) {
        app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
        app.backend.addMember('b1', _bob, BandRole.member);
      },
    );
    await app.prefs.setString('currentBandId', 'b1');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    // Sets: no "New set".
    expect(find.text('New set'), findsNothing);
    await openSongs(tester);
    expect(find.text('New song'), findsNothing);
    expect(find.byTooltip('Import files'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('copies selected songs into an organization library', (
    tester,
  ) async {
    final app = await start(
      tester,
      user: _ann,
      server: (app) =>
          app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1'),
    );
    app.backend.organizations['o1'] = 'School';
    await app.songs.createSong(source: '{title: Alpha}');
    await app.songs.createSong(source: '{title: Beta}');
    await openSongs(tester);

    await tester.longPress(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    await tester.tap(find.byKey(const Key('songs-copy-to-library')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rock').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('2 songs copied'), findsOneWidget);

    await switchLibrary(tester, 'Rock');
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('song copying names song libraries, not bands (#1378)', (
    tester,
  ) async {
    // Signed out, only the local library exists: no other target.
    final app = await start(tester);
    await app.songs.createSong(source: '{title: Alpha}');
    await openSongs(tester);
    await tester.longPress(find.text('Alpha'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Copy to song library'), findsOneWidget);
    expect(find.byTooltip('Copy to band'), findsNothing);
    await tester.tap(find.byKey(const Key('songs-copy-to-library')));
    await tester.pumpAndSettle();
    expect(
      find.text('There is no other song library you may copy to.'),
      findsOneWidget,
    );
    await app.dispose(tester);
  });

  testWidgets('deletes selected songs after confirming, and undo', (
    tester,
  ) async {
    final app = await start(tester);
    await app.songs.createSong(source: '{title: Alpha}');
    await app.songs.createSong(source: '{title: Beta}');
    await app.songs.createSong(source: '{title: Gamma}');
    await openSongs(tester);

    await tester.longPress(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-delete-selected')));
    await tester.pumpAndSettle();
    expect(find.text('Delete 2 songs?'), findsOneWidget);
    // Cancelling keeps the songs and the selection.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.byKey(const Key('songs-delete-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('2 songs deleted'), findsOneWidget);
    expect(find.text('2 selected'), findsNothing);
    expect(find.text('Alpha'), findsNothing);
    expect(find.text('Beta'), findsNothing);
    expect(find.text('Gamma'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('leaders cannot delete selected songs of the organization', (
    tester,
  ) async {
    final app = await start(
      tester,
      user: _bob,
      server: (app) {
        app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
        app.backend.addMember('b1', _bob, BandRole.admin);
      },
    );
    await TestApp.songsIn(
      app,
      'o1',
      userId: 'bob',
    ).createSong(source: '{title: Shared}');
    await openSongs(tester);
    await switchLibrary(tester, 'Rock');

    await tester.longPress(find.text('Shared'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.byKey(const Key('songs-copy-to-library')), findsOneWidget);
    expect(find.byKey(const Key('songs-delete-selected')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('creating a band selects it and creates an organization', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'You are not in a band yet. Create a band for your songs and sets.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('band-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('band-new-name')), 'Rockers');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(app.backend.bands.values.single.name, 'Rockers');
    expect(app.backend.organizations.values.single, 'Rockers');
    expect(find.text('Rockers'), findsNWidgets(2)); // organization and band
    final bandId = app.backend.bands.keys.single;
    expect(app.prefs.getString('currentBandId'), bandId);
    await app.dispose(tester);
  });

  testWidgets('invite-only server: bands only in own organizations', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.config = const ServerConfig(
      registration: RegistrationMode.inviteOnly,
    );
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    // No organization to administer: no new band (ADR-0024).
    expect(find.byKey(const Key('band-new')), findsNothing);
    await app.dispose(tester);

    final admin = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    admin.backend.config = const ServerConfig(
      registration: RegistrationMode.inviteOnly,
    );
    admin.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    await tester.pumpWidget(admin.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('band-new')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('band-new-org')));
    await tester.pumpAndSettle();
    expect(find.text('New organization'), findsNothing);
    await admin.dispose(tester);
  });

  testWidgets('unknown registration mode: no new organization (#829)', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.config = ServerConfig.unknown;
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    // Not known to be open: no organization to administer, no new band.
    expect(find.byKey(const Key('band-new')), findsNothing);
    await app.dispose(tester);

    final admin = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    admin.backend.config = ServerConfig.unknown;
    admin.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    await tester.pumpWidget(admin.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('band-new')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('band-new-org')));
    await tester.pumpAndSettle();
    expect(find.text('New organization'), findsNothing);
    await admin.dispose(tester);
  });

  testWidgets('band admins add people of the organization to the band', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.addOrgMember('o1', _bob, OrgRole.member);
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();

    // The organization (same name, created with the band) comes first.
    await tester.tap(find.text('Rock').last);
    await tester.pumpAndSettle();
    expect(find.text('Ann (you)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('band-add-member')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bob'));
    await tester.pumpAndSettle();

    expect(find.text('Bob'), findsOneWidget);
    expect(
      app.backend.members.where((m) => m.scopeId == 'b1').map((m) => m.user.id),
      unorderedEquals(['ann', 'bob']),
    );
    await app.dispose(tester);
  });

  testWidgets('organization admins create bands on the organization screen', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.addOrganization('o1', 'School', admin: _ann);
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('School'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('org-band-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' Jazz ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final jazz = app.backend.bands.values.singleWhere((b) => b.name == 'Jazz');
    expect(jazz.organizationId, 'o1');
    // The new band opens, with Ann as its first admin.
    expect(find.text('Ann (you)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Jazz'), findsOneWidget);
    await app.dispose(tester);
  });

  group('closing organizations (ADR-0044)', () {
    Future<TestApp> openOrg(WidgetTester tester, AuthUser user) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: user);
      app.backend.addOrganization('o1', 'School', admin: _ann);
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, BandRole.member);
      await tester.pumpWidget(app.build(home: const BandsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('School'));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('admins close it after typing its name, and undo', (
      tester,
    ) async {
      final app = await openOrg(tester, _ann);
      await tester.scrollUntilVisible(
        find.byKey(const Key('org-close')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('danger-zone')),
          matching: find.byKey(const Key('org-close')),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('org-close')));
      await tester.pumpAndSettle();

      expect(find.text('1 band · no songs · 2 people'), findsOneWidget);
      expect(find.byKey(const Key('org-close-backup')), findsOneWidget);
      FilledButton button() => tester.widget<FilledButton>(
        find.byKey(const Key('org-close-confirm')),
      );
      expect(button().onPressed, isNull);
      await tester.enterText(find.byKey(const Key('org-close-name')), 'School');
      await tester.pump();
      await tester.tap(find.byKey(const Key('org-close-confirm')));
      await tester.pumpAndSettle();

      expect(app.backend.closedOrganizations.keys, ['o1']);
      expect(find.text('School closed'), findsOneWidget);
      expect(find.byKey(const Key('org-o1')), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(app.backend.closedOrganizations, isEmpty);
      expect(find.byKey(const Key('org-o1')), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('admins restore closed organizations', (tester) async {
      final app = await openOrg(tester, _ann);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await app.backend.closeOrganization('o1');
      await tester.tap(find.byKey(const Key('orgs-closed')));
      await tester.pumpAndSettle();
      expect(find.text('School'), findsOneWidget);
      expect(find.textContaining('by Ann'), findsOneWidget);
      expect(find.textContaining('30 days left'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('closed-org-restore-o1')));
      await tester.pumpAndSettle();
      expect(app.backend.closedOrganizations, isEmpty);
      expect(find.text('"School" restored'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('members neither close nor restore it', (tester) async {
      final app = await openOrg(tester, _bob);
      expect(find.byKey(const Key('org-close')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      app.backend.user = _ann;
      await app.backend.closeOrganization('o1');
      app.backend.user = _bob;
      await tester.tap(find.byKey(const Key('orgs-closed')));
      await tester.pumpAndSettle();
      expect(find.text('School'), findsOneWidget);
      expect(find.byKey(const ValueKey('closed-org-restore-o1')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('members learn that their organization was closed', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _bob);
      app.backend.addOrganization('o1', 'School', admin: _ann);
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, BandRole.member);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      await syncNow(tester);
      await tester.pumpAndSettle();

      app.backend.user = _ann;
      await app.backend.closeOrganization('o1');
      app.backend.user = _bob;
      await syncNow(tester);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'School was closed by Ann. Its admins can restore it for 30 days.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('no longer available'), findsNothing);
      await app.dispose(tester);
    });
  });

  group('deleting bands (ADR-0044)', () {
    Future<TestApp> openBand(WidgetTester tester, AuthUser user) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: user);
      app.backend.addOrganization('o1', 'School', admin: _ann);
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addBand('b2', 'Jazz', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, BandRole.admin);
      await tester.pumpWidget(app.build(home: const BandsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('School'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rock').last);
      await tester.pumpAndSettle();
      return app;
    }

    // #1465: leaving was a full-width button above the danger zone, and
    // adding and inviting people looked alike.
    testWidgets('leaving and deleting are in the danger zone', (tester) async {
      final app = await openBand(tester, _ann);
      for (final key in ['band-leave', 'band-delete']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        expect(
          find.descendant(
            of: find.byKey(const Key('danger-zone')),
            matching: find.byKey(Key(key)),
          ),
          findsOneWidget,
          reason: key,
        );
      }
      // Adding someone of the organization says so, apart from the link.
      expect(
        find.descendant(
          of: find.byKey(const Key('band-add-member')),
          matching: find.byTooltip(
            'Someone who is already in the organization joins this band.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('band-add-member')),
          matching: find.byIcon(Icons.group_add_outlined),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('invite-create')),
          matching: find.byIcon(Icons.add_link),
        ),
        findsOneWidget,
      );
      await app.dispose(tester);
    });

    testWidgets('a member leaves the organization from its danger zone', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _bob);
      app.backend.addOrganization('o1', 'School', admin: _ann);
      app.backend.addOrgMember('o1', _bob, OrgRole.member);
      await tester.pumpWidget(app.build(home: const BandsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('School'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('org-leave')));
      expect(
        find.descendant(
          of: find.byKey(const Key('danger-zone')),
          matching: find.byKey(const Key('org-leave')),
        ),
        findsOneWidget,
      );
      await app.dispose(tester);
    });

    testWidgets('organization admins delete a band after typing its name', (
      tester,
    ) async {
      final app = await openBand(tester, _ann);
      await tester.ensureVisible(find.byKey(const Key('band-delete')));
      expect(
        find.descendant(
          of: find.byKey(const Key('danger-zone')),
          matching: find.byKey(const Key('band-delete')),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('band-delete')));
      await tester.pumpAndSettle();

      expect(
        find.text('no sets · 2 members · no open invitations'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('band-delete-last')), findsNothing);
      FilledButton button() => tester.widget<FilledButton>(
        find.byKey(const Key('band-delete-confirm')),
      );
      expect(button().onPressed, isNull);
      await tester.enterText(find.byKey(const Key('band-delete-name')), 'Roc');
      await tester.pump();
      expect(button().onPressed, isNull);
      await tester.enterText(find.byKey(const Key('band-delete-name')), 'Rock');
      await tester.pump();
      await tester.tap(find.byKey(const Key('band-delete-confirm')));
      await tester.pumpAndSettle();

      expect(app.backend.bands['b1']!.deletedAt, isNotNull);
      // Back on the organization, without the band; "Undo" restores it.
      expect(find.text('Rock deleted'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Rock'), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(app.backend.bands['b1']!.deletedAt, isNull);
      expect(find.widgetWithText(ListTile, 'Rock'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('organization admins restore bands from the trash', (
      tester,
    ) async {
      final app = await openBand(tester, _ann);
      await tester.pageBack();
      await tester.pumpAndSettle();
      app.backend.bands['b1']!.deletedAt = DateTime.now().toUtc();
      await tester.tap(find.byKey(const Key('org-deleted-bands')));
      await tester.pumpAndSettle();
      expect(find.text('Rock'), findsOneWidget);
      expect(find.textContaining('30 days left'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('trash-band-restore-b1')));
      await tester.pumpAndSettle();
      expect(app.backend.bands['b1']!.deletedAt, isNull);
      expect(find.text('"Rock" restored'), findsOneWidget);
      expect(find.byKey(const ValueKey('trash-band-b1')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('the last band of an organization says so', (tester) async {
      final app = await openBand(tester, _ann);
      app.backend.bands['b2']!.deletedAt = DateTime.now().toUtc();
      await app.backend.fetchOrganizations();
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Reopening refreshes the bands from the "server".
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('School'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rock').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('band-delete')));
      await tester.tap(find.byKey(const Key('band-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('band-delete-last')), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('members learn that their band is gone', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _bob);
      app.backend.addOrganization('o1', 'School', admin: _ann);
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, BandRole.member);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      await syncNow(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('no longer available'), findsNothing);

      app.backend.bands['b1']!.deletedAt = DateTime.now().toUtc();
      await syncNow(tester);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Rock is no longer available to you: the band was deleted '
          'or you are no longer a member.',
        ),
        findsOneWidget,
      );
      await app.dispose(tester);
    });

    testWidgets('band leaders see no delete button', (tester) async {
      final app = await openBand(tester, _bob);
      expect(find.byKey(const Key('band-delete')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('org-deleted-bands')), findsNothing);
      await app.dispose(tester);
    });
  });

  testWidgets('organization members cannot create bands there', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _bob);
    app.backend.addOrganization('o1', 'School', admin: _ann);
    app.backend.addOrgMember('o1', _bob, OrgRole.member);
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('School'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('org-band-new')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('opening an organization or a band shows who joined meanwhile', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.addOrganization('o1', 'School', admin: _ann);
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();

    // Bob joins with an invitation while Ann's app shows the band list;
    // no sync runs (widget tests sync only explicitly).
    app.backend.addOrgMember('o1', _bob, OrgRole.member);
    app.backend.addMember('b1', _bob, BandRole.member);

    await tester.tap(find.text('School'));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsOneWidget);
    await tester.tap(find.text('Rock'));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('pulling down on an organization reloads its people', (
    tester,
  ) async {
    const cara = AuthUser(id: 'cara', email: 'cara@example.test', name: 'Cara');
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.addOrganization('o1', 'School', admin: _ann);
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('School'));
    await tester.pumpAndSettle();
    expect(find.text('Cara'), findsNothing);

    app.backend.addOrgMember('o1', cara, OrgRole.member);
    await tester.fling(find.text('Ann (you)'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Cara'), findsOneWidget);
    await app.dispose(tester);
  });

  group('roles of ADR-0023', () {
    const cara = AuthUser(id: 'cara', email: 'cara@example.test', name: 'Cara');

    testWidgets('leaders give band roles and invite into their band', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _bob);
      // Cara administers the organization; Bob leads its band.
      app.backend.addOrganization('o1', 'School', admin: cara);
      app.backend.addBand('b1', 'Rock', admin: _bob, organizationId: 'o1');
      final ann = app.backend.addMember('b1', _ann, BandRole.member);
      await tester.pumpWidget(app.build(home: const BandsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('School'), findsOneWidget);
      expect(find.text('Member'), findsOneWidget); // Bob in the organization
      await tester.tap(find.text('Rock'));
      await tester.pumpAndSettle();
      expect(find.text('Leader'), findsOneWidget);

      await tester.tap(find.byKey(Key('member-menu-${ann.id}')));
      await tester.pumpAndSettle();
      expect(find.text('Make leader'), findsOneWidget);
      await tester.tap(find.text('Make set planner'));
      await tester.pumpAndSettle();
      expect(ann.role, BandRole.planner);
      expect(find.text('Set planner'), findsOneWidget);

      await tester.tap(find.byKey(const Key('invite-create')));
      await tester.pumpAndSettle();
      expect(app.backend.invites.single.bandId, 'b1');
      // The hint says the role a band link gives (issue #901).
      expect(
        tester.widget<Text>(find.byKey(const Key('invite-hint'))).data,
        contains('joins the organization and this band as a member'),
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      // The band's list says when the link was created (issue #637); the
      // open links are collapsed below the members (#1568).
      await tester.ensureVisible(find.byKey(const Key('invites-open')));
      await tester.tap(find.text('Open invite links (1)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Created Sun, Nov 15, valid until Sun, Nov 22'),
        findsOneWidget,
      );
      await app.dispose(tester);
    });

    testWidgets('organization admins make librarians', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      final bob = app.backend.addOrgMember('o1', _bob, OrgRole.member);
      await tester.pumpWidget(app.build(home: const BandsScreen()));
      await tester.pumpAndSettle();
      // The organization (same name, created with the band) comes first.
      await tester.tap(find.text('Rock').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('person-menu-${bob.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make librarian'));
      await tester.pumpAndSettle();
      expect(bob.role, OrgRole.librarian);
      expect(find.text('Librarian'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('organization admins edit the names of their people (#1575)', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      final bob = app.backend.addOrgMember('o1', _bob, OrgRole.member);
      final ann = app.backend.orgMembers.firstWhere((m) => m.user.id == 'ann');
      await tester.pumpWidget(app.build(home: const BandsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rock').first);
      await tester.pumpAndSettle();
      // Their own name is changed in the settings.
      await tester.tap(find.byKey(Key('person-menu-${ann.id}')));
      await tester.pumpAndSettle();
      expect(find.text('Edit name'), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(Key('person-menu-${bob.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit name'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('person-name-hint')), findsOneWidget);
      // First and last name are required.
      await tester.tap(find.byKey(const Key('account-name-save')));
      await tester.pumpAndSettle();
      expect(bob.user.firstName, isNot('Robert'));
      await tester.enterText(
        find.byKey(const Key('account-first-name')),
        'Robert',
      );
      await tester.enterText(
        find.byKey(const Key('account-last-name')),
        'Huber',
      );
      await tester.enterText(find.byKey(const Key('account-nickname')), '');
      await tester.tap(find.byKey(const Key('account-name-save')));
      await tester.pumpAndSettle();
      expect(bob.user.firstName, 'Robert');
      expect(bob.user.lastName, 'Huber');
      expect(find.text('Name changed.'), findsOneWidget);
      expect(find.text('Robert Huber'), findsOneWidget);
      // The signed-in admin keeps their own name.
      expect(app.backend.user!.id, 'ann');
      expect(app.backend.user!.firstName, isNot('Robert'));
      await app.dispose(tester);
    });

    testWidgets('members do not edit names', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _bob);
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addOrgMember('o1', _bob, OrgRole.member);
      await expectLater(
        app.backend.changeOrgPersonName(
          'o1',
          'ann',
          const PersonName(firstName: 'X', lastName: 'Y'),
        ),
        throwsA(isA<BackendException>()),
      );
      await tester.pumpWidget(app.build(home: const BandsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rock').first);
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('leaders do not edit songs of others', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'currentBandId': 'b1'},
        user: _bob,
      );
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, BandRole.admin);
      final id = await TestApp.songsIn(
        app,
        'o1',
        userId: 'ann',
      ).createSong(source: '{title: Shared}\n[C]x');
      await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
      await tester.pumpAndSettle();
      // The attachments: only their own PDFs (ADR-0083), no band files.
      await tester.tap(find.byTooltip('Attachments'));
      await tester.pumpAndSettle();
      expect(find.text('Attach file'), findsNothing);
      expect(find.text('Add my PDF'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit-song')), findsNothing);
      expect(find.byKey(const Key('edit-song-divider')), findsNothing);
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      expect(find.text('Edit ChordPro'), findsNothing);
      await app.dispose(tester);
    });
  });

  testWidgets('the last admin cannot step down', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();
    // The organization (same name, created with the band) comes first.
    await tester.tap(find.text('Rock').last);
    await tester.pumpAndSettle();

    final own = app.backend.members.single;
    await tester.tap(find.byKey(Key('member-menu-${own.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make member'));
    await tester.pumpAndSettle();
    expect(find.text('A band needs at least one admin.'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('leaving an organization removes its bands', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _bob);
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.organizations['o1'] = 'School';
    app.backend.addMember('b1', _bob, BandRole.member);
    await tester.pumpWidget(app.build(home: const BandsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('School'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('org-leave')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Leave organization'));
    await tester.pumpAndSettle();

    expect(find.text('Rock'), findsNothing);
    expect(app.backend.orgMembers.where((m) => m.user.id == 'bob'), isEmpty);
    await app.dispose(tester);
  });

  testWidgets('leaders edit their own songs but cannot delete them', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: _bob,
    );
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.addMember('b1', _bob, BandRole.admin);
    // Created by Bob on this device (ADR-0023).
    final orgSongs = TestApp.songsIn(app, 'o1', userId: 'bob');
    final id = await orgSongs.createSong(source: '{title: Shared}\n[C]x');
    await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Attachments'));
    await tester.pumpAndSettle();
    expect(find.text('Attach file'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit-song')), findsOneWidget);
    expect(find.byKey(const Key('edit-song-divider')), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    expect(find.text('Copy to song library'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('members without edit rights see no edit buttons on a song', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: _bob,
    );
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.addMember('b1', _bob, BandRole.member);
    final orgSongs = TestApp.songsIn(app, 'o1');
    final id = await orgSongs.createSong(source: '{title: Shared}\n[C]x');
    await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Play live'), findsOneWidget);
    // The live button is the last action of the app bar (#444).
    expect(
      tester.widget<AppBar>(find.byType(AppBar)).actions!.last,
      isA<LivePlayButton>(),
    );
    // The attachments: only their own PDFs (ADR-0083), no band files.
    await tester.tap(find.byTooltip('Attachments'));
    await tester.pumpAndSettle();
    expect(find.text('Attach file'), findsNothing);
    expect(find.text('Add my PDF'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    // Neither the pencil nor its divider (#600).
    expect(find.byKey(const Key('edit-song')), findsNothing);
    expect(find.byKey(const Key('edit-song-divider')), findsNothing);
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    expect(find.text('Edit ChordPro'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the set copy picker groups bands by organization (#1378)', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: _bob,
    );
    app.backend.addOrganization('o1', 'School', admin: _ann);
    app.backend.addOrganization('o2', 'Choir', admin: _ann);
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.addBand('b2', 'Jazz', admin: _ann, organizationId: 'o1');
    // The same band name in another organization.
    app.backend.addBand('b3', 'Rock', admin: _ann, organizationId: 'o2');
    for (final band in ['b1', 'b2', 'b3']) {
      app.backend.addMember(band, _bob, BandRole.admin);
    }
    await tester.pumpWidget(app.build(home: const Scaffold()));
    await syncNow(tester);
    final id = await SetRepository(
      app.db,
      app.storage,
      bandId: 'b1',
      userId: 'bob',
    ).createSet(name: 'Gig');
    await tester.pumpWidget(app.build(home: SetScreen(setId: id)));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy to band'));
    await tester.pumpAndSettle();

    final dialog = find.byType(SimpleDialog);
    Finder inDialog(String text) =>
        find.descendant(of: dialog, matching: find.text(text));
    double top(Finder f) => tester.getTopLeft(f).dy;
    // The local library first, without a heading.
    expect(inDialog('On this device'), findsOneWidget);
    // Each organization heads its bands; the band shows the role only.
    final school = find.widgetWithText(SectionHeader, 'School');
    final choir = find.widgetWithText(SectionHeader, 'Choir');
    expect(school, findsOneWidget);
    expect(choir, findsOneWidget);
    expect(inDialog('Rock'), findsOneWidget);
    // Organizations in alphabetical order.
    expect(top(inDialog('On this device')), lessThan(top(choir)));
    expect(top(choir), lessThan(top(inDialog('Rock'))));
    expect(top(inDialog('Rock')), lessThan(top(school)));
    expect(top(school), lessThan(top(inDialog('Jazz'))));
    expect(inDialog('Leader'), findsNWidgets(2));
    expect(find.textContaining('School ·'), findsNothing);

    await tester.tap(inDialog('Rock'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rock'), findsWidgets);
    await app.dispose(tester);
  });

  group('edit set button (#713)', () {
    Future<TestApp> openSet(WidgetTester tester, BandRole role) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'currentBandId': 'b1'},
        user: _bob,
      );
      app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
      app.backend.addMember('b1', _bob, role);
      // The band reaches the local database with the first sync.
      await tester.pumpWidget(app.build(home: const Scaffold()));
      await syncNow(tester);
      final id = await SetRepository(
        app.db,
        app.storage,
        bandId: 'b1',
        userId: 'bob',
      ).createSet(name: 'Gig');
      await tester.pumpWidget(app.build(home: SetScreen(setId: id)));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('leaders edit the set with its own button', (tester) async {
      final app = await openSet(tester, BandRole.admin);
      expect(find.byKey(const Key('edit-set-divider')), findsOneWidget);
      await tester.tap(find.byKey(const Key('edit-set')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AlertDialog, 'Edit set'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      // No longer in the menu as well.
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      expect(find.text('Edit set'), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('members see no edit button', (tester) async {
      final app = await openSet(tester, BandRole.member);
      expect(find.byKey(const Key('edit-set')), findsNothing);
      expect(find.byKey(const Key('edit-set-divider')), findsNothing);
      await app.dispose(tester);
    });
  });
}
