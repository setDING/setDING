// The behaviours of the server that the sync depends on, written once and
// run against the fake of the other tests and against a real PocketBase with
// the repository's schema and hooks (#2046, ADR-0004). A difference between
// the two fails here, so the fake cannot drift from the server.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:setding/sync/engine/annotation_sync.dart';
import 'package:setding/sync/engine/arrangement_sync.dart';
import 'package:setding/sync/engine/overlay_sync.dart';
import 'package:setding/sync/engine/settings_sync.dart';
import 'package:setding/sync/pocketbase_backend.dart';
import 'package:setding/sync/session_store.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding_server/pocketbase_harness.dart';
import 'package:uuid/uuid.dart';

import 'fake_backend.dart';

/// The people of a test: [ann] founded the organization and leads its band,
/// [lib] is a librarian, [pat] plans the band's sets, [bob] is a member of the
/// band and [eve] is in no organization.
enum Person { ann, lib, pat, bob, eve }

/// An organization with a band on one of the two servers.
abstract class World {
  String get org;
  String get band;
  String id(Person p);

  /// The backend with [p] signed in; asked for again before every call.
  SyncBackend as(Person p);

  /// Changes the role of [p] in the organization.
  Future<void> setOrgRole(Person p, OrgRole role) async {
    final organization = (await as(
      Person.ann,
    ).fetchOrganizations()).firstWhere((o) => o.id == org);
    final member = organization.members.firstWhere((m) => m.userId == id(p));
    await as(Person.ann).setOrgMemberRole(member.membershipId, role);
  }

  void dispose();
}

class FakeWorld extends World {
  FakeWorld() {
    server.addBand(
      band,
      'Rock',
      admin: _users[Person.ann]!,
      organizationId: org,
    );
    server.addOrgMember(org, _users[Person.lib]!, OrgRole.librarian);
    server.addMember(band, _users[Person.pat]!, BandRole.planner);
    server.addMember(band, _users[Person.bob]!, BandRole.member);
  }

  final server = FakeSyncBackend();
  final _users = {
    for (final p in Person.values)
      p: AuthUser(id: p.name, email: '${p.name}@example.test', name: p.name),
  };

  @override
  final org = 'org';
  @override
  final band = 'band';
  @override
  String id(Person p) => _users[p]!.id;
  @override
  SyncBackend as(Person p) => server..user = _users[p];
  @override
  void dispose() => server.dispose();
}

class ServerWorld extends World {
  ServerWorld._(this.org, this.band, this._backends);

  static var _n = 0;

  static Future<ServerWorld> create(PocketBase pb) async {
    final url = pb.baseUrl.toString().replaceAll(RegExp(r'/$'), '');
    final run = '${++_n}-${DateTime.now().microsecondsSinceEpoch}';
    final backends = <Person, PocketBaseBackend>{};
    for (final p in Person.values) {
      final backend = PocketBaseBackend(
        serverUrl: url,
        store: MemorySessionStore(),
      );
      await backend.signUp(
        email: '${p.name}$run@setding.test',
        password: 'password-123',
        name: PersonName(firstName: p.name, lastName: 'Test', nickname: p.name),
      );
      backends[p] = backend;
    }
    final band = const Uuid().v4();
    final ann = backends[Person.ann]!;
    await ann.createBand(id: band, name: 'Rock');
    final org = (await ann.fetchOrganizations()).single.id;
    for (final (p, role) in [
      (Person.lib, 'librarian'),
      (Person.pat, 'member'),
      (Person.bob, 'member'),
    ]) {
      (await pb.superuser.post('org_memberships', {
        'user': backends[p]!.currentUser!.id,
        'organization': org,
        'role': role,
      })).expectStatus(200);
    }
    for (final (p, role) in [
      (Person.pat, BandRole.planner),
      (Person.bob, BandRole.member),
    ]) {
      await ann.addBandMember(band, backends[p]!.currentUser!.id, role);
    }
    return ServerWorld._(org, band, backends);
  }

  final Map<Person, PocketBaseBackend> _backends;
  @override
  final String org;
  @override
  final String band;
  @override
  String id(Person p) => _backends[p]!.currentUser!.id;
  @override
  SyncBackend as(Person p) => _backends[p]!;
  @override
  void dispose() {
    for (final b in _backends.values) {
      b.dispose();
    }
  }
}

