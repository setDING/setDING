import 'dart:convert';

import 'package:chordpro/chordpro.dart' show ChordView, Subdivision;
import 'package:drift/drift.dart';

import '../midi/midi_message.dart';
import 'band_role.dart';
import 'database_converters.dart';
import 'database_tables.dart';
import 'part_notes.dart';
import 'played_values.dart';

export '../midi/midi_message.dart' show MidiProgram, MidiPrograms;
export 'band_role.dart';
export 'database_converters.dart';
export 'database_tables.dart';
export 'part_notes.dart';
export 'played_values.dart';

part 'database.g.dart';

/// ID of the local library ("On this device"): the band of the MVP, kept
/// on this device only and never synced. Works without an account.
const localBandId = '00000000-0000-4000-8000-000000000001';

/// Owner of personal adjustments without an account: songs of the local
/// library, and existing adjustments until a user takes them over
/// (ADR-0020).
const localOwnerId = 'local';

/// The database on this device was written by a newer version of the app
/// (#2047), e.g. after an older one was installed over it. It is left as it
/// is: an older build does not know its columns and would mark it as its own.
class NewerDatabaseException implements Exception {
  const NewerDatabaseException(this.found, this.known);

  /// The schema version of the database, and the newest this build knows.
  final int found;
  final int known;

  @override
  String toString() =>
      'The database has schema $found, this version knows schema $known';
}

