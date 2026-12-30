/// Errors of a sync backend, by kind, so the client can react to them.
library;

/// Why a backend call failed; the UI shows a message per kind.
enum BackendErrorKind {
  /// No connection to the server.
  network,

  /// The answer did not come from a setDING server: a 4xx without
  /// PocketBase's JSON error body, e.g. the block page of a proxy or
  /// firewall (Zscaler refusing a newly registered domain) or a website at
  /// a wrong server address (#1335).
  foreignResponse,

  /// Wrong email or password.
  invalidCredentials,

  /// An account with this email address already exists.
  emailTaken,

  /// The email address is not valid.
  invalidEmail,

  /// The password does not meet the server's requirements.
  weakPassword,

  /// The band must keep at least one admin (ADR-0005).
  lastAdmin,

  /// The account cannot be deleted while the person is the only admin of
  /// an organization (ADR-0052).
  soleOrgAdmin,

  /// The record does not exist or the user may not change it.
  notAllowed,

  /// The person is not a member of the band's organization.
  notOrgMember,

  /// The invitation link is unknown (mistyped or deleted).
  inviteUnknown,

  /// The invitation link has expired (valid for 7 days).
  inviteExpired,

  /// The invitation link was revoked by an admin.
  inviteRevoked,

  /// The link cannot be shown again: it was created before the server kept
  /// tokens, or the server has no key for them (issue #579).
  inviteNotStored,

  /// The founder invitation was used already (ADR-0024).
  inviteUsed,

  /// The server only accepts new accounts with an invitation (ADR-0024).
  /// The account already has an open request for an organization
  /// (ADR-0079).
  orgRequestPending,

  /// The server keeps no more open requests for organizations (ADR-0079).
  orgRequestsFull,

  /// The server could not mail the request for an organization to its
  /// operator, so it was not stored (ADR-0079).
  orgRequestNotSent,

  invitationRequired,

  /// The email address is not confirmed yet; the server sent a mail
  /// (ADR-0024).
  emailNotVerified,

  /// New organizations need a founder invitation on this server (ADR-0024).
  founderInvitationRequired,

  /// The song was changed on the server since the local change was based on
  /// it (ADR-0004); the user decides.
  conflict,

  /// Not signed in.
  signedOut,

  /// This app version is older than the server accepts (HTTP 426,
  /// ADR-0029); the person has to update setDING.
  updateRequired,

  /// Too many attempts: the server refuses requests from this address for a
  /// while (HTTP 429, its rate limits); waiting a minute helps (#1324).
  rateLimited,

  /// Any other error reported by the server.
  server,
}

class BackendException implements Exception {
  const BackendException(this.kind, [this.detail, this.statusCode]);

  final BackendErrorKind kind;

  /// Technical detail for logs; never shown to the user. For an error
  /// reported by the server, its response body.
  final Object? detail;

  /// HTTP status of the server's answer, where it decides [refused]: for
  /// [BackendErrorKind.server]; null when unknown.
  final int? statusCode;

  /// Whether the server refused the request for good (#1225): sending it
  /// again gets the same answer, e.g. no permission (403/404) or a
  /// validation error (400). False for errors that may go away by
  /// themselves: no network, a foreign answer (a proxy's block page), signed out, an app update needed (426), a
  /// conflict, a rate limit (429) or a server error (5xx).
  bool get refused => switch (kind) {
    BackendErrorKind.network ||
    BackendErrorKind.foreignResponse ||
    BackendErrorKind.signedOut ||
    BackendErrorKind.updateRequired ||
    BackendErrorKind.rateLimited ||
    BackendErrorKind.conflict => false,
    BackendErrorKind.server => switch (statusCode) {
      408 || 429 => false,
      final s? => s >= 400 && s < 500,
      null => false,
    },
    _ => true,
  };

  /// Whether a create that failed with this error is retried as an update:
  /// the server refused it (a 4xx, e.g. PocketBase's 400 for an ID that
  /// exists), so the record may have been created meanwhile by another
  /// device or by a create whose response got lost. An error that may go
  /// away (5xx, 408, 429, 426, no network) is not: the create stays in the
  /// outbox and is sent again as it is in the next sync, and is never
  /// turned into the update's refusal (#1264, #1268).
  bool get retryCreateAsUpdate => kind == BackendErrorKind.server && refused;

  /// Whether the server's rules refused a create: PocketBase answers it with
  /// 400 like a validation error, but names no field in `data` (#2107), and
  /// not with the 403 or 404 of a change without permission.
  bool get createDenied =>
      kind == BackendErrorKind.server &&
      statusCode == 400 &&
      switch (detail) {
        {'data': final Map<Object?, Object?> data} => data.isEmpty,
        _ => false,
      };

  /// The error code the server gave for [field] of the record (a
  /// PocketBase validation error, e.g. `validation_file_size_limit`), or
  /// null.
  String? fieldCode(String field) {
    final body = detail;
    final data = body is Map ? body['data'] : null;
    final error = data is Map ? data[field] : null;
    return error is Map ? error['code'] as String? : null;
  }

  @override
  String toString() => 'BackendException(${kind.name}, $detail)';
}
