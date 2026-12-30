// The upgrades of the local database (ADR-0084) from the databases of the
// released versions, instead of from today's schema turned back (#2047).
//
// test/schemas/v<N>.sql is the schema a build with schema version N creates:
// the released ones were written by the code of their release. The snapshot of
// the current version is written by `make schema-snapshot`; a released one
// never changes.
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/attachment_storage_memory.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_repository.dart';
import 'package:sqlite3/sqlite3.dart';

final _folder = Directory('test/schemas');

Map<int, File> _snapshots() => {
  for (final f in _folder.listSync().whereType<File>())
    if (RegExp(r'v(\d+)\.sql$').firstMatch(f.path) case final m?)
      int.parse(m[1]!): f,
};

/// The statements that create the schema of [db], tables first.
String _dump(Database db) => [
  for (final r in db.select(
    "SELECT sql FROM sqlite_master WHERE sql IS NOT NULL "
    "AND name NOT LIKE 'sqlite_%' "
    // The tables SQLite keeps for the full-text index itself.
    "AND name NOT IN ('songs_fts_data', 'songs_fts_idx', "
    "'songs_fts_docsize', 'songs_fts_config') "
    "ORDER BY CASE type WHEN 'table' THEN 0 WHEN 'index' THEN 1 ELSE 2 END, "
    "name",
  ))
    '${r['sql']};\n',
].join();

/// What the app relies on in the schema of [db]. Not the SQL of the tables:
/// a column added by an upgrade is the last one, a new database has it
/// elsewhere.
Map<String, Object> _structure(Database db) => {
  for (final r in db.select(
    "SELECT name FROM sqlite_master WHERE type = 'table' "
    "AND name NOT LIKE 'sqlite_%'",
  ))
    'table ${r['name']}': {
      for (final c in db.select('PRAGMA table_info("${r['name']}")'))
        '${c['name']} ${c['type']} notnull=${c['notnull']} '
            'default=${c['dflt_value']} pk=${c['pk']}',
      for (final k in db.select('PRAGMA foreign_key_list("${r['name']}")'))
        '${k['from']} -> ${k['table']}.${k['to']} ${k['on_delete']}',
    },
  for (final r in db.select(
    "SELECT type, name, sql FROM sqlite_master "
    "WHERE type IN ('index', 'trigger') AND sql IS NOT NULL",
  ))
    // Drift changed the spaces it writes into a trigger.
    '${r['type']} ${r['name']}': (r['sql'] as String).replaceAll(
      RegExp(r'\s*;\s*'),
      '; ',
    ),
};

