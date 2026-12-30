import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:pocketbase/pocketbase.dart';

import '../util/log.dart';
import 'pocketbase_attachments.dart';
import 'pocketbase_errors.dart';
import 'pocketbase_invites.dart';
import 'pocketbase_organizations.dart';
import 'pocketbase_personal.dart';
import 'pocketbase_records.dart' as from;
import 'pocketbase_session.dart';
import 'sync_backend.dart';

const _log = Log('backend');

/// [SyncBackend] on PocketBase (ADR-0004, ADR-0015).
class PocketBaseBackend extends PocketBaseSession
    with
        PocketBaseOrganizations,
        PocketBaseInvites,
        PocketBaseAttachments,
        PocketBasePersonal {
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

  // Songs and sets -------------------------------------------------------------

  @override
  Future<List<RemoteContact>> pullContacts(
    String organizationId,
    int since,
  ) async => [
    for (final r in await recordsSince(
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

  @override
  Future<List<RemoteSong>> pullSongs(String organizationId, int since) async =>
      [
        for (final r in await recordsSince(
          'songs',
          'organization',
          organizationId,
          since,
        ))
          from.song(r),
      ];

  @override
  Future<List<RemoteSet>> pullSets(String bandId, int since) async => [
    for (final r in await recordsSince('setlists', 'band', bandId, since))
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
                      // (ADR-0053, ADR-0077).
                      'work_id': ?song.workId,
                      'language': ?song.language,
                      'version_label': ?song.versionLabel,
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
      map: _conflictOr,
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
    for (final r in await recordsSince(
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
            throw BackendException(switch (response.statusCode) {
              404 => BackendErrorKind.notAllowed,
              429 => BackendErrorKind.rateLimited,
              _ => BackendErrorKind.server,
            }, response.statusCode);
          }
          return response.bodyBytes;
        } on http.ClientException catch (e) {
          throw BackendException(BackendErrorKind.network, e);
        } finally {
          client.close();
        }
      });

  /// The error of an update with a base revision: HTTP 409 when the record
  /// was changed on the server meanwhile.
  static BackendException _conflictOr(ClientException e) => e.statusCode == 409
      ? BackendException(BackendErrorKind.conflict, e.response)
      : backendExceptionFrom(e);

  @override
  Future<RemoteSet> pushSet(RemoteSet set, {required bool create}) async {
    return signedIn(() async {
      final body = {
        'name': set.name,
        'gig_date':
            set.gigDate?.toUtc().toIso8601String().replaceFirst('T', ' ') ?? '',
        // Always sent: a newer app keeps them sorted (ADR-0088 §2).
        'extra_dates': [
          for (final d in set.extraDates)
            d.toUtc().toIso8601String().replaceFirst('T', ' '),
        ],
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
          : await pb
                .collection('setlists')
                .update(
                  set.id,
                  body: {
                    ...body,
                    // The base of the change (#2029); unknown for a set
                    // whose create the server had stored already.
                    if (set.revision > 0) 'revision': set.revision,
                  },
                );
      return from.setlist(r);
    }, map: _conflictOr);
  }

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
}
