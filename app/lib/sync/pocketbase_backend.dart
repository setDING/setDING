import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pocketbase/pocketbase.dart';

import '../data/attachment_storage.dart' show attachmentMimeType;
import '../platform/network_error.dart';
import '../util/log.dart';
import 'pocketbase_errors.dart';
import 'pocketbase_records.dart' as from;
import 'pocketbase_session.dart';
import 'sync_backend.dart';

const _log = Log('backend');

/// [SyncBackend] on PocketBase (ADR-0004, ADR-0015).
class PocketBaseBackend extends PocketBaseSession {
  PocketBaseBackend({
    required super.serverUrl,
    required super.store,
    super.httpClientFactory,
    super.rateLimitBackoff,
    super.clientVersion,
  });

  /// Waits before the retries of a request the server rejected with
  /// HTTP 429 (rate limit): about half a minute in total, longer than the
  /// windows of PocketBase's default limits (`*:create` 20 per 5 s,
  /// `/api/` 300 per 10 s), so a large backlog, e.g. after an import, gets
  /// through instead of stopping the sync (issue #303).
  static const defaultRateLimitBackoff = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 16),
  ];

  /// Header with [clientVersion]; read by the server's `lib/compat.js`.
  static const versionHeader = 'X-Setding-Version';

  // Organizations and bands ----------------------------------------------------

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
              ),
        ];
      });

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

  // Invitations -----------------------------------------------------------------

  @override
  Future<CreatedInvite> createInvite(
    String organizationId, {
    String? bandId,
    String? contactId,
  }) async {
    final data = await send(
      '/api/setding/invites',
      method: 'POST',
      body: {
        'organization': organizationId,
        'band': ?bandId,
        'contact': ?contactId,
      },
    );
    return CreatedInvite(
      id: data['id'] as String,
      url: data['url'] as String,
      expires: DateTime.parse(data['expires'] as String),
    );
  }

  @override
  Future<List<InviteInfo>> fetchInvites(
    String organizationId, {
    String? bandId,
  }) async {
    return signedIn(() async {
      final filter = pb.filter('organization = {:org}', {
        'org': organizationId,
      });
      final active =
          // Personal invitations belong to their contact (ADR-0064).
          '$filter && revoked = false && expires > @now && contact = ""'
          '${bandId == null ? '' : ' && ${pb.filter('band = {:band}', {'band': bandId})}'}';
      final invites = await pb
          .collection('invites')
          .getFullList(filter: active, sort: '-created', expand: 'band');
      final joined = await pb
          .collection('org_memberships')
          .getFullList(
            filter: '$filter && invite != "" && deleted = false',
            expand: 'user',
          );
      return [
        for (final i in invites)
          InviteInfo(
            id: i.id,
            created: DateTime.parse(i.getStringValue('created')),
            expires: DateTime.parse(i.getStringValue('expires')),
            revoked: i.getBoolValue('revoked'),
            bandName: i
                .get<RecordModel?>('expand.band')
                ?.getStringValue('name'),
            joined: [
              for (final m in joined)
                if (m.getStringValue('invite') == i.id)
                  m.get<RecordModel?>('expand.user')?.getStringValue('name') ??
                      '',
            ],
          ),
      ];
    });
  }

  @override
  Future<CreatedInvite> fetchInviteLink(String inviteId) async {
    final data = await send(
      '/api/setding/invites/${Uri.encodeComponent(inviteId)}/link',
    );
    return CreatedInvite(
      id: data['id'] as String,
      url: data['url'] as String,
      expires: DateTime.parse(data['expires'] as String),
    );
  }

  @override
  Future<void> revokeInvite(String inviteId) => callSignedIn(
    () => pb.collection('invites').update(inviteId, body: {'revoked': true}),
  );

  @override
  Future<InvitePreview> previewInvite(String token) async {
    final data = await sendPublic('/api/setding/invites/${_token(token)}');
    final org = data['organization'] as Map<String, dynamic>;
    return InvitePreview(
      organizationId: org['id'] as String,
      organizationName: org['name'] as String,
      status: from.inviteStatus(data['status'] as String),
      alreadyMember: data['member'] as bool,
      founder: data['founder'] == true,
      bandName: (data['band'] as Map<String, dynamic>?)?['name'] as String?,
      contact: switch (data['contact']) {
        final Map<String, dynamic> c => (
          name: PersonName(
            firstName: c['first_name'] as String? ?? '',
            lastName: c['last_name'] as String? ?? '',
            nickname: c['nickname'] as String? ?? '',
          ),
          email: from.nonEmptyOrNull(c['email'] as String? ?? ''),
        ),
        _ => null,
      },
    );
  }

  @override
  Future<String> redeemInvite(String token) async {
    final data = await send(
      '/api/setding/invites/${_token(token)}/redeem',
      method: 'POST',
    );
    return (data['organization'] as Map<String, dynamic>)['id'] as String;
  }

  // Songs and sets -------------------------------------------------------------

  @override
  Future<List<RemoteContact>> pullContacts(
    String organizationId,
    int since,
  ) async => [
    for (final r in await _since(
      'contacts',
      'organization',
      organizationId,
      since,
    ))
      from.contact(r),
  ];

  @override
  Future<RemoteContact> pushContact(
    RemoteContact contact, {
    required bool create,
  }) => signedIn(() async {
    final body = {
      'first_name': contact.firstName,
      'last_name': contact.lastName,
      'nickname': contact.nickname,
      'email': contact.email ?? '',
      if (contact.deleted) 'deleted': true,
    };
    final r = create
        ? await pb
              .collection('contacts')
              .create(
                body: {
                  'id': contact.id,
                  'organization': contact.organizationId,
                  ...body,
                },
              )
        : await pb.collection('contacts').update(contact.id, body: body);
    return from.contact(r);
  });

  @override
  Future<RemoteLineup> fetchLineup() => signedIn(() async {
    final result = await pb.send<dynamic>('/api/setding/lineup');
    List<Map<String, dynamic>> list(String key) => [
      for (final x in (result as Map)[key] as List? ?? const [])
        (x as Map).cast<String, dynamic>(),
    ];
    return RemoteLineup(
      sets: [
        for (final s in list('sets')) from.setlist(RecordModel.fromJson(s)),
      ],
      bands: [
        for (final b in list('bands'))
          (
            id: b['id'] as String,
            name: b['name'] as String? ?? '',
            organizationId: b['organization'] as String? ?? '',
          ),
      ],
      arrangements: [
        for (final a in list('arrangements'))
          from.arrangement(RecordModel.fromJson(a)),
      ],
    );
  });

  @override
  Future<List<({String name, String email})>> fetchLineupEmails(
    String setId,
  ) => signedIn(() async {
    final result = await pb.send<dynamic>(
      '/api/setding/lineup/${Uri.encodeComponent(setId)}/emails',
    );
    return [
      for (final p in (result as Map)['people'] as List? ?? const [])
        if ((p as Map)['email'] case final String email when email.isNotEmpty)
          (name: p['name'] as String? ?? '', email: email),
      // People without an account (ADR-0064).
      for (final c in result['contacts'] as List? ?? const [])
        if ((c as Map)['email'] case final String email when email.isNotEmpty)
          (name: from.contactName(c), email: email),
    ];
  });

  Future<List<RecordModel>> _since(
    String collection,
    String scopeField,
    String scope,
    int since,
  ) async {
    return signedIn(() async {
      return await pb
          .collection(collection)
          .getFullList(
            filter: pb.filter('$scopeField = {:scope} && revision > {:since}', {
              'scope': scope,
              'since': since,
            }),
            sort: 'revision',
          );
    });
  }

  @override
  Future<List<RemoteSong>> pullSongs(String organizationId, int since) async =>
      [
        for (final r in await _since(
          'songs',
          'organization',
          organizationId,
          since,
        ))
          from.song(r),
      ];

  @override
  Future<List<RemoteSet>> pullSets(String bandId, int since) async => [
    for (final r in await _since('setlists', 'band', bandId, since))
      from.setlist(r),
  ];

  @override
  Future<RemoteSong?> fetchSong(String id) async {
    try {
      return from.song(await retrying(() => pb.collection('songs').getOne(id)));
    } on ClientException catch (e) {
      if (e.statusCode == 404) return null;
      throw backendExceptionFrom(e);
    }
  }

  @override
  Future<RemoteSong> pushSong(RemoteSong song, {required bool create}) {
    final body = {
      'title': song.title,
      'chordpro': song.chordpro,
      'deleted': song.deleted,
      'deleted_at': from.dateValue(song.deletedAt),
      // Deleting permanently from the trash (#866); never sent as false,
      // which the server ignores anyway.
      if (song.purged) 'purged': true,
    };
    return signedIn(
      () async => from.song(
        create
            ? await pb
                  .collection('songs')
                  .create(
                    body: {
                      'id': song.id,
                      'organization': song.organizationId,
                      ...body,
                      // Link fields only on create; later by pushSongLink
                      // (ADR-0053).
                      'work_id': ?song.workId,
                      'language': ?song.language,
                      // Review status only on create; later by
                      // pushSongReview (ADR-0060).
                      'review_state': ?song.reviewState,
                      'review_reason': ?song.reviewReason,
                    },
                  )
            : await pb
                  .collection('songs')
                  .update(song.id, body: {...body, 'revision': song.revision}),
      ),
      map: (e) => e.statusCode == 409
          ? BackendException(BackendErrorKind.conflict, e.response)
          : backendExceptionFrom(e),
    );
  }

  @override
  Future<RemoteSong> pushSongLink(
    String songId,
    SongLinkField field,
    String? value,
  ) => signedIn(
    () async => from.song(
      await pb
          .collection('songs')
          .update(songId, body: {field.serverName: value ?? ''}),
    ),
  );

  @override
  Future<RemoteSong> pushSongReview(
    String songId,
    String? state,
    String? reason,
  ) => signedIn(
    () async => from.song(
      await pb
          .collection('songs')
          .update(
            songId,
            body: {'review_state': state ?? '', 'review_reason': reason ?? ''},
          ),
    ),
  );

  @override
  Future<List<RemoteSongReport>> pullSongReports(
    String organizationId,
    int since,
  ) async => [
    for (final r in await _since(
      'song_reports',
      'organization',
      organizationId,
      since,
    ))
      from.report(r),
  ];

  @override
  Future<RemoteSongReport> pushSongReport(
    RemoteSongReport report, {
    required bool create,
    bool asAuthor = true,
    bool asApprover = false,
    List<int>? screenshot,
    String? screenshotName,
  }) => signedIn(() async {
    final files = [
      if (screenshot != null)
        http.MultipartFile.fromBytes(
          'screenshot',
          screenshot,
          filename: screenshotName ?? '${report.id}.webp',
          contentType: _imageType(screenshotName ?? ''),
        ),
    ];
    final RecordModel r;
    if (create) {
      r = await pb
          .collection('song_reports')
          .create(
            body: {
              'id': report.id,
              'song': report.songId,
              'organization': report.organizationId,
              'category': report.category,
              'comment': report.comment,
              'location': ?report.location,
            },
            files: files,
          );
    } else {
      r = await pb
          .collection('song_reports')
          .update(
            report.id,
            body: {
              if (asAuthor) ...{
                'category': report.category,
                'comment': report.comment,
                'location': ?report.location,
              },
              if (asApprover) 'resolution': report.resolution ?? '',
              'status': report.status,
            },
            files: files,
          );
    }
    return from.report(r);
  });

  static MediaType _imageType(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    return MediaType('image', 'webp');
  }

  @override
  Future<Uint8List> fetchReportScreenshot(String reportId, String file) =>
      signedIn(() async {
        final token = await pb.files.getToken();
        final uri = Uri.parse(
          '$serverUrl/api/files/song_reports/$reportId/$file',
        ).replace(queryParameters: {'token': token});
        final client = clientFactory();
        try {
          final response = await client.get(uri);
          if (response.statusCode != 200) {
            throw BackendException(
              response.statusCode == 404
                  ? BackendErrorKind.notAllowed
                  : BackendErrorKind.server,
              response.statusCode,
            );
          }
          return response.bodyBytes;
        } on http.ClientException catch (e) {
          throw BackendException(BackendErrorKind.network, e);
        } finally {
          client.close();
        }
      });

  @override
  Future<RemoteSet> pushSet(RemoteSet set, {required bool create}) async {
    return signedIn(() async {
      final body = {
        'name': set.name,
        'gig_date':
            set.gigDate?.toUtc().toIso8601String().replaceFirst('T', ' ') ?? '',
        'venue': set.venue ?? '',
        // Only sent when set: an update without it keeps the stored one.
        'origin': ?set.origin,
        'items': [for (final i in set.items) i.toJson()],
        'deleted': set.deleted,
        'deleted_at': from.dateValue(set.deletedAt),
        if (set.purged) 'purged': true, // deleted permanently (#866)
        'lineup': set.lineup,
        'lineup_contacts': set.lineupContacts,
        'lineup_custom': set.lineupCustom,
      };
      final r = create
          ? await pb
                .collection('setlists')
                .create(body: {'id': set.id, 'band': set.bandId, ...body})
          : await pb.collection('setlists').update(set.id, body: body);
      return from.setlist(r);
    });
  }

  @override
  Future<List<RemoteAttachment>> pullAttachments(
    String organizationId,
    int since,
  ) async => [
    for (final r in await _since(
      'attachments',
      'organization',
      organizationId,
      since,
    ))
      from.attachment(r),
  ];

  @override
  Future<RemoteAttachment> pushAttachment(
    RemoteAttachment attachment, {
    required bool create,
    List<int>? bytes,
  }) async {
    return signedIn(() async {
      final RecordModel r;
      if (create) {
        r = await pb
            .collection('attachments')
            .create(
              body: {
                'id': attachment.id,
                'organization': attachment.organizationId,
                'song': attachment.songId,
                'name': attachment.name,
                'pages': ?attachment.pages,
                'size_bytes': attachment.sizeBytes,
                'deleted': attachment.deleted,
                'deleted_at': from.dateValue(attachment.deletedAt),
              },
              files: [
                http.MultipartFile.fromBytes(
                  'file',
                  bytes ?? const [],
                  // The local file's name (`<id>.png`, …) keeps the type
                  // for the other devices (#1227); the server checks the
                  // content.
                  filename: attachment.file ?? '${attachment.id}.pdf',
                  contentType: MediaType.parse(
                    attachmentMimeType(attachment.file ?? 'file.pdf'),
                  ),
                ),
              ],
            );
      } else {
        r = await pb
            .collection('attachments')
            .update(
              attachment.id,
              body: {
                'name': attachment.name,
                'deleted': attachment.deleted,
                'deleted_at': from.dateValue(attachment.deletedAt),
                // Deleted permanently from the trash (ADR-0070).
                if (attachment.purged) 'purged': true,
              },
            );
      }
      return from.attachment(r);
    });
  }

  @override
  Future<List<RemoteOverlay>> pullOverlays(int since) async => [
    for (final r in await _since(
      'overlays',
      'user',
      currentUser?.id ?? '',
      since,
    ))
      from.overlay(r),
  ];

  @override
  Future<RemoteOverlay> pushOverlay(
    RemoteOverlay overlay, {
    required bool create,
  }) => signedIn(() async {
    final body = {
      'data': overlay.data,
      'midi': overlay.midi?.toJson(),
      'midi_programs': overlay.midiPrograms?.toJson(),
      'deleted': overlay.deleted,
    };
    return from.overlay(
      create
          ? await pb
                .collection('overlays')
                .create(
                  body: {
                    'id': overlay.id,
                    'user': overlay.userId,
                    'song': overlay.songId,
                    ...body,
                  },
                )
          : await pb.collection('overlays').update(overlay.id, body: body),
    );
  });

  @override
  Future<List<RemoteAnnotations>> pullAnnotations(int since) async => [
    for (final r in await _since(
      'annotations',
      'user',
      currentUser?.id ?? '',
      since,
    ))
      from.annotations(r),
  ];

  @override
  Future<RemoteAnnotations> pushAnnotations(
    RemoteAnnotations annotations, {
    required bool create,
  }) => signedIn(() async {
    final body = {'data': annotations.data};
    return from.annotations(
      create
          ? await pb
                .collection('annotations')
                .create(
                  body: {
                    'id': annotations.id,
                    'user': annotations.userId,
                    'song': annotations.songId,
                    'attachment': ?annotations.attachmentId,
                    ...body,
                  },
                )
          : await pb
                .collection('annotations')
                .update(annotations.id, body: body),
    );
  });

  @override
  Future<RemoteUserSettings?> pullUserSettings(int since) async {
    final records = await _since(
      'user_settings',
      'user',
      currentUser?.id ?? '',
      since,
    );
    return records.isEmpty ? null : from.userSettings(records.last);
  }

  @override
  Future<RemoteUserSettings> pushUserSettings(
    RemoteUserSettings settings, {
    required bool create,
  }) => signedIn(() async {
    return from.userSettings(
      create
          ? await pb
                .collection('user_settings')
                .create(
                  body: {
                    'id': settings.id,
                    'user': settings.userId,
                    'data': settings.data,
                  },
                )
          : await pb
                .collection('user_settings')
                .update(settings.id, body: {'data': settings.data}),
    );
  });

  @override
  Future<List<RemoteArrangement>> pullArrangements(
    String bandId,
    int since,
  ) async => [
    for (final r in await _since('arrangements', 'band', bandId, since))
      from.arrangement(r),
  ];

  @override
  Future<RemoteArrangement> pushArrangement(
    RemoteArrangement arrangement, {
    required bool create,
  }) => signedIn(() async {
    final body = {
      'transpose': arrangement.transpose,
      'sequence': arrangement.sequence ?? '',
      'tempo': arrangement.tempo ?? 0,
      'deleted': arrangement.deleted,
    };
    return from.arrangement(
      create
          ? await pb
                .collection('arrangements')
                .create(
                  body: {
                    'id': arrangement.id,
                    'band': arrangement.bandId,
                    'song': arrangement.songId,
                    ...body,
                  },
                )
          : await pb
                .collection('arrangements')
                .update(arrangement.id, body: body),
    );
  });

  @override
  AttachmentDownloads openDownloads() =>
      _PocketBaseDownloads(this, pb, clientFactory());

  @override
  Stream<String> watchChanges() {
    const collections = [
      'songs',
      'setlists',
      'attachments',
      'overlays',
      'arrangements',
      'user_settings',
      'annotations',
      'song_reports',
      'contacts',
      // Changes of who sees which band (SyncController.bandCollections).
      'organizations',
      'org_memberships',
      'bands',
      'memberships',
    ];
    late StreamController<String> controller;
    final unsubscribers = <Future<void> Function()>[];
    controller = StreamController<String>(
      onListen: () async {
        for (final c in collections) {
          try {
            unsubscribers.add(
              await pb.collection(c).subscribe('*', (_) => controller.add(c)),
            );
          } catch (e) {
            _log.warning('Realtime subscription for $c failed', e);
          }
        }
      },
      onCancel: () async {
        for (final unsubscribe in unsubscribers) {
          try {
            await unsubscribe();
          } catch (_) {}
        }
        await controller.close();
      },
    );
    return controller.stream;
  }

  /// Only well-formed tokens go into a URL path.
  static String _token(String token) {
    if (inviteTokenFrom(token) != token) {
      throw const BackendException(BackendErrorKind.inviteUnknown);
    }
    return token;
  }
}

