import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/propresenter/propresenter_client.dart';
import 'package:setding/propresenter/propresenter_playlist.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/settings/propresenter_test_screen.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// A ProPresenter in memory with one playlist of its own ("Sunday").
class FakeProPresenter {
  /// Item types it answers with an error.
  Set<String> refused = {};

  /// Item types it drops without an error.
  Set<String> dropped = {};

  /// Names of items it answers with an error.
  Set<String> refusedNames = {};

  /// Presentations need `presentation_info`.
  bool needsInfo = false;

  /// The arrangements of the presentations by their UUID, name by UUID.
  Map<String, Map<String, String>> arrangements = {};

  /// Whether it takes the arrangement of an item by its UUID or its name;
  /// otherwise it sets its own ("Standard").
  bool takesUuid = true, takesName = true;

  final playlists = <String, List<Object?>>{'sunday': []};
  final requests = <String>[];
  final sentItems = <List<Object?>>[];
  final plainHttpAllowed = <Object?>[];
  String? createdName;

  late final client = MockClient((request) async {
    requests.add('${request.method} ${request.url.path}');
    plainHttpAllowed.add(Zone.current[#flutter.io.allow_http]);
    final path = request.url.pathSegments;
    http.Response json(Object? body) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
    switch ((request.method, path)) {
      case ('GET', ['version']):
        return json({'name': 'Church', 'host_description': 'ProPresenter 7.8'});
      case ('GET', ['v1', 'libraries']):
        return json([
          {
            'id': {'uuid': 'L1', 'name': 'Lieder & mehr', 'index': 0},
          },
        ]);
      case ('GET', ['v1', 'library', 'Lieder & mehr']):
        return json({
          'updateType': 'all',
          'items': [
            {'uuid': 'P1', 'name': 'Amazing Grace', 'index': 0},
            {'uuid': 'P2', 'name': 'Grosser Gott (Franz)', 'index': 1},
          ],
        });
      case ('GET', ['v1', 'presentation', final id]):
        return json({
          'current_arrangement': '',
          'arrangements': [
            for (final MapEntry(:key, :value)
                in (arrangements[id] ?? const {}).entries)
              {
                'id': {'uuid': key, 'name': value, 'index': 0},
                'groups': ['G1', 'G1'],
              },
          ],
          'groups': [
            {
              'uuid': 'G1',
              'name': 'Verse 1',
              'slides': [
                {'text': 'How sweet the sound'},
              ],
            },
          ],
        });
      case ('POST', ['v1', 'playlists']):
        createdName = (jsonDecode(request.body) as Map)['name'] as String;
        playlists['new'] = [];
        return json({
          'id': {'uuid': 'new', 'name': 'x', 'index': 1},
          'type': 'playlist',
        });
      case ('PUT', ['v1', 'playlist', final id]):
        final items = jsonDecode(request.body) as List;
        sentItems.add(items);
        for (final i in items.cast<Map<String, Object?>>()) {
          // As ProPresenter 22.1 does: one bad item refuses the whole list.
          final info = i['presentation_info'];
          if ((i['id'] as Map)['uuid'] is! String) {
            return http.Response('invalid type: null, expected a string', 400);
          }
          if (info is Map && info['arrangement_name'] is! String) {
            return http.Response('missing field `arrangement_name`', 400);
          }
          if (refused.contains(i['type']) ||
              refusedNames.contains((i['id'] as Map)['name']) ||
              (needsInfo &&
                  i['type'] == 'presentation' &&
                  i['presentation_info'] == null)) {
            return http.Response('bad item', 400);
          }
        }
        playlists[id] = [
          for (final i in items)
            if (!dropped.contains((i as Map)['type']))
              {
                ...i,
                if (i['type'] == 'presentation')
                  'presentation_info': _info(i.cast<String, Object?>()),
              },
        ];
        return http.Response('', 204);
      case ('GET', ['v1', 'playlist', final id]):
        return json({
          'id': {'uuid': id},
          'items': playlists[id],
        });
    }
    return http.Response('', 404);
  });

  Map<String, Object?> _info(Map<String, Object?> item) {
    final uuid = (item['id']! as Map)['uuid'];
    final sent = item['presentation_info'] as Map? ?? const {};
    final own = arrangements[uuid] ?? const {};
    final chosen = own.entries
        .where(
          (a) =>
              takesUuid && a.key == sent['arrangement_uuid'] ||
              takesName && a.value == sent['arrangement_name'],
        )
        .firstOrNull;
    return {
      'presentation_uuid': uuid,
      'arrangement_name': chosen?.value ?? 'Standard',
      'arrangement_uuid': chosen?.key ?? 'A1',
    };
  }
}

/// Prototype of a set as a ProPresenter playlist (ADR-0086, #1806).
void main() {
  group('address', () {
    test('takes an IP address, with or without port and scheme', () {
      Uri? parse(String s) => parseProPresenterAddress(s);
      expect('${parse('192.168.1.50')}', 'http://192.168.1.50:50001');
      expect('${parse(' 192.168.1.50:1025 ')}', 'http://192.168.1.50:1025');
      expect(parse('http://pro.local:80/v1')?.port, 80);
    });

    test('refuses what is no plain HTTP address', () {
      for (final s in ['', '  ', 'https://pro.local', 'two words', 'a:b:c']) {
        expect(parseProPresenterAddress(s), isNull, reason: s);
      }
    });
  });

  group('matching', () {
    ProPresenterItem p(String name) => (uuid: name, name: name, index: null);

    test('ignores case, accents and punctuation', () {
      final list = [p('Other'), p('GROSSER GOTT, wir loben dich!')];
      expect(
        findPresentation('Grosser Gott wir loben dich', list)?.name,
        'GROSSER GOTT, wir loben dich!',
      );
    });

    test('takes a longer name only when it is the only one', () {
      final one = [p('Amazing Grace (Newton)'), p('Amazing')];
      expect(findPresentation('Amazing Grace', one), one.first);
      final two = [...one, p('Amazing Grace 2')];
      expect(findPresentation('Amazing Grace', two), isNull);
      expect(findPresentation('Amazing Grace 2', two), two.last);
    });

    test('a title without letters matches nothing', () {
      expect(findPresentation('???', [p('!!!')]), isNull);
    });
  });

  // #1858
  group('playlist name', () {
    final date = DateTime(2026, 2, 4, 9, 30);

    test('fills in the date and the name of the set', () {
      expect(
        playlistName('{yyyy}-{mm}-{dd}-{name}', 'Advent', date),
        '2026-02-04-Advent',
      );
      expect(playlistName('{NAME} {dd}.{mm}.{yy}', 'A', date), 'A 04.02.26');
    });

    test('is the name of the set when the date is missing', () {
      expect(playlistName('{yyyy}-{name}', 'Advent', null), 'Advent');
      expect(playlistName('Band {name}', 'Advent', null), 'Band Advent');
    });

    test('the pattern is a personal setting', () {
      const s = AppSettings(proPresenterPlaylistName: '{yy} {name}');
      expect(
        AppSettings.fromJson(s.toJson()).proPresenterPlaylistName,
        '{yy} {name}',
      );
      expect(
        AppSettings.scopes['proPresenterPlaylistName'],
        SettingSyncScope.personal,
      );
    });

    test('none without a pattern; other braces stay', () {
      expect(playlistName(' ', 'Advent', date), isNull);
      expect(playlistName('{x} {name}', '{dd}', date), '{x} {dd}');
    });
  });

  group('playlist', () {
    late FakeProPresenter pro;
    late List<String> log;
    setUp(() {
      pro = FakeProPresenter();
      log = [];
    });

    const entries = [
      PlaylistEntry.marker('Welcome'),
      PlaylistEntry.song('Amazing Grace', (
        uuid: 'P1',
        name: 'Amazing Grace',
        index: 0,
      )),
      PlaylistEntry.song('Unknown', null),
    ];

    Future<PlaylistTestResult> run([List<PlaylistEntry> set = entries]) =>
        runPlaylistTest(
          ProPresenterClient(
            pro.client,
            Uri.parse('http://192.168.1.50:50001'),
            onLog: log.add,
          ),
          'Test',
          set,
        );

    List<Object?> types() => [
      for (final i in pro.playlists['new']!) (i as Map)['type'],
    ];

    test('fills a new playlist and touches no other', () async {
      pro.playlists['sunday'] = ['untouched'];
      final result = await run();
      expect(result.complete, isTrue);
      expect(result.accepted.values, everyElement(isTrue));
      expect(types(), ['header', 'presentation', 'placeholder']);
      expect((pro.playlists['new']![1] as Map)['id'], {
        'uuid': 'P1',
        'name': 'Amazing Grace',
        'index': 1,
      });
      expect(pro.playlists['sunday'], ['untouched']);
      expect(pro.requests.where((r) => !r.startsWith('GET')).toSet(), {
        'POST /v1/playlists',
        'PUT /v1/playlist/new',
      });
    });

    test('a missing song becomes a header without placeholders', () async {
      pro.refused = {'placeholder'};
      final result = await run();
      expect(result.accepted[PlaylistItemKind.placeholder], isFalse);
      expect(result.complete, isTrue);
      expect(types(), ['header', 'presentation', 'header']);
    });

    test('an item dropped without an error counts as refused', () async {
      pro.dropped = {'placeholder'};
      final result = await run();
      expect(result.accepted[PlaylistItemKind.placeholder], isFalse);
      expect(types(), ['header', 'presentation', 'header']);
    });

    test('uses the second way to write a song when the first fails', () async {
      pro.needsInfo = true;
      final result = await run();
      expect(result.accepted[PlaylistItemKind.presentation], isFalse);
      expect(result.accepted[PlaylistItemKind.presentationInfo], isTrue);
      expect(result.complete, isTrue);
    });

    // Regression test for #1856: a null UUID made ProPresenter refuse them.
    test('headers and placeholders have a UUID of their own', () async {
      await run();
      final ids = [
        for (final i in pro.playlists['new']!)
          ((i! as Map)['id'] as Map)['uuid'],
      ];
      expect(ids, everyElement(isA<String>()));
      expect(ids.toSet(), hasLength(3));
    });

    // Regression test for #1856: the arrangement was missing.
    test('the second way to write a song names its arrangement', () async {
      final result = await run();
      expect(result.accepted[PlaylistItemKind.presentationInfo], isTrue);
      final infos = [
        for (final items in pro.sentItems)
          for (final i in items) ?(i! as Map)['presentation_info'],
      ];
      expect(infos, [
        {
          'presentation_uuid': 'P1',
          'arrangement_name': 'Standard',
          'arrangement_uuid': 'A1',
        },
      ]);
    });

    // Regression test for #1856: one refused header left the playlist empty.
    test('stores the songs even when headers are refused', () async {
      pro.refused = {'header'};
      final result = await run();
      expect(types(), ['presentation', 'placeholder']);
      expect(result.complete, isFalse);
      expect((result.total, result.stored), (3, 2));
    });

    // Regression test for #1856: one bad song must not keep the others out.
    test('leaves out a single refused song and keeps the others', () async {
      pro.refusedNames = {'Broken'};
      final result = await run([
        entries.first,
        entries[1],
        const PlaylistEntry.song('Broken', (
          uuid: 'P9',
          name: 'Broken',
          index: 1,
        )),
        const PlaylistEntry.song('Grosser Gott', (
          uuid: 'P2',
          name: 'Grosser Gott (Franz)',
          index: 2,
        )),
      ]);
      expect((result.total, result.stored), (4, 3));
      expect(
        [for (final i in pro.playlists['new']!) (i! as Map)['id']],
        [
          containsPair('index', 0),
          {'uuid': 'P1', 'name': 'Amazing Grace', 'index': 1},
          {'uuid': 'P2', 'name': 'Grosser Gott', 'index': 2},
        ],
      );
    });

    test('a refused first song does not keep the others out', () async {
      pro.refusedNames = {'Amazing Grace'};
      final result = await run([
        entries[1],
        const PlaylistEntry.song('Grosser Gott', (
          uuid: 'P2',
          name: 'Grosser Gott (Franz)',
          index: 1,
        )),
      ]);
      expect((result.total, result.stored), (2, 1));
      expect(types(), ['presentation']);
    });

    test('stores the songs alone when nothing else is accepted', () async {
      pro.refused = {'header', 'placeholder'};
      final result = await run();
      expect(types(), ['presentation']);
      expect((result.total, result.stored), (3, 1));
    });

    test('allows plain HTTP and logs no lyrics', () async {
      await run();
      expect(pro.plainHttpAllowed, everyElement(isTrue));
      expect(log.join('\n'), contains('Verse 1'));
      expect(log.join('\n'), isNot(contains('How sweet')));
    });

    test('a ProPresenter that does not answer is an error', () async {
      final client = ProPresenterClient(
        MockClient((_) => Completer<http.Response>().future),
        Uri.parse('http://192.168.1.50:50001'),
        timeout: const Duration(milliseconds: 10),
      );
      await expectLater(
        client.version(),
        throwsA(isA<ProPresenterException>()),
      );
    });
  });

  // #1992
  group('arrangements', () {
    late FakeProPresenter pro;
    late List<String> log;
    setUp(() {
      pro = FakeProPresenter()
        ..arrangements = {
          'P1': {'A1': 'Standard', 'A2': 'Short'},
        };
      log = [];
    });

    const grace = PlaylistEntry.song('Amazing Grace', (
      uuid: 'P1',
      name: 'Amazing Grace',
      index: 0,
    ));
    const gott = PlaylistEntry.song('Grosser Gott', (
      uuid: 'P2',
      name: 'Grosser Gott (Franz)',
      index: 1,
    ));

    Future<ArrangementTestResult?> run([
      List<PlaylistEntry> set = const [
        PlaylistEntry.marker('Welcome'),
        grace,
        gott,
        PlaylistEntry.song('Unknown', null),
        grace,
      ],
    ]) => runArrangementTest(
      ProPresenterClient(
        pro.client,
        Uri.parse('http://192.168.1.50:50001'),
        onLog: log.add,
      ),
      'Test',
      set,
    );

    List<(String, bool, bool)> checks(ArrangementTestResult r) => [
      for (final c in r.checks) (c.arrangement, c.isDefault, c.kept),
    ];

    test('leaves every song once per arrangement in a new playlist', () async {
      pro.playlists['sunday'] = ['untouched'];
      final result = (await run())!;
      expect(result.ways, {
        ArrangementWay.nameAndUuid: true,
        ArrangementWay.uuid: true,
        ArrangementWay.name: true,
      });
      expect(checks(result), [
        ('Standard', true, true),
        ('Short', false, true),
      ]);
      expect(
        [
          for (final i in pro.playlists['new']!)
            ((i! as Map)['id'] as Map)['name'],
        ],
        ['Amazing Grace – Standard', 'Amazing Grace – Short'],
      );
      expect(pro.playlists['sunday'], ['untouched']);
      expect(pro.requests.where((r) => !r.startsWith('GET')).toSet(), {
        'POST /v1/playlists',
        'PUT /v1/playlist/new',
      });
    });

    test('uses the way ProPresenter takes', () async {
      pro.takesUuid = false;
      final result = (await run())!;
      expect(result.ways[ArrangementWay.uuid], isFalse);
      expect(result.ways[ArrangementWay.name], isTrue);
      expect(checks(result).last, ('Short', false, true));
    });

    test('only the default counts when ProPresenter ignores them', () async {
      pro
        ..takesUuid = false
        ..takesName = false;
      final result = (await run())!;
      expect(result.ways.values, everyElement(isFalse));
      expect(checks(result), [
        ('Standard', true, true),
        ('Short', false, false),
      ]);
    });

    test('a refused item does not keep the others out', () async {
      pro.refusedNames = {'Amazing Grace – Standard'};
      final result = (await run())!;
      expect(checks(result), [
        ('Standard', true, false),
        ('Short', false, true),
      ]);
    });

    test('tries no way when there is only the default', () async {
      pro.arrangements = {
        'P1': {'A1': 'Standard'},
      };
      final result = (await run())!;
      expect(result.ways, isEmpty);
      expect(checks(result), [('Standard', true, true)]);
    });

    test('creates no playlist without any arrangement', () async {
      pro.arrangements = {};
      expect(await run(), isNull);
      expect(pro.requests, everyElement(startsWith('GET')));
    });

    test('logs the arrangements with their groups, no lyrics', () async {
      await run();
      final text = log.join('\n');
      expect(text, contains('Short: Verse 1, Verse 1'));
      expect(text, contains('Amazing Grace – Short: kept'));
      expect(text, isNot(contains('How sweet')));
    });
  });

  group('screen', () {
    Future<(TestApp, FakeProPresenter)> open(
      WidgetTester tester, {
      DateTime? date,
    }) async {
      useTabletSize(tester);
      tester.view.physicalSize = const Size(1280, 4000);
      final app = await TestApp.create(prefs: {'language': 'en'});
      final set = await app.sets.createSet(
        name: 'Sunday service',
        gigDate: date,
      );
      final song = await app.songs.createSong(source: '{title: Amazing Grace}');
      final other = await app.songs.createSong(source: '{title: Unknown}');
      await app.sets.addMarker(set, MarkerIcons.announcement, 'Welcome');
      await app.sets.addSongs(set, [song, other]);
      final pro = FakeProPresenter();
      await tester.pumpWidget(
        app.build(
          home: const ProPresenterTestScreen(),
          extra: [proPresenterHttpProvider.overrideWithValue(() => pro.client)],
        ),
      );
      await tester.pumpAndSettle();
      return (app, pro);
    }

    Future<void> connect(WidgetTester tester, String address) async {
      await tester.enterText(
        find.byKey(const Key('propresenter-address')),
        address,
      );
      await tester.tap(find.byKey(const Key('propresenter-connect')));
      await tester.pumpAndSettle();
    }

    testWidgets('connects, matches the set and creates the playlist', (
      tester,
    ) async {
      final (app, pro) = await open(tester);
      await connect(tester, '192.168.1.50');
      expect(find.text('ProPresenter 7.8'), findsOneWidget);
      expect(find.text('Presentations: 2, libraries: 1'), findsOneWidget);

      await tester.tap(find.byKey(const Key('propresenter-set')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sunday service').last);
      await tester.pumpAndSettle();
      expect(find.text('Welcome'), findsOneWidget);
      expect(
        find.text('Not found in ProPresenter, becomes a placeholder'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('propresenter-run')));
      await tester.pumpAndSettle();
      expect(find.text('3 of 3 items accepted'), findsOneWidget);
      expect(find.text('Accepted'), findsNWidgets(4));
      expect(pro.playlists['new'], hasLength(3));
      await app.dispose(tester);
    });

    Future<void> chooseSet(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('propresenter-set')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sunday service').last);
      await tester.pumpAndSettle();
    }

    testWidgets('tests the arrangements (#1992)', (tester) async {
      final (app, pro) = await open(tester);
      pro
        ..arrangements = {
          'P1': {'A1': 'Standard', 'A2': 'Short'},
        }
        ..takesName = false;
      await connect(tester, '192.168.1.50');
      await chooseSet(tester);
      await tester.tap(find.byKey(const Key('propresenter-run-arrangements')));
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 arrangements accepted'), findsOneWidget);
      expect(find.text('Amazing Grace – Short'), findsOneWidget);
      expect(
        find.text('Accepted · set by ProPresenter itself'),
        findsOneWidget,
      );
      expect(find.text('Not accepted'), findsOneWidget);
      expect(
        pro.createdName,
        startsWith('setDING Arrangements – Sunday service'),
      );
      await app.dispose(tester);
    });

    testWidgets('says when no song has another arrangement (#1992)', (
      tester,
    ) async {
      final (app, _) = await open(tester);
      await connect(tester, '192.168.1.50');
      await chooseSet(tester);
      await tester.tap(find.byKey(const Key('propresenter-run-arrangements')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('propresenter-no-arrangements')),
        findsOneWidget,
      );
      await app.dispose(tester);
    });

    testWidgets('names the playlist by the pattern (#1858)', (tester) async {
      final (app, pro) = await open(tester, date: DateTime(2026, 12, 24));
      await connect(tester, '192.168.1.50');
      await tester.tap(find.byKey(const Key('propresenter-set')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sunday service').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('setDING Test – Sunday'), findsOneWidget);

      await tester.tap(find.byKey(const Key('propresenter-playlist-name')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        '{yyyy}-{mm}-{dd}-{name}',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('2026-12-24-Sunday service'), findsOneWidget);

      await tester.tap(find.byKey(const Key('propresenter-run')));
      await tester.pumpAndSettle();
      expect(pro.createdName, '2026-12-24-Sunday service');
      await app.dispose(tester);
    });

    testWidgets('sends nothing outside the local network', (tester) async {
      final (app, pro) = await open(tester);
      await connect(tester, '8.8.8.8');
      expect(
        find.textContaining('Enter an address in the local network'),
        findsOneWidget,
      );
      expect(pro.requests, isEmpty);
      await app.dispose(tester);
    });

    testWidgets('reached from the test features in developer mode', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en', 'developerMode': true},
      );
      await tester.pumpWidget(app.build(home: const SettingsScreen()));
      await tester.pumpAndSettle();
      await tapSettingsCategory(tester, 'development');
      final tile = find.byKey(const Key('settings-propresenter-test'));
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byType(ProPresenterTestScreen), findsOneWidget);
      await app.dispose(tester);
    });
  });
}
