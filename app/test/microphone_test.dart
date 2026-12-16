import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';
import 'package:setding/audio/microphone.dart';

class _FakeRecorder implements AudioRecorder {
  final permission = Completer<bool>();
  var started = false;
  var disposed = false;

  @override
  Future<bool> hasPermission({bool request = true}) => permission.future;

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) async {
    started = true;
    return const Stream.empty();
  }

  @override
  Future<void> dispose() async => disposed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The microphone of the tuner (ADR-0085).
void main() {
  Matcher failsWith(MicrophoneProblem problem) => throwsA(
    isA<MicrophoneException>().having((e) => e.problem, 'problem', problem),
  );

  test('starts once it is allowed', () async {
    final recorder = _FakeRecorder();
    final microphone = RecordMicrophone(recorder: () => recorder);
    recorder.permission.complete(true);
    await microphone.start();
    expect(recorder.started, isTrue);
    await microphone.dispose();
    expect(recorder.disposed, isTrue);
  });

  test('does not start when it is refused', () async {
    final recorder = _FakeRecorder();
    final microphone = RecordMicrophone(recorder: () => recorder);
    recorder.permission.complete(false);
    await expectLater(microphone.start(), failsWith(MicrophoneProblem.denied));
    expect(recorder.started, isFalse);
  });

  test('stays off when the tuner is left while the device still asks for '
      'the permission', () async {
    final recorder = _FakeRecorder();
    final microphone = RecordMicrophone(recorder: () => recorder);
    final start = expectLater(
      microphone.start(),
      failsWith(MicrophoneProblem.unavailable),
    );
    await microphone.dispose();
    recorder.permission.complete(true);
    await start;
    expect(recorder.started, isFalse);
  });
}
