import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/band_role.dart';
import '../data/outbox.dart' show SongLinkField;
import '../data/other_band_sets.dart';
import '../data/person_name.dart';
import 'backend_errors.dart';
import 'remote_organizations.dart';
import 'remote_personal.dart';
import 'remote_sets.dart';
import 'remote_songs.dart';
import 'server_invites.dart';

export '../data/band_role.dart';
export '../data/outbox.dart' show SongLinkField;
export '../data/other_band_sets.dart' show OtherBandSets;
export '../data/person_name.dart' show NameFormat, PersonName;
export 'backend_errors.dart';
export 'remote_organizations.dart';
export 'remote_personal.dart';
export 'remote_sets.dart';
export 'remote_songs.dart';
export 'server_invites.dart';

/// Default setDING server (ADR-0014).
const defaultServerUrl = 'https://api.setding.app';

/// The signed-in user.
@immutable
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    this.firstName,
    this.lastName,
    this.nickname = '',
  });

  final String id;
  final String email;

  /// The display name the server keeps (nickname or full name, ADR-0062).
  final String name;

  /// First and last name (ADR-0062); null when the server does not know
  /// them (older servers), empty when the account still lacks them.
  final String? firstName;
  final String? lastName;
  final String nickname;

  /// The name parts, with [name] as the fallback.
  PersonName get person => PersonName(
    firstName: firstName ?? '',
    lastName: lastName ?? '',
    nickname: nickname,
    fallback: name,
  );

  /// The server knows first and last names, but the account lacks one of
  /// them (an account from before ADR-0062): the app asks for it.
  bool get needsFullName =>
      firstName != null &&
      lastName != null &&
      (firstName!.trim().isEmpty || lastName!.trim().isEmpty);

  /// Name to show in the UI; falls back to the email address.
  String get displayName => name.trim().isEmpty ? email : name.trim();

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.id == id &&
      other.email == email &&
      other.name == name &&
      other.firstName == firstName &&
      other.lastName == lastName &&
      other.nickname == nickname;

  @override
  int get hashCode =>
      Object.hash(id, email, name, firstName, lastName, nickname);
}

/// Access to the setDING server (ADR-0004). The app talks to the backend
/// only through this interface, so the backend product can be replaced
/// without touching the rest of the app.
///
/// The session survives app restarts and works offline: a stored session is
/// considered signed in even if its token has expired; it is refreshed when
/// the server is reachable.
abstract class SyncBackend {
  /// Server base URL, e.g. [defaultServerUrl].
  String get serverUrl;

  /// The signed-in user, or null.
  AuthUser? get currentUser;

  /// Emits the user whenever the session changes (sign-in, sign-out,
  /// refresh, session invalidated by the server).
  Stream<AuthUser?> get userChanges;

  /// Signs in with email and password.
  Future<AuthUser> signIn({required String email, required String password});

