// Signing in as a superuser is protected by the proxy (ADR-0014, ADR-0063):
// it must have one address only, and the Caddyfile of the self-hosting docs
// must cover it.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:setding_server/pocketbase_harness.dart';
import 'package:test/test.dart';

const _credentials = {
  'identity': PocketBase.superuserEmail,
  'password': PocketBase.superuserPassword,
};

void main() {
  test('superusers sign in at one address only', () async {
    final pb = await PocketBase.start();
    addTearDown(pb.stop);
    final collection = await pb.superuser.send(
      'GET',
      '/api/collections/_superusers',
    );
    collection.expectStatus(200);
    final id = collection.json['id'] as String;

    Future<int> signIn(String name, [String action = 'auth-with-password']) =>
        pb.guest
            .send(
              'POST',
              '/api/collections/$name/$action',
              body: {..._credentials, 'email': PocketBase.superuserEmail},
            )
            .then((r) => r.status);

    expect(await signIn('_superusers'), 200);
    for (final name in [id, '_SUPERUSERS']) {
      for (final action in [
        'auth-with-password',
        'request-otp',
        'request-password-reset',
      ]) {
        expect(await signIn(name, action), 404, reason: '$name $action');
      }
    }
    // With curl, as Dart writes an escaped letter plainly.
    for (final (name, status) in [
      ('_superusers', '200'),
      ('%5Fsuperusers', '404'),
      ('_superuser%73', '404'),
    ]) {
      final r = await Process.run('curl', [
        ...['-s', '-o', '/dev/null', '-w', '%{http_code}'],
        ...['-H', 'content-type: application/json'],
        ...['-d', jsonEncode(_credentials)],
        '${pb.baseUrl.origin}/api/collections/$name/auth-with-password',
      ]);
      expect(r.stdout, status, reason: name);
    }
    // The admin UI may read the records by the ID, with a token.
    (await pb.superuser.send(
      'GET',
      '/api/collections/$id/records',
    )).expectStatus(200);
    // Other collections are not affected.
    expect(await signIn('users'), 400);
    expect(await signIn('unknown'), 404);
  });

  test('the Caddyfile of the self-hosting docs keeps the superuser paths '
      'inside the network', () async {
    final root = Directory.current.parent.path;
    final example = await Process.run('$root/tool/server-dist/doc-example.py', [
      'reverse-proxy',
      'Caddyfile',
    ]);
    expect(example.exitCode, 0, reason: '${example.stderr}');
    final fetch = await Process.run('$root/tool/fetch-tool.sh', ['caddy']);
    expect(fetch.exitCode, 0, reason: '${fetch.stderr}');

    final backend = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => backend.close(force: true));
    backend.listen((r) => r.response.close());
    final dir = await Directory.systemTemp.createTemp('setding-proxy-');
    addTearDown(() => dir.delete(recursive: true));

    // The test's requests come from this machine: count them as from outside.
    final config = (example.stdout as String)
        .replaceFirst('setding.example.org {', 'http://127.0.0.1:PORT {')
        .replaceFirst('private_ranges', '192.0.2.0/24')
        .replaceFirst('127.0.0.1:8090', '127.0.0.1:${backend.port}');
    expect(config, contains('192.0.2.0/24'));
    final client = HttpClient();
    addTearDown(() => client.close(force: true));

    // Another test may take the free port before Caddy binds it.
    late int port;
    for (var attempt = 1; ; attempt++) {
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      port = socket.port;
      await socket.close();
      final file = File('${dir.path}/Caddyfile')
        ..writeAsStringSync(
          '{\n\tadmin off\n}\n${config.replaceFirst('PORT', '$port')}',
        );
      final caddy = await Process.start(
        (fetch.stdout as String).trim(),
        ['run', '--adapter', 'caddyfile', '--config', file.path],
        environment: {'XDG_DATA_HOME': dir.path, 'XDG_CONFIG_HOME': dir.path},
      );
      final up = Completer<bool>();
      final log = StringBuffer();
      void read(String s) {
        log.write(s);
        if (!up.isCompleted &&
            '$log'.contains('serving initial configuration')) {
          up.complete(true);
        }
      }

      caddy.stdout.transform(utf8.decoder).listen(read);
      caddy.stderr.transform(utf8.decoder).listen(read);
      unawaited(
        caddy.exitCode.then((_) {
          if (!up.isCompleted) up.complete(false);
        }),
      );
      if (await up.future.timeout(const Duration(seconds: 20))) {
        addTearDown(() async {
          caddy.kill();
          await caddy.exitCode;
        });
        break;
      }
      if (attempt == 5) fail('Caddy did not start:\n$log');
    }

    Future<int> status(String path) async {
      final request = await client.openUrl(
        'GET',
        Uri.parse('http://127.0.0.1:$port$path'),
      );
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode;
    }

    for (final path in [
      '/_/',
      '/api/collections/_superusers/auth-with-password',
      '/api/collections/_superusers/request-otp',
      '/api/backups',
      '/api/backups/x.zip',
      '/api/settings',
      '/api/logs',
      '/api/crons',
    ]) {
      expect(await status(path), 403, reason: path);
    }
    for (final path in [
      '/',
      '/api/health',
      '/api/setding/config',
      '/api/collections/users/auth-with-password',
      '/api/collections/songs/records',
      '/api/files/token',
    ]) {
      expect(await status(path), 200, reason: path);
    }
  });
}
