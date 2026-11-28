import 'package:pocketbase/pocketbase.dart';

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

  /// Only well-formed tokens go into a URL path.
  static String _token(String token) {
    if (inviteTokenFrom(token) != token) {
      throw const BackendException(BackendErrorKind.inviteUnknown);
    }
    return token;
  }
}