/// Downloads with one HTTP client and a shared file token, renewed after a
/// minute (file tokens are short-lived).
class _PocketBaseDownloads implements AttachmentDownloads {
  _PocketBaseDownloads(this._backend, this._pb, this._client);

  static const _tokenAge = Duration(minutes: 1);

  final PocketBaseBackend _backend;
  final PocketBase _pb;
  final http.Client _client;
  Future<String>? _token;
  DateTime _tokenTime = DateTime(0);

  Future<String> _fileToken() {
    final now = DateTime.now();
    if (_token == null || now.difference(_tokenTime) > _tokenAge) {
      _tokenTime = now;
      _token = _pb.files.getToken();
    }
    return _token!;
  }

  @override
  Future<void> download(
    RemoteAttachment attachment,
    StreamSink<List<int>> target,
  ) async {
    if (_backend.currentUser == null) {
      throw const BackendException(BackendErrorKind.signedOut);
    }
    try {
      final token = await _fileToken();
      final uri = Uri.parse(
        '${_backend.serverUrl}/api/files/attachments/'
        '${attachment.id}/${attachment.file}',
      ).replace(queryParameters: {'token': token});
      var response = await _client.send(http.Request('GET', uri));
      for (final wait in _backend.rateLimitBackoff) {
        if (response.statusCode != 429) break;
        await response.stream.drain<void>();
        _log.info(
          'Rate limited (HTTP 429), retrying in ${wait.inMilliseconds} ms',
        );
        await Future<void>.delayed(wait);
        response = await _client.send(http.Request('GET', uri));
      }
      if (response.statusCode != 200) {
        await response.stream.drain<void>();
        throw BackendException(
          response.statusCode == 404
              ? BackendErrorKind.notAllowed
              : BackendErrorKind.server,
          response.statusCode,
        );
      }
      await target.addStream(response.stream);
    } on ClientException catch (e) {
      _token = null; // e.g. a failed token request: ask again next time
      throw backendExceptionFrom(e);
    } on http.ClientException catch (e) {
      throw BackendException(BackendErrorKind.network, e);
    } catch (e) {
      // The connection broke while the file was arriving (native only).
      if (!isSocketException(e)) rethrow;
      throw BackendException(BackendErrorKind.network, e);
    }
  }

  @override
  void close() => _client.close();
}
