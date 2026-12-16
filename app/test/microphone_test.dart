import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';
import 'package:setding/audio/microphone.dart';

/// The audio session of iOS, shared by the whole app.
class _FakeIos implements RecordIos {
  _FakeIos(this.calls);

  final List<String> calls;

  /// The category of an app that sets none.
  var category = IosAudioCategory.soloAmbient;
  var options = <IosAudioCategoryOptions>[];
  var fails = false;

  @override
  Future<void> setAudioSessionCategory({
    IosAudioCategory category = IosAudioCategory.playAndRecord,
    List<IosAudioCategoryOptions> options = const [],
  }) async {
    if (fails) throw StateError('refused');
    calls.add('category');
    this.category = category;
    this.options = options;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRecorder implements AudioRecorder {
  final permission = Completer<bool>();
  var started = false;
  var disposed = false;
  final calls = <String>[];

  @override
  late final _FakeIos ios = _FakeIos(calls);

  @override
  Future<bool> hasPermission({bool request = true}) => permission.future;

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) async {
    started = true;
    ios.category = IosAudioCategory.playAndRecord;
    ios.options = [IosAudioCategoryOptions.mixWithOthers];
    return const Stream.empty();
  }

  @override
  Future<String?> stop() async {
    calls.add('stop');
    return null;
  }

  @override
  Future<void> dispose() async {
    calls.add('dispose');
    disposed = true;
  }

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

  // Regression test for #1828: the click of the drummer mode plays with the
  // audio session the tuner leaves behind.
  for (final (name, leave, calls) in [
    ('in the background', (Microphone m) => m.stop(), ['stop', 'category']),
    (
      'when it is left',
      (Microphone m) => m.dispose(),
      ['stop', 'category', 'dispose'],
    ),
  ]) {
    test('gives the audio session of iOS back $name', () async {
      final recorder = _FakeRecorder();
      final microphone = RecordMicrophone(recorder: () => recorder);
      recorder.permission.complete(true);
      await microphone.start();
      expect(recorder.ios.category, IosAudioCategory.playAndRecord);
      await leave(microphone);
      expect(recorder.ios.category, IosAudioCategory.soloAmbient);
      expect(recorder.ios.options, isEmpty);
      expect(recorder.calls, calls);
    });
  }

  test('is disposed even if the audio session cannot be given back', () async {
    final recorder = _FakeRecorder();
    final microphone = RecordMicrophone(recorder: () => recorder);
    recorder.permission.complete(true);
    await microphone.start();
    recorder.ios.fails = true;
    await microphone.dispose();
    expect(recorder.disposed, isTrue);
  });
}