/// Inserts [values] into [table], as far as the schema has the columns.
void _insert(Database db, String table, Map<String, Object?> values) {
  final known = {
    for (final c in db.select('PRAGMA table_info("$table")')) c['name'],
  };
  final row = {
    for (final MapEntry(:key, :value) in values.entries)
      if (known.contains(key)) key: value,
  };
  db.execute(
    'INSERT INTO $table (${row.keys.join(', ')}) '
    'VALUES (${List.filled(row.length, '?').join(', ')})',
    row.values.toList(),
  );
}

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = Directory.systemTemp.createTempSync('setding_schema');
    file = File('${dir.path}/db.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Creates a database with the current code and returns it, closed by drift.
  Future<Database> fresh() async {
    final path = '${dir.path}/fresh.sqlite';
    final db = AppDatabase(NativeDatabase(File(path)));
    await db.customSelect('SELECT 1').get();
    await db.close();
    return sqlite3.open(path);
  }

  test('the snapshot of the current schema is up to date', () async {
    const version = AppDatabase.currentSchemaVersion;
    final db = await fresh();
    final sql = _dump(db);
    db.close();
    final snapshot = File('${_folder.path}/v$version.sql');
    if (Platform.environment['WRITE_SCHEMA'] == '1') {
      snapshot.writeAsStringSync(sql);
    }
    expect(
      snapshot.existsSync() ? snapshot.readAsStringSync() : null,
      sql,
      reason:
          'The schema changed. A schema that devices have already needs a new '
          'schema version with an upgrade (ADR-0084); then run '
          '`make schema-snapshot` and commit test/schemas/v$version.sql.',
    );
  });

  final versions = _snapshots().keys.toList()..sort();
  for (final version in versions) {
    test('a database of schema $version is upgraded with its data', () async {
      final raw = sqlite3.open(file.path)
        ..execute(_snapshots()[version]!.readAsStringSync());
      const now = 1700000000;
      _insert(raw, 'organizations', {'id': 'o1', 'name': 'School'});
      for (final (id, org) in [(localBandId, null), ('b1', 'o1')]) {
        _insert(raw, 'bands', {
          'id': id,
          'name': 'Band $id',
          'organization_id': org,
        });
      }
      _insert(raw, 'songs', {
        'id': 's1',
        'library_id': 'o1',
        'chordpro_source':
            '{title: Kept}\n{artist: Ann}\n{key: G}\n[G]La [D]la',
        'title': 'Kept',
        'artist': 'Ann',
        'song_key': 'G',
        'revision': 7,
        'updated_at': now,
      });
      _insert(raw, 'attachments', {
        'id': 'a1',
        'song_id': 's1',
        'name': 'Score',
        'file_name': 'a1.pdf',
        'size_bytes': 12,
        'revision': 8,
        'updated_at': now,
      });
      _insert(raw, 'personal_overlays', {
        'owner_id': 'ann',
        'song_id': 's1',
        'transpose': 2,
        'notes': 'Loud',
        'revision': 9,
      });
      _insert(raw, 'setlists', {
        'id': 'set1',
        'band_id': 'b1',
        'name': 'Gig',
        'gig_date': now,
        'venue': 'Bern',
        'revision': 10,
        'updated_at': now,
      });
      _insert(raw, 'set_items', {
        'id': 'i1',
        'set_id': 'set1',
        'song_id': 's1',
        'position': 0,
        'type': 'song',
        'transpose': -1,
      });
      _insert(raw, 'sync_outbox', {
        'collection': 'songs',
        'record_id': 's1',
        'version': 3,
      });
      _insert(raw, 'sync_cursors', {
        'scope': 'o1',
        'collection': 'songs',
        'revision': 7,
      });
      raw
        ..execute('PRAGMA user_version = $version')
        ..close();

      final db = AppDatabase(NativeDatabase(file))
        ..afterUpgrade = (db) =>
            SongRepository(db, MemoryAttachmentStorage()).refreshAllMetadata();
      final songs = SongRepository(
        db,
        MemoryAttachmentStorage(),
        libraryId: 'o1',
        userId: 'ann',
      );
      final song = (await songs.getSong('s1'))!;
      expect((song.title, song.artist, song.revision), ('Kept', 'Ann', 7));
      expect(song.chordproSource, contains('[G]La'));
      expect((await songs.getAttachments('s1')).single.name, 'Score');
      final overlay = await songs.getOverlay('s1');
      expect((overlay.transpose, overlay.notes), (2, 'Loud'));
      final set = await db.select(db.setlists).getSingle();
      expect((set.name, set.venue, set.revision), ('Gig', 'Bern', 10));
      final item = await db.select(db.setItems).getSingle();
      expect((item.songId, item.transpose), ('s1', -1));
      final change = await db.select(db.syncOutbox).getSingle();
      expect((change.recordId, change.version), ('s1', 3));
      await db.close();

      final upgraded = sqlite3.open(file.path);
      final created = await fresh();
      expect(_structure(upgraded), _structure(created));
      expect(upgraded.select('PRAGMA foreign_key_check'), isEmpty);
      expect(
        upgraded.select('PRAGMA user_version').single.values.single,
        AppDatabase.currentSchemaVersion,
      );
      upgraded.close();
      created.close();
    });
  }

  // An older app must not mark the database of a newer one as its own (#2047).
  test('a database of a newer version is refused and stays as it is', () async {
    const newer = AppDatabase.currentSchemaVersion + 1;
    (await fresh()).close();
    file = File('${dir.path}/fresh.sqlite');
    sqlite3.open(file.path)
      ..execute('ALTER TABLE songs ADD COLUMN of_the_future TEXT')
      ..execute('PRAGMA user_version = $newer')
      ..close();

    final db = AppDatabase(NativeDatabase(file));
    Object? error;
    try {
      await db.customSelect('SELECT 1').get();
    } catch (e) {
      error = e;
    }
    await db.close();
    final raw = sqlite3.open(file.path);
    expect(raw.select('PRAGMA user_version').single.values.single, newer);
    raw.close();
    expect(error, isA<NewerDatabaseException>());
  });
}
