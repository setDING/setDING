// Limits on the number and the text of records outside the storage limit and report
// screenshots counted against it (ADR-0070, issue #1619).
import 'package:setding_server/pocketbase_harness.dart';
import 'package:test/test.dart';

import 'support/fixtures.dart';

const _kb = 1024;

/// A PNG signature padded to [size] bytes; PocketBase detects the type from
/// the first bytes.
List<int> _png(int size) {
  const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  return [...signature, ...List<int>.filled(size - signature.length, 0)];
}

Map<String, dynamic> _report(String org, Object? song) => {
  'id': uuid(),
  'song': song,
  'organization': org,
  'category': 'chords',
  'comment': 'c',
};

Map<String, dynamic> _set(String band) => {
  'id': uuid(),
  'band': band,
  'name': 'Set',
  'items': <dynamic>[],
};

Map<String, dynamic> _annotation(User user, Object? song) => {
  'id': uuid(),
  'user': user.id,
  'song': song,
  'data': {
    's1': {'tool': 'pen', 'color': 'red', 'pts': 'AAAA'},
  },
};

Future<Response> _reportWithScreenshot(
  Client client,
  String org,
  Object? song,
  int size,
) => client.postMultipart(
  'song_reports',
  {'id': uuid(), 'organization': org, 'song': '$song', 'category': 'chords'},
  fileField: 'screenshot',
  bytes: _png(size),
  filename: 'shot.png',
  contentType: 'image/png',
);

void _expectLimitReached(Response r) {
  expect(r.status, 400, reason: '${r.json}');
  final id = (r.json['data'] as Map<String, dynamic>)['id'] as Map;
  expect(id['code'], 'record_limit_reached');
}

Future<Map<String, dynamic>> _storage(Client client, String org) async {
  final r = await client.send('GET', '/api/setding/organizations/$org/storage');
  r.expectStatus(200);
  return r.json;
}

