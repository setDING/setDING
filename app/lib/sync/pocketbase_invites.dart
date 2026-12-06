import 'package:pocketbase/pocketbase.dart';

import 'pocketbase_errors.dart';
import 'pocketbase_records.dart' as from;
import 'pocketbase_session.dart';
import 'sync_backend.dart';

/// Invitations on PocketBase (ADR-0024).
mixin PocketBaseInvites on PocketBaseSession {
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

  static const _requests = '/api/setding/organization-requests';

  static OrganizationRequest? _request(Object? data) => switch (data) {
    {'request': final Map<String, dynamic> r} => OrganizationRequest(
      id: r['id'] as String,
      name: r['name'] as String,
      note: r['note'] as String? ?? '',
      requestedAt: DateTime.parse(r['requestedAt'] as String),
    ),
    _ => null,
  };

  @override
  Future<OrganizationRequest?> requestOrganization({
    required String name,
    String note = '',
    required String locale,
    String? requesterName,
    String? email,
  }) async {
    Future<Object?> post() => pb.send<dynamic>(
      _requests,
      method: 'POST',
      body: {
        'name': name,
        'note': note,
        'locale': locale,
        // An account asks as itself; the server ignores these then.
        if (currentUser == null) 'requesterName': ?requesterName,
        if (currentUser == null) 'email': ?email,
      },
    );
    // Not the invitation errors of [send]: a 409 here is about requests.
    if (currentUser != null) return _request(await signedIn(post));
    try {
      return _request(await post());
    } on ClientException catch (e) {
      throw backendExceptionFrom(e);
    }
  }

  @override
  Future<OrganizationRequest?> fetchOrganizationRequest() async =>
      _request(await signedIn(() => pb.send<dynamic>('$_requests/mine')));

  @override
  Future<void> withdrawOrganizationRequest() =>
      callSignedIn(() => pb.send<dynamic>('$_requests/mine', method: 'DELETE'));

  /// Only well-formed tokens go into a URL path.
  static String _token(String token) {
    if (inviteTokenFrom(token) != token) {
      throw const BackendException(BackendErrorKind.inviteUnknown);
    }
    return token;
  }
}
