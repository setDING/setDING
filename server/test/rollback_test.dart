// The way back after an update of the owner's server that does not answer
// (tool/server/rollback.sh, #2039). Needs sqlite3, zip and unzip, as the
// servers have.
import 'dart:io';

import 'package:test/test.dart';

final _tools = Directory(
  '${Directory.current.parent.path}/tool/server',
).absolute.path;

void main() {
  late Directory root;
  late String data;
  late String backup;

  Future<String> sql(String statement, {String? db}) async {
    final r = await Process.run('sqlite3', [db ?? '$data/data.db', statement]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    return (r.stdout as String).trim();
  }

  void script(String path, String body) {
    File(path)
      ..createSync(recursive: true)
      ..writeAsStringSync('#!/bin/sh\n$body\n');
    Process.runSync('chmod', ['+x', path]);
  }

  setUp(() async {
    root = Directory.systemTemp.createTempSync('setding-rollback');
    data = '${root.path}/pb_data';
    Directory('$data/storage/a').createSync(recursive: true);
    File('$data/storage/a/score.pdf').writeAsStringSync('before');
    await sql(
      'CREATE TABLE _migrations (file TEXT); '
      "INSERT INTO _migrations VALUES ('1_init.js'); "
      "CREATE TABLE songs (title TEXT); INSERT INTO songs VALUES ('Before');",
    );
    for (final v in ['1.0.0', '1.1.0']) {
      script('${root.path}/setding-server-$v/pocketbase', '');
    }
    // The state install.sh leaves: a backup, and the new version linked.
    final r = await Process.run(
      '$_tools/backup-now.sh',
      ['pre-update-1.0.0'],
      environment: {'PB_DATA': data, 'OWNER': 'nobody-setding-test'},
    );
    expect(r.exitCode, 0, reason: '${r.stderr}');
    backup = '$data/backups/pre-update-1_0_0.zip';
    Link(
      '${root.path}/current',
    ).createSync('${root.path}/setding-server-1.1.0');
    // Only the previous version answers.
    script(
      '${root.path}/setding',
      'case "\$(readlink "${root.path}/current")" in '
          '*1.0.0) [ ! -e "${root.path}/broken" ] ;; *) exit 1 ;; esac',
    );
    script(
      '${root.path}/systemctl',
      'echo "\$@" >>"${root.path}/systemctl.log"',
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<ProcessResult> rollback({String? unit}) => Process.run(
    '$_tools/rollback.sh',
    ['${root.path}/setding-server-1.0.0', backup, ?unit],
    environment: {
      'OPT': root.path,
      'PB_DATA': data,
      'OWNER': 'nobody-setding-test',
      'SYSTEMCTL': '${root.path}/systemctl',
      'SETDING': '${root.path}/setding',
      'UNIT': '${root.path}/setding.service',
      'WAIT': '1',
    },
  );

  String current() => Link('${root.path}/current').targetSync().split('-').last;
  List<String> systemctl() =>
      File('${root.path}/systemctl.log').readAsLinesSync();

  test('migrated data is restored from the backup', () async {
    await sql(
      "INSERT INTO _migrations VALUES ('2_new.js'); "
      "ALTER TABLE songs RENAME TO tunes;",
    );
    File('$data/storage/a/score.pdf').writeAsStringSync('after');
    final r = await rollback();
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(current(), '1.0.0');
    expect(await sql('SELECT title FROM songs'), 'Before');
    expect(File('$data/storage/a/score.pdf').readAsStringSync(), 'before');
    expect(File(backup).existsSync(), isTrue);
    expect(
      Directory(data).listSync().map((e) => e.path.split('/').last),
      unorderedEquals(['backups', 'data.db', 'storage']),
    );
    // Stopped while the data is replaced.
    expect(systemctl(), ['stop setding.service', 'restart setding.service']);
  });

  test('data that was not migrated keeps what was written since', () async {
    await sql("INSERT INTO songs VALUES ('Since');");
    final r = await rollback();
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(current(), '1.0.0');
    expect(await sql('SELECT count(*) FROM songs'), '2');
  });

  test('the previous unit file is put back', () async {
    File('${root.path}/setding.service').writeAsStringSync('new');
    final unit = File('${root.path}/previous.service')
      ..writeAsStringSync('old');
    expect((await rollback(unit: unit.path)).exitCode, 0);
    expect(File('${root.path}/setding.service').readAsStringSync(), 'old');
    expect(systemctl(), contains('daemon-reload'));
  });

  test('a damaged backup changes nothing and is reported', () async {
    await sql("INSERT INTO _migrations VALUES ('2_new.js');");
    File(backup).writeAsStringSync('no zip');
    final r = await rollback();
    expect(r.exitCode, isNot(0));
    expect(r.stderr, contains('the data was not changed'));
    expect(await sql('SELECT count(*) FROM _migrations'), '2');
    expect(current(), '1.1.0');
  });

  test('a previous version that does not answer either is reported, and the '
      'replaced data is kept', () async {
    await sql("INSERT INTO _migrations VALUES ('2_new.js');");
    File('${root.path}/broken').createSync();
    final r = await rollback();
    expect(r.exitCode, isNot(0));
    expect(r.stderr, contains('does not answer either'));
    expect(
      await sql(
        'SELECT count(*) FROM _migrations',
        db: '$data/.replaced/data.db',
      ),
      '2',
    );
  });
}
