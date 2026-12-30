import 'package:drift/drift.dart';

import 'database.dart';

/// Server collections of synced records (ADR-0015, ADR-0017).
abstract final class SyncCollection {
  static const songs = 'songs';

  /// A link field of a song (ADR-0053), pushed on its own, last writer wins
  /// per field; the outbox record ID is [songLinkRecordId]. Never a server
  /// collection of its own.
  static const songLinks = 'song_links';

  /// The review status of a song (ADR-0060), pushed on its own, last writer
  /// wins; the outbox record ID is the song ID. Never a server collection
  /// of its own.
  static const songReview = 'song_review';

  /// Mistake reports (ADR-0060); the outbox record ID is the report ID.
  static const songReports = 'song_reports';

  /// Which mistake reports of an organization the last pull could read
  /// (ADR-0060): no outbox, only a cursor per organization holding 1 for
  /// the user's own reports and 2 for all. When it changes with the user's
  /// roles, the reports are pulled again from the start (#1194).
  static const songReportsScope = 'song_reports_scope';

  /// People without an account (ADR-0064); the outbox record ID is the
  /// contact ID.
  static const contacts = 'contacts';
  static const setlists = 'setlists';
  static const attachments = 'attachments';

  /// Personal PDFs (ADR-0083): only a cursor per organization and account
  /// ([personalAttachmentsCursor]); their changes go into the outbox as
  /// [attachments], as they share the local table.
  static const personalAttachments = 'personal_attachments';

  /// Personal adjustments (ADR-0020); the outbox record ID is
  /// [overlayRecordId].
  static const overlays = 'overlays';

  /// Band arrangements (ADR-0025); the outbox record ID is
  /// [arrangementRecordId].
  static const arrangements = 'arrangements';

  /// Personal settings (ADR-0027); the outbox record ID is the user ID.
  static const userSettings = 'user_settings';

  /// Freehand annotations (ADR-0032); the outbox record ID is
  /// [annotationRecordId].
  static const annotations = 'annotations';

  /// Plays across the bands of an organization (ADR-0046): no outbox, only
  /// a cursor per organization holding when they were fetched (seconds
  /// since the epoch).
  static const orgPlays = 'org_plays';
}

/// The sync cursor of the personal PDFs of [userId] in an organization
/// (ADR-0083): per account, so two accounts of one device do not skip each
/// other's records; kept under the organization's scope, so removing the
/// organization from the device resets it.
String personalAttachmentsCursor(String userId) =>
    '${SyncCollection.personalAttachments}:$userId';

/// Outbox record ID of the annotations of [ownerId] on [songId]: its
/// ChordPro text ([target] empty) or a PDF attachment.
String annotationRecordId(String ownerId, String songId, String target) =>
    '$ownerId:$songId:$target';

/// Owner, song and target of an [annotationRecordId].
(String, String, String) parseAnnotationRecordId(String id) {
  final parts = id.split(':');
  return (parts[0], parts[1], parts.length > 2 ? parts[2] : '');
}

/// Languages a song can be marked with (ADR-0053): German, Swiss German,
/// English, French, Italian, Spanish, Portuguese, Dutch and other.
const songLanguages = [
  'de',
  'gsw',
  'en',
  'fr',
  'it',
  'es',
  'pt',
  'nl',
  'other',
];

/// Longest version label of a song (ADR-0077), as on the server.
const songVersionLabelMaxLength = 40;

/// Whether the trimmed [label] can be the version label of a song
/// (ADR-0077): one line of at most [songVersionLabelMaxLength] characters.
bool isSongVersionLabel(String label) =>
    label.runes.length <= songVersionLabelMaxLength &&
    !label.runes.any((r) => r < 0x20 || r == 0x7f);

/// A link field of a song (ADR-0053, ADR-0077), synced last writer wins per
/// field.
enum SongLinkField {
  workId('work_id'),
  language('language'),
  versionLabel('version_label');

  const SongLinkField(this.serverName);

  /// Name of the field on the server.
  final String serverName;
}

/// Outbox record ID of the link field [field] (its server name, e.g.
/// `work_id`) of [songId] (ADR-0053).
String songLinkRecordId(String songId, String field) => '$songId:$field';

/// Song and field of a [songLinkRecordId].
(String, String) parseSongLinkRecordId(String id) {
  final i = id.indexOf(':');
  return (id.substring(0, i), id.substring(i + 1));
}

/// Outbox record ID of the arrangement of [bandId] for [songId].
String arrangementRecordId(String bandId, String songId) => '$bandId:$songId';

/// Band and song of an [arrangementRecordId].
(String, String) parseArrangementRecordId(String id) {
  final i = id.indexOf(':');
  return (id.substring(0, i), id.substring(i + 1));
}

/// Outbox record ID of the personal adjustments of [ownerId] for [songId].
String overlayRecordId(String ownerId, String songId) => '$ownerId:$songId';

/// Owner and song of an [overlayRecordId].
(String, String) parseOverlayRecordId(String id) {
  final i = id.indexOf(':');
  return (id.substring(0, i), id.substring(i + 1));
}

/// Records a local change for the sync (ADR-0004) as a change of the
/// signed-in account ([AppDatabase.outboxUser], ADR-0078). Changes in the
/// local library ([localBandId]) are never synced.
///
/// A pending entry of the record without an account (made signed out or
/// before schema 52) takes the change too instead of a second entry.
///
/// [automatic] marks a change the app made by itself (#2029); an entry stays
/// automatic only while all of its changes are. A discarded change that has
/// not been undone yet is sent after all, with the new one (#2060).
Future<void> markDirty(
  AppDatabase db,
  String collection,
  String recordId, {
  required String scope,
  bool automatic = false,
}) async {
  if (scope == localBandId) return;
  // One statement, so a caller's write and its entry fail together.
  await db.customStatement(
    'INSERT INTO sync_outbox (collection, record_id, user_id, version, automatic) '
    'VALUES (?1, ?2, CASE WHEN EXISTS (SELECT 1 FROM sync_outbox '
    "WHERE collection = ?1 AND record_id = ?2 AND user_id = '') "
    "THEN '' ELSE ?3 END, 1, ?4) "
    'ON CONFLICT (collection, record_id, user_id) '
    'DO UPDATE SET version = version + 1, '
    'automatic = MIN(automatic, excluded.automatic), discard = 0',
    [collection, recordId, db.outboxUser, automatic ? 1 : 0],
  );
  db.notifyUpdates({
    TableUpdate.onTable(db.syncOutbox, kind: UpdateKind.insert),
  });
}

/// From this many failed attempts in a row on, a change counts as stuck and
/// is shown to the person (#2060).
const stuckAfterFailures = 5;

/// The outbox entries [userId] pushes (ADR-0078): its own and those
/// without an account.
Expression<bool> outboxOf(SyncOutbox o, String userId) =>
    o.userId.isIn([userId, '']);

/// Whether changes of [userId] are waiting to be pushed, kept up to date
/// (ADR-0078): the mark of an account in the account list.
Stream<bool> watchPendingChanges(AppDatabase db, String userId) =>
    (db.select(db.syncOutbox)
          ..where((o) => o.userId.equals(userId))
          ..limit(1))
        .watch()
        .map((rows) => rows.isNotEmpty)
        .distinct();

/// Whether changes of [userId] are waiting to be pushed (ADR-0078); entries
/// without an account do not count.
Future<bool> hasPendingChanges(AppDatabase db, String userId) async =>
    (await (db.select(db.syncOutbox)
              ..where((o) => o.userId.equals(userId))
              ..limit(1))
            .get())
        .isNotEmpty;
