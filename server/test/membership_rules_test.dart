import 'package:setding_server/pocketbase_harness.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

/// The migration that finds the caller's memberships by key (#2026).
const _migration = '1798600000_keyed_membership_rules.js';

const _collections = [
  'organizations',
  'org_memberships',
  'bands',
  'memberships',
  'users',
  'songs',
  'attachments',
  'setlists',
  'arrangements',
  'overlays',
  'annotations',
  'user_settings',
  'song_reports',
  'contacts',
  'invites',
  'personal_attachments',
];

void main() {
  Future<Map<String, dynamic>> post(
    Client client,
    String collection,
    Map<String, dynamic> body,
  ) async {
    final r = await client.post(collection, body);
    r.expectStatus(200);
    return r.json;
  }

  /// An organization with a person of every role, deleted memberships, a
  /// deleted band and at least one record in every collection.
  Future<Map<String, User>> seedRoles(PocketBase pb, String name) async {
    final root = pb.superuser;
    final f = await BandFixture.create(pb);
    final people = {
      'admin': f.admin,
      'member': f.member,
      'outsider': f.outsider,
      'leader': await f.addLeader(),
      'planner': await f.addPlanner(),
      for (final n in [
        'librarian',
        'orgOnly',
        'leftOrg',
        'leftBand',
        'leaderOfDeleted',
        'formerAdmin',
      ])
        n: await pb.signUp(n),
    };
    await BandFixture.addOrgMember(
      pb,
      f.orgId,
      people['librarian']!,
      role: 'librarian',
    );
    await BandFixture.addOrgMember(pb, f.orgId, people['orgOnly']!);
    final second =
        (await post(f.admin, 'bands', {
              'name': 'Second',
              'organization': f.orgId,
            }))['id']
            as String;
    final gone =
        (await post(f.admin, 'bands', {
              'name': 'Gone',
              'organization': f.orgId,
            }))['id']
            as String;
    await BandFixture.addMember(pb, second, people['member']!, role: 'planner');
    await BandFixture.addMember(
      pb,
      gone,
      people['leaderOfDeleted']!,
      role: 'admin',
    );
    for (final (who, role) in [
      ('leftOrg', 'admin'),
      ('leftBand', 'admin'),
      ('formerAdmin', 'member'),
    ]) {
      await BandFixture.addMember(pb, f.id, people[who]!, role: role);
    }
    Future<void> leave(String collection, String who) async {
      final all = await root.list(
        collection,
        filter: 'user = "${people[who]!.id}"',
      );
      (await root.patch(collection, all.single['id'] as String, {
        'deleted': true,
      })).expectStatus(200);
    }

    await leave('org_memberships', 'leftOrg');
    await leave('memberships', 'leftBand');
    await root.patch(
      'org_memberships',
      (await root.list(
            'org_memberships',
            filter: 'user = "${people['formerAdmin']!.id}"',
          )).single['id']
          as String,
      {'role': 'admin', 'deleted': true},
    );

    for (final band in [f.id, second, gone]) {
      await post(root, 'setlists', {'id': uuid(), 'band': band, 'name': 'Set'});
    }
    for (final who in ['admin', 'leader']) {
      final author = people[who]!;
      final song = await f.createSong(author, title: '$name $who');
      final id = song['id'] as String;
      final attachment = await post(root, 'attachments', {
        'id': uuid(),
        'organization': f.orgId,
        'song': id,
        'name': 'Score',
      });
      for (final band in [f.id, second, gone]) {
        await post(root, 'arrangements', {
          'id': uuid(),
          'band': band,
          'song': id,
          'transpose': 1,
        });
      }
      for (final MapEntry(key: role, value: user) in people.entries) {
        await post(root, 'overlays', {
          'id': uuid(),
          'user': user.id,
          'song': id,
          'data': <String, dynamic>{},
        });
        await post(root, 'annotations', {
          'id': uuid(),
          'user': user.id,
          'song': id,
          'attachment': attachment['id'],
          'data': <String, dynamic>{},
        });
        await post(root, 'personal_attachments', {
          'id': uuid(),
          'user': user.id,
          'song': id,
          'organization': f.orgId,
          'name': role,
        });
        await post(root, 'song_reports', {
          'id': uuid(),
          'song': id,
          'organization': f.orgId,
          'author': user.id,
          'category': 'chords',
          'comment': role,
          'status': 'open',
        });
      }
    }
    for (final user in people.values) {
      await post(root, 'user_settings', {
        'id': uuid(),
        'user': user.id,
        'data': <String, dynamic>{},
      });
    }
    await post(root, 'contacts', {
      'id': uuid(),
      'organization': f.orgId,
      'first_name': 'Guest',
    });
    for (final body in [
      {'organization': f.orgId},
      {'organization': f.orgId, 'band': f.id},
      {'organization': f.orgId, 'band': second},
    ]) {
      (await f.admin.send(
        'POST',
        '/api/setding/invites',
        body: body,
      )).expectStatus(200);
    }
    (await f.admin.delete('bands', gone)).expectStatus(204);
    return {
      for (final MapEntry(:key, :value) in people.entries) '$name $key': value,
    };
  }

  test('every role sees and may change the same records as before', () async {
    var pb = await PocketBase.start(migrationsBefore: _migration);
    addTearDown(() => pb.stop());
    final people = await seedRoles(pb, 'open');
    final closed = await seedRoles(pb, 'closed');
    final closing = (await pb.superuser.list(
      'org_memberships',
      filter:
          'user = "${closed['closed admin']!.id}" && role = "admin" '
          '&& deleted = false',
    )).single['organization'];
    (await closed['closed admin']!.delete(
      'organizations',
      closing as String,
    )).expectStatus(204);
    // Someone of the closed organization is in the open one as well.
    final open = (await pb.superuser.list(
      'org_memberships',
      filter: 'user = "${people['open admin']!.id}"',
    )).single['organization'];
    await BandFixture.addOrgMember(
      pb,
      open as String,
      closed['closed leader']!,
    );
    people.addAll(closed);

    /// The IDs each person gets from each list, and the records the update
    /// rule lets them write (a change without any field).
    Future<Map<String, Object>> rights() async {
      final clients = <String, Client>{
        'anonymous': pb.guest,
        for (final MapEntry(:key, :value) in people.entries)
          key: User(pb, value.id, value.token!),
      };
      final result = <String, Object>{};
      for (final collection in _collections) {
        final ids = [
          for (final r in await pb.superuser.list(collection))
            r['id'] as String,
        ]..sort();
        expect(ids, isNotEmpty, reason: collection);
        for (final MapEntry(key: who, value: client) in clients.entries) {
          final listed = await client.send(
            'GET',
            '/api/collections/$collection/records?perPage=500&fields=id',
          );
          listed.expectStatus(200);
          result['$who lists $collection'] = {
            for (final r in listed.json['items'] as List) (r as Map)['id'],
          };
        }
      }
      for (final collection in _collections) {
        // A user record is only changed by its owner, without memberships.
        if (collection == 'users') continue;
        final ids = [
          for (final r in await pb.superuser.list(collection))
            r['id'] as String,
        ]..sort();
        for (final MapEntry(key: who, value: client) in clients.entries) {
          final statuses = await Future.wait([
            for (final id in ids) client.patch(collection, id, const {}),
          ]);
          result['$who updates $collection'] = {
            for (final (i, r) in statuses.indexed)
              if (r.status != 404) (ids[i], r.status),
          };
        }
      }
      return result;
    }

    // Writing changes who edited a song last, which its rules ask for: the
    // second round starts from the state the third one starts from.
    await rights();
    final before = await rights();
    pb = await pb.upgrade();
    final after = await rights();
    for (final MapEntry(:key, :value) in before.entries) {
      expect(after[key], value, reason: key);
    }
    expect(after.keys, before.keys);
    // The comparison is not one of empty lists.
    expect(before['open admin lists song_reports'], hasLength(22));
    expect(before['open member lists setlists'], hasLength(2));
    expect(before['open outsider lists songs'], isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('no rule joins a whole collection', () async {
    // `@collection.x` is a join without a condition: every record with
    // every record of `x`. A back-relation (`band.memberships_via_band`)
    // is joined by its key (server/AGENTS.md).
    final pb = await PocketBase.start();
    addTearDown(pb.stop);
    final r = await pb.superuser.send('GET', '/api/collections?perPage=200');
    r.expectStatus(200);
    final joining = [
      for (final c in (r.json['items'] as List).cast<Map<String, dynamic>>())
        for (final MapEntry(:key, :value) in c.entries)
          if (key.endsWith('Rule') && '$value'.contains('@collection.'))
            '${c['name']}.$key',
    ];
    expect(joining, isEmpty);
  });

  // Regression test for #2026: every rule combined each record with every
  // membership on the server, so with 300 people a pull timed out.
  test('a pull is fast with 300 people on the server', () async {
    final pb = await PocketBase.start();
    addTearDown(pb.stop);
    final root = pb.superuser;

    /// Runs [jobs], a few at a time.
    Future<void> all(Iterable<Future<void> Function()> jobs) async {
      final queue = jobs.iterator;
      Future<void> worker() async {
        while (queue.moveNext()) {
          await queue.current();
        }
      }

      await Future.wait([for (var i = 0; i < 8; i++) worker()]);
    }

    // 20 organizations of 15 people with three bands each; everyone is in
    // two bands.
    const organizations = 20;
    const people = 15;
    final me = await pb.signUp('Me');
    late final String myOrganization;
    late final List<String> myBands;
    await all([
      for (var o = 0; o < organizations; o++)
        () async {
          final org =
              (await post(root, 'organizations', {
                    'name': 'Organization $o',
                  }))['id']
                  as String;
          final users = [
            if (o == 0) me.id,
            for (var u = o == 0 ? 1 : 0; u < people; u++)
              (await post(root, 'users', {
                    'email': 'o$o.u$u@load.test',
                    'password': 'password-123',
                    'passwordConfirm': 'password-123',
                    'name': 'Person $o $u',
                  }))['id']
                  as String,
          ];
          for (final (i, user) in users.indexed) {
            await post(root, 'org_memberships', {
              'organization': org,
              'user': user,
              'role': i == 1 ? 'admin' : 'member',
            });
          }
          final bands = <String>[];
          for (var b = 0; b < 3; b++) {
            final band =
                (await post(root, 'bands', {
                      'name': 'Band $o $b',
                      'organization': org,
                    }))['id']
                    as String;
            bands.add(band);
            for (final (i, user) in users.indexed) {
              if (i % 3 == b) continue;
              await post(root, 'memberships', {
                'band': band,
                'user': user,
                'role': i == 2 ? 'admin' : 'member',
              });
            }
            for (var n = 0; n < 10; n++) {
              await post(root, 'setlists', {
                'id': uuid(),
                'band': band,
                'name': 'Set $n',
              });
            }
          }
          for (var n = 0; n < 20; n++) {
            final song = (await post(root, 'songs', {
              'id': uuid(),
              'organization': org,
              'title': 'Song $n',
              'chordpro': '{title: Song $n}',
            }))['id'];
            await post(root, 'song_reports', {
              'id': uuid(),
              'song': song,
              'organization': org,
              'author': users[n % people],
              'category': 'chords',
              'status': 'open',
            });
          }
          if (o == 0) {
            myOrganization = org;
            myBands = bands.sublist(1);
          }
        },
    ]);

    // The requests of a sync of the app, with their filters.
    Future<int> pull(
      String collection,
      String filter, {
      String extra = '',
    }) async {
      final r = await me.send(
        'GET',
        '/api/collections/$collection/records?perPage=500&skipTotal=1'
            '&filter=${Uri.encodeQueryComponent(filter)}$extra',
      );
      r.expectStatus(200);
      return (r.json['items'] as List).length;
    }

    final org = 'organization = "$myOrganization" && revision > 0';
    final times = <String, int>{};
    Future<void> timed(String name, Future<int> pull, int records) async {
      final watch = Stopwatch()..start();
      expect(await pull, records, reason: name);
      times[name] = watch.elapsedMilliseconds;
    }

    const active = 'deleted = false';
    await timed('organizations', pull('organizations', active), 1);
    await timed(
      'org_memberships',
      pull('org_memberships', active, extra: '&expand=user'),
      people,
    );
    await timed('bands', pull('bands', active), 2);
    await timed(
      'memberships',
      pull('memberships', active, extra: '&expand=user'),
      20,
    );
    await timed('songs', pull('songs', org), 20);
    await timed('song_reports', pull('song_reports', org), 2);
    for (final band in myBands) {
      await timed(
        'setlists $band',
        pull('setlists', 'band = "$band" && revision > 0'),
        10,
      );
    }
    final total = times.values.reduce((a, b) => a + b);
    printOnFailure('$times');
    // Far more than it takes (about 0.1 s); before, single requests took
    // longer than this whole budget or timed out.
    expect(total, lessThan(3000), reason: '$times');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
