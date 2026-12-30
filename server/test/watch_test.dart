// The owner's watch host (tool/server/watch/, #2037, #2038): it fetches the
// backup of the night from the server, keeps it encrypted, and mails when
// something is wrong. ssh is a stub that runs
// the real setding-remote. Needs sqlite3, zip, unzip and gpg.
import 'dart:io';

import 'package:setding_server/pocketbase_harness.dart';
import 'package:test/test.dart';

final _tools = Directory(
  '${Directory.current.parent.path}/tool/server',
).absolute.path;

void main() {
  late Directory root;
  late String data;
  late String copies;

  Future<ProcessResult> run(
    String program,
    List<String> args, {
    Map<String, String>? env,
  }) => Process.run(program, args, environment: env);

  Future<String> ok(String program, List<String> args) async {
    final r = await run(program, args);
    expect(r.exitCode, 0, reason: '$program $args\n${r.stdout}${r.stderr}');
    return r.stdout as String;
  }

  Future<void> backup(String name, {Duration age = Duration.zero}) async {
    final r = await run(
      '$_tools/backup-now.sh',
      [name],
      env: {'PB_DATA': data, 'OWNER': 'nobody-setding-test'},
    );
    expect(r.exitCode, 0, reason: '${r.stderr}');
    File(
      '$data/backups/$name.zip',
    ).setLastModifiedSync(DateTime.now().subtract(age));
  }

  setUp(() async {
    root = Directory.systemTemp.createTempSync('setding-watch');
    data = '${root.path}/pb_data';
    copies = '${root.path}/copies';
    Directory(data).createSync();
    await ok('sqlite3', [
      '$data/data.db',
      "CREATE TABLE songs (title TEXT); INSERT INTO songs VALUES ('Intro');",
    ]);
    File(
      '${root.path}/setding.env',
    ).writeAsStringSync('SETDING_SETTINGS_KEY=secret-key\n');
    File('${root.path}/ssh').writeAsStringSync(
      '#!/bin/sh\n'
      'PB_DATA="$data" ENV_FILE="${root.path}/setding.env" '
      'exec "$_tools/setding-remote.sh" "\$2"\n',
    );
    await ok('chmod', ['+x', '${root.path}/ssh']);
    // The owner's key pair; only the public key is on the watch host.
    final home = Directory('${root.path}/gnupg')..createSync();
    await ok('chmod', ['700', home.path]);
    await ok('gpg', [
      ...['--homedir', home.path, '--batch', '--quiet', '--passphrase', ''],
      ...['--quick-generate-key', 'owner@setding.test', 'default', 'default'],
    ]);
    File('${root.path}/recipient.asc').writeAsStringSync(
      await ok('gpg', ['--homedir', home.path, '--armor', '--export']),
    );
    File('${root.path}/config').writeAsStringSync(
      'SOURCE=debian@example.test\nBACKUP_DIR="$copies"\n'
      'RECIPIENT="${root.path}/recipient.asc"\nSSH="${root.path}/ssh"\n',
    );
  });
  tearDown(() async {
    await run('gpgconf', [
      ...['--homedir', '${root.path}/gnupg', '--kill', 'gpg-agent'],
    ]);
    root.deleteSync(recursive: true);
  });

  Future<ProcessResult> watch(String command) => run(
    '$_tools/watch/setding-watch.sh',
    [command],
    env: {'CONFIG': '${root.path}/config'},
  );

  List<String> stored() => [
    if (Directory(copies).existsSync())
      for (final e in Directory(copies).listSync()) e.path.split('/').last,
  ]..sort();

  test('the newest backup and the settings file are stored encrypted and can '
      'be restored', () async {
    await backup('older', age: const Duration(hours: 5));
    await backup('newest');
    final r = await watch('fetch');
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(stored().single, endsWith('-newest.tar.gpg'));
    final copy = File('$copies/${stored().single}');
    expect(copy.statSync().modeString(), 'rw-------');

    // As docs/operations/server.md restores it.
    final out = Directory('${root.path}/out')..createSync();
    await ok('gpg', [
      ...['--homedir', '${root.path}/gnupg', '--batch', '--quiet'],
      ...['--output', '${out.path}/copy.tar', '--decrypt', copy.path],
    ]);
    await ok('tar', ['-xf', '${out.path}/copy.tar', '-C', out.path]);
    expect(
      File('${out.path}/setding.env').readAsStringSync(),
      contains('secret-key'),
    );
    await ok('unzip', ['-q', '${out.path}/newest.zip', '-d', out.path]);
    expect(
      await ok('sqlite3', ['${out.path}/data.db', 'SELECT title FROM songs']),
      'Intro\n',
    );
  });

  test('copies older than the retention go, the newest one stays', () async {
    await backup('now');
    Directory(copies).createSync();
    for (final (name, days) in [('old', 15), ('recent', 13)]) {
      File('$copies/$name.tar.gpg')
        ..createSync()
        ..setLastModifiedSync(DateTime.now().subtract(Duration(days: days)));
    }
    expect((await watch('fetch')).exitCode, 0);
    expect(stored(), hasLength(2));
    expect(stored(), contains('recent.tar.gpg'));
  });

  test('a damaged, an old and a missing backup are reported', () async {
    var r = await watch('fetch');
    expect(r.exitCode, isNot(0));
    expect(r.stderr, contains('no backup'));

    await backup('b', age: const Duration(hours: 30));
    r = await watch('fetch');
    expect(r.exitCode, isNot(0));
    expect(r.stderr, contains('30 hours old'));
    // Still worth keeping.
    expect(stored(), hasLength(1));

    File('$data/backups/broken.zip').writeAsStringSync('no zip');
    r = await watch('fetch');
    expect(r.exitCode, isNot(0));
    expect(r.stderr, contains('damaged'));
    expect(stored(), hasLength(1));
  });

  test('the key of the watch host can ask for nothing else', () async {
    await backup('b');
    for (final request in ['', 'sh', 'backup; id', '../../etc/passwd']) {
      final r = await run(
        '$_tools/setding-remote.sh',
        [],
        env: {'PB_DATA': data, 'SSH_ORIGINAL_COMMAND': request},
      );
      expect(r.exitCode, isNot(0), reason: request);
      expect(r.stdout, isEmpty);
    }
  });

  test('a link among the backups is not followed', () async {
    Directory('$data/backups').createSync();
    Link('$data/backups/link.zip').createSync('/etc/passwd');
    expect((await watch('fetch')).stderr, contains('no backup'));
  });

  group('check', () {
    late HttpServer health;
    late int status;

    setUp(() async {
      status = 200;
      health = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      health.listen((r) {
        r.response.statusCode = status;
        r.response.close();
      });
      addTearDown(() => health.close(force: true));
      File('${root.path}/sendmail').writeAsStringSync(
        '#!/bin/sh\n[ ! -e "${root.path}/no-mail" ] || exit 1\n'
        'cat >>"${root.path}/mails"\n',
      );
      await ok('chmod', ['+x', '${root.path}/sendmail']);
      File('${root.path}/config').writeAsStringSync(
        'URL=http://127.0.0.1:${health.port}/api/health\n'
        'MAIL_TO=owner@setding.test\nSENDMAIL="${root.path}/sendmail"\n'
        'STATE="${root.path}/state"\nTRIES=2\nPAUSE=0\nDISK_MAX=100\n',
        mode: FileMode.append,
      );
      await backup('nightly');
      expect((await watch('fetch')).exitCode, 0);
    });

    /// The subjects of the mails sent since the last call.
    Future<List<String>> check({int exitCode = 0}) async {
      final r = await watch('check');
      expect(r.exitCode, exitCode, reason: '${r.stdout}${r.stderr}');
      final mails = File('${root.path}/mails');
      if (!mails.existsSync()) return [];
      final lines = mails.readAsLinesSync();
      mails.deleteSync();
      expect(lines, contains('To: owner@setding.test'));
      return [
        for (final l in lines)
          if (l.startsWith('Subject: ')) l.substring(9),
      ];
    }

    test('says nothing while all is fine', () async {
      expect(await check(), isEmpty);
    });

    test('mails once when the server is down, again after a day, and when '
        'it is back', () async {
      status = 503;
      expect(await check(), ['setDING: problem (server)']);
      expect(await check(), isEmpty);
      File(
        '${root.path}/state',
      ).setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 25)));
      expect(await check(), ['setDING: problem (server)']);
      status = 200;
      expect(await check(), ['setDING: all fine again']);
      expect(await check(), isEmpty);
    });

    test('a mail that could not be sent is sent at the next check', () async {
      status = 503;
      final broken = File('${root.path}/no-mail')..createSync();
      expect(await check(exitCode: 1), isEmpty);
      broken.deleteSync();
      expect(await check(), ['setDING: problem (server)']);
    });

    test('mails about the disk, an old backup, an old copy and a failed '
        'purge', () async {
      File(
        '${root.path}/config',
      ).writeAsStringSync('DISK_MAX=-1\n', mode: FileMode.append);
      final old = DateTime.now().subtract(const Duration(hours: 40));
      File('$data/backups/nightly.zip').setLastModifiedSync(old);
      File('$copies/${stored().single}').setLastModifiedSync(old);
      await ok('sqlite3', [
        '$data/auxiliary.db',
        'CREATE TABLE _logs (message TEXT, created TEXT); '
            "INSERT INTO _logs VALUES ('Trash not purged completely', "
            "strftime('%Y-%m-%d %H:%M:%fZ', 'now', '-7 hours'));",
      ]);
      expect(await check(), ['setDING: problem (backup copy disk purge)']);
    });

    test('mails when the server cannot be reached over SSH', () async {
      File('${root.path}/ssh').writeAsStringSync('#!/bin/sh\nexit 255\n');
      expect(await check(), ['setDING: problem (status)']);
    });
  });

  test('the log entry of a failed purge is where the status looks for '
      'it', () async {
    final pb = await PocketBase.start();
    addTearDown(pb.stop);
    // The columns the query of setding-remote uses, in PocketBase's own log.
    await ok('sqlite3', [
      '${pb.dataDir}/auxiliary.db',
      'SELECT message, created FROM _logs LIMIT 1',
    ]);
    expect(
      File('pb_hooks/trash.pb.js').readAsStringSync(),
      contains('"Trash not purged completely"'),
    );
  });

  test('the server deletes the backups before updates but the newest '
      'three (#2038)', () async {
    final pb = await PocketBase.start();
    addTearDown(pb.stop);
    final dir = Directory('${pb.dataDir}/backups')..createSync();
    for (final (name, days) in [
      ('pre-update-0_1_0', 1),
      ('pre-update-0_2_0', 2),
      ('pre-update-0_3_0', 15),
      ('pre-update-0_4_0', 3),
      ('pre-update-0_5_0', 4),
      ('manual-1', 40),
    ]) {
      File('${dir.path}/$name.zip')
        ..createSync()
        ..setLastModifiedSync(DateTime.now().subtract(Duration(days: days)));
    }
    (await pb.superuser.send(
      'POST',
      '/api/crons/setding_prune_backups',
    )).expectStatus(204);
    List<String> left() => [
      for (final f in dir.listSync()) f.path.split('/').last,
    ];
    for (var i = 0; i < 50 && left().length > 4; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(
      left(),
      unorderedEquals([
        'pre-update-0_1_0.zip',
        'pre-update-0_2_0.zip',
        'pre-update-0_4_0.zip',
        'manual-1.zip',
      ]),
    );
  });
}