  /// Creates an account and signs in. On an invite-only server the
  /// [invite] token is required (ADR-0024); it is not redeemed here. If the
  /// server requires email verification, signing in fails with
  /// [BackendErrorKind.emailNotVerified] after the account was created.
  /// [name] needs first and last name (ADR-0062).
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required PersonName name,
    String? invite,
  });

  /// Asks the server to send a password reset email.
  Future<void> requestPasswordReset(String email);

  /// Asks the server to send the email verification mail again.
  Future<void> requestVerification(String email);

  /// Registration mode and email verification of the server; works without
  /// an account (ADR-0024).
  Future<ServerConfig> fetchServerConfig();

  /// Refreshes the stored session if the server is reachable. Network errors
  /// are ignored (offline); a session rejected by the server is cleared.
  Future<void> refreshSession();

  /// Removes the signed-in account from this device. Local songs and sets
  /// are kept. The next remembered account becomes the signed-in one
  /// (ADR-0078); without one the device is signed out.
  Future<void> signOut();

  /// The other accounts this device remembers (ADR-0078), by name; never
  /// the signed-in one. Signing in while signed in remembers the account
  /// that was signed in. [userChanges] also emits when this list changes.
  List<AuthUser> get rememberedAccounts;

  /// Makes the remembered account [userId] the signed-in one, without a
  /// password, also offline; the account signed in before stays remembered.
  /// Fails with [BackendErrorKind.signedOut] if it is not remembered.
  Future<void> switchAccount(String userId);

  /// Removes the remembered account [userId] from this device.
  Future<void> forgetAccount(String userId);

  /// Signs out and forgets every remembered account (the server changes).
  Future<void> signOutAll();

  /// Changes first name, last name and nickname of the signed-in user
  /// (issue #779, ADR-0062); bandmates see them after their next sync.
  Future<AuthUser> changeName(PersonName name);

  /// Changes the password of the signed-in user (issue #779). Fails with
  /// [BackendErrorKind.invalidCredentials] if [oldPassword] is wrong. The
  /// server invalidates every session of the account; this device signs in
  /// again with [newPassword], other devices are signed out.
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  });

  /// Deletes the account of the signed-in user for good (ADR-0052) and
  /// signs out. Fails with [BackendErrorKind.invalidCredentials] if
  /// [password] is wrong and with [BackendErrorKind.soleOrgAdmin] while
  /// the person is the only admin of an organization.
  Future<void> deleteAccount(String password);

  // Organizations and bands (ADR-0005, ADR-0017) ------------------------------

  /// The organizations of the signed-in user with their people and the
  /// bands the user can see (member of the band, or organization admin).
  Future<List<RemoteOrganization>> fetchOrganizations();

  /// Renames an organization (organization admins).
  Future<void> renameOrganization(String organizationId, String name);

  /// Changes the organization role of a person (organization admins).
  Future<void> setOrgMemberRole(String orgMembershipId, OrgRole role);

  /// Changes first name, last name and nickname of a person of an
  /// organization (organization admins, ADR-0023, #1575). The names are
  /// those of the account: they change everywhere the person is a member.
  Future<void> changeOrgPersonName(
    String organizationId,
    String userId,
    PersonName name,
  );

  /// Removes a person from an organization and its bands (organization
  /// admins), or leaves it (own membership).
  Future<void> removeOrgMember(String orgMembershipId);

  /// Creates a band in [organizationId] (organization admins), or with a new
  /// organization of the same name when null. The signed-in user becomes
  /// the band's first admin.
  Future<void> createBand({
    required String id,
    required String name,
    String? organizationId,
  });

  /// Changes band settings (band and organization admins).
  Future<void> updateBand(String bandId, {String? name, int? staleAfterMonths});

  /// Deletes a band with its sets, arrangements and memberships
  /// (organization admins, ADR-0044); it stays 30 days in the trash.
  Future<void> deleteBand(String bandId);

  /// Restores a deleted band with what was deleted with it (organization
  /// admins, ADR-0044).
  Future<void> restoreBand(String bandId);

  /// Deleted bands of [organizationId] that can still be restored, most
  /// recently deleted first (organization admins, ADR-0044).
  Future<List<DeletedBand>> fetchDeletedBands(String organizationId);

  /// The sets of the other bands of the organizations in which the
  /// signed-in user leads a band or plans its sets, past 12 months and
  /// upcoming, without notes of song items and lineup (ADR-0081). Throws a
  /// [BackendException].
  Future<OtherBandSets> fetchOtherBandSets();

  /// How often each band of [organizationId] played each song of its
  /// library (ADR-0046); members of the organization only.
  Future<List<RemoteOrgPlay>> fetchOrgPlays(String organizationId);

  /// Who changed the songs of [organizationId] when, newest first
  /// (ADR-0092), or only those of [songId]; [before] is the `next` of the
  /// page before. For members of the organization; throws
  /// [BackendErrorKind.notAllowed] for everyone else and on servers without
  /// the route.
  Future<SongChangePage> fetchSongChanges(
    String organizationId, {
    String? songId,
    int? before,
  });

  /// The storage [organizationId] uses on the server and its limit
  /// (ADR-0070), for those who may upload PDFs in it; null for everyone
  /// else and on servers without the route.
  Future<OrgStorage?> fetchOrgStorage(String organizationId);

  /// The storage the signed-in user's personal PDFs use in
  /// [organizationId] and the limit per person (ADR-0083), for every member
  /// of it; null for everyone else and on servers without the route.
  Future<OrgStorage?> fetchPersonalStorage(String organizationId);

  /// Closes an organization with everything in it (organization admins,
  /// ADR-0044); it stays 30 days in the trash.
  Future<void> closeOrganization(String organizationId);

  /// Restores a closed organization (its admins, ADR-0044).
  Future<void> restoreOrganization(String organizationId);

  /// The closed organizations of the signed-in user that can still be
  /// restored, most recently closed first (ADR-0044).
  Future<List<ClosedOrganization>> fetchClosedOrganizations();

  /// Adds a person of the band's organization to the band.
  Future<void> addBandMember(String bandId, String userId, BandRole role);

  /// Changes the band role of a member (band and organization admins).
  Future<void> setMemberRole(String membershipId, BandRole role);

  /// Removes a member from a band, or leaves it (own membership).
  Future<void> removeMember(String membershipId);

  // Invitations (ADR-0005, ADR-0017) ---------------------------------------------

  /// Creates an invitation link into an organization (organization admins).
  /// With [bandId], the link also adds people to that band; band leaders
  /// may only create such links (ADR-0023). With [contactId], it is a
  /// personal invitation for a person without an account, used once
  /// (ADR-0064).
  Future<CreatedInvite> createInvite(
    String organizationId, {
    String? bandId,
    String? contactId,
  });

  /// The valid links of an organization, newest first: all of them for
  /// organization admins, those of the leader's bands otherwise; with
  /// [bandId] only the links into that band. Revoked and expired links and
  /// personal invitations (ADR-0064) are left out (issue #579).
  Future<List<InviteInfo>> fetchInvites(
    String organizationId, {
    String? bandId,
  });

  /// The URL of a valid link again, for the people who see it in
  /// [fetchInvites] (issue #579).
  Future<CreatedInvite> fetchInviteLink(String inviteId);

  /// Revokes a link; people who joined stay members.
  Future<void> revokeInvite(String inviteId);

  /// The organization and state of a link; works without an account
  /// (ADR-0024).
  Future<InvitePreview> previewInvite(String token);

  /// Joins the organization of a link as member; returns its ID.
  Future<String> redeemInvite(String token);

  // Requests for an organization (ADR-0079) -----------------------------------

  /// Asks the operator of the server for a new organization [name]. The
  /// signed-in account asks as itself and gets its request back; without an
  /// account [requesterName] and [email] say who asks, and the answer is
  /// null. [locale] is the language of the mails to the person.
  Future<OrganizationRequest?> requestOrganization({
    required String name,
    String note = '',
    required String locale,
    String? requesterName,
    String? email,
  });

  /// The signed-in account's request that waits for a decision, or null.
  Future<OrganizationRequest?> fetchOrganizationRequest();

  /// Withdraws the signed-in account's open request.
  Future<void> withdrawOrganizationRequest();

  // Songs and sets (ADR-0004) ------------------------------------------------------

  /// Songs of an organization changed after revision [since] (also deleted
  /// ones), in revision order.
  Future<List<RemoteSong>> pullSongs(String organizationId, int since);

  /// Sets of a band changed after revision [since], in revision order.
  Future<List<RemoteSet>> pullSets(String bandId, int since);

  /// Arrangements of a band changed after revision [since], in revision
  /// order (ADR-0025).
  Future<List<RemoteArrangement>> pullArrangements(String bandId, int since);

  /// Creates or updates an arrangement (last writer wins) and returns the
  /// server state.
  Future<RemoteArrangement> pushArrangement(
    RemoteArrangement arrangement, {
    required bool create,
  });

  /// The current server state of a song, or null if it does not exist.
  Future<RemoteSong?> fetchSong(String id);

  /// Creates ([create]) or updates a song and returns the server state. An
  /// update sends [song]`.revision` as base revision; if the server has moved
  /// on, it fails with [BackendErrorKind.conflict].
  Future<RemoteSong> pushSong(RemoteSong song, {required bool create});

  /// Sets one link field of an existing song to [value] (null clears it),
  /// last writer wins without a base revision (ADR-0053), and returns the
  /// server state.
  Future<RemoteSong> pushSongLink(
    String songId,
    SongLinkField field,
    String? value,
  );

  /// Sets the review status of an existing song ([state] `to_review` or
  /// null for approved, with [reason]), last writer wins without a base
  /// revision (ADR-0060), and returns the server state.
  Future<RemoteSong> pushSongReview(
    String songId,
    String? state,
    String? reason,
  );

  /// Mistake reports of an organization changed after revision [since]
  /// that the signed-in user may read (ADR-0060), in revision order.
  Future<List<RemoteSongReport>> pullSongReports(
    String organizationId,
    int since,
  );

  /// Creates ([create]) or updates a mistake report and returns the server
  /// state. An update sends the fields of the author ([asAuthor]: category,
  /// comment, location) and of the person who resolves it ([asApprover]:
  /// resolution); the status always. [screenshot] (with its file name,
  /// e.g. `x.webp`) is uploaded with the create or added to a report
  /// without one; screenshots are never replaced.
  Future<RemoteSongReport> pushSongReport(
    RemoteSongReport report, {
    required bool create,
    bool asAuthor = true,
    bool asApprover = false,
    List<int>? screenshot,
    String? screenshotName,
  });

  /// The screenshot [file] of the report [reportId] (protected, needs read
  /// access). Throws a [BackendException].
  Future<Uint8List> fetchReportScreenshot(String reportId, String file);

  /// Creates or updates a set (last writer wins) and returns the server
  /// state.
  Future<RemoteSet> pushSet(RemoteSet set, {required bool create});

  /// The sets the signed-in user plays as a substitute, with their bands'
  /// names and the arrangements of their songs (ADR-0061). Throws a
  /// [BackendException].
  Future<RemoteLineup> fetchLineup();

  /// Names and mail addresses of the people in the lineup of [setId] (the
  /// band's members for a set without one), to notify them (ADR-0061), with
  /// those of its contacts that have one (ADR-0064); only for people who may
  /// edit the set. Throws a [BackendException].
  Future<List<({String name, String email})>> fetchLineupEmails(String setId);

  /// People without an account of an organization changed after revision
  /// [since] (ADR-0064), in revision order.
  Future<List<RemoteContact>> pullContacts(String organizationId, int since);

  /// Creates ([create]) or updates a contact (last writer wins) and returns
  /// the server state.
  Future<RemoteContact> pushContact(
    RemoteContact contact, {
    required bool create,
  });

  /// PDF attachments of an organization changed after revision [since].
  Future<List<RemoteAttachment>> pullAttachments(
    String organizationId,
    int since,
  );

  /// The signed-in user's personal PDFs of an organization (ADR-0083)
  /// changed after revision [since], in revision order.
  Future<List<RemoteAttachment>> pullPersonalAttachments(
    String organizationId,
    int since,
  );

  /// Uploads a new attachment with its file ([bytes], PDF), or updates the
  /// metadata (name, deleted) of an existing one. Files are immutable. A
  /// personal PDF ([RemoteAttachment.personal], ADR-0083) goes to its own
  /// collection.
  Future<RemoteAttachment> pushAttachment(
    RemoteAttachment attachment, {
    required bool create,
    List<int>? bytes,
  });

  /// Personal adjustments of the signed-in user changed after revision
  /// [since], in revision order (ADR-0020).
  Future<List<RemoteOverlay>> pullOverlays(int since);

  /// Creates ([create]) or updates personal adjustments of the signed-in
  /// user and returns the server state (last writer wins).
  Future<RemoteOverlay> pushOverlay(
    RemoteOverlay overlay, {
    required bool create,
  });

  /// Annotation records of the signed-in user changed after revision
  /// [since], in revision order (ADR-0032).
  Future<List<RemoteAnnotations>> pullAnnotations(int since);

  /// Creates ([create]) or updates an annotation record of the signed-in
  /// user with the strokes in [RemoteAnnotations.data] (merged per stroke on
  /// the server) and returns the server state.
  Future<RemoteAnnotations> pushAnnotations(
    RemoteAnnotations annotations, {
    required bool create,
  });

  /// The personal settings of the signed-in user if they changed after
  /// revision [since], else null (ADR-0027).
  Future<RemoteUserSettings?> pullUserSettings(int since);

  /// Creates ([create], with all keys) or updates the personal settings of
  /// the signed-in user; an update merges the keys of [settings] into the
  /// stored ones (last writer wins per key). Returns the server state.
  Future<RemoteUserSettings> pushUserSettings(
    RemoteUserSettings settings, {
    required bool create,
  });

  /// Starts downloading attachment files (protected, need read access).
  /// The downloads share one file token and one HTTP client; close them
  /// when done.
  AttachmentDownloads openDownloads();

  /// Emits the name of a collection whenever the server reports a change
  /// (realtime, while online). Errors are not reported; delta sync catches
  /// up anyway.
  Stream<String> watchChanges();

  /// Releases resources.
  void dispose();
}

/// Downloads of attachment files during one sync run (ADR-0009).
abstract interface class AttachmentDownloads {
  /// Streams the file of [attachment] into [target]. Throws a
  /// [BackendException].
  Future<void> download(
    RemoteAttachment attachment,
    StreamSink<List<int>> target,
  );

  /// Releases the HTTP client.
  void close();
}
