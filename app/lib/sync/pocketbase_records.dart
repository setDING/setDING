/// PocketBase records read into the records of [SyncBackend] (ADR-0015).
library;

import 'package:pocketbase/pocketbase.dart';

import '../midi/midi_message.dart';
import 'sync_backend.dart';

/// A membership with its role from [roles] ([fallback] for unknown
/// values, e.g. a role of a newer server).
RemoteMember<R> member<R extends Enum>(
  RecordModel m,
  AuthUser me,
  List<R> roles,
  R fallback,
) {
  final userId = m.getStringValue('user');
  final user = m.get<RecordModel?>('expand.user');
  final name = user?.getStringValue('name') ?? '';
  final email = user?.getStringValue('email') ?? '';
  final role = m.getStringValue('role');
  return RemoteMember<R>(
    membershipId: m.id,
    userId: userId,
    name: userId == me.id && name.isEmpty ? me.displayName : name,
    firstName: user?.getStringValue('first_name') ?? '',
    lastName: user?.getStringValue('last_name') ?? '',
    nickname: user?.getStringValue('nickname') ?? '',
    email: userId == me.id ? me.email : (email.isEmpty ? null : email),
    role: roles.where((r) => r.name == role).firstOrNull ?? fallback,
    revision: m.getIntValue('revision'),
  );
}

/// The status of an invite as the server names it.
InviteStatus inviteStatus(String value) => switch (value) {
  'expired' => InviteStatus.expired,
  'revoked' => InviteStatus.revoked,
  'used' => InviteStatus.used,
  _ => InviteStatus.valid,
};

/// The [RemoteSong] of the PocketBase record [r].
RemoteSong song(RecordModel r) => RemoteSong(
  id: r.id,
  organizationId: r.getStringValue('organization'),
  title: r.getStringValue('title'),
  chordpro: r.getStringValue('chordpro'),
  revision: r.getIntValue('revision'),
  deleted: r.getBoolValue('deleted'),
  deletedAt: dateOrNull(r.getStringValue('deleted_at')),
  purged: r.getBoolValue('purged'),
  createdBy: nonEmptyOrNull(r.getStringValue('created_by')),
  updatedBy: nonEmptyOrNull(r.getStringValue('updated_by')),
  workId: nonEmptyOrNull(r.getStringValue('work_id')),
  language: nonEmptyOrNull(r.getStringValue('language')),
  versionLabel: nonEmptyOrNull(r.getStringValue('version_label')),
  contentRevision: r.getIntValue('content_revision'),
  created: dateOrNull(r.getStringValue('created')),
  reviewState: nonEmptyOrNull(r.getStringValue('review_state')),
  reviewReason: nonEmptyOrNull(r.getStringValue('review_reason')),
  reviewedBy: nonEmptyOrNull(r.getStringValue('reviewed_by')),
  reviewedAt: dateOrNull(r.getStringValue('reviewed_at')),
);

/// The [RemoteSongReport] of the PocketBase record [r].
RemoteSongReport report(RecordModel r) {
  final location = r.get<dynamic>('location');
  return RemoteSongReport(
    id: r.id,
    songId: r.getStringValue('song'),
    organizationId: r.getStringValue('organization'),
    authorId: nonEmptyOrNull(r.getStringValue('author')),
    category: r.getStringValue('category'),
    comment: r.getStringValue('comment'),
    location: location is Map ? location.cast<String, dynamic>() : null,
    screenshot: nonEmptyOrNull(r.getStringValue('screenshot')),
    status: r.getStringValue('status'),
    resolution: nonEmptyOrNull(r.getStringValue('resolution')),
    resolvedBy: nonEmptyOrNull(r.getStringValue('resolved_by')),
    resolvedAt: dateOrNull(r.getStringValue('resolved_at')),
    created: dateOrNull(r.getStringValue('created')),
    revision: r.getIntValue('revision'),
    deleted: r.getBoolValue('deleted'),
    purged: r.getBoolValue('purged'),
  );
}

/// [value], or null if it is empty.
String? nonEmptyOrNull(String value) => value.isEmpty ? null : value;

/// A PocketBase date, or null if empty.
DateTime? dateOrNull(String value) =>
    value.isEmpty ? null : DateTime.tryParse(value);

/// A date as PocketBase stores it, or '' for none.
String dateValue(DateTime? value) =>
    value?.toUtc().toIso8601String().replaceFirst('T', ' ') ?? '';

/// The [RemoteSet] of the PocketBase record [r].
RemoteSet setlist(RecordModel r) {
  final date = r.getStringValue('gig_date');
  final venue = r.getStringValue('venue');
  final items = r.get<dynamic>('items');
  return RemoteSet(
    id: r.id,
    bandId: r.getStringValue('band'),
    name: r.getStringValue('name'),
    gigDate: date.isEmpty ? null : DateTime.parse(date),
    extraDates: [
      for (final d in r.getListValue<String>('extra_dates'))
        ?DateTime.tryParse(d),
    ],
    venue: venue.isEmpty ? null : venue,
    origin: nonEmptyOrNull(r.getStringValue('origin')),
    items: items is List
        ? [
            // Written by other people through the API: an entry that is no
            // object is left out instead of stopping the sync.
            for (final i in items)
              if (i is Map) RemoteSetItem.fromJson(i.cast<String, dynamic>()),
          ]
        : const [],
    revision: r.getIntValue('revision'),
    deleted: r.getBoolValue('deleted'),
    deletedAt: dateOrNull(r.getStringValue('deleted_at')),
    purged: r.getBoolValue('purged'),
    updatedBy: nonEmptyOrNull(r.getStringValue('updated_by')),
    lineup: r.getListValue<String>('lineup'),
    lineupContacts: r.getListValue<String>('lineup_contacts'),
    lineupCustom: r.getBoolValue('lineup_custom'),
  );
}