@DriftDatabase(
  include: {'search.drift'},
  tables: [
    Organizations,
    OrgMemberships,
    Bands,
    Memberships,
    Songs,
    Attachments,
    Setlists,
    SetItems,
    PersonalOverlays,
    BandArrangements,
    UserSettings,
    Annotations,
    SyncOutbox,
    SyncCursors,
    SongConflicts,
    ChangeLog,
    SongDrafts,
    OrgPlays,
    SongReports,
    Contacts,
    SubstituteBands,
    OtherBandSetsCache,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The signed-in account, or empty: local changes are recorded for it in
  /// the outbox ([markDirty], ADR-0078). Set by the sign-in state
  /// (`AuthNotifier`); a device state, not stored.
  String outboxUser = '';

  /// The schema version of this build.
  static const currentSchemaVersion = 71;

  @override
  int get schemaVersion => currentSchemaVersion;

  /// Creates the full-text index of the songs and its triggers (again) and
  /// fills it. Needed after a migration that rebuilds the `songs` table
  /// (which drops its triggers).
  Future<void> createSongSearch(Migrator m) async {
    await customStatement('DROP TABLE IF EXISTS songs_fts');
    for (final trigger in [songsFtsInsert, songsFtsDelete, songsFtsUpdate]) {
      await customStatement('DROP TRIGGER IF EXISTS ${trigger.entityName}');
    }
    await m.create(songsFts);
    await m.create(songsFtsInsert);
    await m.create(songsFtsDelete);
    await m.create(songsFtsUpdate);
    await customStatement(
      "INSERT INTO songs_fts (songs_fts) VALUES ('rebuild')",
    );
  }

  /// All indexes of the local database.
  List<Index> get localIndexes => [
    for (final e in allSchemaEntities)
      if (e is Index) e,
  ];

  /// Called after an upgrade to fill new columns from the ChordPro source.
  Future<void> Function(AppDatabase db)? afterUpgrade;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // The whole upgrade, the refresh of the song metadata included, is one
    // transaction that also stores the new schema version (#1735): an
    // upgrade that fails or is interrupted leaves the database as it was,
    // and the next start runs it again. Drift itself stores the version only
    // after beforeOpen. The steps are also safe to run again on a database
    // that an older build left half upgraded: columns, indexes and rows are
    // added only when missing, and a rebuilt table keeps the columns it has.
    onUpgrade: (m, from, to) => transaction(() async {
      // Drift calls this for a database of a newer version, too.
      if (from > to) throw NewerDatabaseException(from, to);
      await _upgrade(m, from);
      await afterUpgrade?.call(this);
      await customStatement('PRAGMA user_version = $to');
    }),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await _insertLocalBand();
    },
  );

  /// The steps of the upgrade from schema [from]. Every step can run again
  /// on a database that has it already (#1735).
  Future<void> _upgrade(Migrator m, int from) async {
    if (from < 2) {
      await _addColumn(m, songs, songs.sortTitle);
      await _addColumn(m, songs, songs.sortArtist);
      await _addColumn(m, songs, songs.tags);
      await _addColumn(m, personalOverlays, personalOverlays.capoFret);
      await customStatement(
        'UPDATE personal_overlays SET capo_fret = capo WHERE capo > 0',
      );
    }
    if (from < 3) {
      await _addColumn(m, setItems, setItems.sequence);
    }
    if (from < 4) {
      await m.createTable(organizations);
      await m.createTable(orgMemberships);
      await _addColumn(m, bands, bands.organizationId);
      await _addColumn(m, bands, bands.revision);
      await _addColumn(m, bands, bands.deleted);
      await m.createTable(memberships);
      // Songs belong to a library instead of a band (ADR-0017); the
      // table is rebuilt to drop the foreign key on bands, unless an
      // interrupted upgrade rebuilt it already.
      if ((await _columnsOf('songs')).contains('band_id')) {
        await _alterTable(
          m,
          TableMigration(
            songs,
            columnTransformer: {
              songs.libraryId: const CustomExpression<String>('band_id'),
            },
            // Columns of later schemas exist in the rebuilt table already.
            newColumns: [
              songs.searchText,
              songs.subtitle,
              songs.createdBy,
              songs.updatedBy,
              songs.sequence,
              songs.chordproProblems,
              songs.chordproConversions,
              songs.deletedAt,
              songs.purged,
              songs.workId,
              songs.language,
              songs.versionLabel,
              songs.detectedLanguage,
              songs.createdAt,
              songs.reviewState,
              songs.reviewReason,
              songs.reviewedBy,
              songs.reviewedAt,
            ],
          ),
        );
      }
    }
    if (from < 5) {
      await m.createTable(syncOutbox);
      await m.createTable(syncCursors);
      await m.createTable(songConflicts);
    }
    if (from < 6) {
      await _addColumn(m, attachments, attachments.remoteFile);
    }
    if (from < 7) {
      // Indexes for the lists of songs, sets, items, attachments and
      // members (schema 7). Rebuilding a table above may already have
      // created some of them.
      for (final index in localIndexes) {
        // Tables of later schemas do not exist yet.
        if (index == annotationsOwnerSong ||
            index == changeLogScope ||
            index == songReportsSong ||
            index == contactsOrganization) {
          continue;
        }
        await customStatement('DROP INDEX IF EXISTS ${index.entityName}');
        await _createIndex(m, index);
      }
    }
    if (from < 8) {
      // Overlays belong to a person (ADR-0020): existing ones to the
      // local owner until a user takes them over. The table is rebuilt
      // for the new primary key, unless an interrupted upgrade rebuilt it
      // already.
      if (!(await _columnsOf('personal_overlays')).contains('owner_id')) {
        await _alterTable(
          m,
          TableMigration(
            personalOverlays,
            newColumns: [
              personalOverlays.ownerId,
              personalOverlays.revision,
              personalOverlays.hideAnnotations,
              personalOverlays.verseChords,
              personalOverlays.stackedChoruses,
              personalOverlays.diagrams,
              personalOverlays.cropPdf,
              personalOverlays.midi,
              personalOverlays.midiPrograms,
              personalOverlays.clickGrouping,
              personalOverlays.clickSubdivision,
              personalOverlays.clickAccent,
              personalOverlays.noteSpace,
              personalOverlays.partNotes,
              personalOverlays.syncedData,
            ],
            // The Nashville flag becomes the chord view (ADR-0055).
            columnTransformer: {
              personalOverlays.chordView: const CustomExpression<String>(
                "CASE nashville WHEN 1 THEN 'nashville' "
                "WHEN 0 THEN 'chords' END",
              ),
            },
          ),
        );
      }
    } else if (from < 9) {
      await _addColumn(m, personalOverlays, personalOverlays.revision);
    }
    if (from < 10) {
      // Full-text search: the column is filled by afterUpgrade
      // (refreshAllMetadata), the index rebuilt from the songs.
      // Before schema 4 the rebuilt table has the column already.
      // The index itself is created at the end (schema 70).
      if (from >= 4) await _addColumn(m, songs, songs.searchText);
    }
    if (from < 11) {
      // Creator and last editor of songs (ADR-0023); before schema 4 the
      // rebuilt table has the columns already. The band setting
      // members_can_edit_songs is gone: the table is rebuilt without it.
      if (from >= 4) {
        await _addColumn(m, songs, songs.createdBy);
        await _addColumn(m, songs, songs.updatedBy);
      }
      // The threshold of schema 25 is not in the old table yet.
      await _alterTable(
        m,
        TableMigration(
          bands,
          newColumns: [bands.staleAfterMonths, bands.substitute],
        ),
      );
    }
    if (from < 12) {
      // Band arrangements (ADR-0025).
      await m.createTable(bandArrangements);
    }
    if (from < 13) {
      // Song sequence for the song list: filled by afterUpgrade
      // (refreshAllMetadata); before schema 4 the rebuilt table has the
      // column already.
      if (from >= 4) await _addColumn(m, songs, songs.sequence);
    }
    if (from < 14) {
      // ChordPro problems for the warning icons (#314): filled by
      // afterUpgrade (refreshAllMetadata); before schema 4 the rebuilt
      // table has the column already.
      if (from >= 4) await _addColumn(m, songs, songs.chordproProblems);
    }
    if (from < 15) {
      // Personal settings per person (ADR-0027); the signed-out values
      // move here from the device settings when the app starts.
      await m.createTable(userSettings);
    }
    if (from < 16) {
      // Freehand annotations (ADR-0032); before schema 8 the rebuilt
      // overlay table has the column already.
      if (from >= 8) {
        await _addColumn(m, personalOverlays, personalOverlays.hideAnnotations);
      }
      await m.createTable(annotations);
      await _createIndex(m, annotationsOwnerSong);
    }
    if (from < 18 && from >= 8) {
      // How verses show their chords (#518, #521); before schema 8 the
      // rebuilt overlay table has the column already. Schema 17 had a
      // boolean for chords in the first verse only.
      await _addColumn(m, personalOverlays, personalOverlays.verseChords);
      if (from == 17 &&
          (await _columnsOf('personal_overlays'))
              .contains('first_verse_chords_only')) {
        await customStatement(
          "UPDATE personal_overlays SET verse_chords = 'first' "
          'WHERE first_verse_chords_only = 1',
        );
        await customStatement(
          'ALTER TABLE personal_overlays DROP COLUMN first_verse_chords_only',
        );
      }
    }
    if (from < 19 && from >= 8) {
      // Keyboard program (ADR-0039); before schema 8 the rebuilt overlay
      // table has the column already.
      await _addColumn(m, personalOverlays, personalOverlays.midi);
    }
    if (from < 20 && from >= 8) {
      // Keyboard programs per profile (ADR-0042).
      await _addColumn(m, personalOverlays, personalOverlays.midiPrograms);
    }
    if (from < 21) {
      // Trash (ADR-0043); before schema 4 the rebuilt song table has the
      // columns already. Records deleted before count as deleted when
      // they were last changed.
      if (from >= 4) {
        await _addColumn(m, songs, songs.deletedAt);
        await _addColumn(m, songs, songs.purged);
      }
      await _addColumn(m, attachments, attachments.deletedAt);
      await _addColumn(m, attachments, attachments.purged);
      await _addColumn(m, setlists, setlists.deletedAt);
      await _addColumn(m, setlists, setlists.purged);
      for (final table in ['songs', 'attachments', 'setlists']) {
        await customStatement(
          'UPDATE $table SET deleted_at = updated_at '
          'WHERE deleted = 1 AND deleted_at IS NULL',
        );
      }
    }
    if (from < 22) {
      // Last editor of sets and band arrangements (ADR-0045); before
      // schema 12 the new arrangement table has the column already.
      // Filled by the next change from the server.
      await _addColumn(m, setlists, setlists.updatedBy);
      if (from >= 12) {
        await _addColumn(m, bandArrangements, bandArrangements.updatedBy);
      }
    }
    if (from < 23) {
      // Song play history (ADR-0046): the values a song was played with,
      // and unknown item fields kept for newer clients.
      await _addColumn(m, setItems, setItems.played);
      await _addColumn(m, setItems, setItems.extra);
    }
    if (from < 24) {
      // Change log for the recent changes of the overview (ADR-0045);
      // starts empty.
      await m.createTable(changeLog);
      await _createIndex(m, changeLogScope);
    }
    if (from < 25 && from >= 11) {
      // Band repertoire (ADR-0046); before schema 11 the rebuilt band
      // table has the column already.
      await _addColumn(m, bands, bands.staleAfterMonths);
    }
    if (from < 26) {
      // Plays across the bands of an organization (ADR-0046); filled by
      // the next sync.
      await m.createTable(orgPlays);
    }
    if (from < 27 && from >= 8) {
      // Grouping and subdivisions of the click per song (#698); before
      // schema 8 the rebuilt overlay table has the columns already.
      await _addColumn(m, personalOverlays, personalOverlays.clickGrouping);
      await _addColumn(m, personalOverlays, personalOverlays.clickSubdivision);
    }
    if (from < 28) {
      // Origin of an imported set (ADR-0043 §1b, #707).
      await _addColumn(m, setlists, setlists.origin);
    }
    if (from < 29) {
      // Set markers (ADR-0047): breaks and texts become markers with an
      // icon from their old type.
      await _addColumn(m, setItems, setItems.icon);
      await customStatement(
        "UPDATE set_items SET icon = CASE type WHEN 'pause' THEN 'break' "
        "ELSE 'announcement' END, type = 'marker' "
        "WHERE type NOT IN ('song', 'marker')",
      );
    }
    if (from < 30 && from >= 4) {
      // Possible conversions for the song list (#798): filled by
      // afterUpgrade (refreshAllMetadata); before schema 4 the rebuilt
      // table has the column already.
      await _addColumn(m, songs, songs.chordproConversions);
    }
    if (from < 31 && from >= 4) {
      // Language versions (ADR-0053, #804); before schema 4 the rebuilt
      // table has the columns already.
      await _addColumn(m, songs, songs.workId);
      await _addColumn(m, songs, songs.language);
    }
    if (from < 32 && from >= 4) {
      // Detected language (ADR-0053, #805): filled by afterUpgrade
      // (refreshAllMetadata); before schema 4 the rebuilt table has the
      // column already.
      await _addColumn(m, songs, songs.detectedLanguage);
    }
    if (from < 33) {
      // Creation date for *Newest songs* (ADR-0045, #868); before schema
      // 4 the rebuilt table has the column already. The local library
      // never synced: its last change is the best guess. Synced songs
      // get the server's date: the songs are pulled once more from the
      // start, and a pull fills the date of a song it already has.
      if (from >= 4) await _addColumn(m, songs, songs.createdAt);
      await customStatement(
        'UPDATE songs SET created_at = updated_at '
        'WHERE library_id = ? AND created_at IS NULL',
        [localBandId],
      );
      await customStatement(
        "DELETE FROM sync_cursors WHERE collection = 'songs'",
      );
    }
    if (from < 34 && from >= 8) {
      // The Nashville flag becomes the chord view (ADR-0055); before
      // schema 8 the rebuilt overlay table converts it.
      await _addColumn(m, personalOverlays, personalOverlays.chordView);
      if ((await _columnsOf('personal_overlays')).contains('nashville')) {
        await customStatement(
          "UPDATE personal_overlays SET chord_view = CASE nashville "
          "WHEN 1 THEN 'nashville' WHEN 0 THEN 'chords' END",
        );
        await customStatement(
          'ALTER TABLE personal_overlays DROP COLUMN nashville',
        );
      }
    }
    // Schema 35: an empty or invalid {key} is a ChordPro problem (#933).
    // No new column: afterUpgrade (refreshAllMetadata) counts the
    // problems of every song again.
    if (from < 36 && from >= 8) {
      // Stacked choruses (#953); before schema 8 the rebuilt overlay
      // table adds the column.
      await _addColumn(m, personalOverlays, personalOverlays.stackedChoruses);
    }
    if (from < 37) {
      // Song review and mistake reports (ADR-0060); before schema 4 the
      // rebuilt song table has the columns already.
      if (from >= 4) {
        await _addColumn(m, songs, songs.reviewState);
        await _addColumn(m, songs, songs.reviewReason);
        await _addColumn(m, songs, songs.reviewedBy);
        await _addColumn(m, songs, songs.reviewedAt);
      }
      await m.createTable(songReports);
      await _createIndex(m, songReportsSong);
    }
    if (from < 38) {
      // Lineup per set and substitutes (ADR-0061); before schema 11 the
      // rebuilt band table has the column already.
      if (from >= 11) await _addColumn(m, bands, bands.substitute);
      await _addColumn(m, setlists, setlists.lineup);
      await _addColumn(m, setlists, setlists.lineupCustom);
    }
    // Schema 39: Swiss German is detected (ADR-0053, #1033). No new
    // column: afterUpgrade (refreshAllMetadata) detects the language of
    // every song again.
    if (from < 40 && from >= 4) {
      // First name, last name and nickname of people (ADR-0062); before
      // schema 4 the new tables have the columns already. The next
      // refresh of the bands fills them.
      await _addColumn(m, orgMemberships, orgMemberships.userFirstName);
      await _addColumn(m, orgMemberships, orgMemberships.userLastName);
      await _addColumn(m, orgMemberships, orgMemberships.userNickname);
      await _addColumn(m, memberships, memberships.userFirstName);
      await _addColumn(m, memberships, memberships.userLastName);
      await _addColumn(m, memberships, memberships.userNickname);
    }
    // Schema 41: German section labels are a conversion (#1085). No new
    // column: afterUpgrade (refreshAllMetadata) counts the conversions of
    // every song again.
    if (from < 42) {
      // People without an account in the lineup (ADR-0064); filled by the
      // next sync.
      await m.createTable(contacts);
      await _createIndex(m, contactsOrganization);
      await _addColumn(m, setlists, setlists.lineupContacts);
    }
    if (from < 43) {
      // Refused attachment uploads (#1225).
      await _addColumn(m, attachments, attachments.uploadRefused);
    }
    if (from < 44 && from >= 37) {
      // Refused new mistake reports (#1269); from before schema 37 the
      // table is created with the column.
      await _addColumn(m, songReports, songReports.uploadRefused);
    }
    if (from < 45) {
      // The song of a "song missing" set item, filled in once it arrives
      // (#1267).
      await _addColumn(m, setItems, setItems.missingSongId);
    }
    // Schema 46: grid rows of more than four bars are a conversion
    // (#1426). No new column: afterUpgrade (refreshAllMetadata) counts the
    // conversions of every song again.
    if (from < 47 && from >= 8) {
      // The verse chords and the stacked choruses follow the setting of
      // the device unless the song has its own choice (#1493): the
      // columns become nullable, and the values every overlay had (all
      // chords, choruses not stacked) are no choice. Before schema 8 the
      // rebuilt overlay table has the columns as they are now.
      await _alterTable(
        m,
        TableMigration(
          personalOverlays,
          // The rebuilt table has the choice of the chord diagrams
          // (#1501, schema 48), of the PDF margin (#1578, schema 51), of
          // the accent on the 1 (#1666, schema 54) and of the note space
          // (ADR-0082, schema 56) and the synced fields (#2028, schema
          // 67) already.
          newColumns: [
            personalOverlays.diagrams,
            personalOverlays.cropPdf,
            personalOverlays.clickAccent,
            personalOverlays.noteSpace,
            personalOverlays.partNotes,
            personalOverlays.syncedData,
          ],
          columnTransformer: {
            personalOverlays.verseChords: const CustomExpression<String>(
              "CASE WHEN verse_chords IN ('first', 'stacked') "
              'THEN verse_chords END',
            ),
            personalOverlays.stackedChoruses: const CustomExpression<bool>(
              'CASE WHEN stacked_choruses = 1 THEN 1 END',
            ),
          },
        ),
      );
    }
    if (from == 47) {
      // Chord diagrams shown or hidden per song (#1501); before schema 47
      // the rebuilt overlay table adds the column.
      await _addColumn(m, personalOverlays, personalOverlays.diagrams);
    }
    if (from < 49 && from >= 4) {
      // Version label (ADR-0077, #1510); before schema 4 the rebuilt
      // table has the column already.
      await _addColumn(m, songs, songs.versionLabel);
    }
    // Schema 50: the search finds a song by its version label (ADR-0077,
    // #1512). The index is built again with schema 70.
    if (from < 51 && from >= 47) {
      // White margin of PDFs cut off or kept per song (#1578); before
      // schema 47 the rebuilt overlay table adds the column.
      await _addColumn(m, personalOverlays, personalOverlays.cropPdf);
    }
    if (from < 52 && from >= 5) {
      // Pending changes belong to the account that made them (ADR-0078,
      // #1588): the table is rebuilt for the new primary key; before
      // schema 5 it is created with the column. Existing entries have no
      // account and are pushed by the next one that syncs.
      await _alterTable(
        m,
        // With the columns of schemas 66 and 68, which the rebuilt table
        // has already.
        TableMigration(
          syncOutbox,
          newColumns: [
            syncOutbox.userId,
            syncOutbox.automatic,
            syncOutbox.sent,
            syncOutbox.failures,
            syncOutbox.lastError,
            syncOutbox.discard,
          ],
        ),
      );
    }
    if (from < 53) {
      // Substitute bands per account (ADR-0078, #1604). The bands the
      // device has as substitute bands so far have no account: they
      // count for every account until its next sync.
      await m.createTable(substituteBands);
      await customStatement(
        "INSERT OR IGNORE INTO substitute_bands (user_id, band_id) "
        "SELECT '', id FROM bands WHERE substitute = 1 AND deleted = 0",
      );
    }
    if (from < 54 && from >= 47) {
      // Accent on the 1 of the click per song (#1666); before schema 47
      // the rebuilt overlay table adds the column.
      await _addColumn(m, personalOverlays, personalOverlays.clickAccent);
    }
    if (from < 55) {
      // Sets of the other bands of the organization (ADR-0081, #1678).
      await m.createTable(otherBandSetsCache);
    }
    if (from < 56 && from >= 47) {
      // Space for notes below the sequence in live mode per song
      // (ADR-0082, #1714); before schema 47 the rebuilt overlay table adds
      // the column.
      await _addColumn(m, personalOverlays, personalOverlays.noteSpace);
    }
    if (from < 57) {
      // Personal PDFs that only their owner sees (ADR-0083, #1721).
      await _addColumn(m, attachments, attachments.ownerId);
    }
    // Schema 58: a chord the app does not understand, such as [AB], is a
    // ChordPro problem (#1748). No new column: afterUpgrade
    // (refreshAllMetadata) counts the problems of every song again.
    // Schema 59: a {key} that does not fit the chords is a ChordPro
    // problem (#1751). No new column: afterUpgrade (refreshAllMetadata)
    // counts the problems of every song again.
    if (from < 60) {
      // Switching accounts quickly could store the personal settings of
      // one account, with its higher revision, as another's (#1779), so
      // the own ones were never pulled again (#1803). Which rows are
      // affected is not known: the next sync loads all of them again (-1 is
      // PersonalSettings.reload), and the adjustments and annotations,
      // whose cursors could be moved the same way.
      await customStatement(
        'UPDATE user_settings SET revision = -1 WHERE revision > 0',
      );
      await customStatement(
        "DELETE FROM sync_cursors "
        "WHERE collection IN ('overlays', 'annotations')",
      );
    }
    if (from < 61 && from >= 26) {
      // The dates of the plays across the bands (#1802); before schema 26
      // the new table has the column. The next sync fills them.
      await _addColumn(m, orgPlays, orgPlays.playDates);
    }
    if (from < 62) {
      // Notes of set markers (ADR-0087): an older version kept those of
      // newer apps as an unknown field.
      await _addColumn(m, setItems, setItems.details);
      await _moveMarkerDetails();
    }
    if (from < 63) {
      // Several dates for one set (ADR-0088, #1840); the next sync fills
      // them in.
      await _addColumn(m, setlists, setlists.extraDates);
    }
    if (from < 64) {
      // Unsaved ChordPro text of the editor (ADR-0003, #1860).
      await m.createTable(songDrafts);
    }
    if (from < 65) {
      // Who changed the song of a conflict on the server (#1895).
      await _addColumn(m, songConflicts, songConflicts.updatedBy);
    }
    if (from < 66) {
      // Whether a pending change is the app's own, and what was sent of it
      // last (#2029).
      await _addColumn(m, syncOutbox, syncOutbox.automatic);
      await _addColumn(m, syncOutbox, syncOutbox.sent);
    }
    if (from < 67) {
      // What the server has of the personal adjustments (#2028).
      await _addColumn(m, personalOverlays, personalOverlays.syncedData);
    }
    if (from < 68 && from >= 5) {
      // Changes the server keeps failing on (#2060); before schema 5 the
      // outbox is created with the columns.
      await _addColumn(m, syncOutbox, syncOutbox.failures);
      await _addColumn(m, syncOutbox, syncOutbox.lastError);
      await _addColumn(m, syncOutbox, syncOutbox.discard);
    }
    if (from < 69) {
      // Personal notes on song parts (ADR-0091, #2173). A device that got
      // an adjustment before this version left out the notes of a newer app
      // in it: the next sync loads all adjustments again (-1 is older than
      // any on the server, 0 would mean not on the server).
      await _addColumn(m, personalOverlays, personalOverlays.partNotes);
      await customStatement(
        'UPDATE personal_overlays SET revision = -1 WHERE revision > 0',
      );
      await customStatement(
        "DELETE FROM sync_cursors WHERE collection = 'overlays'",
      );
    }
    if (from < 70) {
      // Subtitle for the song list and the search (#2202): filled by
      // afterUpgrade (refreshAllMetadata); before schema 4 the rebuilt
      // table has the column already. The index gets the column and is
      // built again. Also the first index of a database older than schema
      // 10, created here because it reads the columns added above.
      if (from >= 4) await _addColumn(m, songs, songs.subtitle);
      await createSongSearch(m);
    }
    // Schema 71: bar lines and beat marks in chord brackets such as [|] are
    // a conversion (#2213). No new column: afterUpgrade (refreshAllMetadata)
    // counts the conversions of every song again.
  }

  /// Moves the `details` of set items from the unknown fields (`extra`)
  /// into their column.
  Future<void> _moveMarkerDetails() async {
    final rows = await customSelect(
      "SELECT id, extra FROM set_items WHERE extra LIKE '%\"details\"%'",
    ).get();
    for (final row in rows) {
      final Object? extra;
      try {
        extra = jsonDecode(row.read<String>('extra'));
      } on FormatException {
        continue;
      }
      if (extra is! Map<String, dynamic> || !extra.containsKey('details')) {
        continue;
      }
      final details = extra.remove('details');
      await customStatement(
        'UPDATE set_items SET details = ?, extra = ? WHERE id = ?',
        [
          details is String && details.isNotEmpty ? details : null,
          extra.isEmpty ? null : jsonEncode(extra),
          row.read<String>('id'),
        ],
      );
    }
  }

  /// The names of the columns [table] has in the database.
  Future<Set<String>> _columnsOf(String table) async => {
    for (final row in await customSelect('PRAGMA table_info("$table")').get())
      row.read<String>('name'),
  };

  /// Adds [column] to [table] unless an interrupted upgrade added it
  /// already (#1735).
  Future<void> _addColumn(
    Migrator m,
    TableInfo<Table, Object?> table,
    GeneratedColumn column,
  ) async {
    if ((await _columnsOf(table.actualTableName)).contains(column.name)) {
      return;
    }
    await m.addColumn(table, column);
  }

  /// Creates [index] unless it exists (#1735).
  Future<void> _createIndex(Migrator m, Index index) async {
    final existing = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'index' AND name = ?",
      variables: [Variable(index.entityName)],
    ).get();
    if (existing.isEmpty) await m.createIndex(index);
  }

  /// Rebuilds a table: a new column that the table has already (from an
  /// interrupted upgrade, #1735) keeps its values instead of the default.
  Future<void> _alterTable(Migrator m, TableMigration migration) async {
    final table = migration.affectedTable;
    final existing = await _columnsOf(table.actualTableName);
    await m.alterTable(
      TableMigration(
        table,
        newColumns: [
          for (final column in migration.newColumns)
            if (!existing.contains(column.name)) column,
        ],
        columnTransformer: migration.columnTransformer,
      ),
    );
  }

  Future<void> _insertLocalBand() => into(bands).insert(
    BandsCompanion.insert(id: localBandId, name: 'My band'),
    mode: InsertMode.insertOrIgnore,
  );

  /// Deletes all data, as after a fresh install: songs, sets, bands, the
  /// outbox and the sync cursors. The web client does this when signing out
  /// (ADR-0018). The full-text index follows the songs through its triggers.
  Future<void> clearAll() async {
    // Foreign keys cannot be switched inside a transaction.
    await customStatement('PRAGMA foreign_keys = OFF');
    try {
      await transaction(() async {
        for (final table in allTables) {
          if (table is VirtualTableInfo) continue;
          await delete(table).go();
        }
        await _insertLocalBand();
      });
    } finally {
      await customStatement('PRAGMA foreign_keys = ON');
    }
  }
}