void main() {
  group('with limits of 3', () {
    late PocketBase pb;

    setUpAll(
      () async => pb = await PocketBase.start(
        environment: {
          'SETDING_MAX_SONGS_PER_ORGANIZATION': '3',
          'SETDING_MAX_SETS_PER_BAND': '3',
          'SETDING_MAX_OPEN_REPORTS_PER_MEMBER': '3',
          'SETDING_MAX_ANNOTATIONS_PER_MEMBER': '3',
        },
      ),
    );
    tearDownAll(() => pb.stop());

    test('songs per organization: deleted ones count until they are '
        'purged, other organizations do not', () async {
      final f = await BandFixture.create(pb);
      final other = await BandFixture.create(pb);
      await other.createSong(other.admin);
      final songs = [for (var i = 0; i < 3; i++) await f.createSong(f.admin)];
      final refused = {
        'id': uuid(),
        'organization': f.orgId,
        'title': 'One too many',
      };
      _expectLimitReached(await f.admin.post('songs', refused));
      expect((await pb.superuser.view('songs', refused['id']!)).status, 404);
      // In the trash it still takes its place.
      (await f.admin.patch('songs', songs.first['id'] as String, {
        'deleted': true,
        'revision': songs.first['revision'],
      })).expectStatus(200);
      _expectLimitReached(await f.admin.post('songs', refused));
      (await pb.superuser.patch('songs', songs.first['id'] as String, {
        'purged': true,
      })).expectStatus(200);
      (await f.admin.post('songs', refused)).expectStatus(200);
      // The operator is not limited.
      (await pb.superuser.post('songs', {
        'id': uuid(),
        'organization': f.orgId,
        'title': 'By the operator',
      })).expectStatus(200);
    });

    test('parallel creates at the limit: only as many as fit', () async {
      final f = await BandFixture.create(pb);
      final results = await Future.wait([
        for (var i = 0; i < 6; i++)
          f.admin.post('songs', {
            'id': uuid(),
            'organization': f.orgId,
            'title': 'Song $i',
          }),
      ]);
      expect(results.where((r) => r.status == 200), hasLength(3));
      expect(
        await pb.superuser.list('songs', filter: 'organization = "${f.orgId}"'),
        hasLength(3),
      );
    });

    test('sets per band', () async {
      final f = await BandFixture.create(pb);
      for (var i = 0; i < 3; i++) {
        (await f.admin.post('setlists', _set(f.id))).expectStatus(200);
      }
      final refused = _set(f.id);
      _expectLimitReached(await f.admin.post('setlists', refused));
      expect(
        (await pb.superuser.view('setlists', refused['id'] as String)).status,
        404,
      );
    });

    test('open reports per member and organization: a resolved report '
        'makes room, other members are not affected', () async {
      final f = await BandFixture.create(pb);
      final song = (await f.createSong(f.admin))['id'];
      final reports = <Response>[];
      for (var i = 0; i < 3; i++) {
        final r = await f.member.post('song_reports', _report(f.orgId, song));
        r.expectStatus(200);
        reports.add(r);
      }
      final refused = _report(f.orgId, song);
      _expectLimitReached(await f.member.post('song_reports', refused));
      expect(
        (await pb.superuser.view(
          'song_reports',
          refused['id'] as String,
        )).status,
        404,
      );
      (await f.admin.post(
        'song_reports',
        _report(f.orgId, song),
      )).expectStatus(200);
      (await f.admin.patch('song_reports', reports.first.json['id'] as String, {
        'status': 'resolved',
      })).expectStatus(200);
      (await f.member.post('song_reports', refused)).expectStatus(200);
    });

    test('reporting and withdrawing in turn does not get around the limit, '
        'nor does resolving the own reports', () async {
      final f = await BandFixture.create(pb, memberIsLibrarian: true);
      final song = (await f.createSong(f.admin))['id'];
      late String withdrawn;
      for (final status in ['withdrawn', 'withdrawn', 'resolved']) {
        final r = await f.member.post('song_reports', _report(f.orgId, song));
        r.expectStatus(200);
        withdrawn = r.json['id'] as String;
        (await f.member.patch('song_reports', withdrawn, {
          'status': status,
        })).expectStatus(200);
      }
      _expectLimitReached(
        await f.member.post('song_reports', _report(f.orgId, song)),
      );
    });

    test('annotations per member and organization', () async {
      final f = await BandFixture.create(pb);
      final songs = [
        for (var i = 0; i < 2; i++) (await f.createSong(f.admin))['id'],
      ];
      final last = await pb.superuser.post('songs', {
        'id': uuid(),
        'organization': f.orgId,
        'title': 'Third',
      });
      last.expectStatus(200);
      final fourth = await pb.superuser.post('songs', {
        'id': uuid(),
        'organization': f.orgId,
        'title': 'Fourth',
      });
      fourth.expectStatus(200);
      for (final song in [...songs, last.json['id']]) {
        (await f.member.post(
          'annotations',
          _annotation(f.member, song),
        )).expectStatus(200);
      }
      _expectLimitReached(
        await f.member.post(
          'annotations',
          _annotation(f.member, fourth.json['id']),
        ),
      );
      expect(await f.member.list('annotations'), hasLength(3));
      (await f.admin.post(
        'annotations',
        _annotation(f.admin, fourth.json['id']),
      )).expectStatus(200);
    });
  });

  group('with 1 MB of text', () {
    late PocketBase pb;

    setUpAll(
      () async => pb = await PocketBase.start(
        environment: {
          'SETDING_MAX_SONG_TEXT_MB': '1',
          'SETDING_MAX_SET_DATA_MB': '1',
          'SETDING_MAX_PERSONAL_DATA_MB': '1',
        },
      ),
    );
    tearDownAll(() => pb.stop());

    void expectRefused(Response r) {
      expect(r.status, 400, reason: '${r.json}');
      expect(r.field('data.id.code'), 'text_limit_reached');
    }

    Map<String, dynamic> song(BandFixture f, int bytes) => {
      'id': uuid(),
      'organization': f.orgId,
      'title': 'Song',
      // Two bytes each.
      'chordpro': 'ä' * (bytes ~/ 2),
    };

    Map<String, dynamic> stroke(int bytes, [String id = 's1']) => {
      id: {'tool': 'pen', 'color': 'red', 'pts': 'A' * bytes},
    };

    test('songs per organization: what grows is refused, tidying up is '
        'not', () async {
      final f = await BandFixture.create(pb);
      final first = await f.admin.post('songs', song(f, 600 * _kb));
      first.expectStatus(200);
      expectRefused(await f.admin.post('songs', song(f, 600 * _kb)));
      final second = await f.admin.post('songs', song(f, 400 * _kb));
      second.expectStatus(200);
      final id = second.json['id'] as String;
      expectRefused(
        await f.admin.patch('songs', id, {
          'chordpro': 'x' * (500 * _kb),
          'revision': second.json['revision'],
        }),
      );
      final stored = await pb.superuser.view('songs', id);
      expect((stored.json['chordpro'] as String).length, 200 * _kb);
      // The operator lowered the limit, or wrote more.
      (await pb.superuser.post('songs', song(f, 600 * _kb))).expectStatus(200);
      final renamed = await f.admin.patch('songs', id, {
        'title': 'Renamed',
        'revision': second.json['revision'],
      });
      renamed.expectStatus(200);
      (await f.admin.patch('songs', id, {
        'chordpro': 'short',
        'revision': renamed.json['revision'],
      })).expectStatus(200);
      // Other organizations are not affected.
      final other = await BandFixture.create(pb);
      (await other.admin.post(
        'songs',
        song(other, 600 * _kb),
      )).expectStatus(200);
    });

    test('sets per band', () async {
      final f = await BandFixture.create(pb);
      Map<String, dynamic> set(int bytes) => {
        ..._set(f.id),
        'items': [
          {'id': uuid(), 'type': 'break', 'title': 'x' * bytes},
        ],
      };
      (await f.admin.post('setlists', set(600 * _kb))).expectStatus(200);
      expectRefused(await f.admin.post('setlists', set(600 * _kb)));
    });

    test('annotations and adjustments of a person in an organization, also '
        'strokes added later', () async {
      final f = await BandFixture.create(pb);
      final one = (await f.createSong(f.admin))['id'];
      final two = (await f.createSong(f.admin))['id'];
      final first = await f.member.post('annotations', {
        ..._annotation(f.member, one),
        'data': stroke(600 * _kb),
      });
      first.expectStatus(200);
      expectRefused(
        await f.member.post('annotations', {
          ..._annotation(f.member, two),
          'data': stroke(600 * _kb),
        }),
      );
      final small = await f.member.post(
        'annotations',
        _annotation(f.member, two),
      );
      small.expectStatus(200);
      // The server merges the strokes: each request is small enough alone.
      Future<Response> add(String id) => f.member.patch(
        'annotations',
        small.json['id'] as String,
        {'data': stroke(220 * _kb, id)},
      );
      (await add('s2')).expectStatus(200);
      expectRefused(await add('s3'));
      for (var i = 0; i < 2; i++) {
        final r = await f.member.post('overlays', {
          'id': uuid(),
          'user': f.member.id,
          'song': [one, two][i],
          'data': {'note': 'x' * (90 * _kb)},
        });
        r.expectStatus(200);
      }
      final third = (await f.createSong(f.admin))['id'];
      expectRefused(
        await f.member.post('overlays', {
          'id': uuid(),
          'user': f.member.id,
          'song': third,
          'data': {'note': 'x' * (90 * _kb)},
        }),
      );
      // Other people are not affected.
      (await f.admin.post('annotations', {
        ..._annotation(f.admin, one),
        'data': stroke(600 * _kb),
      })).expectStatus(200);
    });

    test('parallel creates: only as many as fit', () async {
      final f = await BandFixture.create(pb);
      final results = await Future.wait([
        for (var i = 0; i < 6; i++) f.admin.post('songs', song(f, 300 * _kb)),
      ]);
      expect(results.where((r) => r.status == 200), hasLength(3));
    });
  });

  test('0 and off switch a limit off', () async {
    for (final value in ['0', 'off']) {
      final pb = await PocketBase.start(
        environment: {
          'SETDING_MAX_SETS_PER_BAND': value,
          'SETDING_MAX_SONGS_PER_ORGANIZATION': '1',
        },
      );
      addTearDown(pb.stop);
      final f = await BandFixture.create(pb);
      for (var i = 0; i < 3; i++) {
        (await f.admin.post('setlists', _set(f.id))).expectStatus(200);
      }
    }
  });

  test('an invalid limit stops the start with a message', () async {
    for (final value in ['lots', '-1', '1.5']) {
      await expectLater(
        PocketBase.start(environment: {'SETDING_MAX_SETS_PER_BAND': value}),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('SETDING_MAX_SETS_PER_BAND must be a whole number'),
          ),
        ),
      );
    }
  });

  group('report screenshots count against the storage limit', () {
    late PocketBase pb;

    setUpAll(
      () async => pb = await PocketBase.start(
        environment: {'SETDING_ORG_STORAGE_LIMIT_MB': '1'},
      ),
    );
    tearDownAll(() => pb.stop());

    test('withdrawing a report removes its screenshot', () async {
      final f = await BandFixture.create(pb);
      final song = (await f.createSong(f.admin))['id'];
      final r = await _reportWithScreenshot(f.member, f.orgId, song, 300 * _kb);
      r.expectStatus(200);
      expect((await _storage(f.admin, f.orgId))['used_bytes'], 300 * _kb);
      final id = r.json['id'] as String;
      // Only by withdrawing.
      final cleared = await f.member.patch('song_reports', id, {
        'screenshot': '',
      });
      expect(cleared.status, 400);
      final gone = await f.member.patch('song_reports', id, {
        'status': 'withdrawn',
      });
      gone.expectStatus(200);
      expect(gone.json['screenshot'], '');
      expect(gone.json['screenshot_bytes'], 0);
      expect((await _storage(f.admin, f.orgId))['used_bytes'], 0);
      final file = await pb.superuser.send(
        'GET',
        '/api/files/song_reports/$id/${r.json['screenshot']}',
      );
      expect(file.status, 404);
    });

    test('the size is set by the server and shows in the usage; a '
        'screenshot that does not fit is left out', () async {
      final f = await BandFixture.create(pb);
      final song = (await f.createSong(f.admin))['id'];
      final first = await f.member.postMultipart(
        'song_reports',
        {
          'id': uuid(),
          'organization': f.orgId,
          'song': song,
          'category': 'chords',
          'screenshot_bytes': '7',
        },
        fileField: 'screenshot',
        bytes: _png(300 * _kb),
        filename: 'shot.png',
        contentType: 'image/png',
      );
      first.expectStatus(200);
      expect(first.json['screenshot_bytes'], 300 * _kb);
      // Users cannot change it afterwards.
      (await f.member.patch('song_reports', first.json['id'] as String, {
        'screenshot_bytes': 1,
        'comment': 'changed',
      })).expectStatus(200);
      expect(
        (await pb.superuser.view(
          'song_reports',
          first.json['id'] as String,
        )).json['screenshot_bytes'],
        300 * _kb,
      );
      for (var i = 0; i < 2; i++) {
        final r = await _reportWithScreenshot(
          f.member,
          f.orgId,
          song,
          300 * _kb,
        );
        r.expectStatus(200);
        expect(r.json['screenshot'], isNotEmpty);
      }
      expect((await _storage(f.admin, f.orgId))['used_bytes'], 900 * _kb);
      // 900 KB of 1 MB are used: the report is kept without its screenshot.
      final full = await _reportWithScreenshot(
        f.member,
        f.orgId,
        song,
        300 * _kb,
      );
      full.expectStatus(200);
      expect(full.json['screenshot'], '');
      expect(full.json['screenshot_bytes'], 0);
      // Neither does one that is added later.
      final later = await f.member.patchMultipart(
        'song_reports',
        full.json['id'] as String,
        const {},
        fileField: 'screenshot',
        bytes: _png(300 * _kb),
        filename: 'shot.png',
        contentType: 'image/png',
      );
      later.expectStatus(200);
      expect(later.json['screenshot'], '');
      expect((await _storage(f.admin, f.orgId))['used_bytes'], 900 * _kb);
      // A smaller one fits.
      final small = await f.member.patchMultipart(
        'song_reports',
        full.json['id'] as String,
        const {},
        fileField: 'screenshot',
        bytes: _png(100 * _kb),
        filename: 'shot.png',
        contentType: 'image/png',
      );
      small.expectStatus(200);
      expect(small.json['screenshot'], isNotEmpty);
      expect(small.json['screenshot_bytes'], 100 * _kb);
      expect((await _storage(f.admin, f.orgId))['used_bytes'], 1000 * _kb);
    });
  });

  test('the migration fills in screenshot_bytes', () async {
    var pb = await PocketBase.start(
      migrationsBefore: '1798100000_screenshot_bytes.js',
    );
    addTearDown(() => pb.stop());
    final f = await BandFixture.create(pb);
    final song = (await f.createSong(f.admin))['id'];
    final withShot = await _reportWithScreenshot(
      f.member,
      f.orgId,
      song,
      200 * _kb,
    );
    withShot.expectStatus(200);
    final without = await f.member.post('song_reports', _report(f.orgId, song));
    without.expectStatus(200);

    pb = await pb.upgrade();
    expect(
      (await pb.superuser.view(
        'song_reports',
        withShot.json['id'] as String,
      )).json['screenshot_bytes'],
      200 * _kb,
    );
    expect(
      (await pb.superuser.view(
        'song_reports',
        without.json['id'] as String,
      )).json['screenshot_bytes'],
      0,
    );
  });
}