/// The [RemoteContact] of the PocketBase record [r].
RemoteContact contact(RecordModel r) => RemoteContact(
  id: r.id,
  organizationId: r.getStringValue('organization'),
  firstName: r.getStringValue('first_name'),
  lastName: r.getStringValue('last_name'),
  nickname: r.getStringValue('nickname'),
  // Absent for people who may not edit sets (ADR-0064).
  email: nonEmptyOrNull(r.getStringValue('email')),
  linkedUserId: nonEmptyOrNull(r.getStringValue('linked_user')),
  createdBy: nonEmptyOrNull(r.getStringValue('created_by')),
  revision: r.getIntValue('revision'),
  deleted: r.getBoolValue('deleted'),
);

/// The name of a contact in a server route's answer: nickname, otherwise
/// first and last name (the server's display name of people, ADR-0062).
String contactName(Map<dynamic, dynamic> c) {
  final nickname = (c['nickname'] as String? ?? '').trim();
  if (nickname.isNotEmpty) return nickname;
  return [
    c['first_name'] as String? ?? '',
    c['last_name'] as String? ?? '',
  ].map((s) => s.trim()).where((s) => s.isNotEmpty).join(' ');
}

/// The [RemoteAttachment] of the PocketBase record [r].
RemoteAttachment attachment(RecordModel r) {
  final file = r.getStringValue('file');
  final pages = r.getIntValue('pages');
  // Only records of `personal_attachments` have an owner (ADR-0083).
  final owner = r.getStringValue('user');
  return RemoteAttachment(
    ownerId: owner.isEmpty ? null : owner,
    id: r.id,
    organizationId: r.getStringValue('organization'),
    songId: r.getStringValue('song'),
    name: r.getStringValue('name'),
    file: file.isEmpty ? null : file,
    pages: pages == 0 ? null : pages,
    sizeBytes: r.getIntValue('size_bytes'),
    revision: r.getIntValue('revision'),
    deleted: r.getBoolValue('deleted'),
    deletedAt: dateOrNull(r.getStringValue('deleted_at')),
    purged: r.getBoolValue('purged'),
    updatedBy: nonEmptyOrNull(r.getStringValue('updated_by')),
  );
}

/// The [RemoteOverlay] of the PocketBase record [r].
RemoteOverlay overlay(RecordModel r) {
  final data = r.get<dynamic>('data');
  return RemoteOverlay(
    id: r.id,
    userId: r.getStringValue('user'),
    songId: r.getStringValue('song'),
    data: data is Map ? data.cast<String, dynamic>() : const {},
    midi: MidiProgram.fromJson(r.get<dynamic>('midi')),
    midiPrograms: MidiPrograms.fromJson(r.get<dynamic>('midi_programs')),
    revision: r.getIntValue('revision'),
    deleted: r.getBoolValue('deleted'),
  );
}

/// The [RemoteAnnotations] of the PocketBase record [r].
RemoteAnnotations annotations(RecordModel r) {
  final data = r.get<dynamic>('data');
  final attachment = r.getStringValue('attachment');
  return RemoteAnnotations(
    id: r.id,
    userId: r.getStringValue('user'),
    songId: r.getStringValue('song'),
    attachmentId: attachment.isEmpty ? null : attachment,
    data: data is Map ? data.cast<String, dynamic>() : const {},
    revision: r.getIntValue('revision'),
    deleted: r.getBoolValue('deleted'),
  );
}

/// The [RemoteUserSettings] of the PocketBase record [r].
RemoteUserSettings userSettings(RecordModel r) {
  final data = r.get<dynamic>('data');
  return RemoteUserSettings(
    id: r.id,
    userId: r.getStringValue('user'),
    data: data is Map ? data.cast<String, dynamic>() : const {},
    revision: r.getIntValue('revision'),
  );
}

/// The [RemoteArrangement] of the PocketBase record [r].
RemoteArrangement arrangement(RecordModel r) {
  final tempo = r.getIntValue('tempo');
  return RemoteArrangement(
    id: r.id,
    bandId: r.getStringValue('band'),
    songId: r.getStringValue('song'),
    transpose: r.getIntValue('transpose'),
    sequence: nonEmptyOrNull(r.getStringValue('sequence')),
    tempo: tempo > 0 ? tempo : null,
    revision: r.getIntValue('revision'),
    deleted: r.getBoolValue('deleted'),
    updatedBy: nonEmptyOrNull(r.getStringValue('updated_by')),
  );
}
