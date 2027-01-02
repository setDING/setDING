/// The server's registration mode and the invites to organizations.
library;

import 'package:flutter/foundation.dart';

import '../data/person_name.dart';
import 'sync_backend.dart';

/// State of an invitation link.
/// `used` only for founder invitations, which can be used once (ADR-0024).
enum InviteStatus { valid, expired, revoked, used }

/// Who may create accounts on the server (ADR-0024). [unknown] when the
/// server could not be asked; the app then offers nothing that needs an
/// open server.
enum RegistrationMode { open, inviteOnly, unknown }

/// Settings of the server the app needs before signing in (ADR-0024).
@immutable
class ServerConfig {
  const ServerConfig({
    this.registration = RegistrationMode.open,
    this.emailVerification = false,
    this.minClientVersion,
    this.latestClientVersion,
    this.serverVersion,
    this.linkBase,
    this.operatorContact,
    this.organizationRequests = false,
    this.maxAttachmentBytes,
  });

  /// Assumed when the server cannot be asked (offline, older server): not
  /// treated as open, so the app offers no sign-up without an invitation and
  /// no new organization (issue #829); the server enforces its own settings.
  static const unknown = ServerConfig(registration: RegistrationMode.unknown);

  final RegistrationMode registration;

  /// New accounts must confirm their email address before signing in.
  final bool emailVerification;

  /// The lowest app version the server accepts (ADR-0029); null if the
  /// server does not say (older server, or not reachable).
  final String? minClientVersion;

  /// The newest app release (ADR-0036); null if the server does not say
  /// (older server, deployed from a working tree, or not reachable).
  final String? latestClientVersion;

  /// The version of the server, stamped by its deploy (ADR-0014); null if
  /// the server does not say (deployed without a stamp, older server, or not
  /// reachable). An older server than the app is hinted at (#1947).
  final String? serverVersion;

  /// The base of links to sets and songs (ADR-0065): the web client's URL,
  /// else the server's; null if the server does not say (older server, or
  /// not reachable).
  final String? linkBase;

  /// The mail address people ask for a new organization on an invite-only
  /// server (ADR-0079); null if the operator set none (or an older server,
  /// or not reachable). Public, set on purpose by the operator.
  final String? operatorContact;

  /// The maximum size of a PDF or image attachment (ADR-0070); null if the
  /// server could not be asked. The app uses `maxFileBytesProvider`.
  final int? maxAttachmentBytes;

  bool get inviteOnly => registration == RegistrationMode.inviteOnly;

  /// Anyone may sign up and found organizations; false while the mode is
  /// [RegistrationMode.unknown].
  bool get openRegistration => registration == RegistrationMode.open;

  /// Whether the server takes requests for an organization itself
  /// (ADR-0079, stage 2); otherwise the app opens a mail to
  /// [operatorContact].
  final bool organizationRequests;

  /// Whether the app offers *Request an organization* (ADR-0079): only where
  /// organizations need the operator and the operator says whom to ask.
  bool get canRequestOrganization => inviteOnly && operatorContact != null;

  /// Whether *Request an organization* sends the request to the server
  /// instead of opening a mail.
  bool get sendsOrganizationRequests =>
      canRequestOrganization && organizationRequests;
}

/// A request for a new organization that waits for the operator's decision
/// (ADR-0079).
@immutable
class OrganizationRequest {
  const OrganizationRequest({
    required this.id,
    required this.name,
    this.note = '',
    required this.requestedAt,
  });

  final String id;

  /// The name of the organization asked for.
  final String name;
  final String note;
  final DateTime requestedAt;
}

/// An invitation link with its URL: right after creating it, or shown again
/// while it is valid (the server keeps the token encrypted, issue #579).
@immutable
class CreatedInvite {
  const CreatedInvite({
    required this.id,
    required this.url,
    required this.expires,
  });

  final String id;
  final String url;
  final DateTime expires;
}

/// An invitation link of an organization as admins see it.
@immutable
class InviteInfo {
  const InviteInfo({
    required this.id,
    required this.created,
    required this.expires,
    required this.revoked,
    this.joined = const [],
    this.bandName,
  });

  final String id;
  final DateTime created;
  final DateTime expires;
  final bool revoked;

  /// Names of the people who joined with this link.
  final List<String> joined;

  /// The band the link also leads into (ADR-0023); null for links into the
  /// organization only.
  final String? bandName;

  InviteStatus statusAt(DateTime now) => revoked
      ? InviteStatus.revoked
      : (expires.isBefore(now) ? InviteStatus.expired : InviteStatus.valid);
}

/// What a link leads to, shown before joining.
@immutable
class InvitePreview {
  const InvitePreview({
    required this.organizationId,
    required this.organizationName,
    required this.status,
    required this.alreadyMember,
    this.founder = false,
    this.bandName,
    this.contact,
  });

  /// Empty for a founder invitation (the organization does not exist yet).
  final String organizationId;
  final String organizationName;
  final InviteStatus status;
  final bool alreadyMember;

  /// Redeeming founds the organization [organizationName] with the user as
  /// its admin (ADR-0024).
  final bool founder;

  /// The band the link also leads into (invitation of a band leader,
  /// ADR-0023).
  final String? bandName;

  /// The person without an account a personal invitation is for (ADR-0064):
  /// their name and mail address prefill the sign-up, and redeeming it puts
  /// the account in their place in every lineup. Null for other links and
  /// once the link is no longer valid.
  final ({PersonName name, String? email})? contact;

  /// A personal invitation: also redeemed by people already in the
  /// organization, to link the contact to their account.
  bool get personal => contact != null;
}

/// Extracts the token from an invitation link (`https://…/invite/<token>`,
/// `setding://invite/<token>`) or a pasted token; null if there is none.
String? inviteTokenFrom(String input) {
  final text = input.trim();
  final inLink = RegExp(r'invite/([A-Za-z0-9]{16,64})').firstMatch(text);
  if (inLink != null) return inLink.group(1);
  return RegExp(r'^[A-Za-z0-9]{16,64}$').hasMatch(text) ? text : null;
}
