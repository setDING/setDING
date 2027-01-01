/// Songs, their mistake reports and attachments as a sync backend delivers
/// them.
library;

import 'package:flutter/foundation.dart';

import 'sync_backend.dart';

/// A song as stored on the server (ADR-0017: per organization).
@immutable
class RemoteSong {
  const RemoteSong({
    required this.id,
    required this.organizationId,
    required this.title,
    required this.chordpro,
    this.revision = 0,
    this.deleted = false,
    this.deletedAt,
    this.purged = false,
    this.createdBy,
    this.updatedBy,
    this.workId,
    this.language,
    this.versionLabel,
    this.contentRevision = 0,
    this.created,
    this.reviewState,
    this.reviewReason,
    this.reviewedBy,
    this.reviewedAt,
  });

  final String id;
  final String organizationId;
  final String title;
  final String chordpro;

  /// Review status (ADR-0060): `to_review` or null (approved), with its
  /// reason; last writer wins, sent on create and by
  /// [SyncBackend.pushSongReview], never with an update of the content.
  final String? reviewState;
  final String? reviewReason;

  /// Who set the review status and when; set by the server, never sent.
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final int revision;
  final bool deleted;

  /// When it was deleted, for the trash (ADR-0043): sent with a deletion
  /// (it may have happened offline), set by the server otherwise.
  final DateTime? deletedAt;

  /// Content purged by the server 30 days after the deletion (ADR-0043),
  /// or deleted permanently from the trash (#866): sent with a deleted
  /// record, the server then clears its content.
  final bool purged;

  /// Creator and last editor (ADR-0023); set by the server, never sent.
  final String? createdBy;
  final String? updatedBy;

  /// When the song was created on the server (`created`, #868); set by
  /// the server, never sent. Null where unknown.
  final DateTime? created;

  /// Version group, language set by hand (ADR-0053) and version label
  /// (ADR-0077): last writer wins per field, sent on create and by
  /// [SyncBackend.pushSongLink], never with an update of the content.
  final String? workId;
  final String? language;
  final String? versionLabel;

  /// Revision of the last change of everything but the link fields
  /// (ADR-0053), set by the server; 0 from a server before it, then
  /// [revision] counts.
  final int contentRevision;

  /// The revision the content of the song last changed at.
  int get effectiveContentRevision =>
      contentRevision > 0 ? contentRevision : revision;
}

/// A mistake report of a song as stored on the server (ADR-0060).
@immutable
class RemoteSongReport {
  const RemoteSongReport({
    required this.id,
    required this.songId,
    required this.organizationId,
    required this.category,
    this.authorId,
    this.comment = '',
    this.location,
    this.screenshot,
    this.status = 'open',
    this.resolution,
    this.resolvedBy,
    this.resolvedAt,
    this.created,
    this.revision = 0,
    this.deleted = false,
    this.purged = false,
  });

  final String id;
  final String songId;
  final String organizationId;

  /// Set by the server: the person who reported it; null once they deleted
  /// their account.
  final String? authorId;
  final String category;
  final String comment;

  /// Where in the song (JSON object), or null.
  final Map<String, dynamic>? location;

  /// Name of the screenshot file on the server, or null.
  final String? screenshot;
  final String status;
  final String? resolution;

  /// Set by the server when the report is resolved.
  final String? resolvedBy;
  final DateTime? resolvedAt;
  final DateTime? created;
  final int revision;
  final bool deleted;
  final bool purged;
}

/// PDF attachment metadata as stored on the server (ADR-0009, ADR-0017).
@immutable
class RemoteAttachment {
  const RemoteAttachment({
    required this.id,
    required this.organizationId,
    required this.songId,
    required this.name,
    this.file,
    this.pages,
    this.sizeBytes = 0,
    this.revision = 0,
    this.deleted = false,
    this.deletedAt,
    this.purged = false,
    this.updatedBy,
    this.ownerId,
  });

  final String id;
  final String organizationId;
  final String songId;
  final String name;

  /// The owner of a personal PDF (ADR-0083), stored in the server's
  /// collection `personal_attachments`; null for an attachment of the song.
  final String? ownerId;

  /// Whether this is a personal PDF (ADR-0083).
  bool get personal => ownerId != null;

  /// The server collection that holds it.
  String get collection => personal ? 'personal_attachments' : 'attachments';

  /// File name on the server (download), null before the upload.
  final String? file;
  final int? pages;
  final int sizeBytes;
  final int revision;
  final bool deleted;

  /// When it was deleted, for the trash (ADR-0043): sent with a deletion
  /// (it may have happened offline), set by the server otherwise.
  final DateTime? deletedAt;

  /// Content purged by the server 30 days after the deletion (ADR-0043);
  /// never sent.
  final bool purged;

  /// Last editor (ADR-0045); set by the server, never sent.
  final String? updatedBy;
}

/// What an entry of the change history of a song is about (ADR-0092).
enum SongChangeKind {
  /// The song as it was when the server began to keep the history.
  baseline,
  created,
  text,
  attachmentAdded,
  attachmentRemoved,
}

/// An entry of the change history of a song (ADR-0092).
@immutable
class RemoteSongChange {
  const RemoteSongChange({
    required this.id,
    required this.songId,
    required this.kind,
    required this.at,
    this.userId,
    this.title = '',
    this.chordpro = '',
    this.previous,
    this.attachment,
  });

  final String id;
  final String songId;
  final SongChangeKind kind;
  final DateTime at;

  /// Who made the change; null when the account was deleted.
  final String? userId;

  /// The song after the change; empty for an attachment.
  final String title;
  final String chordpro;

  /// The song before a change of its text; null when it is not known.
  final ({String title, String chordpro})? previous;

  /// The name of the attachment.
  final String? attachment;
}

/// A page of the change history, newest first; [next] asks for the one
/// after it, null on the last page.
typedef SongChangePage = ({List<RemoteSongChange> changes, int? next});