/// What the sync sees of a call: `ok`, or the kind of the error, whether it
/// is a refusal for good or of a create by the rules, and the codes of the
/// server's answer.
Future<String> outcome(Future<Object?> Function() call) async {
  try {
    await call();
    return 'ok';
  } on BackendException catch (e) {
    final codes = <String>[
      if (e.refused)
        if (e.detail case {'data': final Map<Object?, Object?> data})
          for (final MapEntry(:key, :value) in data.entries)
            if (value case {'code': final Object code}) '$key=$code',
    ];
    return [
      e.kind.name,
      if (e.refused) 'refused',
      if (e.createDenied) 'denied',
      ...codes,
    ].join(' ');
  }
}

const refused = 'notAllowed refused';
const denied = 'server refused denied';
const duplicate = 'server refused id=validation_pk_invalid';

void main() {
  group('the fake', () => contract(() async => FakeWorld()));

  group('the server', () {
    late PocketBase pb;
    setUpAll(() async => pb = await PocketBase.start());
    tearDownAll(() => pb.stop());
    contract(() => ServerWorld.create(pb));
  });
}

void contract(Future<World> Function() create) {
  late World w;
  setUp(() async => w = await create());
  tearDown(() => w.dispose());

  String newId() => const Uuid().v4();

  RemoteSong song(
    String id, {
    String text = '{title: Song}\nLa',
    int revision = 0,
    bool deleted = false,
    bool purged = false,
    DateTime? deletedAt,
  }) => RemoteSong(
    id: id,
    organizationId: w.org,
    title: 'Song',
    chordpro: text,
    revision: revision,
    deleted: deleted,
    deletedAt: deletedAt,
    purged: purged,
  );

  RemoteSet set(
    String id, {
    String name = 'Gig',
    int revision = 0,
    bool deleted = false,
  }) => RemoteSet(
    id: id,
    bandId: w.band,
    name: name,
    revision: revision,
    deleted: deleted,
  );

  RemoteAttachment attachment(
    String id,
    String songId, {
    String name = 'Score',
    bool deleted = false,
    bool purged = false,
    String? owner,
  }) => RemoteAttachment(
    id: id,
    organizationId: w.org,
    songId: songId,
    name: name,
    file: '$id.pdf',
    pages: 1,
    deleted: deleted,
    purged: purged,
    ownerId: owner,
  );
  final pdf = '%PDF-1.4 test'.codeUnits;

  RemoteOverlay overlay(
    Person p,
    String songId,
    Map<String, dynamic> data, {
    Set<String>? changed,
  }) => RemoteOverlay(
    id: OverlaySync.overlayServerId(w.id(p), songId),
    userId: w.id(p),
    songId: songId,
    data: data,
    changedKeys: changed,
  );

  RemoteArrangement arrangement(String songId, {int transpose = 1}) =>
      RemoteArrangement(
        id: ArrangementSync.serverId(w.band, songId),
        bandId: w.band,
        songId: songId,
        transpose: transpose,
      );

  /// A song of Ann on the server.
  Future<RemoteSong> newSong() =>
      w.as(Person.ann).pushSong(song(newId()), create: true);

  group('songs', () {
    test('a new song has a revision, its creator and its editor', () async {
      final s = await newSong();
      expect(s.revision, greaterThan(0));
      expect(s.effectiveContentRevision, s.revision);
      expect((s.createdBy, s.updatedBy), (w.id(Person.ann), w.id(Person.ann)));
      final pulled = await w.as(Person.bob).pullSongs(w.org, 0);
      expect(pulled.map((p) => (p.id, p.revision)), [(s.id, s.revision)]);
      expect(await w.as(Person.bob).pullSongs(w.org, s.revision), isEmpty);
    });

    test('changes come in the order they were saved', () async {
      final a = await newSong();
      final b = await newSong();
      final again = await w
          .as(Person.lib)
          .pushSong(
            song(a.id, text: 'Lo', revision: a.revision),
            create: false,
          );
      expect(again.revision, greaterThan(b.revision));
      expect(
        (again.createdBy, again.updatedBy),
        (w.id(Person.ann), w.id(Person.lib)),
      );
      expect((await w.as(Person.ann).pullSongs(w.org, 0)).map((s) => s.id), [
        b.id,
        a.id,
      ]);
    });

    test('a second create with the same ID is told apart', () async {
      final s = await newSong();
      expect(
        await outcome(
          () => w.as(Person.ann).pushSong(song(s.id), create: true),
        ),
        duplicate,
      );
    });

    test('a change based on an older text is a conflict', () async {
      final s = await newSong();
      await w
          .as(Person.lib)
          .pushSong(
            song(s.id, text: 'Lo', revision: s.revision),
            create: false,
          );
      expect(
        await outcome(
          () => w
              .as(Person.ann)
              .pushSong(
                song(s.id, text: 'Mi', revision: s.revision),
                create: false,
              ),
        ),
        'conflict',
      );
      expect((await w.as(Person.ann).fetchSong(s.id))!.chordpro, 'Lo');
    });

    test('a change of the language is no conflict and keeps the '
        'editor', () async {
      final s = await newSong();
      final linked = await w
          .as(Person.lib)
          .pushSongLink(s.id, SongLinkField.language, 'de');
      expect(linked.revision, greaterThan(s.revision));
      expect(linked.effectiveContentRevision, s.revision);
      expect(linked.updatedBy, w.id(Person.ann));
      expect(
        await outcome(
          () => w
              .as(Person.ann)
              .pushSong(
                song(s.id, text: 'Mi', revision: s.revision),
                create: false,
              ),
        ),
        'ok',
      );
    });

    test('who may not edit the library is refused', () async {
      final s = await newSong();
      for (final p in [Person.bob, Person.pat, Person.eve]) {
        expect(
          await outcome(() => w.as(p).pushSong(song(newId()), create: true)),
          denied,
          reason: '$p creates',
        );
        expect(
          await outcome(
            () => w
                .as(p)
                .pushSong(
                  song(s.id, text: 'Lo', revision: s.revision),
                  create: false,
                ),
          ),
          refused,
          reason: '$p edits',
        );
        expect(
          await outcome(
            () => w.as(p).pushSongLink(s.id, SongLinkField.language, 'de'),
          ),
          refused,
          reason: '$p links',
        );
      }
    });

    test('a role that ends is refused from then on', () async {
      final s = await newSong();
      await w.setOrgRole(Person.lib, OrgRole.member);
      expect(
        await outcome(
          () => w
              .as(Person.lib)
              .pushSong(
                song(s.id, text: 'Lo', revision: s.revision),
                create: false,
              ),
        ),
        refused,
      );
    });

    test('a song the server does not have is refused and not found', () async {
      final id = newId();
      expect(
        await outcome(
          () => w.as(Person.ann).pushSong(song(id, revision: 1), create: false),
        ),
        refused,
      );
      expect(await w.as(Person.ann).fetchSong(id), isNull);
    });

    test('people outside the organization see no song', () async {
      final s = await newSong();
      expect(await w.as(Person.eve).fetchSong(s.id), isNull);
      expect(await w.as(Person.eve).pullSongs(w.org, 0), isEmpty);
    });

    test('deleting takes the adjustments and arrangements along, not the '
        'attachments; restoring brings them back', () async {
      final s = await newSong();
      final a = await w
          .as(Person.ann)
          .pushAttachment(attachment(newId(), s.id), create: true, bytes: pdf);
      await w
          .as(Person.bob)
          .pushOverlay(
            overlay(Person.bob, s.id, {'transpose': 2}),
            create: true,
          );
      await w.as(Person.ann).pushArrangement(arrangement(s.id), create: true);

      Future<List<bool>> deleted() async => [
        (await w.as(Person.ann).fetchSong(s.id))!.deleted,
        (await w.as(Person.bob).pullAttachments(w.org, 0))
            .firstWhere((x) => x.id == a.id)
            .deleted,
        (await w.as(Person.bob).pullOverlays(0)).single.deleted,
        (await w.as(Person.bob).pullArrangements(w.band, 0)).single.deleted,
      ];
      final gone = await w
          .as(Person.lib)
          .pushSong(
            song(s.id, revision: s.revision, deleted: true),
            create: false,
          );
      expect(gone.deletedAt, isNotNull);
      expect(await deleted(), [true, false, true, true]);
      final back = await w
          .as(Person.lib)
          .pushSong(song(s.id, revision: gone.revision), create: false);
      expect(back.deletedAt, isNull);
      expect(await deleted(), [false, false, false, false]);
    });

    test('the time of a deletion is kept from the last day only', () async {
      final now = DateTime.now();
      for (final (sent, kept) in [
        (now.subtract(const Duration(hours: 3)), true),
        (now.subtract(const Duration(days: 35)), false),
        (now.add(const Duration(days: 2)), false),
      ]) {
        final s = await newSong();
        final gone = await w
            .as(Person.ann)
            .pushSong(
              song(s.id, revision: s.revision, deleted: true, deletedAt: sent),
              create: false,
            );
        final expected = kept ? sent : DateTime.now();
        expect(
          gone.deletedAt!.difference(expected).inSeconds.abs(),
          lessThan(60),
          reason: '$sent',
        );
      }
    });

    test('a purged song keeps nothing and stays deleted', () async {
      final s = await newSong();
      final gone = await w
          .as(Person.ann)
          .pushSong(
            song(s.id, revision: s.revision, deleted: true),
            create: false,
          );
      final purged = await w
          .as(Person.ann)
          .pushSong(
            song(s.id, revision: gone.revision, deleted: true, purged: true),
            create: false,
          );
      expect(
        (purged.deleted, purged.purged, purged.chordpro),
        (true, true, ''),
      );
      expect(
        await outcome(
          () => w
              .as(Person.ann)
              .pushSong(song(s.id, revision: purged.revision), create: false),
        ),
        'server refused deleted=purged',
      );
    });
  });

  group('change history (ADR-0092)', () {
    test(
      'names who changed the text and the attachments, newest first',
      () async {
        final s = await newSong();
        await w
            .as(Person.lib)
            .pushSong(
              song(s.id, text: 'Lo', revision: s.revision),
              create: false,
            );
        final a = attachment(newId(), s.id);
        await w.as(Person.lib).pushAttachment(a, create: true, bytes: pdf);
        final other = await newSong();
        final page = await w
            .as(Person.bob)
            .fetchSongChanges(w.org, songId: s.id);
        expect(page.next, isNull);
        expect(
          [for (final c in page.changes) (c.kind, c.userId, c.attachment)],
          [
            (SongChangeKind.attachmentAdded, w.id(Person.lib), a.name),
            (SongChangeKind.text, w.id(Person.lib), null),
            (SongChangeKind.created, w.id(Person.ann), null),
          ],
        );
        expect(page.changes[1].chordpro, 'Lo');
        expect(page.changes[1].previous, (
          title: s.title,
          chordpro: s.chordpro,
        ));
        expect(page.changes[2].previous, isNull);
        final all = await w.as(Person.bob).fetchSongChanges(w.org);
        expect(all.changes.first.songId, other.id);
        expect(all.changes, hasLength(4));
      },
    );

    test('comes in pages', () async {
      var s = await newSong();
      final text = s.chordpro;
      for (var i = 0; i < 31; i++) {
        s = await w
            .as(Person.ann)
            .pushSong(
              song(s.id, text: 'v$i', revision: s.revision),
              create: false,
            );
      }
      final first = await w.as(Person.ann).fetchSongChanges(w.org);
      expect(first.changes, hasLength(30));
      final second = await w
          .as(Person.ann)
          .fetchSongChanges(w.org, before: first.next);
      expect(second.changes.map((c) => c.chordpro), ['v0', text]);
      expect(second.next, isNull);
    });

    test('is for members of the organization only', () async {
      await newSong();
      await expectLater(
        w.as(Person.eve).fetchSongChanges(w.org),
        throwsA(
          isA<BackendException>().having(
            (e) => e.kind,
            'kind',
            BackendErrorKind.notAllowed,
          ),
        ),
      );
    });
  });

  group('sets', () {
    test('leaders and planners change them, members do not', () async {
      final s = await w.as(Person.pat).pushSet(set(newId()), create: true);
      expect(s.updatedBy, w.id(Person.pat));
      expect((await w.as(Person.bob).pullSets(w.band, 0)).map((x) => x.id), [
        s.id,
      ]);
      for (final p in [Person.bob, Person.lib, Person.eve]) {
        expect(
          await outcome(() => w.as(p).pushSet(set(newId()), create: true)),
          denied,
          reason: '$p creates',
        );
        expect(
          await outcome(
            () =>
                w.as(p).pushSet(set(s.id, revision: s.revision), create: false),
          ),
          refused,
          reason: '$p edits',
        );
      }
    });

    test('a change based on an older version is a conflict, one without a '
        'base wins', () async {
      final s = await w.as(Person.ann).pushSet(set(newId()), create: true);
      await w
          .as(Person.pat)
          .pushSet(
            set(s.id, name: 'Second', revision: s.revision),
            create: false,
          );
      expect(
        await outcome(
          () => w
              .as(Person.ann)
              .pushSet(
                set(s.id, name: 'Third', revision: s.revision),
                create: false,
              ),
        ),
        'conflict',
      );
      final forced = await w
          .as(Person.ann)
          .pushSet(set(s.id, name: 'Third'), create: false);
      expect(forced.name, 'Third');
    });

    test('plays frozen meanwhile are no conflict and stay (#2136)', () async {
      const item = '11111111-1111-4111-8111-111111111111';
      RemoteSet gig(String id, String name, int revision, {String? key}) =>
          RemoteSet(
            id: id,
            bandId: w.band,
            name: name,
            revision: revision,
            items: [
              RemoteSetItem.fromJson({
                'id': item,
                'type': 'break',
                'played': ?(key == null ? null : {'key': key}),
              }),
            ],
          );
      final s = await w
          .as(Person.ann)
          .pushSet(gig(newId(), 'Gig', 0), create: true);
      await w
          .as(Person.pat)
          .pushSet(gig(s.id, 'Gig', s.revision, key: 'D'), create: false);
      final byHand = await w
          .as(Person.ann)
          .pushSet(gig(s.id, 'By hand', s.revision), create: false);
      expect(byHand.name, 'By hand');
      expect(byHand.items.single.played?.key, 'D');
    });

    test('a second create and an unknown set are told apart', () async {
      final s = await w.as(Person.ann).pushSet(set(newId()), create: true);
      expect(
        await outcome(() => w.as(Person.ann).pushSet(set(s.id), create: true)),
        duplicate,
      );
      expect(
        await outcome(
          () => w
              .as(Person.ann)
              .pushSet(set(newId(), revision: 1), create: false),
        ),
        refused,
      );
    });
  });

  group('attachments', () {
    test('the server stores the file, its size and its type', () async {
      final s = await newSong();
      final a = await w
          .as(Person.lib)
          .pushAttachment(attachment(newId(), s.id), create: true, bytes: pdf);
      expect(a.sizeBytes, pdf.length);
      expect(a.file, endsWith('.pdf'));
      expect(a.updatedBy, w.id(Person.lib));
      final renamed = await w
          .as(Person.lib)
          .pushAttachment(
            attachment(a.id, s.id, name: 'Lead sheet'),
            create: false,
          );
      expect((renamed.name, renamed.file), ('Lead sheet', a.file));
      expect(renamed.revision, greaterThan(a.revision));
    });

    test('a mistake report of a person outside the organization', () async {
      final s = await newSong();
      Future<String> report(Person p) => outcome(
        () => w
            .as(p)
            .pushSongReport(
              RemoteSongReport(
                id: newId(),
                songId: s.id,
                organizationId: w.org,
                category: 'chords',
                comment: 'Wrong chord',
              ),
              create: true,
            ),
      );
      expect(await report(Person.bob), 'ok');
      expect(await report(Person.eve), denied);
    });

    test('refusals: an unknown song, a second create, no permission, an '
        'unknown attachment', () async {
      final s = await newSong();
      final a = await w
          .as(Person.ann)
          .pushAttachment(attachment(newId(), s.id), create: true, bytes: pdf);
      Future<String> push(Person p, RemoteAttachment x, {bool create = true}) =>
          outcome(
            () => w
                .as(p)
                .pushAttachment(x, create: create, bytes: create ? pdf : null),
          );
      expect(
        await push(Person.ann, attachment(newId(), newId())),
        denied,
        reason: 'the rules find no library of the song the person may edit',
      );
      expect(await push(Person.ann, attachment(a.id, s.id)), duplicate);
      expect(await push(Person.bob, attachment(newId(), s.id)), denied);
      expect(
        await push(Person.bob, attachment(a.id, s.id), create: false),
        refused,
      );
      expect(
        await push(Person.ann, attachment(newId(), s.id), create: false),
        refused,
      );
    });

    test('a purge cannot be undone', () async {
      final s = await newSong();
      final a = await w
          .as(Person.ann)
          .pushAttachment(attachment(newId(), s.id), create: true, bytes: pdf);
      final purged = await w
          .as(Person.lib)
          .pushAttachment(
            attachment(a.id, s.id, deleted: true, purged: true),
            create: false,
          );
      expect((purged.deleted, purged.purged), (true, true));
      expect(
        await outcome(
          () => w
              .as(Person.ann)
              .pushAttachment(attachment(a.id, s.id), create: false),
        ),
        'server refused deleted=purged',
      );
    });

    test('a personal PDF is seen and changed by its owner only', () async {
      final s = await newSong();
      final mine = attachment(newId(), s.id, owner: w.id(Person.bob));
      final a = await w
          .as(Person.bob)
          .pushAttachment(mine, create: true, bytes: pdf);
      expect(a.ownerId, w.id(Person.bob));
      expect(
        (await w.as(Person.bob).pullPersonalAttachments(w.org, 0)).map(
          (x) => x.id,
        ),
        [a.id],
      );
      expect(await w.as(Person.ann).pullPersonalAttachments(w.org, 0), isEmpty);
      expect(await w.as(Person.ann).pullAttachments(w.org, 0), isEmpty);
      expect(
        await outcome(
          () => w.as(Person.ann).pushAttachment(mine, create: false),
        ),
        refused,
      );
    });
  });

  group('personal data and arrangements', () {
    test('adjustments are merged per field and seen by their owner '
        'only', () async {
      final s = await newSong();
      await w
          .as(Person.bob)
          .pushOverlay(
            overlay(Person.bob, s.id, {'transpose': 2, 'notes': 'Loud'}),
            create: true,
          );
      final merged = await w
          .as(Person.bob)
          .pushOverlay(
            overlay(Person.bob, s.id, {'transpose': 3}, changed: {'transpose'}),
            create: false,
          );
      expect((merged.data['transpose'], merged.data['notes']), (3, 'Loud'));
      expect(await w.as(Person.ann).pullOverlays(0), isEmpty);
      expect(
        await outcome(
          () => w
              .as(Person.bob)
              .pushOverlay(overlay(Person.bob, s.id, const {}), create: true),
        ),
        duplicate,
      );
      expect(
        await outcome(
          () => w
              .as(Person.eve)
              .pushOverlay(overlay(Person.eve, s.id, const {}), create: true),
        ),
        denied,
      );
    });

    test('arrangements belong to leaders and planners', () async {
      final s = await newSong();
      final a = await w
          .as(Person.pat)
          .pushArrangement(arrangement(s.id), create: true);
      expect(a.updatedBy, w.id(Person.pat));
      expect(
        await outcome(
          () =>
              w.as(Person.ann).pushArrangement(arrangement(s.id), create: true),
        ),
        duplicate,
      );
      expect(
        await outcome(
          () => w
              .as(Person.bob)
              .pushArrangement(arrangement(s.id, transpose: 3), create: false),
        ),
        refused,
      );
    });

    test('strokes of two devices are merged', () async {
      final s = await newSong();
      RemoteAnnotations strokes(String id) => RemoteAnnotations(
        id: AnnotationSync.serverId(w.id(Person.bob), s.id, ''),
        userId: w.id(Person.bob),
        songId: s.id,
        data: {
          id: const {'t': 1, 'points': <num>[]},
        },
      );
      final one = newId();
      final two = newId();
      await w.as(Person.bob).pushAnnotations(strokes(one), create: true);
      final merged = await w
          .as(Person.bob)
          .pushAnnotations(strokes(two), create: false);
      expect(merged.data.keys, unorderedEquals([one, two]));
      expect(await w.as(Person.ann).pullAnnotations(0), isEmpty);
    });

    test('settings are merged per key', () async {
      RemoteUserSettings settings(Map<String, dynamic> data) =>
          RemoteUserSettings(
            id: SettingsSync.serverId(w.id(Person.bob)),
            userId: w.id(Person.bob),
            data: data,
          );
      await w
          .as(Person.bob)
          .pushUserSettings(settings({'a': 1, 'b': 1}), create: true);
      final merged = await w
          .as(Person.bob)
          .pushUserSettings(settings({'b': 2}), create: false);
      expect(merged.data, {'a': 1, 'b': 2});
      expect(await w.as(Person.ann).pullUserSettings(0), isNull);
    });
  });
}
