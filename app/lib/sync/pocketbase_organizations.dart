import 'package:pocketbase/pocketbase.dart';

import 'pocketbase_errors.dart';
import 'pocketbase_records.dart' as from;
import 'pocketbase_session.dart';
import 'sync_backend.dart';

/// Organizations, bands and their members on PocketBase (ADR-0017, ADR-0023).
mixin PocketBaseOrganizations on PocketBaseSession {
  @override
  Future<List<RemoteOrganization>> fetchOrganizations() async {
    final me = currentUser;
    if (me == null) {
      throw const BackendException(BackendErrorKind.signedOut);
    }
    try {
      Future<List<RecordModel>> all(String collection, {String? expand}) =>
          retrying(
            () => pb
                .collection(collection)
                .getFullList(filter: 'deleted = false', expand: expand),
          );
      // In parallel; Future.wait passes the first ClientException on.
      final [orgs, orgMembers, bands, bandMembers] = await Future.wait([
        all('organizations'),
        all('org_memberships', expand: 'user'),
        all('bands'),
        all('memberships', expand: 'user'),
      ]);
      return [
        for (final o in orgs)
          if (orgMembers.any(
            (m) =>
                m.getStringValue('organization') == o.id &&
                m.getStringValue('user') == me.id,
          ))
            RemoteOrganization(
              id: o.id,
              name: o.getStringValue('name'),
              revision: o.getIntValue('revision'),
              members: [
                for (final m in orgMembers)
                  if (m.getStringValue('organization') == o.id)
                    from.member(m, me, OrgRole.values, OrgRole.member),
              ],
              bands: [
                for (final b in bands)
                  if (b.getStringValue('organization') == o.id)
                    RemoteBand(
                      id: b.id,
                      organizationId: o.id,
                      name: b.getStringValue('name'),
                      revision: b.getIntValue('revision'),
                      staleAfterMonths: b.getIntValue('stale_after_months'),
                      members: [
                        for (final m in bandMembers)
                          if (m.getStringValue('band') == b.id)
                            from.member(
                              m,
                              me,
                              BandRole.values,
                              BandRole.member,
                            ),
                      ],
                    ),
              ],
            ),
      ];
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
  }

  @override
  Future<void> renameOrganization(String organizationId, String name) =>
      callSignedIn(
        () => pb
            .collection('organizations')
            .update(organizationId, body: {'name': name.trim()}),
      );

  @override
  Future<void> setOrgMemberRole(String orgMembershipId, OrgRole role) =>
      callSignedIn(
        () => pb
            .collection('org_memberships')
            .update(orgMembershipId, body: {'role': role.name}),
      );

  @override
  Future<void> changeOrgPersonName(
    String organizationId,
    String userId,
    PersonName name,
  ) => callSignedIn(
    () => pb.send<dynamic>(
      '/api/setding/organizations/${Uri.encodeComponent(organizationId)}'
      '/people/${Uri.encodeComponent(userId)}/name',
      method: 'POST',
      body: {
        'first_name': name.firstName.trim(),
        'last_name': name.lastName.trim(),
        'nickname': name.nickname.trim(),
      },
    ),
  );

  @override
  Future<void> removeOrgMember(String orgMembershipId) => callSignedIn(
    () => pb
        .collection('org_memberships')
        .update(orgMembershipId, body: {'deleted': true}),
  );

  @override
  Future<void> createBand({
    required String id,
    required String name,
    String? organizationId,
  }) => callSignedIn(
    () => pb
        .collection('bands')
        .create(
          body: {
            'id': id,
            'name': name.trim(),
            'organization': ?organizationId,
          },
        ),
  );

  @override
  Future<void> updateBand(
    String bandId, {
    String? name,
    int? staleAfterMonths,
  }) => callSignedIn(
    () => pb
        .collection('bands')
        .update(
          bandId,
          body: {
            'name': ?name?.trim(),
            'stale_after_months': ?staleAfterMonths,
          },
        ),
  );

  @override
  Future<void> closeOrganization(String organizationId) =>
      callSignedIn(() => pb.collection('organizations').delete(organizationId));

  @override
  Future<void> restoreOrganization(String organizationId) => callSignedIn(
    () => pb
        .collection('organizations')
        .update(organizationId, body: {'deleted': false}),
  );

  @override
  Future<List<ClosedOrganization>> fetchClosedOrganizations() async {
    final me = currentUser;
    if (me == null) {
      throw const BackendException(BackendErrorKind.signedOut);
    }
    try {
      final memberships = await retrying(
        () => pb
            .collection('org_memberships')
            .getFullList(
              filter: pb.filter(
                'user = {:me} && deleted = false && organization.deleted = true'
                ' && organization.purged = false',
                {'me': me.id},
              ),
              expand: 'organization,organization.updated_by',
            ),
      );
      final closed = [
        for (final m in memberships)
          if (m.get<RecordModel?>('expand.organization') case final org?)
            ClosedOrganization(
              id: org.id,
              name: org.getStringValue('name'),
              closedAt:
                  DateTime.tryParse(org.getStringValue('deleted_at'))
                      ?.toUtc() ??
                  DateTime.now().toUtc(),
              isAdmin: m.getStringValue('role') == OrgRole.admin.name,
              closedBy: switch (org
                  .get<RecordModel?>('expand.updated_by')
                  ?.getStringValue('name')) {
                final name? when name.isNotEmpty => name,
                _ => null,
              },
            ),
      ]..sort((a, b) => b.closedAt.compareTo(a.closedAt));
      return closed;
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
  }

  @override
  Future<void> deleteBand(String bandId) =>
      callSignedIn(() => pb.collection('bands').delete(bandId));

  @override
  Future<void> restoreBand(String bandId) => callSignedIn(
    () => pb.collection('bands').update(bandId, body: {'deleted': false}),
  );

  @override
  Future<OtherBandSets> fetchOtherBandSets() => signedIn(() async {
    final result = await pb.send<dynamic>('/api/setding/org-sets');
    return OtherBandSets.fromJson((result as Map).cast<String, dynamic>());
  });

  @override
  Future<List<RemoteOrgPlay>> fetchOrgPlays(String organizationId) =>
      signedIn(() async {
        final result = await pb.send<dynamic>(
          '/api/setding/plays/${Uri.encodeComponent(organizationId)}',
        );
        final plays = (result as Map)['plays'] as List? ?? const [];
        return [
          for (final p in plays.cast<Map<String, dynamic>>())
            if (DateTime.tryParse(p['last'] as String? ?? '') case final last?)
              RemoteOrgPlay(
                songId: p['song'] as String,
                bandId: p['band'] as String,
                bandName: p['bandName'] as String? ?? '',
                count: (p['count'] as num?)?.toInt() ?? 0,
                last: last,
                key: p['key'] as String?,
                dates: switch (p['dates']) {
                  final List<dynamic> dates => [
                    for (final d in dates.whereType<String>())
                      ?DateTime.tryParse(d)?.toLocal(),
                  ],
                  _ => null,
                },
              ),
        ];
      });

  @override
  Future<SongChangePage> fetchSongChanges(
    String organizationId, {
    String? songId,
    int? before,
  }) => signedIn(() async {
    final result = await pb.send<dynamic>(
      '/api/setding/song-changes/'
      '${Uri.encodeComponent(organizationId)}',
      query: {'song': ?songId, 'before': ?before},
    ) as Map;
    return (
      changes: [
        for (final c
            in (result['changes'] as List? ?? const [])
                .cast<Map<String, dynamic>>())
          ?_songChange(c),
      ],
      next: (result['next'] as num?)?.toInt(),
    );
  });

  /// An entry of the change history; null for a kind this version of the
  /// app does not know.
  static RemoteSongChange? _songChange(Map<String, dynamic> c) {
    final kind = switch (c['kind']) {
      'baseline' => SongChangeKind.baseline,
      'created' => SongChangeKind.created,
      'text' => SongChangeKind.text,
      'attachment_added' => SongChangeKind.attachmentAdded,
      'attachment_removed' => SongChangeKind.attachmentRemoved,
      _ => null,
    };
    final at = DateTime.tryParse(c['at'] as String? ?? '');
    if (kind == null || at == null) return null;
    final user = c['user'] as String? ?? '';
    return RemoteSongChange(
      id: c['id'] as String,
      songId: c['song'] as String,
      kind: kind,
      at: at.toLocal(),
      userId: user.isEmpty ? null : user,
      title: c['title'] as String? ?? '',
      chordpro: c['chordpro'] as String? ?? '',
      previous: switch (c['previous']) {
        final Map<dynamic, dynamic> p => (
          title: p['title'] as String? ?? '',
          chordpro: p['chordpro'] as String? ?? '',
        ),
        _ => null,
      },
      attachment: c['attachment'] as String?,
    );
  }

  @override
  Future<OrgStorage?> fetchOrgStorage(String organizationId) =>
      signedIn(() async {
        try {
          final result = await pb.send<dynamic>(
            '/api/setding/organizations/'
            '${Uri.encodeComponent(organizationId)}/storage',
          );
          if (result is! Map) return null;
          int bytes(Object? v) => (v as num?)?.toInt() ?? 0;
          return OrgStorage(
            usedBytes: bytes(result['used_bytes']),
            limitBytes: (result['limit_bytes'] as num?)?.toInt(),
            liveBytes: bytes(result['live_bytes']),
            trashBytes: bytes(result['trash_bytes']),
          );
        } on ClientException catch (e) {
          // Not allowed, or an older server without the route.
          if (e.statusCode == 404) return null;
          rethrow;
        }
      });

  @override
  Future<OrgStorage?> fetchPersonalStorage(String organizationId) =>
      signedIn(() async {
        try {
          final result = await pb.send<dynamic>(
            '/api/setding/organizations/'
            '${Uri.encodeComponent(organizationId)}/personal-storage',
          );
          if (result is! Map) return null;
          final used = (result['used_bytes'] as num?)?.toInt() ?? 0;
          return OrgStorage(
            usedBytes: used,
            limitBytes: (result['limit_bytes'] as num?)?.toInt(),
            liveBytes: used,
          );
        } on ClientException catch (e) {
          // Not a member, or a server without personal PDFs.
          if (e.statusCode == 404) return null;
          rethrow;
        }
      });

  @override
  Future<List<DeletedBand>> fetchDeletedBands(String organizationId) async {
    try {
      final records = await retrying(
        () => pb
            .collection('bands')
            .getFullList(
              filter: pb.filter(
                'organization = {:org} && deleted = true && purged = false',
                {'org': organizationId},
              ),
              sort: '-deleted_at',
            ),
      );
      return [
        for (final r in records)
          DeletedBand(
            id: r.id,
            name: r.getStringValue('name'),
            deletedAt:
                DateTime.tryParse(r.getStringValue('deleted_at'))?.toUtc() ??
                DateTime.now().toUtc(),
          ),
      ];
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
  }

  @override
  Future<void> addBandMember(String bandId, String userId, BandRole role) =>
      callSignedIn(() async {
        // A removed member keeps a soft-deleted membership (unique per user
        // and band), which is reactivated instead.
        final previous = await pb
            .collection('memberships')
            .getList(
              perPage: 1,
              filter: pb.filter('band = {:band} && user = {:user}', {
                'band': bandId,
                'user': userId,
              }),
            );
        if (previous.items.isNotEmpty) {
          return pb
              .collection('memberships')
              .update(
                previous.items.first.id,
                body: {'deleted': false, 'role': role.name},
              );
        }
        return pb
            .collection('memberships')
            .create(body: {'band': bandId, 'user': userId, 'role': role.name});
      });

  @override
  Future<void> setMemberRole(String membershipId, BandRole role) =>
      callSignedIn(
        () => pb
            .collection('memberships')
            .update(membershipId, body: {'role': role.name}),
      );

  @override
  Future<void> removeMember(String membershipId) => callSignedIn(
    () => pb
        .collection('memberships')
        .update(membershipId, body: {'deleted': true}),
  );
}
