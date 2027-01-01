import 'dart:io';
import 'dart:typed_data';

import 'package:chordpro/chordpro.dart' show ChordView, Subdivision;
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/attachment_storage_io.dart';
import 'package:setding/data/change_log.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/data/person_name.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_drafts.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/data/song_review.dart';
import 'package:setding/settings/settings.dart' show PersonalSettings;
import 'package:drift/drift.dart' show OrderingTerm, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// Indexes added in schema 7.
const schema7Indexes = [
  'org_memberships_user',
  'memberships_band',
  'memberships_user',
  'songs_library',
  'attachments_song',
  'setlists_band',
  'set_items_set',
  'set_items_song',
];

/// Turns a current database back into schema 18: overlays without a
/// keyboard program (ADR-0039).
void downgradeToSchema18(Database raw) {
  downgradeToSchema19(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN midi');
}

/// Turns a current database back into schema 19: one keyboard program per
/// song, no programs per profile (ADR-0042).
void downgradeToSchema19(Database raw) {
  downgradeToSchema20(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN midi_programs');
}

/// Turns a current database back into schema 35: overlays without
/// stacked choruses (#953).
void downgradeToSchema35(Database raw) {
  downgradeToSchema36(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN stacked_choruses');
}

/// Turns a current database back into schema 36: songs without a review
/// status, no mistake reports (ADR-0060).
void downgradeToSchema36(Database raw) {
  downgradeToSchema37(raw);
  raw.execute('DROP TABLE song_reports');
  for (final column in [
    'review_state',
    'review_reason',
    'reviewed_by',
    'reviewed_at',
  ]) {
    raw.execute('ALTER TABLE songs DROP COLUMN $column');
  }
}

/// Turns a current database back into schema 39: people without first
/// name, last name and nickname (ADR-0062).
void downgradeToSchema39(Database raw) {
  downgradeToSchema41(raw);
  for (final table in ['org_memberships', 'memberships']) {
    for (final column in [
      'user_first_name',
      'user_last_name',
      'user_nickname',
    ]) {
      raw.execute('ALTER TABLE $table DROP COLUMN $column');
    }
  }
}

/// Turns a current database back into schema 42: attachments without a
/// refused upload (#1225).
void downgradeToSchema42(Database raw) {
  downgradeToSchema43(raw);
  raw.execute('ALTER TABLE attachments DROP COLUMN upload_refused');
}

/// Turns a current database back into schema 43: mistake reports without
/// a refused upload (#1269).
void downgradeToSchema43(Database raw) {
  downgradeToSchema44(raw);
  raw.execute('ALTER TABLE song_reports DROP COLUMN upload_refused');
}

/// Turns a current database back into schema 46: every overlay has verse
/// chords and stacked choruses, never null (#1493).
void downgradeToSchema46(Database raw) {
  downgradeToSchema47(raw);
  raw.execute('PRAGMA foreign_keys = OFF');
  raw.execute('ALTER TABLE personal_overlays RENAME TO overlays_new');
  final verse = RegExp(r'"verse_chords" TEXT NULL');
  final choruses = RegExp(r'"stacked_choruses" INTEGER NULL');
  final created =
      raw
              .select(
                "SELECT sql FROM sqlite_master WHERE name = 'overlays_new'",
              )
              .single['sql']
          as String;
  if (!verse.hasMatch(created) || !choruses.hasMatch(created)) {
    throw StateError('The overlay columns are not as expected: $created');
  }
  final sql = created
      .replaceFirst('overlays_new', 'personal_overlays')
      .replaceFirst(verse, '"verse_chords" TEXT NOT NULL DEFAULT \'all\'')
      .replaceFirst(choruses, '"stacked_choruses" INTEGER NOT NULL DEFAULT 0');
  raw.execute(sql);
  final columns = [
    for (final c in raw.select('PRAGMA table_info(overlays_new)'))
      c['name'] as String,
  ];
  final values = [
    for (final c in columns)
      switch (c) {
        'verse_chords' => "COALESCE(verse_chords, 'all')",
        'stacked_choruses' => 'COALESCE(stacked_choruses, 0)',
        _ => c,
      },
  ];
  raw.execute(
    'INSERT INTO personal_overlays (${columns.join(', ')}) '
    'SELECT ${values.join(', ')} FROM overlays_new',
  );
  raw.execute('DROP TABLE overlays_new');
}

/// Turns a current database back into schema 57: the same tables, but
/// the problem counts of before #1748 (unknown chords not counted).
void downgradeToSchema57(Database raw) {
  downgradeToSchema58(raw);
}

/// Turns a current database back into schema 59: the same tables, but
/// personal settings that may be another account's (#1803).
void downgradeToSchema59(Database raw) {
  downgradeToSchema60(raw);
}

/// Turns a current database back into schema 58: the same tables, but
/// the problem counts of before #1751 (a {key} that does not fit the
/// chords not counted).
void downgradeToSchema58(Database raw) {
  downgradeToSchema59(raw);
  raw.execute('UPDATE songs SET chordpro_problems = 0');
}

/// Turns a current database back into schema 60: the plays across the bands
/// without their dates (#1802).
void downgradeToSchema60(Database raw) {
  downgradeToSchema61(raw);
  raw.execute('ALTER TABLE org_plays DROP COLUMN play_dates');
}

/// Turns a current database back into schema 61: set markers without notes
/// (ADR-0087, #1815).
void downgradeToSchema61(Database raw) {
  downgradeToSchema62(raw);
  raw.execute('ALTER TABLE set_items DROP COLUMN details');
}

/// Replaces the search index by the one of an older schema with [columns].
void _oldSongSearch(Database raw, String columns) {
  String row(String prefix) =>
      columns.split(', ').map((c) => '$prefix.$c').join(', ');
  final insert =
      'INSERT INTO songs_fts (rowid, $columns) '
      'VALUES (new.rowid, ${row('new')});';
  final delete =
      'INSERT INTO songs_fts (songs_fts, rowid, $columns) '
      "VALUES ('delete', old.rowid, ${row('old')});";
  for (final trigger in ['insert', 'delete', 'update']) {
    raw.execute('DROP TRIGGER songs_fts_$trigger');
  }
  raw.execute('DROP TABLE songs_fts');
  raw.execute(
    'CREATE VIRTUAL TABLE songs_fts USING fts5($columns, '
    "content = 'songs', content_rowid = 'rowid', "
    "tokenize = 'unicode61 remove_diacritics 2')",
  );
  for (final (name, body) in [
    ('insert', insert),
    ('delete', delete),
    ('update', '$delete $insert'),
  ]) {
    raw.execute(
      'CREATE TRIGGER songs_fts_$name AFTER ${name.toUpperCase()} ON songs '
      'BEGIN $body END',
    );
  }
  raw.execute("INSERT INTO songs_fts (songs_fts) VALUES ('rebuild')");
}

/// Turns a current database back into schema 69: songs without a subtitle
/// in the list and the search (#2202).
void downgradeToSchema69(Database raw) {
  _oldSongSearch(raw, 'title, artist, search_text, version_label');
  raw.execute('ALTER TABLE songs DROP COLUMN subtitle');
}

/// Turns a current database back into schema 68: no notes on song parts
/// (ADR-0091).
void downgradeToSchema68(Database raw) {
  downgradeToSchema69(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN part_notes');
}

/// Turns a current database back into schema 67: pending changes without
/// their failures (#2060).
void downgradeToSchema67(Database raw) {
  downgradeToSchema68(raw);
  raw.execute('ALTER TABLE sync_outbox DROP COLUMN failures');
  raw.execute('ALTER TABLE sync_outbox DROP COLUMN last_error');
  raw.execute('ALTER TABLE sync_outbox DROP COLUMN discard');
}

/// Turns a current database back into schema 66: overlays without what the
/// server has of them (#2028).
void downgradeToSchema66(Database raw) {
  downgradeToSchema67(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN synced_data');
}

/// Turns a current database back into schema 65: pending changes without
/// whether the app made them and what was sent last (#2029).
void downgradeToSchema65(Database raw) {
  downgradeToSchema66(raw);
  raw.execute('ALTER TABLE sync_outbox DROP COLUMN automatic');
  raw.execute('ALTER TABLE sync_outbox DROP COLUMN sent');
}

/// Turns a current database back into schema 64: conflicts without the
/// person who changed the song on the server (#1895).
void downgradeToSchema64(Database raw) {
  downgradeToSchema65(raw);
  raw.execute('ALTER TABLE song_conflicts DROP COLUMN updated_by');
}

/// Turns a current database back into schema 63: no drafts of unsaved
/// songs (#1860).
void downgradeToSchema63(Database raw) {
  downgradeToSchema64(raw);
  raw.execute('DROP TABLE song_drafts');
}

/// Turns a current database back into schema 62: sets with one date only
/// (ADR-0088, #1840).
void downgradeToSchema62(Database raw) {
  downgradeToSchema63(raw);
  raw.execute('ALTER TABLE setlists DROP COLUMN extra_dates');
}

/// Turns a current database back into schema 56: attachments without an
/// owner, before personal PDFs (ADR-0083, #1721).
void downgradeToSchema56(Database raw) {
  downgradeToSchema57(raw);
  raw.execute('ALTER TABLE attachments DROP COLUMN owner_id');
}

/// Turns a current database back into schema 55: overlays without the
/// space for notes in live mode (ADR-0082, #1714).
void downgradeToSchema55(Database raw) {
  downgradeToSchema56(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN note_space');
}

/// Turns a current database back into schema 54: no sets of other bands
/// (ADR-0081, #1678).
void downgradeToSchema54(Database raw) {
  downgradeToSchema55(raw);
  raw.execute('DROP TABLE other_band_sets_cache');
}

/// Turns a current database back into schema 53: overlays without the
/// accent on the 1 of the click (#1666).
void downgradeToSchema53(Database raw) {
  downgradeToSchema54(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN click_accent');
}

/// Turns a current database back into schema 52: substitute bands per
/// device, not per account (ADR-0078, #1604).
void downgradeToSchema52(Database raw) {
  downgradeToSchema53(raw);
  raw.execute('DROP TABLE substitute_bands');
}

/// Turns a current database back into schema 51: pending changes without
/// an account, one per record (ADR-0078, #1588).
void downgradeToSchema51(Database raw) {
  downgradeToSchema52(raw);
  raw.execute(
    'CREATE TABLE outbox_51 (collection TEXT NOT NULL, '
    'record_id TEXT NOT NULL, version INTEGER NOT NULL DEFAULT 1, '
    'PRIMARY KEY (collection, record_id))',
  );
  raw.execute(
    'INSERT OR IGNORE INTO outbox_51 '
    'SELECT collection, record_id, version FROM sync_outbox',
  );
  raw.execute('DROP TABLE sync_outbox');
  raw.execute('ALTER TABLE outbox_51 RENAME TO sync_outbox');
}

/// Turns a current database back into schema 50: overlays without the
/// choice of the white margin of PDFs (#1578).
void downgradeToSchema50(Database raw) {
  downgradeToSchema51(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN crop_pdf');
}

/// Turns a current database back into schema 49: the search index without
/// the version label (ADR-0077, #1512).
void downgradeToSchema49(Database raw) {
  downgradeToSchema50(raw);
  _oldSongSearch(raw, 'title, artist, search_text');
}

/// Turns a current database back into schema 48: songs without a version
/// label (ADR-0077, #1510).
void downgradeToSchema48(Database raw) {
  downgradeToSchema49(raw);
  raw.execute('ALTER TABLE songs DROP COLUMN version_label');
}

/// Turns a current database back into schema 47: overlays without the
/// choice of the chord diagrams (#1501).
void downgradeToSchema47(Database raw) {
  downgradeToSchema48(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN diagrams');
}

/// Turns a current database back into schema 44: set items without the
/// song ID of a missing song (#1267).
void downgradeToSchema44(Database raw) {
  downgradeToSchema47(raw);
  raw.execute('ALTER TABLE set_items DROP COLUMN missing_song_id');
}

/// Turns a current database back into schema 41: no people without an
/// account (ADR-0064).
void downgradeToSchema41(Database raw) {
  downgradeToSchema42(raw);
  raw.execute('DROP TABLE contacts');
  raw.execute('ALTER TABLE setlists DROP COLUMN lineup_contacts');
}

/// Turns a current database back into schema 37: sets without a lineup,
/// no substitute bands (ADR-0061).
void downgradeToSchema37(Database raw) {
  downgradeToSchema39(raw);
  raw.execute('ALTER TABLE bands DROP COLUMN substitute');
  raw.execute('ALTER TABLE setlists DROP COLUMN lineup');
  raw.execute('ALTER TABLE setlists DROP COLUMN lineup_custom');
}

/// Turns a current database back into schema 34: the same tables, but
/// the problem counts of before #933 (an invalid {key} not counted).
void downgradeToSchema34(Database raw) {
  downgradeToSchema35(raw);
  raw.execute('UPDATE songs SET chordpro_problems = 0');
}

/// Turns a current database back into schema 33: overlays with the
/// Nashville flag instead of the chord view (ADR-0055).
void downgradeToSchema33(Database raw) {
  downgradeToSchema34(raw);
  raw.execute(
    'ALTER TABLE personal_overlays ADD COLUMN nashville INTEGER NULL',
  );
  raw.execute(
    'UPDATE personal_overlays SET nashville = CASE '
    'WHEN chord_view IS NULL THEN NULL '
    "WHEN chord_view = 'chords' THEN 0 ELSE 1 END",
  );
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN chord_view');
}

/// Turns a current database back into schema 32: songs without their
/// creation date (#868).
void downgradeToSchema32(Database raw) {
  downgradeToSchema33(raw);
  raw.execute('ALTER TABLE songs DROP COLUMN created_at');
}

/// Turns a current database back into schema 31: songs without a detected
/// language (#805).
void downgradeToSchema31(Database raw) {
  downgradeToSchema32(raw);
  raw.execute('ALTER TABLE songs DROP COLUMN detected_language');
}

/// Turns a current database back into schema 30: songs without language
/// versions (ADR-0053).
void downgradeToSchema30(Database raw) {
  downgradeToSchema31(raw);
  raw.execute('ALTER TABLE songs DROP COLUMN work_id');
  raw.execute('ALTER TABLE songs DROP COLUMN language');
}

/// Turns a current database back into schema 29: songs without the
/// number of possible conversions (#798).
void downgradeToSchema29(Database raw) {
  downgradeToSchema30(raw);
  raw.execute('ALTER TABLE songs DROP COLUMN chordpro_conversions');
}

/// Turns a current database back into schema 28: breaks and texts instead
/// of markers with an icon (ADR-0047).
void downgradeToSchema28(Database raw) {
  downgradeToSchema29(raw);
  raw.execute(
    "UPDATE set_items SET type = CASE WHEN icon IN ('break', 'drinks') "
    "THEN 'pause' ELSE 'text' END WHERE type = 'marker'",
  );
  raw.execute('ALTER TABLE set_items DROP COLUMN icon');
}

/// Turns a current database back into schema 27: sets without their
/// origin (#707).
void downgradeToSchema27(Database raw) {
  downgradeToSchema28(raw);
  raw.execute('ALTER TABLE setlists DROP COLUMN origin');
}

/// Turns a current database back into schema 26: overlays without the
/// grouping and subdivisions of the click (#698).
void downgradeToSchema26(Database raw) {
  downgradeToSchema27(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN click_grouping');
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN click_subdivision');
}

/// Turns a current database back into schema 25: no plays across the bands
/// of an organization (ADR-0046).
void downgradeToSchema25(Database raw) {
  downgradeToSchema26(raw);
  raw.execute('DROP TABLE org_plays');
}

/// Turns a current database back into schema 24: bands without their
/// threshold for songs not played for a while (ADR-0046).
void downgradeToSchema24(Database raw) {
  downgradeToSchema25(raw);
  raw.execute('ALTER TABLE bands DROP COLUMN stale_after_months');
}

/// Turns a current database back into schema 23: no change log
/// (ADR-0045).
void downgradeToSchema23(Database raw) {
  downgradeToSchema24(raw);
  raw.execute('DROP INDEX change_log_scope');
  raw.execute('DROP TABLE change_log');
}

/// Turns a current database back into schema 22: set items without the
/// song play history (ADR-0046).
void downgradeToSchema22(Database raw) {
  downgradeToSchema23(raw);
  raw.execute('ALTER TABLE set_items DROP COLUMN played');
  raw.execute('ALTER TABLE set_items DROP COLUMN extra');
}

/// Turns a current database back into schema 21: sets and band
/// arrangements without their last editor (ADR-0045).
void downgradeToSchema21(Database raw) {
  downgradeToSchema22(raw);
  raw.execute('ALTER TABLE setlists DROP COLUMN updated_by');
  raw.execute('ALTER TABLE band_arrangements DROP COLUMN updated_by');
}

/// Turns a current database back into schema 20: no trash (ADR-0043).
void downgradeToSchema20(Database raw) {
  downgradeToSchema21(raw);
  for (final table in ['songs', 'attachments', 'setlists']) {
    raw.execute('ALTER TABLE $table DROP COLUMN deleted_at');
    raw.execute('ALTER TABLE $table DROP COLUMN purged');
  }
}

/// Turns a current database back into schema 16: overlays without
/// "chords in the first verse only".
void downgradeToSchema16(Database raw) {
  downgradeToSchema18(raw);
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN verse_chords');
}

/// Turns a current database back into schema 17: chords in the first verse
/// only as a boolean (#518) instead of the verse chords choice (#521).
void downgradeToSchema17(Database raw, {required bool firstVerseOnly}) {
  downgradeToSchema16(raw);
  raw.execute(
    'ALTER TABLE personal_overlays ADD COLUMN first_verse_chords_only '
    'INTEGER NOT NULL DEFAULT 0 CHECK (first_verse_chords_only IN (0, 1))',
  );
  raw.execute(
    'UPDATE personal_overlays SET first_verse_chords_only = '
    '${firstVerseOnly ? 1 : 0}',
  );
}

/// Turns a current database back into schema 15: no freehand annotations.
void downgradeToSchema15(Database raw) {
  downgradeToSchema16(raw);
  raw.execute('DROP INDEX annotations_owner_song');
  raw.execute('DROP TABLE annotations');
  raw.execute('ALTER TABLE personal_overlays DROP COLUMN hide_annotations');
}

/// Turns a current database back into schema 14: no personal settings.
void downgradeToSchema14(Database raw) {
  downgradeToSchema15(raw);
  raw.execute('DROP TABLE user_settings');
}

/// Turns a current database back into schema 13: songs without the
/// number of ChordPro problems.
void downgradeToSchema13(Database raw) {
  downgradeToSchema14(raw);
  raw.execute('ALTER TABLE songs DROP COLUMN chordpro_problems');
}

/// Turns a current database back into schema 12: songs without sequence.
void downgradeToSchema12(Database raw) {
  downgradeToSchema13(raw);
  raw.execute('ALTER TABLE songs DROP COLUMN sequence');
}

/// Turns a current database back into schema 11: no band arrangements.
void downgradeToSchema11(Database raw) {
  downgradeToSchema12(raw);
  raw.execute('DROP TABLE band_arrangements');
}

/// Turns a current database back into schema 10: songs without creator
/// and last editor, bands with the setting members_can_edit_songs.
void downgradeToSchema10(Database raw) {
  downgradeToSchema11(raw);
  raw.execute('ALTER TABLE songs DROP COLUMN created_by');
  raw.execute('ALTER TABLE songs DROP COLUMN updated_by');
  raw.execute(
    'ALTER TABLE bands ADD COLUMN members_can_edit_songs INTEGER NOT NULL '
    'DEFAULT 0 CHECK ("members_can_edit_songs" IN (0, 1))',
  );
}

/// Turns a current database back into schema 9: no full-text search.
void downgradeToSchema9(Database raw) {
  downgradeToSchema10(raw);
  for (final trigger in ['insert', 'delete', 'update']) {
    raw.execute('DROP TRIGGER songs_fts_$trigger');
  }
  raw.execute('DROP TABLE songs_fts');
  raw.execute('ALTER TABLE songs DROP COLUMN search_text');
}

/// Turns a current database back into schema 7: personal overlays without
/// an owner, keyed by song.
void downgradeToSchema7(Database raw) {
  downgradeToSchema9(raw);
  raw.execute('''
    CREATE TABLE overlays_7 (
      song_id TEXT NOT NULL REFERENCES songs (id),
      transpose INTEGER NOT NULL DEFAULT 0,
      capo INTEGER NOT NULL DEFAULT 0,
      capo_fret INTEGER NULL,
      font_scale REAL NOT NULL DEFAULT 1.0,
      notes TEXT NULL,
      nashville INTEGER NULL,
      live_view TEXT NULL,
      PRIMARY KEY (song_id)
    )''');
  raw.execute(
    'INSERT INTO overlays_7 SELECT song_id, transpose, capo, capo_fret, '
    'font_scale, notes, nashville, live_view FROM personal_overlays',
  );
  raw.execute('DROP TABLE personal_overlays');
  raw.execute('ALTER TABLE overlays_7 RENAME TO personal_overlays');
}

/// Turns a current database back into schema 6 (no indexes).
void downgradeToSchema6(Database raw) {
  downgradeToSchema7(raw);
  for (final index in schema7Indexes) {
    raw.execute('DROP INDEX $index');
  }
}

/// Names of the indexes in [raw] (without SQLite's own).
Set<String> indexNames(Database raw) => {
  for (final row in raw.select(
    "SELECT name FROM sqlite_master WHERE type = 'index' "
    "AND name NOT LIKE 'sqlite_%'",
  ))
    row['name'] as String,
};

/// Turns a current database back into schema 3 (before organizations):
/// songs reference a band again, no organization or membership tables.
void downgradeToSchema3(Database raw) {
  downgradeToSchema6(raw);
  // Schema 6 and 5: attachment server file, sync tables.
  raw.execute('ALTER TABLE attachments DROP COLUMN remote_file');
  raw.execute('DROP TABLE sync_outbox');
  raw.execute('DROP TABLE sync_cursors');
  raw.execute('DROP TABLE song_conflicts');
  raw.execute('DROP TABLE memberships');
  raw.execute('DROP TABLE org_memberships');
  raw.execute('ALTER TABLE bands DROP COLUMN organization_id');
  raw.execute('ALTER TABLE bands DROP COLUMN revision');
  raw.execute('ALTER TABLE bands DROP COLUMN deleted');
  raw.execute('DROP TABLE organizations');
  raw.execute('ALTER TABLE songs RENAME COLUMN library_id TO band_id');
}

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = Directory.systemTemp.createTempSync('setding_migration');
    file = File('${dir.path}/db.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('a database that an interrupted upgrade left half upgraded starts '
      '(#1735)', () async {
    // The crash of #1735: schema 50 with the column of schema 51 already
    // added, because the first start after the update was interrupted.
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final song = await repo.createSong(source: '{title: Old}');
    await repo.saveOverlay(
      (await repo.getOverlay(song)).copyWith(transpose: 2),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema51(raw);
    raw.execute('PRAGMA user_version = 50');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    expect((await songs.getOverlay(song)).transpose, 2);
    await upgraded.close();
    final check = sqlite3.open(file.path);
    expect(
      check.select('PRAGMA user_version').single.values.single,
      upgraded.schemaVersion,
    );
    check.close();
  });

  test('an upgrade whose metadata refresh fails leaves the database as it '
      'was, and the next start upgrades it (#1735)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final song = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Kept}');
    await current.close();

    var raw = sqlite3.open(file.path);
    downgradeToSchema46(raw);
    raw.execute('PRAGMA user_version = 46');
    final before = indexNames(raw);
    final columns = raw
        .select('PRAGMA table_info(personal_overlays)')
        .map((r) => r['name'])
        .toList();
    raw.close();

    final failing = AppDatabase(NativeDatabase(file))
      ..afterUpgrade = (_) => throw StateError('interrupted');
    await expectLater(failing.select(failing.songs).get(), throwsStateError);
    await failing.close();

    raw = sqlite3.open(file.path);
    expect(raw.select('PRAGMA user_version').single.values.single, 46);
    expect(indexNames(raw), before);
    expect(
      raw
          .select('PRAGMA table_info(personal_overlays)')
          .map((r) => r['name'])
          .toList(),
      columns,
    );
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file))
      ..afterUpgrade = (db) => SongRepository(db, storage).refreshAllMetadata();
    expect(
      (await SongRepository(upgraded, storage).getSong(song))?.title,
      'Kept',
    );
    await upgraded.close();
  });

  test('the upgrade steps use the repeatable helpers (ADR-0084, #1735)', () {
    final source = File('lib/data/database.dart').readAsStringSync();
    final start = source.indexOf('Future<void> _upgrade(');
    final end = source.indexOf('Future<Set<String>> _columnsOf(');
    expect(start, isNonNegative);
    expect(end, greaterThan(start));
    final steps = source.substring(start, end);
    for (final call in ['m.addColumn(', 'm.createIndex(', 'm.alterTable(']) {
      expect(steps, isNot(contains(call)), reason: 'use the helper for $call');
    }
    expect(
      RegExp(r'INSERT\s+INTO', caseSensitive: false).hasMatch(steps),
      isFalse,
      reason: 'use INSERT OR IGNORE',
    );
  });

  // Every step of the upgrade can run again on a database that has it
  // already (#1735): an older build stored the new schema version only
  // after the whole upgrade, so an interrupted upgrade left the steps it
  // had done behind. Running every upgrade path on a current database is
  // the strongest form of that state. A new step that is not safe to
  // repeat fails here.
  for (var from = 1; from < AppDatabase.currentSchemaVersion; from++) {
    test('the upgrade from schema $from runs again on a database that has '
        'it already, and keeps the data (#1735)', () async {
      final current = AppDatabase(NativeDatabase(file));
      final storage = FileAttachmentStorage(dir);
      final repo = SongRepository(current, storage);
      final song = await repo.createSong(source: '{title: Kept}\n[C]x');
      await repo.saveOverlay(
        (await repo.getOverlay(song)).copyWith(
          transpose: 2,
          cropPdf: const Value(false),
          noteSpace: const Value(NoteSpace.large),
        ),
      );
      await current.close();

      final raw = sqlite3.open(file.path);
      final schema = raw
          .select(
            "SELECT type, name, sql FROM sqlite_master "
            "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
          )
          .map((r) => r.values)
          .toList();
      raw.execute('PRAGMA user_version = $from');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file))
        ..afterUpgrade = (db) =>
            SongRepository(db, storage).refreshAllMetadata();
      final songs = SongRepository(upgraded, storage);
      expect((await songs.getSong(song))?.title, 'Kept');
      final overlay = await songs.getOverlay(song);
      expect(
        (overlay.transpose, overlay.cropPdf, overlay.noteSpace),
        (2, false, NoteSpace.large),
      );
      await upgraded.close();

      final check = sqlite3.open(file.path);
      expect(
        check
            .select(
              "SELECT type, name, sql FROM sqlite_master "
              "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
            )
            .map((r) => r.values)
            .toList(),
        schema,
      );
      check.close();
    });
  }

  test('upgrades a schema 1 database to the current schema', () async {
    // Create the current schema, then turn it back into schema 1.
    final current = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(current, FileAttachmentStorage(dir));
    final id = await songs.createSong(
      source: '{title: Old}\n{sorttitle: Old, The}\n{tag: Rock}\n[C]x',
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema3(raw);
    raw.execute('ALTER TABLE songs DROP COLUMN sort_title');
    raw.execute('ALTER TABLE songs DROP COLUMN sort_artist');
    raw.execute('ALTER TABLE songs DROP COLUMN tags');
    raw.execute('ALTER TABLE personal_overlays DROP COLUMN capo_fret');
    raw.execute('ALTER TABLE set_items DROP COLUMN sequence');
    raw.execute(
      "INSERT INTO personal_overlays (song_id, transpose, capo, font_scale) "
      "VALUES ('$id', 0, 3, 1.0)",
    );
    raw.execute('PRAGMA user_version = 1');
    raw.close();

    // Open with the app: migrate and fill the new columns.
    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, FileAttachmentStorage(dir));
    upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();

    final song = (await repo.getSong(id))!;
    expect(song.sortTitle, 'Old, The');
    expect(songTags(song), ['Rock']);
    expect((await repo.getOverlay(id)).capoFret, 3);
    await upgraded.close();
  });

  test('upgrades a schema 2 database: set items get a sequence', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final songId = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: S}');
    final sets = SetRepository(current, storage);
    final setId = await sets.createSet(name: 'Gig');
    await sets.addSongs(setId, [songId]);
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema3(raw);
    raw.execute('ALTER TABLE set_items DROP COLUMN sequence');
    raw.execute('PRAGMA user_version = 2');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final upgradedSets = SetRepository(upgraded, storage);
    final item = (await upgradedSets.getItems(setId)).single.item;
    expect(item.sequence, isNull);
    await upgradedSets.setItemSequence(item.id, ' V, C ');
    expect((await upgradedSets.getItems(setId)).single.item.sequence, 'V, C');
    await upgradedSets.setItemSequence(item.id, '');
    expect((await upgradedSets.getItems(setId)).single.item.sequence, isNull);
    await upgraded.close();
  });

  test(
    'upgrades a schema 3 database: songs move to the local library',
    () async {
      final current = AppDatabase(NativeDatabase(file));
      final storage = FileAttachmentStorage(dir);
      final songs = SongRepository(current, storage);
      final songId = await songs.createSong(source: '{title: Kept}');
      await songs.addAttachment(
        songId,
        name: 'Score',
        bytes: Uint8List.fromList([1, 2, 3]),
      );
      final sets = SetRepository(current, storage);
      final setId = await sets.createSet(name: 'Gig');
      await sets.addSongs(setId, [songId]);
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema3(raw);
      raw.execute('PRAGMA user_version = 3');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(upgraded, storage);
      final song = (await repo.getSong(songId))!;
      expect(song.libraryId, localBandId);
      expect(song.title, 'Kept');
      expect((await repo.watchSongs().first).map((s) => s.id), [songId]);
      expect(await repo.getAttachments(songId), hasLength(1));
      final items = await SetRepository(upgraded, storage).getItems(setId);
      expect(items.single.song?.id, songId);

      // Songs of an organization library need no band (ADR-0017).
      final orgSongs = SongRepository(upgraded, storage, libraryId: 'org-1');
      final orgSong = await orgSongs.createSong(source: '{title: Shared}');
      expect((await orgSongs.getSong(orgSong))!.libraryId, 'org-1');
      await upgraded.close();
    },
  );

  test('a new database has the indexes of schema 7', () async {
    final db = AppDatabase(NativeDatabase(file));
    await SongRepository(db, FileAttachmentStorage(dir)).getSong('x');
    await db.close();
    final raw = sqlite3.open(file.path);
    expect(indexNames(raw), containsAll(schema7Indexes));
    raw.close();
  });

  for (final from in [6, 3]) {
    test('upgrades a schema $from database: lists get indexes', () async {
      final current = AppDatabase(NativeDatabase(file));
      final storage = FileAttachmentStorage(dir);
      final songId = await SongRepository(
        current,
        storage,
      ).createSong(source: '{title: Indexed}');
      await current.close();

      var raw = sqlite3.open(file.path);
      if (from == 6) {
        downgradeToSchema6(raw);
      } else {
        downgradeToSchema3(raw);
      }
      raw.execute('PRAGMA user_version = $from');
      expect(indexNames(raw).intersection(schema7Indexes.toSet()), isEmpty);
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(upgraded, storage);
      expect((await repo.watchSongs().first).map((s) => s.id), [songId]);
      await upgraded.close();

      raw = sqlite3.open(file.path);
      expect(indexNames(raw), containsAll(schema7Indexes));
      raw.close();
    });
  }

  test('upgrades a schema 7 database: overlays get the local owner', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final local = SongRepository(current, storage);
    final id = await local.createSong(source: '{title: Mine}');
    await local.saveOverlay(
      (await local.getOverlay(id))
          .copyWith(transpose: 3, chordView: const Value(ChordView.nashville)),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema7(raw);
    raw.execute('PRAGMA user_version = 7');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final overlay = await SongRepository(upgraded, storage).getOverlay(id);
    expect(overlay.ownerId, localOwnerId);
    expect(overlay.transpose, 3);
    expect(overlay.chordView, ChordView.nashville);
    await upgraded.close();
  });

  test('upgrades a schema 8 database: overlays get a revision', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final org = SongRepository(
      current,
      storage,
      libraryId: 'o1',
      userId: 'ann',
    );
    final id = await org.createSong(source: '{title: Org}');
    await org.saveOverlay((await org.getOverlay(id)).copyWith(transpose: 1));
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema9(raw);
    raw.execute('ALTER TABLE personal_overlays DROP COLUMN revision');
    raw.execute('PRAGMA user_version = 8');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final overlay = await SongRepository(
      upgraded,
      storage,
      libraryId: 'o1',
      userId: 'ann',
    ).getOverlay(id);
    expect(
      (overlay.ownerId, overlay.transpose, overlay.revision),
      ('ann', 1, 0),
    );
    await upgraded.close();
  });

  test('upgrades a schema 9 database: songs become searchable', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final songs = SongRepository(current, storage);
    await songs.createSong(source: '{title: Old}\n[C]Hel[G]lo sunshine');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema9(raw);
    raw.execute('PRAGMA user_version = 9');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
    expect((await repo.watchSongs(query: 'hello').first).map((s) => s.title), [
      'Old',
    ]);
    await upgraded.close();
  });

  test('upgrades a schema 10 database: roles of ADR-0023', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    await SongRepository(current, storage).createSong(source: '{title: Old}');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema10(raw);
    raw.execute("INSERT INTO organizations (id, name) VALUES ('o1', 'School')");
    raw.execute(
      "INSERT INTO bands (id, name, organization_id, members_can_edit_songs) "
      "VALUES ('b1', 'Rock', 'o1', 1)",
    );
    raw.execute(
      "INSERT INTO org_memberships (id, organization_id, user_id, role) "
      "VALUES ('m1', 'o1', 'u1', 'member')",
    );
    raw.execute('PRAGMA user_version = 10');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final song = (await upgraded.select(upgraded.songs).get()).single;
    expect(song.title, 'Old');
    expect(song.createdBy, isNull);
    expect(song.updatedBy, isNull);
    final band = await (upgraded.select(
      upgraded.bands,
    )..where((b) => b.id.equals('b1'))).getSingle();
    expect(band.organizationId, 'o1');
    expect(
      (await upgraded.select(upgraded.orgMemberships).get()).single.role,
      OrgRole.member,
    );
    final columns = await upgraded
        .customSelect('PRAGMA table_info(bands)')
        .map((r) => r.read<String>('name'))
        .get();
    expect(columns, isNot(contains('members_can_edit_songs')));
    await upgraded.close();
  });

  test('upgrades a schema 11 database: band arrangements', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final song = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Old}');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema11(raw);
    raw.execute('PRAGMA user_version = 11');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = ArrangementRepository(upgraded);
    await repo.save('b1', song, transpose: 2);
    expect((await repo.get('b1', song))!.transpose, 2);
    await upgraded.close();
  });

  test(
    'upgrades a schema 12 database: the song list has the sequence',
    () async {
      final current = AppDatabase(NativeDatabase(file));
      final storage = FileAttachmentStorage(dir);
      await SongRepository(
        current,
        storage,
      ).createSong(source: '{title: Old}\n{x_sequence: I, V, C}');
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema12(raw);
      raw.execute('PRAGMA user_version = 12');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(upgraded, storage);
      upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
      expect((await repo.watchSongList().first).single.sequence, 'I, V, C');
      await upgraded.close();
    },
  );

  test(
    'upgrades a schema 13 database: songs know their ChordPro problems',
    () async {
      final current = AppDatabase(NativeDatabase(file));
      final storage = FileAttachmentStorage(dir);
      await SongRepository(
        current,
        storage,
      ).createSong(source: '{title: Old}\n{c: Chorus} (a cappella)');
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema13(raw);
      raw.execute('PRAGMA user_version = 13');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(upgraded, storage);
      upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
      expect((await repo.watchSongList().first).single.problems, 1);
      await upgraded.close();
    },
  );

  test('upgrades a schema 14 database: personal settings', () async {
    final current = AppDatabase(NativeDatabase(file));
    await current.select(current.songs).get();
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema14(raw);
    raw.execute('PRAGMA user_version = 14');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    await upgraded
        .into(upgraded.userSettings)
        .insert(UserSettingsCompanion.insert(ownerId: 'local'));
    expect(await upgraded.select(upgraded.userSettings).get(), hasLength(1));
    await upgraded.close();
  });

  test('upgrades a schema 15 database: freehand annotations', () async {
    final current = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(current, FileAttachmentStorage(dir));
    final song = await repo.createSong(source: '{title: Song}');
    await repo.saveOverlay(
      (await repo.getOverlay(song)).copyWith(transpose: 2),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema15(raw);
    raw.execute('PRAGMA user_version = 15');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final overlay = await upgraded
        .select(upgraded.personalOverlays)
        .getSingle();
    expect((overlay.transpose, overlay.hideAnnotations), (2, false));
    await upgraded
        .into(upgraded.annotations)
        .insert(
          AnnotationsCompanion.insert(
            id: 'a1',
            ownerId: 'local',
            songId: song,
            updatedAt: 1,
          ),
        );
    expect(await upgraded.select(upgraded.annotations).get(), hasLength(1));
    final raw2 = sqlite3.open(file.path);
    expect(indexNames(raw2), contains('annotations_owner_song'));
    raw2.close();
    await upgraded.close();
  });

  test(
    'upgrades a schema 16 database: chords in the first verse only',
    () async {
      final current = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(current, FileAttachmentStorage(dir));
      final song = await repo.createSong(source: '{title: Song}');
      await repo.saveOverlay(
        (await repo.getOverlay(song)).copyWith(transpose: 3),
      );
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema16(raw);
      raw.execute('PRAGMA user_version = 16');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final overlay = await upgraded
          .select(upgraded.personalOverlays)
          .getSingle();
      // No choice of the song: it follows the setting of the device (#1493).
      expect((overlay.transpose, overlay.verseChords), (3, null));
      await upgraded.close();
    },
  );

  for (final firstVerseOnly in [true, false]) {
    test('upgrades a schema 17 database: chords in the first verse only '
        '$firstVerseOnly', () async {
      final current = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(current, FileAttachmentStorage(dir));
      final song = await repo.createSong(source: '{title: Song}');
      await repo.saveOverlay(
        (await repo.getOverlay(song)).copyWith(transpose: 3),
      );
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema17(raw, firstVerseOnly: firstVerseOnly);
      raw.execute('PRAGMA user_version = 17');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final overlay = await upgraded
          .select(upgraded.personalOverlays)
          .getSingle();
      expect(overlay.transpose, 3);
      expect(
        overlay.verseChords,
        // Not chosen: the song follows the setting of the device (#1493).
        firstVerseOnly ? VerseChords.first : null,
      );
      await upgraded.close();
      final check = sqlite3.open(file.path);
      final columns = check
          .select('PRAGMA table_info(personal_overlays)')
          .map((r) => r['name'])
          .toList();
      check.close();
      expect(columns, isNot(contains('first_verse_chords_only')));
    });
  }

  test(
    'upgrades a schema 18 database: overlays get a keyboard program',
    () async {
      final current = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(current, FileAttachmentStorage(dir));
      final song = await repo.createSong(source: '{title: Song}');
      await repo.saveOverlay(
        (await repo.getOverlay(song)).copyWith(
          transpose: 3,
          verseChords: const Value(VerseChords.stacked),
        ),
      );
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema18(raw);
      raw.execute('PRAGMA user_version = 18');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final repo2 = SongRepository(upgraded, FileAttachmentStorage(dir));
      final overlay = await repo2.getOverlay(song);
      expect(
        (overlay.transpose, overlay.verseChords),
        (3, VerseChords.stacked),
      );
      expect(overlay.midi, isNull);
      const program = MidiProgram(msb: 0, lsb: 2, program: 12);
      await repo2.setMidiProgram(
        song,
        'nordStage3',
        program,
        deviceProfile: 'nordStage3',
      );
      expect(await repo2.midiProgram(song, 'nordStage3'), program);
      await upgraded.close();
    },
  );

  test('upgrades a schema 19 database: the program of v0.16.0 counts for '
      "the device's profile until the programs change (ADR-0042)", () async {
    final current = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(current, FileAttachmentStorage(dir));
    final song = await repo.createSong(source: '{title: Song}');
    const legacy = MidiProgram(msb: 0, lsb: 2, program: 12);
    await repo.saveOverlay(
      (await repo.getOverlay(song)).copyWith(midi: const Value(legacy)),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema19(raw);
    raw.execute('PRAGMA user_version = 19');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo2 = SongRepository(upgraded, FileAttachmentStorage(dir));
    expect((await repo2.getOverlay(song)).midiPrograms, isNull);
    expect(await repo2.midiProgram(song, 'nordStage3'), legacy);
    expect(await repo2.midiProgram(song, 'generic'), legacy);

    // The first change moves it to the device's profile.
    const motif = MidiProgram(msb: 63, lsb: 8, program: 0);
    await repo2.setMidiProgram(
      song,
      'motifXf',
      motif,
      deviceProfile: 'nordStage3',
    );
    final overlay = await repo2.getOverlay(song);
    expect(
      overlay.midiPrograms,
      const MidiPrograms({'nordStage3': legacy, 'motifXf': motif}),
    );
    expect(overlay.midi, legacy, reason: 'kept for v0.16.0 clients');
    expect(await repo2.midiProgram(song, 'generic'), isNull);
    await upgraded.close();
  });

  test('upgrades a schema 20 database: deleted records go to the trash '
      '(ADR-0043)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(current, FileAttachmentStorage(dir));
    final sets = SetRepository(current, FileAttachmentStorage(dir));
    final gone = await repo.createSong(source: '{title: Gone}');
    final kept = await repo.createSong(source: '{title: Kept}');
    final setId = await sets.createSet(name: 'Gig');
    await repo.deleteSong(gone);
    await sets.deleteSet(setId);
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema20(raw);
    raw.execute('PRAGMA user_version = 20');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = await upgraded.select(upgraded.songs).get();
    final byId = {for (final s in songs) s.id: s};
    expect(byId[gone]!.deletedAt, isNotNull, reason: 'from updated_at');
    expect(byId[gone]!.purged, isFalse);
    expect(byId[kept]!.deletedAt, isNull);
    final set = await upgraded.select(upgraded.setlists).getSingle();
    expect(set.deletedAt, isNotNull);
    await upgraded.close();
  });

  test('upgrades a schema 21 database: sets and arrangements get their '
      'last editor (ADR-0045)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final song = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Old}');
    final setId = await SetRepository(current, storage).createSet(name: 'Gig');
    await ArrangementRepository(current).save('b1', song, transpose: 2);
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema21(raw);
    raw.execute('PRAGMA user_version = 21');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final set = await upgraded.select(upgraded.setlists).getSingle();
    expect((set.id, set.name, set.updatedBy), (setId, 'Gig', null));
    final arrangement = await upgraded
        .select(upgraded.bandArrangements)
        .getSingle();
    expect((arrangement.transpose, arrangement.updatedBy), (2, null));
    await ArrangementRepository(
      upgraded,
      userId: 'ann',
    ).save('b1', song, transpose: 3);
    expect(
      (await upgraded.select(upgraded.bandArrangements).getSingle()).updatedBy,
      'ann',
    );
    await upgraded.close();
  });

  test('upgrades a schema 22 database: set items keep their values and get '
      'no play history (ADR-0046)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(current, FileAttachmentStorage(dir));
    final sets = SetRepository(current, FileAttachmentStorage(dir));
    final song = await repo.createSong(source: '{title: Song}');
    final setId = await sets.createSet(name: 'Gig');
    await sets.addSongs(setId, [song]);
    final item = (await sets.getItems(setId)).single.item;
    await sets.setItemTranspose(item.id, -2);
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema22(raw);
    raw.execute('PRAGMA user_version = 22');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final upgradedItem = await upgraded.select(upgraded.setItems).getSingle();
    expect(upgradedItem.transpose, -2);
    expect(upgradedItem.played, isNull);
    expect(upgradedItem.extra, isNull);
    await upgraded.close();
  });

  test('upgrades a schema 23 database: an empty change log '
      '(ADR-0045)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final song = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Kept}');
    await current.close();

    var raw = sqlite3.open(file.path);
    downgradeToSchema23(raw);
    raw.execute('PRAGMA user_version = 23');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    expect(await upgraded.select(upgraded.changeLog).get(), isEmpty);
    expect((await upgraded.select(upgraded.songs).getSingle()).id, song);
    await ChangeLogRepository(upgraded).add(
      kind: ChangeKind.songAdded,
      scopeId: 'o1',
      recordId: song,
      title: 'Kept',
      userId: 'bob',
    );
    expect(
      (await upgraded.select(upgraded.changeLog).getSingle()).userId,
      'bob',
    );
    await upgraded.close();

    raw = sqlite3.open(file.path);
    expect(indexNames(raw), contains('change_log_scope'));
    raw.close();
  });

  test('upgrades a schema 24 database: bands get the default threshold '
      '(ADR-0046)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await current
        .into(current.bands)
        .insert(BandsCompanion.insert(id: 'b1', name: 'Rock'));
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema24(raw);
    raw.execute('PRAGMA user_version = 24');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final band = await (upgraded.select(
      upgraded.bands,
    )..where((b) => b.id.equals('b1'))).getSingle();
    expect((band.name, band.staleAfterMonths), ('Rock', 0));
    await upgraded.close();
  });

  test('upgrades a schema 25 database: an empty table of plays across the '
      'bands (ADR-0046)', () async {
    final current = AppDatabase(NativeDatabase(file));
    // Opens the database, so that it is created in the current schema.
    await current.select(current.orgPlays).get();
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema25(raw);
    raw.execute('PRAGMA user_version = 25');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    expect(await upgraded.select(upgraded.orgPlays).get(), isEmpty);
    await upgraded
        .into(upgraded.orgPlays)
        .insert(
          OrgPlaysCompanion.insert(
            organizationId: 'o1',
            songId: 's1',
            bandId: 'b1',
            bandName: 'Rock',
            playCount: 2,
            lastPlayed: DateTime(2026, 10, 12),
          ),
        );
    expect((await upgraded.select(upgraded.orgPlays).getSingle()).playCount, 2);
    await upgraded.close();
  });

  test('upgrades a schema 60 database: the plays across the bands stay, '
      'without dates until the next sync (#1802)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await current
        .into(current.orgPlays)
        .insert(
          OrgPlaysCompanion.insert(
            organizationId: 'o1',
            songId: 's1',
            bandId: 'b1',
            bandName: 'Rock',
            playCount: 2,
            lastPlayed: DateTime(2026, 10, 12),
          ),
        );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema60(raw);
    raw.execute('PRAGMA user_version = 60');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final play = await upgraded.select(upgraded.orgPlays).getSingle();
    expect((play.playCount, play.playDates), (2, null));
    await upgraded
        .update(upgraded.orgPlays)
        .write(OrgPlaysCompanion(playDates: Value([DateTime(2026, 10, 12)])));
    expect((await upgraded.select(upgraded.orgPlays).getSingle()).playDates, [
      DateTime(2026, 10, 12),
    ]);
    await upgraded.close();
  });

  test('upgrades a schema 26 database: overlays keep their values and get '
      'no grouping or subdivisions of the click (#698)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await current
        .into(current.songs)
        .insert(
          SongsCompanion.insert(
            id: 's1',
            libraryId: localBandId,
            updatedAt: DateTime(2026, 11, 20),
            title: 'Take Five',
            chordproSource: const Value('{title: Take Five}'),
          ),
        );
    await current
        .into(current.personalOverlays)
        .insert(
          PersonalOverlaysCompanion.insert(
            songId: 's1',
            transpose: const Value(2),
          ),
        );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema26(raw);
    raw.execute('PRAGMA user_version = 26');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final overlay = await upgraded
        .select(upgraded.personalOverlays)
        .getSingle();
    expect(overlay.transpose, 2);
    expect(overlay.clickGrouping, isNull);
    expect(overlay.clickSubdivision, isNull);
    await upgraded.customStatement(
      "UPDATE personal_overlays SET click_grouping = '3+2+2', "
      "click_subdivision = 'triplets'",
    );
    final changed = await upgraded
        .select(upgraded.personalOverlays)
        .getSingle();
    expect(changed.clickGrouping, '3+2+2');
    expect(changed.clickSubdivision, Subdivision.triplets);
    await upgraded.close();
  });

  test('upgrades a schema 27 database: sets keep their values and have no '
      'origin (#707)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await SetRepository(
      current,
      FileAttachmentStorage(dir),
    ).createSet(name: 'Gig', venue: 'Bern');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema27(raw);
    raw.execute('PRAGMA user_version = 27');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final set = await upgraded.select(upgraded.setlists).getSingle();
    expect((set.name, set.venue, set.origin), ('Gig', 'Bern', null));
    await upgraded.close();
  });

  test('upgrades a schema 28 database: breaks and texts become markers with '
      'an icon (ADR-0047)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final sets = SetRepository(current, FileAttachmentStorage(dir));
    final setId = await sets.createSet(name: 'Gig');
    await sets.addMarker(setId, 'break', '');
    await sets.addMarker(setId, 'announcement', 'Hello');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema28(raw);
    expect(
      raw
          .select('SELECT type FROM set_items ORDER BY position')
          .map((r) => r['type']),
      ['pause', 'text'],
    );
    raw.execute('PRAGMA user_version = 28');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final items = await (upgraded.select(
      upgraded.setItems,
    )..orderBy([(i) => OrderingTerm(expression: i.position)])).get();
    expect(
      [for (final i in items) (i.type, i.icon, i.note)],
      [
        (SetItemType.marker, 'break', ''),
        (SetItemType.marker, 'announcement', 'Hello'),
      ],
    );
    await upgraded.close();
  });

  test(
    'upgrades a schema 29 database: songs know their possible conversions',
    () async {
      final current = AppDatabase(NativeDatabase(file));
      final storage = FileAttachmentStorage(dir);
      await SongRepository(current, storage).createSong(
        source:
            '{title: Old}\n{ccli: 123}\n{start_of_verse: Verse 1}\n'
            '[G]La\n{end_of_verse}',
      );
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema29(raw);
      raw.execute('PRAGMA user_version = 29');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(upgraded, storage);
      upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
      expect((await repo.watchSongList().first).single.conversions, 2);
      await upgraded.close();
    },
  );

  test('upgrades a schema 30 database: songs keep their values and have no '
      'language versions', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final id = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Old}\n[G]La');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema30(raw);
    raw.execute('PRAGMA user_version = 30');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final song = await SongRepository(upgraded, storage).getSong(id);
    expect(song!.title, 'Old');
    expect(song.workId, isNull);
    expect(song.language, isNull);
    await upgraded.close();
  });

  test(
    'upgrades a schema 31 database: songs know their detected language',
    () async {
      final current = AppDatabase(NativeDatabase(file));
      final storage = FileAttachmentStorage(dir);
      await SongRepository(current, storage).createSong(
        source:
            '{title: Old}\nI walk along the river and you are always there '
            'with me, when the wind is in the willows and the night is '
            'calling me. You are my light, and all the stars will shine.',
      );
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema31(raw);
      raw.execute('PRAGMA user_version = 31');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final repo = SongRepository(upgraded, storage);
      upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
      final song = (await repo.watchSongList().first).single;
      expect(song.language, 'en');
      expect(song.languageByHand, isFalse);
      await upgraded.close();
    },
  );

  test('upgrades a schema 32 database: local songs get a creation date, '
      'synced songs are pulled again for theirs', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final local = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Local}');
    final synced = await SongRepository(
      current,
      storage,
      libraryId: 'org1',
    ).createSong(source: '{title: Synced}');
    for (final collection in ['songs', 'setlists']) {
      await current
          .into(current.syncCursors)
          .insert(
            SyncCursorsCompanion.insert(
              scope: 'org1',
              collection: collection,
              revision: const Value(42),
            ),
          );
    }
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema32(raw);
    raw.execute('PRAGMA user_version = 32');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    final localSong = await repo.getSong(local);
    expect(localSong!.createdAt, localSong.updatedAt);
    expect((await repo.getSong(synced))!.createdAt, isNull);
    final cursors = await upgraded.select(upgraded.syncCursors).get();
    expect([for (final c in cursors) c.collection], ['setlists']);
    await upgraded.close();
  });

  test('upgrades a schema 33 database: the Nashville flag becomes the chord '
      'view (ADR-0055)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final on = await repo.createSong(source: '{title: On}');
    final off = await repo.createSong(source: '{title: Off}');
    final unset = await repo.createSong(source: '{title: Unset}');
    await repo.saveOverlay(
      (await repo.getOverlay(on))
          .copyWith(chordView: const Value(ChordView.nashville)),
    );
    await repo.saveOverlay(
      (await repo.getOverlay(off))
          .copyWith(chordView: const Value(ChordView.chords)),
    );
    await repo.saveOverlay(
      (await repo.getOverlay(unset)).copyWith(transpose: 1),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema33(raw);
    raw.execute('PRAGMA user_version = 33');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    expect((await songs.getOverlay(on)).chordView, ChordView.nashville);
    expect((await songs.getOverlay(off)).chordView, ChordView.chords);
    final kept = await songs.getOverlay(unset);
    expect(kept.chordView, isNull);
    expect(kept.transpose, 1);
    await upgraded.close();
  });

  test('upgrades a schema 34 database: an invalid {key} is counted as a '
      'problem (#933)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Old}\n{key}\n[G]La');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema34(raw);
    raw.execute('PRAGMA user_version = 34');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
    expect((await repo.watchSongList().first).single.problems, 1);
    await upgraded.close();
  });

  // Regression test for #1803: the mix-up of #1779 left the settings of
  // another account, with its higher revision, behind.
  test('upgrades a schema 59 database: personal records of the accounts '
      'are loaded from the server again (#1803)', () async {
    final current = AppDatabase(NativeDatabase(file));
    Future<void> settings(String owner, int revision) => current
        .into(current.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            ownerId: owner,
            data: const Value('{"accent":"purple"}'),
            dirtyKeys: const Value('["accent"]'),
            revision: Value(revision),
          ),
        );
    await settings('ann', 1661);
    await settings('new', 0);
    for (final collection in ['overlays', 'annotations', 'songs']) {
      await current
          .into(current.syncCursors)
          .insert(
            SyncCursorsCompanion.insert(
              scope: 'ann',
              collection: collection,
              revision: const Value(1700),
            ),
          );
    }
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema59(raw);
    raw.execute('PRAGMA user_version = 59');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final rows = {
      for (final r in await upgraded.select(upgraded.userSettings).get())
        r.ownerId: r,
    };
    expect(rows['ann']!.revision, PersonalSettings.reload);
    // Kept until the sync, also offline.
    expect(rows['ann']!.data, '{"accent":"purple"}');
    expect(rows['ann']!.dirtyKeys, '["accent"]');
    // Never on the server: sent as new.
    expect(rows['new']!.revision, 0);
    expect(
      (await upgraded.select(upgraded.syncCursors).get()).map(
        (c) => c.collection,
      ),
      ['songs'],
    );
    await upgraded.close();
  });

  test('upgrades a schema 58 database: a {key} that does not fit the '
      'chords is counted as a problem (#1751)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Old}\n{key: Ab}\n[G]a [C]b [D]c [Em]d [G]e');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema58(raw);
    raw.execute('PRAGMA user_version = 58');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
    expect((await repo.watchSongList().first).single.problems, 1);
    await upgraded.close();
  });

  test('upgrades a schema 57 database: an unknown chord such as [AB] is '
      'counted as a problem (#1748)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Old}\n{key: Ab}\n[Ab]La [AB]li');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema57(raw);
    raw.execute('PRAGMA user_version = 57');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
    expect((await repo.watchSongList().first).single.problems, 1);
    await upgraded.close();
  });

  test('upgrades a schema 35 database: overlays get stacked choruses off '
      '(#953)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final song = await repo.createSong(source: '{title: Old}');
    await repo.saveOverlay(
      (await repo.getOverlay(
        song,
      )).copyWith(transpose: 2, verseChords: const Value(VerseChords.stacked)),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema35(raw);
    raw.execute('PRAGMA user_version = 35');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final overlay = await SongRepository(upgraded, storage).getOverlay(song);
    expect(
      (overlay.transpose, overlay.verseChords, overlay.stackedChoruses),
      (2, VerseChords.stacked, null),
    );
    await upgraded.close();
  });

  test('upgrades a schema 36 database: songs are approved and have no '
      'reports (ADR-0060)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final song = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Old}');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema36(raw);
    raw.execute('PRAGMA user_version = 36');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final row = await (upgraded.select(
      upgraded.songs,
    )..where((s) => s.id.equals(song))).getSingle();
    expect(row.reviewState, isNull);
    final review = SongReviewRepository(upgraded, storage);
    await review.setToReview(song, reason: 'Check');
    await review.report(song, category: SongReportCategory.chords);
    expect(await review.watchCounts(localBandId).first, (
      toReview: 1,
      reported: 1,
    ));
    await upgraded.close();
  });

  test('upgrades a schema 37 database: sets are played by the whole band, '
      'no band is a substitute band (ADR-0061)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await SetRepository(
      current,
      FileAttachmentStorage(dir),
    ).createSet(name: 'Gig', venue: 'Bern');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema37(raw);
    raw.execute('PRAGMA user_version = 37');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final set = await upgraded.select(upgraded.setlists).getSingle();
    expect(set.name, 'Gig');
    expect(set.lineup, isEmpty);
    expect(set.lineupCustom, isFalse);
    final bands = await upgraded.select(upgraded.bands).get();
    expect([for (final b in bands) b.substitute], everyElement(isFalse));
    await upgraded.close();
  });

  test('upgrades a schema 38 database: Swiss German songs detected as German '
      'become Swiss German (#1033)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    await SongRepository(current, storage).createSong(
      source:
          '{title: Old}\nDu bisch guet, Herr, und du bisch treu, ich cha nüt '
          'mache ohni di. Wenn ich mich verlore fühl, bisch du bi mir, mis '
          'Läbe ghört dir, ich sing es Lied für dich.',
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    raw.execute("UPDATE songs SET detected_language = 'de'");
    downgradeToSchema39(raw);
    raw.execute('PRAGMA user_version = 38');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
    expect((await repo.watchSongList().first).single.language, 'gsw');
    await upgraded.close();
  });

  test('upgrades a schema 39 database: people keep their single name and '
      'get empty first and last names (ADR-0062)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await current
        .into(current.organizations)
        .insert(OrganizationsCompanion.insert(id: 'o1', name: 'Org'));
    await current
        .into(current.orgMemberships)
        .insert(
          OrgMembershipsCompanion.insert(
            id: 'm1',
            organizationId: 'o1',
            userId: 'u1',
            userName: const Value('Ann'),
            role: OrgRole.member,
          ),
        );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema39(raw);
    raw.execute('PRAGMA user_version = 39');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final m = await upgraded.select(upgraded.orgMemberships).getSingle();
    expect(m.userName, 'Ann');
    expect([m.userFirstName, m.userLastName, m.userNickname], ['', '', '']);
    expect(m.person.format(NameFormat.nickname), 'Ann');
    await upgraded.close();
  });

  test('upgrades a schema 40 database: German section labels count as '
      'conversions (#1085)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    await SongRepository(current, storage).createSong(
      source: '{title: Old}\n{start_of_verse: label="Vers 1"}\nLa\n{end_of_verse}\n',
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    raw.execute('UPDATE songs SET chordpro_conversions = 0');
    downgradeToSchema41(raw);
    raw.execute('PRAGMA user_version = 40');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
    expect((await repo.watchSongList().first).single.conversions, 1);
    await upgraded.close();
  });

  test('upgrades a schema 41 database: sets keep their lineup and have no '
      'people without an account (ADR-0064)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final sets = SetRepository(current, FileAttachmentStorage(dir));
    final id = await sets.createSet(name: 'Gig');
    await sets.setLineup(id, ['ann']);
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema41(raw);
    raw.execute('PRAGMA user_version = 41');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final set = await upgraded.select(upgraded.setlists).getSingle();
    expect(set.lineup, ['ann']);
    expect(set.lineupCustom, isTrue);
    expect(set.lineupContacts, isEmpty);
    expect(await upgraded.select(upgraded.contacts).get(), isEmpty);
    await upgraded.close();
  });

  test('upgrades a schema 42 database: attachments keep their values and '
      'have no refused upload (#1225)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(current, FileAttachmentStorage(dir));
    final id = await repo.createSong(source: '{title: Song}');
    await repo.addAttachment(
      id,
      name: 'Score',
      bytes: Uint8List.fromList('%PDF-1.4'.codeUnits),
      pages: 2,
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema42(raw);
    raw.execute('PRAGMA user_version = 42');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final a = await upgraded.select(upgraded.attachments).getSingle();
    expect(a.name, 'Score');
    expect(a.pages, 2);
    expect(a.uploadRefused, isNull);
    await upgraded.close();
  });

  test('upgrades a schema 43 database: mistake reports keep their values '
      'and are not refused (#1269)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final id = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Song}');
    final r = await SongReviewRepository(
      current,
      storage,
    ).report(id, category: SongReportCategory.chords, comment: 'Wrong chord');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema43(raw);
    raw.execute('PRAGMA user_version = 43');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final report = await upgraded.select(upgraded.songReports).getSingle();
    expect(report.id, r);
    expect(report.comment, 'Wrong chord');
    expect(report.uploadRefused, isNull);
    await upgraded.close();
  });

  test('upgrades a schema 44 database: set items keep their songs and miss '
      'none (#1267)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final songId = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Song}');
    final sets = SetRepository(current, storage, bandId: localBandId);
    final setId = await sets.createSet(name: 'Gig');
    await sets.addSongs(setId, [songId]);
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema44(raw);
    raw.execute('PRAGMA user_version = 44');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final item = await upgraded.select(upgraded.setItems).getSingle();
    expect(item.songId, songId);
    expect(item.missingSongId, isNull);
    await upgraded.close();
  });

  test('upgrades a schema 45 database: long grid rows count as conversions '
      '(#1426)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    await SongRepository(current, storage).createSong(
      source:
          '{title: Old}\n{start_of_grid}\n'
          '| G | G | C | C | D | D | G | G |\n{end_of_grid}\n',
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    // Schema 45 and 46 have the same tables.
    downgradeToSchema46(raw);
    raw.execute('UPDATE songs SET chordpro_conversions = 0');
    raw.execute('PRAGMA user_version = 45');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    upgraded.afterUpgrade = (db) => repo.refreshAllMetadata();
    expect((await repo.watchSongList().first).single.conversions, 1);
    await upgraded.close();
  });

  test('upgrades a schema 46 database: all chords and choruses not stacked '
      'follow the setting of the device, choices are kept (#1493)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final plain = await repo.createSong(source: '{title: Plain}');
    final stacked = await repo.createSong(source: '{title: Stacked}');
    final first = await repo.createSong(source: '{title: First}');
    for (final song in [plain, stacked, first]) {
      await repo.saveOverlay(
        (await repo.getOverlay(song)).copyWith(transpose: 2),
      );
    }
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema46(raw);
    raw.execute(
      "UPDATE personal_overlays SET verse_chords = 'stacked', "
      'stacked_choruses = 1 WHERE song_id = ?',
      [stacked],
    );
    raw.execute(
      "UPDATE personal_overlays SET verse_chords = 'first' WHERE song_id = ?",
      [first],
    );
    raw.execute('PRAGMA user_version = 46');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    Future<(int, VerseChords?, bool?)> values(String song) async {
      final o = await songs.getOverlay(song);
      return (o.transpose, o.verseChords, o.stackedChoruses);
    }

    expect(await values(plain), (2, null, null));
    expect(await values(stacked), (2, VerseChords.stacked, true));
    expect(await values(first), (2, VerseChords.first, null));
    // The columns take null now.
    await songs.saveOverlay(
      (await songs.getOverlay(stacked)).copyWith(
        verseChords: const Value(null),
        stackedChoruses: const Value(null),
      ),
    );
    expect(await values(stacked), (2, null, null));
    await upgraded.close();
  });

  test('upgrades a schema 47 database: overlays get the choice of the chord '
      'diagrams, not chosen (#1501)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final song = await repo.createSong(source: '{title: Old}');
    await repo.saveOverlay(
      (await repo.getOverlay(song))
          .copyWith(transpose: 2, verseChords: const Value(VerseChords.first)),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema47(raw);
    raw.execute('PRAGMA user_version = 47');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    var overlay = await songs.getOverlay(song);
    expect(
      (overlay.transpose, overlay.verseChords, overlay.diagrams),
      (2, VerseChords.first, null),
    );
    await songs.saveOverlay(overlay.copyWith(diagrams: const Value(true)));
    overlay = await songs.getOverlay(song);
    expect(overlay.diagrams, isTrue);
    await upgraded.close();
  });

  test('upgrades a schema 48 database: songs keep their group and language '
      'and have no version label (ADR-0077, #1510)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final a = await repo.createSong(source: '{title: Old}');
    final b = await repo.createSong(source: '{title: Alt}');
    await repo.linkLanguageVersions(a, b);
    await repo.setLanguage(a, 'en');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema48(raw);
    raw.execute('PRAGMA user_version = 48');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    var song = (await songs.getSong(a))!;
    expect(song.workId, isNotNull);
    expect((song.language, song.versionLabel), ('en', null));
    expect((await songs.languageVersions(a)).single.id, b);
    await songs.setVersionLabel(a, 'Acoustic');
    song = (await songs.getSong(a))!;
    expect(song.versionLabel, 'Acoustic');
    await upgraded.close();
  });

  test(
    'upgrades a schema 49 database: the search finds songs by their '
    'version label, and as before by title and lyrics (ADR-0077, #1512)',
    () async {
      final current = AppDatabase(NativeDatabase(file));
      final storage = FileAttachmentStorage(dir);
      final repo = SongRepository(current, storage);
      final a = await repo.createSong(source: '{title: River}\nwillows');
      final b = await repo.createSong(source: '{title: Mountain}\nsnow');
      await repo.setVersionLabel(a, 'Acoustic');
      await current.close();

      final raw = sqlite3.open(file.path);
      downgradeToSchema49(raw);
      raw.execute('PRAGMA user_version = 49');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      final songs = SongRepository(upgraded, storage);
      Future<List<String>> found(String query) async => [
        for (final s in await songs.watchSongList(query: query).first) s.id,
      ];
      expect(await found('acoustic'), [a]);
      expect(await found('willows'), [a]);
      expect(await found('mountain'), [b]);
      // The triggers keep the new index up to date.
      await songs.setVersionLabel(b, 'Short');
      expect(await found('short'), [b]);
      await upgraded.close();
    },
  );

  test('upgrades a schema 50 database: overlays get the choice of the white '
      'margin of PDFs, not chosen (#1578)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final song = await repo.createSong(source: '{title: Old}');
    await repo.saveOverlay(
      (await repo.getOverlay(song)).copyWith(transpose: 2),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema50(raw);
    raw.execute('PRAGMA user_version = 50');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    var overlay = await songs.getOverlay(song);
    expect((overlay.transpose, overlay.cropPdf), (2, null));
    await songs.saveOverlay(overlay.copyWith(cropPdf: const Value(false)));
    overlay = await songs.getOverlay(song);
    expect(overlay.cropPdf, isFalse);
    await upgraded.close();
  });

  test('upgrades a schema 64 database: an open conflict stays, without the '
      'person who changed the song on the server (#1895)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await current
        .into(current.songConflicts)
        .insert(
          SongConflictsCompanion.insert(
            songId: 's1',
            title: 'Song',
            chordproSource: '{title: Song}',
            revision: 5,
            detectedAt: DateTime(2026),
          ),
        );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema64(raw);
    raw.execute('PRAGMA user_version = 64');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final conflict = await upgraded.select(upgraded.songConflicts).getSingle();
    expect(conflict.songId, 's1');
    expect(conflict.revision, 5);
    expect(conflict.updatedBy, isNull);
    await upgraded.close();
  });

  test('upgrades a schema 63 database: unsaved songs get drafts '
      '(#1860)', () async {
    final storage = FileAttachmentStorage(dir);
    final current = AppDatabase(NativeDatabase(file));
    final id = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: S}');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema63(raw);
    raw.execute('PRAGMA user_version = 63');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final repo = SongRepository(upgraded, storage);
    expect(await repo.getDraft(id), isNull);
    await repo.saveDraft(id, source: 'new', baseSource: '{title: S}');
    expect((await repo.getDraft(id))!.source, 'new');
    await upgraded.close();
  });

  test('upgrades a schema 62 database: sets get no further dates '
      '(ADR-0088, #1840)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final setId = await SetRepository(
      current,
      storage,
    ).createSet(name: 'Service', gigDate: DateTime(2026, 12, 20, 9, 30));
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema62(raw);
    raw.execute('PRAGMA user_version = 62');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final set = (await SetRepository(upgraded, storage).getSet(setId))!;
    expect(set.gigDate, DateTime(2026, 12, 20, 9, 30));
    expect(set.extraDates, isEmpty);
    await upgraded.close();
  });

  test('upgrades a schema 61 database: the notes of set markers move from the '
      'unknown fields into their column (ADR-0087, #1815)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final sets = SetRepository(current, storage);
    final setId = await sets.createSet(name: 'Service');
    for (final name in ['a', 'b', 'c', 'd', 'e']) {
      await sets.addMarker(setId, MarkerIcons.announcement, name);
    }
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema61(raw);
    for (final (note, extra) in [
      ('a', r'{"details":"Psalm 23\n\nShepherd"}'),
      ('b', '{"details":"Read","future":1}'),
      ('c', '{"future":"details"}'),
      ('d', '{"details":""}'),
      ('e', 'not json "details"'),
    ]) {
      raw.execute('UPDATE set_items SET extra = ? WHERE note = ?', [
        extra,
        note,
      ]);
    }
    raw.execute('PRAGMA user_version = 61');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final items = await SetRepository(upgraded, storage).getItems(setId);
    expect(
      [for (final v in items) (v.item.details, v.item.extra)],
      [
        ('Psalm 23\n\nShepherd', null),
        ('Read', '{"future":1}'),
        (null, '{"future":"details"}'),
        (null, null),
        (null, 'not json "details"'),
      ],
    );
    await upgraded.close();
  });

  test('upgrades a schema 56 database: attachments stay the song\'s, '
      'without an owner (ADR-0083, #1721)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final song = await repo.createSong(source: '{title: Old}');
    final pdf = Uint8List.fromList('%PDF-1.4 old'.codeUnits);
    final id = await repo.addAttachment(song, name: 'Score', bytes: pdf);
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema56(raw);
    raw.execute('PRAGMA user_version = 56');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    final attachment = (await songs.getAttachments(song)).single;
    expect((attachment.id, attachment.ownerId), (id, null));
    await upgraded.close();
  });

  test('upgrades a schema 55 database: overlays get the space for notes, '
      'not chosen (ADR-0082, #1714)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final song = await repo.createSong(source: '{title: Old}');
    await repo.saveOverlay(
      (await repo.getOverlay(song)).copyWith(transpose: 2),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema55(raw);
    raw.execute('PRAGMA user_version = 55');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    var overlay = await songs.getOverlay(song);
    expect((overlay.transpose, overlay.noteSpace), (2, null));
    await songs.saveOverlay(
      overlay.copyWith(noteSpace: const Value(NoteSpace.large)),
    );
    overlay = await songs.getOverlay(song);
    expect(overlay.noteSpace, NoteSpace.large);
    await upgraded.close();
  });

  test('upgrades a schema 54 database: no sets of other bands until the '
      'next sync (#1678)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final song = await SongRepository(
      current,
      storage,
    ).createSong(source: '{title: Kept}');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema54(raw);
    raw.execute('PRAGMA user_version = 54');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    expect(await upgraded.select(upgraded.otherBandSetsCache).get(), isEmpty);
    expect(
      (await SongRepository(upgraded, storage).getSong(song))?.title,
      'Kept',
    );
    await upgraded
        .into(upgraded.otherBandSetsCache)
        .insert(
          OtherBandSetsCacheCompanion.insert(
            userId: 'u',
            data: '{}',
            fetchedAt: DateTime(2026),
          ),
        );
    await upgraded.close();
  });

  test('upgrades a schema 68 database: no notes on song parts, and the '
      'adjustments are loaded again (ADR-0091, #2173)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final synced = await repo.createSong(source: '{title: Synced}');
    final local = await repo.createSong(source: '{title: Local}');
    for (final id in [synced, local]) {
      await repo.saveOverlay(
        (await repo.getOverlay(id)).copyWith(transpose: 2),
      );
    }
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema68(raw);
    raw.execute('UPDATE personal_overlays SET revision = 7 WHERE song_id = ?', [
      synced,
    ]);
    raw.execute(
      'INSERT INTO sync_cursors (scope, collection, revision) '
      "VALUES ('u', 'overlays', 7), ('u', 'annotations', 7)",
    );
    raw.execute('PRAGMA user_version = 68');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    var overlay = await songs.getOverlay(synced);
    expect((overlay.transpose, overlay.partNotes), (2, null));
    // Older than any on the server, but still known to be there.
    expect(overlay.revision, -1);
    expect((await songs.getOverlay(local)).revision, 0);
    expect(
      (await upgraded.select(upgraded.syncCursors).get()).map(
        (c) => c.collection,
      ),
      ['annotations'],
    );
    const notes = PartNotes({'chorus||2': 'Break'});
    await songs.saveOverlay(overlay.copyWith(partNotes: const Value(notes)));
    overlay = await songs.getOverlay(synced);
    expect(overlay.partNotes, notes);
    await upgraded.close();
  });

  test('upgrades a schema 69 database: the list and the search have the '
      'subtitle of the songs (#2202)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final a = await repo.createSong(
      source: '{title: River}\n{subtitle: As sung by Ann}\nwillows',
    );
    final b = await repo.createSong(source: '{title: Mountain}\nsnow');
    await repo.setVersionLabel(b, 'Acoustic');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema69(raw);
    raw.execute('PRAGMA user_version = 69');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file))
      ..afterUpgrade = (db) => SongRepository(db, storage).refreshAllMetadata();
    final songs = SongRepository(upgraded, storage);
    Future<List<(String, String?)>> found(String query) async => [
      for (final s in await songs.watchSongList(query: query).first)
        (s.id, s.subtitle),
    ];
    expect(await found('sung'), [(a, 'As sung by Ann')]);
    expect(await found('willows'), [(a, 'As sung by Ann')]);
    expect(await found('acoustic'), [(b, null)]);
    await upgraded.close();
  });

  test('upgrades a schema 67 database: pending changes have not failed '
      'yet (#2060)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await markDirty(current, SyncCollection.setlists, 'set1', scope: 'b1');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema67(raw);
    raw.execute('PRAGMA user_version = 67');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final entry = await upgraded.select(upgraded.syncOutbox).getSingle();
    expect(
      (entry.recordId, entry.failures, entry.lastError, entry.discard),
      ('set1', 0, null, false),
    );
    await upgraded.close();
  });

  test('upgrades a schema 65 database: pending changes count as made by '
      'hand (#2029)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await markDirty(current, SyncCollection.setlists, 'set1', scope: 'b1');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema65(raw);
    raw.execute('PRAGMA user_version = 65');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final entry = await upgraded.select(upgraded.syncOutbox).getSingle();
    expect(
      (entry.recordId, entry.automatic, entry.sent),
      ('set1', false, null),
    );
    await upgraded.close();
  });

  test('upgrades a schema 53 database: overlays get the accent on the 1 '
      'of the click, not chosen (#1666)', () async {
    final current = AppDatabase(NativeDatabase(file));
    final storage = FileAttachmentStorage(dir);
    final repo = SongRepository(current, storage);
    final song = await repo.createSong(source: '{title: Old}');
    await repo.saveOverlay(
      (await repo.getOverlay(song)).copyWith(transpose: 2),
    );
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema53(raw);
    raw.execute('PRAGMA user_version = 53');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    final songs = SongRepository(upgraded, storage);
    var overlay = await songs.getOverlay(song);
    expect((overlay.transpose, overlay.clickAccent), (2, null));
    await songs.saveOverlay(overlay.copyWith(clickAccent: const Value(false)));
    overlay = await songs.getOverlay(song);
    expect(overlay.clickAccent, isFalse);
    await upgraded.close();
  });

  test('upgrades a schema 52 database: the substitute bands of the device '
      'count for every account until the next sync, hidden ones do not '
      '(ADR-0078, #1604)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await current
        .into(current.organizations)
        .insert(OrganizationsCompanion.insert(id: 'o1', name: 'School'));
    for (final (id, substitute, deleted) in [
      ('sub', true, false),
      ('gone', true, true),
      ('own', false, false),
    ]) {
      await current
          .into(current.bands)
          .insert(
            BandsCompanion.insert(
              id: id,
              name: id,
              organizationId: const Value('o1'),
              substitute: Value(substitute),
              deleted: Value(deleted),
            ),
          );
    }
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema52(raw);
    raw.execute('PRAGMA user_version = 52');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    expect(
      [
        for (final s in await upgraded.select(upgraded.substituteBands).get())
          (s.userId, s.bandId),
      ],
      [('', 'sub')],
    );
    await upgraded.close();
  });

  test('upgrades a schema 51 database: pending changes stay, without an '
      'account, and the next change of a person is recorded for them '
      '(ADR-0078, #1588)', () async {
    final current = AppDatabase(NativeDatabase(file));
    await markDirty(current, SyncCollection.songs, 's1', scope: 'o1');
    await markDirty(current, SyncCollection.songs, 's1', scope: 'o1');
    await markDirty(current, SyncCollection.setlists, 'set1', scope: 'b1');
    await current.close();

    final raw = sqlite3.open(file.path);
    downgradeToSchema51(raw);
    raw.execute('PRAGMA user_version = 51');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(file))..outboxUser = 'ann';
    Future<List<(String, String, int)>> outbox() async => [
      for (final e
          in await (upgraded.select(upgraded.syncOutbox)..orderBy([
                (o) => OrderingTerm.asc(o.recordId),
                (o) => OrderingTerm.asc(o.userId),
              ]))
              .get())
        (e.recordId, e.userId, e.version),
    ];
    expect(await outbox(), [('s1', '', 2), ('set1', '', 1)]);
    await markDirty(upgraded, SyncCollection.songs, 's2', scope: 'o1');
    await markDirty(upgraded, SyncCollection.songs, 's1', scope: 'o1');
    expect(await outbox(), [('s1', '', 3), ('s2', 'ann', 1), ('set1', '', 1)]);
    upgraded.outboxUser = 'bob';
    await markDirty(upgraded, SyncCollection.songs, 's2', scope: 'o1');
    expect(await outbox(), [
      ('s1', '', 3),
      ('s2', 'ann', 1),
      ('s2', 'bob', 1),
      ('set1', '', 1),
    ]);
    await upgraded.close();
  });
}
