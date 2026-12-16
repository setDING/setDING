/// Organizations, bands, their members and contacts as a sync backend
/// delivers them (ADR-0017).
library;

import 'package:flutter/foundation.dart';

import '../data/band_role.dart';
import 'sync_backend.dart';

/// A member of an organization or a band as reported by the server.
/// [R] is [OrgRole] for people of an organization and [BandRole] for band
/// members (ADR-0023).
@immutable
class RemoteMember<R extends Enum> {
  const RemoteMember({
    required this.membershipId,
    required this.userId,
    required this.name,
    this.firstName = '',
    this.lastName = '',
    this.nickname = '',
    this.email,
    required this.role,
    this.revision = 0,
  });

  final String membershipId;
  final String userId;

  /// The display name the server keeps; the fallback of older servers.
  final String name;

  /// First name, last name and nickname (ADR-0062); empty on older servers.
  final String firstName;
  final String lastName;
  final String nickname;

  /// Only known for the signed-in user (other addresses are not public).
  final String? email;
  final R role;
  final int revision;
}

/// A band visible to the signed-in user, with its active members.
@immutable
class RemoteBand {
  const RemoteBand({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.revision,
    required this.members,
    this.staleAfterMonths = 0,
  });

  final String id;
  final String organizationId;
  final String name;
  final int revision;
  final List<RemoteMember<BandRole>> members;

  /// Months after which a song counts as not played for a while; 0 = the
  /// default (ADR-0046).
  final int staleAfterMonths;
}

/// How often a band of an organization played a song, as the server sums it
/// up (ADR-0046): never the sets themselves.
@immutable
class RemoteOrgPlay {
  const RemoteOrgPlay({
    required this.songId,
    required this.bandId,
    required this.bandName,
    required this.count,
    required this.last,
    this.key,
    this.dates,
  });

  final String songId;
  final String bandId;
  final String bandName;
  final int count;
  final DateTime last;

  /// The gig date of every play, newest first; null from a server that does
  /// not send them (before #1802).
  final List<DateTime>? dates;

  /// The key of the most recent play with frozen values (international
  /// notation), if any.
  final String? key;
}

/// A closed organization of the signed-in user in the trash (ADR-0044).
@immutable
class ClosedOrganization {
  const ClosedOrganization({
    required this.id,
    required this.name,
    required this.closedAt,
    required this.isAdmin,
    this.closedBy,
  });

  final String id;
  final String name;
  final DateTime closedAt;

  /// The user's role there is admin: they may restore it.
  final bool isAdmin;

  /// Name of the person who closed it, if known.
  final String? closedBy;
}

/// A band in the trash of its organization (ADR-0044).
@immutable
class DeletedBand {
  const DeletedBand({
    required this.id,
    required this.name,
    required this.deletedAt,
  });

  final String id;
  final String name;
  final DateTime deletedAt;
}

/// The file storage an organization uses on the server (ADR-0070): its
/// PDF attachments still on the disk, the trash included.
@immutable
class OrgStorage {
  const OrgStorage({
    required this.usedBytes,
    required this.limitBytes,
    this.liveBytes = 0,
    this.trashBytes = 0,
  });

  final int usedBytes;

  /// Null when the server sets no limit.
  final int? limitBytes;

  /// Of [usedBytes]: attachments of songs in the library.
  final int liveBytes;

  /// Of [usedBytes]: deleted attachments and those of deleted songs, which
  /// count until they are purged.
  final int trashBytes;

  /// What is still free; null without a limit, 0 when full or over it.
  int? get freeBytes => switch (limitBytes) {
    null => null,
    final limit => usedBytes >= limit ? 0 : limit - usedBytes,
  };

  /// Whether a file of [bytes] still fits.
  bool fits(int bytes) => freeBytes == null || bytes <= freeBytes!;

  /// From 90 % of the limit the app warns (ADR-0070 §7).
  bool get nearlyFull =>
      limitBytes != null && limitBytes! > 0 && usedBytes >= limitBytes! * 0.9;

  @override
  bool operator ==(Object other) =>
      other is OrgStorage &&
      other.usedBytes == usedBytes &&
      other.limitBytes == limitBytes &&
      other.liveBytes == liveBytes &&
      other.trashBytes == trashBytes;

  @override
  int get hashCode => Object.hash(usedBytes, limitBytes, liveBytes, trashBytes);
}

/// An organization of the signed-in user (ADR-0017) with its people and the
/// bands the user can see.
@immutable
class RemoteOrganization {
  const RemoteOrganization({
    required this.id,
    required this.name,
    required this.revision,
    required this.members,
    required this.bands,
  });

  final String id;
  final String name;
  final int revision;
  final List<RemoteMember<OrgRole>> members;
  final List<RemoteBand> bands;
}

/// A person of an organization without an account (ADR-0064) as stored on
/// the server. [email] is only sent to the people who may edit sets.
@immutable
class RemoteContact {
  const RemoteContact({
    required this.id,
    required this.organizationId,
    required this.firstName,
    this.lastName = '',
    this.nickname = '',
    this.email,
    this.linkedUserId,
    this.createdBy,
    this.revision = 0,
    this.deleted = false,
  });

  final String id;
  final String organizationId;
  final String firstName;
  final String lastName;
  final String nickname;
  final String? email;

  /// Set by the server when the contact's personal invitation is redeemed.
  final String? linkedUserId;

  /// Set by the server.
  final String? createdBy;
  final int revision;
  final bool deleted;
}
