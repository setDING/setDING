/// The attachments of songs (ADR-0009): PDFs and images stored as files
/// on this device and synced with their song.
library;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'attachment_storage.dart';
import 'database.dart';
import 'deletions.dart';
import 'outbox.dart';
import 'song_repository.dart';

const _uuid = Uuid();

/// The attachments [userId] sees (ADR-0083): those of the songs, and their
/// own personal PDFs; none of another account on the same device
/// (ADR-0078). Without an account ([userId] null or empty), only those of
/// the songs.
Expression<bool> ownAttachment($AttachmentsTable a, String? userId) =>
    userId == null || userId.isEmpty
    ? a.ownerId.isNull()
    : a.ownerId.isNull() | a.ownerId.equals(userId);

/// The attachments of the songs of a [SongRepository].
extension SongAttachments on SongRepository {
  /// Deletes the files of [attachments] that are still deleted (also by
  /// their song) once an undo is no longer possible.
  Future<void> purgeFiles(Iterable<AttachmentEntry> attachments) async {
    final ids = [for (final a in attachments) a.id];
    if (ids.isEmpty) return;
    final live = await _liveFileNames();
    final rows = await _attachmentsWithSong(db.attachments.id.isIn(ids));
    for (final (a, song) in rows) {
      // Deleted songs of the local library keep their files for the trash
      // (ADR-0043, TrashRepository.purgeLocal); synced files are downloaded
      // again after a restore.
      if (song.deleted && song.libraryId == localBandId) continue;
      if ((a.deleted || song.deleted) && !live.contains(a.fileName)) {
        await storage.delete(a.fileName);
      }
    }
  }

  /// Deletes the files of all deleted attachments and of the attachments of
  /// deleted songs, e.g. left behind when the app was closed while an undo
  /// was offered. Run at start.
  Future<void> purgeDeletedFiles() async {
    final live = await _liveFileNames();
    final rows = await _attachmentsWithSong(
      (db.attachments.deleted.equals(true) | db.songs.deleted.equals(true)) &
          (db.songs.deleted.equals(true) &
                  db.songs.libraryId.equals(localBandId))
              .not(),
    );
    for (final (a, _) in rows) {
      if (!live.contains(a.fileName) && await storage.exists(a.fileName)) {
        await storage.delete(a.fileName);
      }
    }
  }

  /// Attachments matching [filter] with their song.
  Future<List<(AttachmentEntry, SongEntry)>> _attachmentsWithSong(
    Expression<bool> filter,
  ) async =>
      (await (db.select(db.attachments).join([
            innerJoin(db.songs, db.songs.id.equalsExp(db.attachments.songId)),
          ])..where(filter)).get())
          .map((r) => (r.readTable(db.attachments), r.readTable(db.songs)))
          .toList();

  /// File names of attachments in use (not deleted, song not deleted).
  Future<Set<String>> _liveFileNames() async => {
    for (final (a, _) in await _attachmentsWithSong(
      db.attachments.deleted.equals(false) & db.songs.deleted.equals(false),
    ))
      a.fileName,
  };

  // Attachments -------------------------------------------------------------

  /// The attachments of [songId] the signed-in account sees: the song's
  /// and its own personal PDFs (ADR-0083).
  Stream<List<AttachmentEntry>> watchAttachments(String songId) =>
      (db.select(db.attachments)
            ..where(
              (a) =>
                  a.songId.equals(songId) &
                  a.deleted.equals(false) &
                  ownAttachment(a, db.outboxUser),
            )
            ..orderBy([(a) => OrderingTerm.asc(a.name)]))
          .watch();

  Future<List<AttachmentEntry>> getAttachments(String songId) =>
      (db.select(db.attachments)
            ..where(
              (a) =>
                  a.songId.equals(songId) &
                  a.deleted.equals(false) &
                  ownAttachment(a, db.outboxUser),
            )
            ..orderBy([(a) => OrderingTerm.asc(a.name)]))
          .get();

  /// Number of attachments per song ID, with the signed-in account's own
  /// personal PDFs (ADR-0083).
  Stream<Map<String, int>> watchAttachmentCounts() {
    final count = db.attachments.id.count();
    final q = db.selectOnly(db.attachments)
      ..addColumns([db.attachments.songId, count])
      ..where(
        db.attachments.deleted.equals(false) &
            ownAttachment(db.attachments, db.outboxUser),
      )
      ..groupBy([db.attachments.songId]);
    return q.watch().map(
      (rows) => {
        for (final r in rows) r.read(db.attachments.songId)!: r.read(count)!,
      },
    );
  }

