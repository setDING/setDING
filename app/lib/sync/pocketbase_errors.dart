/// PocketBase errors mapped to [BackendException]s.
library;

import 'package:pocketbase/pocketbase.dart';

import 'sync_backend.dart';

/// The [BackendException] for the failed request [e].
BackendException backendExceptionFrom(
  ClientException e, {
  bool credentials = false,
  bool invite = false,
}) {
  if (e.statusCode == 0) {
    return BackendException(BackendErrorKind.network, e.originalError);
  }
  // The server refuses this app version (ADR-0029).
  if (e.statusCode == 426) {
    return BackendException(BackendErrorKind.updateRequired, e.response);
  }
  // Too many attempts (the server's rate limits, #1324).
  if (e.statusCode == 429) {
    return BackendException(BackendErrorKind.rateLimited, e.response, 429);
  }
  // A 4xx without PocketBase's error body ({"status", "message", "data"})
  // came from something in between or from another server: the SDK turns a
  // body that is not JSON into an empty map (#1335).
  if (e.statusCode >= 400 && e.statusCode < 500 && !_fromPocketBase(e)) {
    return BackendException(
      BackendErrorKind.foreignResponse,
      e.response,
      e.statusCode,
    );
  }
  if (invite && e.statusCode == 410) {
    final data = e.response['data'];
    final code = data is Map && data['token'] is Map
        ? (data['token'] as Map)['code']
        : null;
    return BackendException(switch (code) {
      'revoked' => BackendErrorKind.inviteRevoked,
      'used' => BackendErrorKind.inviteUsed,
      _ => BackendErrorKind.inviteExpired,
    }, e.response);
  }
  if (invite && e.statusCode == 409) {
    return BackendException(BackendErrorKind.inviteNotStored, e.response);
  }
  if (invite && e.statusCode == 404) {
    return BackendException(BackendErrorKind.inviteUnknown, e.response);
  }
  final data = e.response['data'];
  String? codeOf(String field) {
    final error = data is Map ? data[field] : null;
    return error is Map ? error['code'] as String? : null;
  }

  // Registration settings of the server (ADR-0024).
  if (codeOf('invite') == 'invitation_required') {
    return BackendException(BackendErrorKind.invitationRequired, e.response);
  }
  if (codeOf('email') == 'email_not_verified') {
    return BackendException(BackendErrorKind.emailNotVerified, e.response);
  }
  if (codeOf('organization') == 'founder_invitation_required') {
    return BackendException(
      BackendErrorKind.founderInvitationRequired,
      e.response,
    );
  }
  // Requests for an organization (ADR-0079).
  final request = switch (codeOf('name')) {
    'pending_exists' => BackendErrorKind.orgRequestPending,
    'requests_full' => BackendErrorKind.orgRequestsFull,
    'mail_failed' => BackendErrorKind.orgRequestNotSent,
    _ => null,
  };
  if (request != null) return BackendException(request, e.response);
  if (credentials && e.statusCode == 400) {
    return BackendException(BackendErrorKind.invalidCredentials, e.response);
  }
  if (e.statusCode == 403 || e.statusCode == 404) {
    return BackendException(BackendErrorKind.notAllowed, e.response);
  }
  if (e.statusCode == 401) {
    return BackendException(BackendErrorKind.signedOut, e.response);
  }
  final fields = e.response['data'];
  if (fields is Map) {
    String? code(String field) {
      final error = fields[field];
      return error is Map ? error['code'] as String? : null;
    }

    final email = code('email');
    if (email == 'validation_not_unique') {
      return BackendException(BackendErrorKind.emailTaken, e.response);
    }
    if (email != null) {
      return BackendException(BackendErrorKind.invalidEmail, e.response);
    }
    // Deleting the account (ADR-0052).
    if (code('organizations') == 'last_admin') {
      return BackendException(BackendErrorKind.soleOrgAdmin, e.response);
    }
    // Changing the password or deleting the account with a wrong
    // current password (issue #779, ADR-0052).
    if (code('oldPassword') != null || code('password') == 'invalid_password') {
      return BackendException(BackendErrorKind.invalidCredentials, e.response);
    }
    if (code('password') != null || code('passwordConfirm') != null) {
      return BackendException(BackendErrorKind.weakPassword, e.response);
    }
    if (code('role') == 'last_admin') {
      return BackendException(BackendErrorKind.lastAdmin, e.response);
    }
    if (code('user') == 'not_org_member') {
      return BackendException(BackendErrorKind.notOrgMember, e.response);
    }
  }
  return BackendException(BackendErrorKind.server, e.response, e.statusCode);
}

/// Whether [e] carries PocketBase's JSON error body.
bool _fromPocketBase(ClientException e) =>
    e.response.containsKey('status') || e.response.containsKey('message');
