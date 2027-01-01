import 'dart:convert';

import 'package:setding_server/pocketbase_harness.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

final _pdf = utf8.encode(
  '%PDF-1.4\n1 0 obj << /Type /Catalog >> endobj\ntrailer << /Root 1 0 R >>\n%%EOF\n',
);

/// The change history of songs (ADR-0092, #2212).
void main() {
  late PocketBase pb;

  setUpAll(() async => pb = await PocketBase.start());
  tearDownAll(() => pb.stop());

  String path(String org, {String? song, Object? before}) => Uri(
    path: '/api/setding/song-changes/$org',
    queryParameters: {'song': ?song, 'before': ?before?.toString()},
  ).toString();

  Future<List<Map<String, dynamic>>> changes(
    Client client,
    String org, {
    String? song,
  }) async {
    final r = await client.send('GET', path(org, song: song));
    r.expectStatus(200);
    return (r.json['changes'] as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> edit(
    Client client,
    Map<String, dynamic> song,
    Map<String, dynamic> body,
  ) async {
    final r = await client.patch('songs', song['id'] as String, {
      'revision': song['revision'],
      ...body,
    });
    r.expectStatus(200);
    return r.json;
  }

  Future<Map<String, dynamic>> attach(
    Client client,
    String org,
    Object? song,
  ) async {
    final r = await client.postMultipart(
      'attachments',
      {
        'id': uuid(),
        'organization': org,
        'song': '$song',
        'name': 'Score',
        'pages': '1',
        'size_bytes': '${_pdf.length}',
      },
      fileField: 'file',
      bytes: _pdf,
      filename: 'score.pdf',
      contentType: 'application/pdf',
    );
    r.expectStatus(200);
    return r.json;
  }

  test('every change names the person, the time and the text before', () async {
    final f = await BandFixture.create(pb, memberIsLibrarian: true);
    final created = await f.createSong(f.admin, title: 'One');
    final other = await f.createSong(f.admin, title: 'Other');
    final edited = await edit(f.member, created, {
      'chordpro': '{title: One}\n[D]Hello',
    });
    // No change of the text: the review status, the language, the same text.
    await edit(f.admin, edited, {'review_state': 'to_review'});
    await edit(f.admin, edited, {'language': 'en'});
    await edit(f.admin, edited, {'chordpro': '{title: One}\n[D]Hello'});

    final list = await changes(f.member, f.orgId, song: '${created['id']}');
    expect([for (final c in list) c['kind']], ['text', 'created']);
    expect(list.first['user'], f.member.id);
    expect(list.first['chordpro'], '{title: One}\n[D]Hello');
    expect(list.first['previous'], {
      'title': 'One',
      'chordpro': '{title: One}\n[C]Hello [G]world',
    });
    expect(
      DateTime.now().difference(DateTime.parse(list.first['at'] as String)),
      lessThan(const Duration(minutes: 1)),
    );
    expect(list.last['user'], f.admin.id);
    expect(list.last['previous'], isNull);

    // All songs of the library, newest first.
    final all = await changes(f.member, f.orgId);
    expect(
      [for (final c in all) c['song']],
      [created['id'], other['id'], created['id']],
    );
  });

  test('a refused change leaves no entry', () async {
    final f = await BandFixture.create(pb);
    final song = await f.createSong(f.admin);
    final refused = await f.member.patch('songs', song['id'] as String, {
      'revision': song['revision'],
      'chordpro': 'x',
    });
    expect(refused.status, isNot(200));
    await edit(f.admin, song, {'chordpro': 'y'});
    final conflict = await f.admin.patch('songs', song['id'] as String, {
      'revision': song['revision'],
      'chordpro': 'z',
    });
    expect(conflict.status, 409);
    final list = await changes(f.admin, f.orgId);
    expect([for (final c in list) c['chordpro']], ['y', song['chordpro']]);
  });

  test('attachments added and removed, not renamed', () async {
    final f = await BandFixture.create(pb);
    final song = await f.createSong(f.admin);
    final a = await attach(f.admin, f.orgId, song['id']);
    Future<void> patch(Map<String, dynamic> body) async => (await f.admin.patch(
      'attachments',
      a['id'] as String,
      body,
    )).expectStatus(200);
    await patch({'name': 'Lead sheet'});
    await patch({'deleted': true});
    final list = await changes(f.member, f.orgId);
    expect(
      [for (final c in list) (c['kind'], c['attachment'], c['user'])],
      [
        ('attachment_removed', 'Lead sheet', f.admin.id),
        ('attachment_added', 'Score', f.admin.id),
        ('created', null, f.admin.id),
      ],
    );
  });

  test('closing and restoring the organization is no change', () async {
    final f = await BandFixture.create(pb);
    final song = await f.createSong(f.admin);
    await attach(f.admin, f.orgId, song['id']);
    (await f.admin.delete('organizations', f.orgId)).expectStatus(204);
    // Nobody reads it while it is closed.
    (await f.admin.send('GET', path(f.orgId))).expectStatus(404);
    (await f.admin.patch('organizations', f.orgId, {
      'deleted': false,
    })).expectStatus(200);
    expect(await changes(f.admin, f.orgId), hasLength(2));
  });

  test('only members of the organization read it, nobody writes it', () async {
    final f = await BandFixture.create(pb);
    final other = await BandFixture.create(pb);
    final song = await f.createSong(f.admin);
    final id = '${song['id']}';
    for (final client in [f.outsider, other.admin]) {
      (await client.send('GET', path(f.orgId))).expectStatus(404);
      (await client.send('GET', path(f.orgId, song: id))).expectStatus(404);
    }
    (await pb.guest.send('GET', path(f.orgId))).expectStatus(401);
    // Not through the own organization either.
    expect(await changes(other.admin, other.orgId, song: id), isEmpty);
    (await f.admin.send('GET', path(f.orgId, before: 'x'))).expectStatus(400);

    final stored = (await pb.superuser.list(
      'song_changes',
      filter: 'song = "$id"',
    )).single;
    final entry = stored['id'] as String;
    for (final client in [f.admin, f.member, f.outsider, pb.guest]) {
      final list = await client.send(
        'GET',
        '/api/collections/song_changes/records',
      );
      expect(list.status, 403);
      expect((await client.view('song_changes', entry)).status, 403);
      expect(
        (await client.post('song_changes', {
          'song': id,
          'organization': f.orgId,
          'kind': 'text',
          'at': '2026-01-01 00:00:00.000Z',
        })).status,
        403,
      );
      expect(
        (await client.patch('song_changes', entry, {'chordpro': 'x'})).status,
        403,
      );
      expect((await client.delete('song_changes', entry)).status, 403);
    }
    expect(await pb.superuser.list('song_changes', filter: 'song = "$id"'), [
      stored,
    ]);

    // Somebody who left the organization no longer reads it.
    final membership = (await pb.superuser.list(
      'org_memberships',
      filter: 'organization = "${f.orgId}" && user = "${f.member.id}"',
    )).single;
    (await f.admin.patch('org_memberships', membership['id'] as String, {
      'deleted': true,
    })).expectStatus(200);
    (await f.member.send('GET', path(f.orgId))).expectStatus(404);
  });

  test('the trash hides the history, the purge removes it', () async {
    final f = await BandFixture.create(pb);
    final song = await f.createSong(f.admin);
    final id = '${song['id']}';
    final deleted = await edit(f.admin, song, {'deleted': true});
    expect(await changes(f.admin, f.orgId), isEmpty);
    final restored = await edit(f.admin, deleted, {'deleted': false});
    expect(await changes(f.admin, f.orgId), hasLength(1));
    final again = await edit(f.admin, restored, {'deleted': true});
    await edit(f.admin, again, {'purged': true});
    expect(
      await pb.superuser.list('song_changes', filter: 'song = "$id"'),
      isEmpty,
    );
  });

  test('pages of 30, each entry once', () async {
    final f = await BandFixture.create(pb);
    var song = await f.createSong(f.admin);
    for (var i = 0; i < 34; i++) {
      song = await edit(f.admin, song, {'chordpro': 'v$i'});
    }
    final seen = <Object?>[];
    Object? before;
    var pages = 0;
    do {
      final r = await f.admin.send('GET', path(f.orgId, before: before));
      r.expectStatus(200);
      seen.addAll([
        for (final c in r.json['changes'] as List) (c as Map)['chordpro'],
      ]);
      before = r.json['next'];
      pages++;
    } while (before != null);
    expect(pages, 2);
    expect(seen, [
      for (var i = 33; i >= 0; i--) 'v$i',
      '{title: Song}\n[C]Hello [G]world',
    ]);
  });

  test('a deleted account stays as an entry without a person', () async {
    final f = await BandFixture.create(pb, memberIsLibrarian: true);
    await edit(f.member, await f.createSong(f.admin), {'chordpro': 'x'});
    (await pb.superuser.delete('users', f.member.id)).expectStatus(204);
    expect((await changes(f.admin, f.orgId)).first['user'], '');
  });

  test('songs from before the history start with a baseline', () async {
    var old = await PocketBase.start(
      migrationsBefore: '1799100000_song_changes.js',
    );
    addTearDown(() => old.stop());
    final f = await BandFixture.create(old);
    final song = await f.createSong(f.admin);
    old = await old.upgrade();
    final r = await old.guest.send(
      'POST',
      '/api/collections/users/auth-with-password',
      body: {
        'identity': (await old.superuser.view(
          'users',
          f.admin.id,
        )).json['email'],
        'password': 'password-123',
      },
    );
    r.expectStatus(200);
    final admin = User(old, f.admin.id, r.json['token'] as String);
    final id = '${song['id']}';
    final before = await changes(admin, f.orgId, song: id);
    expect(before.single['kind'], 'baseline');
    expect(before.single['user'], f.admin.id);
    expect(before.single['chordpro'], song['chordpro']);
    // Only in the history of the song: it is no change.
    expect(await changes(admin, f.orgId), isEmpty);

    await edit(admin, song, {'chordpro': 'new'});
    final after = (await changes(admin, f.orgId)).single;
    expect((after['previous'] as Map)['chordpro'], song['chordpro']);
  });

  test('over the limit the oldest texts go, the newest stays', () async {
    final small = await PocketBase.start(
      environment: {'SETDING_MAX_SONG_HISTORY_MB': '1'},
    );
    addTearDown(small.stop);
    final f = await BandFixture.create(small);
    var song = await f.createSong(f.admin);
    for (final c in ['a', 'b', 'c']) {
      song = await edit(f.admin, song, {'chordpro': c * 500000});
    }
    final list = await changes(f.admin, f.orgId);
    expect([for (final c in list) (c['chordpro'] as String)[0]], ['c', 'b']);
    expect(list.last['previous'], isNull);
  });
}