  /// Adds a PDF or image attachment ([extension] without dot). Throws
  /// [AttachmentTooLargeException] above [maxAttachmentBytesFor] its type
  /// (that of the server for a PDF or an image, ADR-0070), and
  /// [AttachmentTypeMismatchException] for an image whose content is not the
  /// type of [extension] (the server would refuse it, #1227). [id]: kept
  /// when the local library is restored (ADR-0054); default a new one.
  /// With [ownerId] it is that person's personal PDF (ADR-0083), which
  /// only they see; it must be a PDF.
  Future<String> addAttachment(
    String songId, {
    required String name,
    required Uint8List bytes,
    int? pages,
    String extension = 'pdf',
    String? id,
    String? ownerId,
  }) async {
    final ext = extension.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (ownerId != null && ext != 'pdf') {
      throw ArgumentError.value(extension, 'extension', 'personal PDFs only');
    }
    final limit = maxAttachmentBytesFor('file.$ext', maxFileBytes());
    if (bytes.length > limit) {
      throw AttachmentTooLargeException(bytes.length, limitBytes: limit);
    }
    if (isImageFile('file.$ext') && !contentMatchesType('file.$ext', bytes)) {
      throw AttachmentTypeMismatchException(ext);
    }
    final newId = id ?? _uuid.v4();
    final fileName = '$newId.${ext.isEmpty ? 'bin' : ext}';
    await storage.write(fileName, bytes);
    try {
      await _write(() async {
        await db
            .into(db.attachments)
            .insert(
              AttachmentsCompanion.insert(
                id: newId,
                songId: songId,
                name: name,
                fileName: fileName,
                pages: Value(pages),
                sizeBytes: bytes.length,
                updatedAt: DateTime.now(),
                ownerId: Value(ownerId),
              ),
            );
        await _markAttachment(newId, songId, fileName);
      });
    } catch (_) {
      // Not stored: the file would be an orphan.
      await storage.delete(fileName);
      rethrow;
    }
    return newId;
  }

  /// PDFs (ADR-0009) and images for `{image}` (#1227) are synced.
  Future<void> _markAttachment(
    String id,
    String songId,
    String fileName,
  ) async {
    if (!isSyncedFile(fileName)) return;
    final song = await (db.select(
      db.songs,
    )..where((s) => s.id.equals(songId))).getSingleOrNull();
    if (song == null) return;
    await markDirty(db, SyncCollection.attachments, id, scope: song.libraryId);
  }

  Future<void> renameAttachment(String id, String name) => _write(() async {
    await (db.update(db.attachments)..where((a) => a.id.equals(id))).write(
      AttachmentsCompanion(name: Value(name), updatedAt: Value(DateTime.now())),
    );
    final a = await (db.select(
      db.attachments,
    )..where((a) => a.id.equals(id))).getSingleOrNull();
    if (a != null) await _markAttachment(a.id, a.songId, a.fileName);
  });

  /// Sends an attachment the server refused (#1225) again with the next
  /// sync, e.g. after the person got the permission or the server's limit
  /// was raised.
  Future<void> retryUpload(String id) => _write(() async {
    await (db.update(db.attachments)..where((a) => a.id.equals(id))).write(
      const AttachmentsCompanion(uploadRefused: Value(null)),
    );
    final a = await (db.select(
      db.attachments,
    )..where((a) => a.id.equals(id))).getSingleOrNull();
    if (a != null) await _markAttachment(a.id, a.songId, a.fileName);
  });

  /// Soft-deletes an attachment; its file is kept for an undo
  /// ([restoreAttachment]) until [purgeFiles].
  Future<DeletedAttachment> deleteAttachment(AttachmentEntry attachment) =>
      _write(() async {
        final owners =
            await (db.selectOnly(db.personalOverlays)
                  ..addColumns([db.personalOverlays.ownerId])
                  ..where(db.personalOverlays.liveView.equals(attachment.id)))
                .map((r) => r.read(db.personalOverlays.ownerId)!)
                .get();
        await (db.update(
          db.attachments,
        )..where((a) => a.id.equals(attachment.id))).write(
          AttachmentsCompanion(
            deleted: const Value(true),
            deletedAt: Value(DateTime.now()),
          ),
        );
        await _markAttachment(
          attachment.id,
          attachment.songId,
          attachment.fileName,
        );
        await (db.update(db.personalOverlays)
              ..where((o) => o.liveView.equals(attachment.id)))
            .write(const PersonalOverlaysCompanion(liveView: Value(null)));
        return DeletedAttachment(attachment, liveViewOwners: owners);
      });

  /// Undoes [deleteAttachment], including the live view of personal
  /// adjustments that showed it (unless changed since).
  Future<void> restoreAttachment(DeletedAttachment deleted) => _write(() async {
    final a = deleted.attachment;
    await (db.update(db.attachments)..where((x) => x.id.equals(a.id))).write(
      AttachmentsCompanion(
        deleted: const Value(false),
        deletedAt: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _markAttachment(a.id, a.songId, a.fileName);
    await (db.update(db.personalOverlays)..where(
          (o) =>
              o.songId.equals(a.songId) &
              o.ownerId.isIn(deleted.liveViewOwners) &
              o.liveView.isNull(),
        ))
        .write(PersonalOverlaysCompanion(liveView: Value(a.id)));
  });

  /// Runs a change together with its outbox entries ([markDirty]) in one
  /// transaction, so that no change is stored without being synced.
  Future<T> _write<T>(Future<T> Function() change) => db.transaction(change);
}
