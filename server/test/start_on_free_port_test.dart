import 'dart:io';

import 'package:test/test.dart';

import 'support/dist.dart';

/// `startOnFreePort` of the Docker tests (image_test.dart, upgrade_test.dart):
/// a free port can be taken before `docker compose up` maps it (#1321).
void main() {
  ProcessResult result(int code, [String stderr = '']) =>
      ProcessResult(0, code, '', stderr);

  test('starts again on another port when the port was taken', () async {
    final picks = [41001, 41002];
    final tried = <int>[];
    final port = await startOnFreePort((port) async {
      tried.add(port);
      return port == 41001
          ? result(
              1,
              'Error response from daemon: failed to set up container '
              'networking: Bind for 127.0.0.1:41001 failed: port is '
              'already allocated',
            )
          : result(0);
    }, pick: () async => picks.removeAt(0));
    expect(port, 41002);
    expect(tried, [41001, 41002]);
  });

  test('a port in use by another process counts as taken', () async {
    var n = 0;
    final port = await startOnFreePort(
      (port) async => port == 1
          ? result(1, 'listen tcp4 127.0.0.1:1: bind: address already in use')
          : result(0),
      pick: () async => ++n,
    );
    expect(port, 2);
  });

  test('without another attempt the taken port fails', () async {
    // The race of #1321 as it was: one attempt.
    await expectLater(
      startOnFreePort(
        (port) async => result(1, 'port is already allocated'),
        pick: () async => 41001,
        attempts: 1,
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('port is already allocated'),
        ),
      ),
    );
  });

  test('gives up after five taken ports', () async {
    var picks = 0;
    await expectLater(
      startOnFreePort(
        (port) async => result(1, 'port is already allocated'),
        pick: () async => 41000 + ++picks,
      ),
      throwsA(isA<StateError>()),
    );
    expect(picks, 5);
  });

  test('another failure fails at once', () async {
    var picks = 0;
    await expectLater(
      startOnFreePort(
        (port) async => result(1, 'no such image'),
        pick: () async => 41000 + ++picks,
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('no such image'),
        ),
      ),
    );
    expect(picks, 1);
  });

  test('picks a real free port by default', () async {
    final port = await startOnFreePort((port) async {
      final socket = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        port,
      );
      await socket.close();
      return result(0);
    });
    expect(port, greaterThan(0));
  });
}
