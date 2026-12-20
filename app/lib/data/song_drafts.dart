/// Unsaved ChordPro text of the song editor (ADR-0003, #1860), kept on this
/// device only until it is saved or discarded.
library;

import 'package:drift/drift.dart';

import 'database.dart';
import 'song_repository.dart';

extension SongDraftMethods on SongRepository {
  String get _draftOwner => userId ?? localOwnerId;

  /// A new song has one draft per library.
  String _draftKey(String? songId) => songId ?? 'new:$libraryId';

  Expression<bool> _isDraft($SongDraftsTable d, String? songId) =>
      d.ownerId.equals(_draftOwner) & d.draftKey.equals(_draftKey(songId));

  /// The unsaved text of [songId] (null: a new song), if there is any.
  Future<SongDraft?> getDraft(String? songId) => (db.select(
    db.songDrafts,
  )..where((d) => _isDraft(d, songId))).getSingleOrNull();

  /// Keeps [source], which started from the saved text [baseSource].
  Future<void> saveDraft(
    String? songId, {
    required String source,
    required String baseSource,
  }) => db
      .into(db.songDrafts)
      .insertOnConflictUpdate(
        SongDraftsCompanion.insert(
          ownerId: _draftOwner,
          draftKey: _draftKey(songId),
          source: source,
          baseSource: baseSource,
          updatedAt: DateTime.now(),
        ),
      );

  Future<void> deleteDraft(String? songId) =>
      (db.delete(db.songDrafts)..where((d) => _isDraft(d, songId))).go();
}
