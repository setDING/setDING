import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/bands/band_labels.dart';
import 'package:setding/ui/bands/band_screen.dart';
import 'package:setding/ui/bands/organization_screen.dart';
import 'package:setding/ui/widgets/section_action.dart';
import 'package:setding/ui/widgets/section_header.dart';
import 'package:setding/ui/widgets/tile_columns.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.com', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.com', name: 'Bob');
const _cat = AuthUser(id: 'cat', email: 'cat@example.com', name: 'Cat');

/// The layout of the organization and band screens (#1568): sections set
/// apart by dividers, their action in the header, people in two columns.
void main() {
  Widget host(Widget child, {double width = 800}) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  );

  group('TileColumns', () {
    final tiles = [
      for (final n in ['A', 'B', 'C', 'D', 'E']) ListTile(title: Text(n)),
    ];

    testWidgets('two columns when wide, down the first column first', (
      tester,
    ) async {
      await tester.pumpWidget(host(TileColumns(children: tiles), width: 700));
      final a = tester.getTopLeft(find.text('A'));
      final c = tester.getTopLeft(find.text('C'));
      final d = tester.getTopLeft(find.text('D'));
      expect(c.dx, a.dx);
      expect(c.dy, greaterThan(a.dy));
      // D starts the second column, level with A.
      expect(d.dx, greaterThan(a.dx + 300));
      expect(d.dy, a.dy);
    });

    testWidgets('one column when narrow', (tester) async {
      await tester.pumpWidget(host(TileColumns(children: tiles), width: 400));
      final a = tester.getTopLeft(find.text('A'));
      final d = tester.getTopLeft(find.text('D'));
      expect(d.dx, a.dx);
      expect(d.dy, greaterThan(a.dy));
    });
  });

  group('SectionHeader and SectionAction', () {
    testWidgets('count, divider and the action at the end', (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        host(
          Column(
            children: [
              const SectionHeader('First'),
              SectionHeader(
                'Bands',
                count: 3,
                divider: true,
                trailing: SectionAction(
                  key: const Key('new'),
                  icon: Icons.add,
                  label: 'New band',
                  tooltip: 'Creates a band',
                  onPressed: () => pressed++,
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.text('Bands (3)'), findsOneWidget);
      expect(find.byKey(const Key('section-divider')), findsOneWidget);
      expect(find.byTooltip('Creates a band'), findsOneWidget);
      await tester.tap(find.text('New band'));
      expect(pressed, 1);
      // The action sits at the end of the header's row.
      expect(
        tester.getTopLeft(find.text('New band')).dx,
        greaterThan(tester.getTopRight(find.text('Bands (3)')).dx),
      );
    });

    testWidgets('an action of several shows only its icon on a phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        host(
          SectionAction(
            icon: Icons.add_link,
            label: 'Invite',
            iconOnlyWhenNarrow: true,
            onPressed: () {},
          ),
          width: 360,
        ),
      );
      expect(find.text('Invite'), findsNothing);
      expect(find.byTooltip('Invite'), findsOneWidget);
    });
  });

  testWidgets('the organization screen: actions in the headers, admins '
      'first, roles as tags, two columns', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    final bob = app.backend.addOrgMember('o1', _bob, OrgRole.member);
    final cat = app.backend.addOrgMember('o1', _cat, OrgRole.librarian);
    await tester.pumpWidget(
      app.build(home: const OrganizationScreen(organizationId: 'o1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bands (1)'), findsOneWidget);
    expect(find.text('People (3)'), findsOneWidget);
    // Bands, People and People without an account each start with a divider.
    expect(find.byKey(const Key('section-divider')), findsNWidgets(3));
    for (final key in ['org-band-new', 'invite-create', 'contact-new']) {
      expect(
        find.byWidgetPredicate((w) => w is SectionAction && w.key == Key(key)),
        findsOneWidget,
        reason: key,
      );
    }
    expect(find.text('New band'), findsOneWidget);
    expect(find.text('Invite'), findsOneWidget);
    expect(find.text('New person'), findsOneWidget);

    // Help is the last of the header, right of its action.
    expect(
      tester.getTopLeft(find.byKey(const Key('roles-docs'))).dx,
      greaterThan(
        tester.getTopRight(find.byKey(const Key('invite-create'))).dx - 1,
      ),
    );

    // The role is a tag, and only above Member.
    expect(find.byType(RoleTag), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byKey(Key('person-role-${cat.id}')),
        matching: find.text('Librarian'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(Key('person-role-${bob.id}')), findsNothing);
    expect(find.textContaining('· Member'), findsNothing);

    // Admin, librarian, member: Ann and Cat run down the first column, Bob
    // starts the second.
    final ann = tester.getTopLeft(find.textContaining('Ann'));
    final catAt = tester.getTopLeft(find.text('Cat'));
    final bobAt = tester.getTopLeft(find.text('Bob'));
    expect(catAt.dx, ann.dx);
    expect(catAt.dy, greaterThan(ann.dy));
    expect(bobAt.dx, greaterThan(ann.dx + 250));
    // Level with Ann; a row without a full name is a little lower.
    expect(bobAt.dy, closeTo(ann.dy, 12));
    await app.dispose(tester);
  });

  testWidgets('the band screen: both member actions in the header', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    await tester.pumpWidget(app.build(home: const BandScreen(bandId: 'b1')));
    await tester.pumpAndSettle();
    expect(find.text('Members (1)'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('roles-docs'))).dx,
      greaterThan(
        tester.getTopRight(find.byKey(const Key('invite-create'))).dx - 1,
      ),
    );
    expect(find.text('Add member'), findsOneWidget);
    expect(find.text('Invite'), findsOneWidget);
    expect(find.byType(RoleTag), findsOneWidget);
    expect(find.text('Leader'), findsOneWidget);
    await app.dispose(tester);
  });
}
