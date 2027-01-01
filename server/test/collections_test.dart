import 'dart:io';

import 'package:setding_server/pocketbase_harness.dart';
import 'package:test/test.dart';

/// The lists of `pb_hooks/lib/collections.js` against the schema (#2036): a
/// new collection that is missing in one of them would silently get no
/// revision, or stay when its organization, band or song is deleted.
void main() {
  final source = File('pb_hooks/lib/collections.js').readAsStringSync();

  /// The collection names of the list [name], for a list of pairs the first
  /// of each pair.
  Set<String> list(String name) {
    final body = RegExp(
      'const $name = \\[(.*?)\\n?\\];',
      dotAll: true,
    ).firstMatch(source)!.group(1)!;
    final names = body.contains('[')
        ? RegExp(r'\["(\w+)"').allMatches(body)
        : RegExp(r'"(\w+)"').allMatches(body);
    return {for (final m in names) m.group(1)!};
  }

  final synced = list('SYNCED');

  /// The fields of every collection, and what its relations point to.
  final fields = <String, Set<String>>{};
  final relations = <String, Map<String, String>>{};

  setUpAll(() async {
    final pb = await PocketBase.start();
    addTearDown(pb.stop);
    final r = await pb.superuser.send('GET', '/api/collections?perPage=200');
    r.expectStatus(200);
    final all = (r.json['items'] as List)
        .cast<Map<String, dynamic>>()
        .where((c) => c['system'] != true)
        .toList();
    final names = {for (final c in all) c['id']: c['name'] as String};
    for (final c in all) {
      final own = (c['fields'] as List).cast<Map<String, dynamic>>();
      final name = c['name'] as String;
      fields[name] = {for (final f in own) f['name'] as String};
      relations[name] = {
        for (final f in own)
          if (f['type'] == 'relation')
            f['name'] as String: names[f['collectionId']]!,
      };
    }
  });

  Set<String> withField(String field) => {
    for (final MapEntry(:key, :value) in fields.entries)
      if (value.contains(field)) key,
  };

  Set<String> related(String field, String to) => {
    for (final MapEntry(:key, :value) in relations.entries)
      if (value[field] == to) key,
  };

  test('every collection with a revision is synced', () {
    expect(synced, withField('revision'));
  });

  test('what belongs to a song is deleted with it', () {
    // Attachments and personal PDFs stay as they are and are purged with
    // their song (ADR-0044); so is the change history (ADR-0092).
    expect({
      ...list('WITH_SONG'),
      ...list('FILES'),
      'song_changes',
    }, related('song', 'songs'));
  });

  test('what belongs to a band is deleted with it', () {
    // Its sets go to the trash, its invitations are revoked (`bands.js`).
    expect({
      ...list('WITH_BAND'),
      'setlists',
      'invites',
    }, related('band', 'bands'));
  });

  test('what belongs to an organization is purged with it', () {
    expect(list('PURGED_WITH_ORGANIZATION'), {
      ...related('organization', 'organizations'),
      ...related('band', 'bands'),
      ...related('song', 'songs'),
    });
    // The rest is not deleted when an organization closes: nobody but its
    // admins sees it any more (ADR-0044).
    expect(
      related(
        'organization',
        'organizations',
      ).difference(list('WITH_ORGANIZATION')),
      {
        'contacts',
        'invites',
        'org_memberships',
        'personal_attachments',
        'song_changes',
        'song_reports',
      },
    );
  });

  test('every collection of the trash can be purged', () {
    // Bands and organizations have their own purge, reports go with their
    // song.
    expect({
      ...list('TRASH'),
      'bands',
      'organizations',
      'song_reports',
    }, withField('purged'));
  });

  test('every collection with a counted file has a storage limit', () {
    expect(list('FILES'), withField('size_bytes'));
  });

  test('no hook has its own list of collections', () {
    final known = fields.keys.toSet();
    final own = <String>[];
    for (final file in Directory(
      'pb_hooks',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.js') || file.path.endsWith('/collections.js')) {
        continue;
      }
      // Two or more names in a row: an array or the end of a registration.
      final lists = RegExp(
        r'"(\w+)"(?:,\s*"(\w+)")+',
      ).allMatches(file.readAsStringSync());
      for (final m in lists) {
        final names = RegExp(
          r'"(\w+)"',
        ).allMatches(m.group(0)!).map((n) => n.group(1)!);
        if (names.every(known.contains)) own.add('${file.path}: ${m.group(0)}');
      }
    }
    expect(own, isEmpty, reason: 'use lib/collections.js');
  });
}
