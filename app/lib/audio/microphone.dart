import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

/// Why the tuner hears nothing.
enum MicrophoneProblem {
  /// The user or the system does not allow the microphone.
  denied,

  /// There is none, or it does not start.
  unavailable,
}

class MicrophoneException implements Exception {
  const MicrophoneException(this.problem, [this.cause]);

  final MicrophoneProblem problem;
  final Object? cause;

  @override
  String toString() => 'MicrophoneException(${problem.name}, $cause)';
}

/// The sound of the microphone for the tuner (ADR-0085). It is only passed
/// on in memory: never stored, logged or sent.
abstract interface class Microphone {
  static const sampleRate = 44100;

  /// Asks for the permission if needed and starts listening: 16-bit
  /// little-endian PCM, mono, at [sampleRate]. Throws a
  /// [MicrophoneException].
  Future<Stream<Uint8List>> start();

  /// Switches the microphone off.
  Future<void> stop();

  Future<void> dispose();
}

/// [Microphone] of the `record` package (BSD-3-Clause).
class RecordMicrophone implements Microphone {
  RecordMicrophone({AudioRecorder Function() recorder = AudioRecorder.new})
    : _create = recorder;

  final AudioRecorder Function() _create;
  AudioRecorder? _recorder;

  @override
  Future<Stream<Uint8List>> start() async {
    final recorder = _recorder ??= _create();
    try {
      if (!await recorder.hasPermission()) {
        throw const MicrophoneException(MicrophoneProblem.denied);
      }
      // Disposed while the device was asking: must not listen any more.
      if (_recorder != recorder) {
        throw const MicrophoneException(MicrophoneProblem.unavailable);
      }
      // Gain, echo and noise processing stay off (the defaults): they are
      // made for speech and distort a fading string.
      return await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: Microphone.sampleRate,
          numChannels: 1,
          androidConfig: AndroidRecordConfig(
            audioSource: AndroidAudioSource.unprocessed,
            // The microphone of the device, not the one of a headset.
            manageBluetooth: false,
          ),
          iosConfig: IosRecordConfig(
            categoryOptions: [
              IosAudioCategoryOption.mixWithOthers,
              IosAudioCategoryOption.defaultToSpeaker,
            ],
          ),
        ),
      );
    } on MicrophoneException {
      rethrow;
    } catch (e) {
      throw MicrophoneException(MicrophoneProblem.unavailable, e);
    }
  }

  @override
  Future<void> stop() async => _recorder?.stop();

  @override
  Future<void> dispose() async {
    await _recorder?.dispose();
    _recorder = null;
  }
}

final microphoneProvider = Provider.autoDispose<Microphone>((ref) {
  final microphone = RecordMicrophone();
  ref.onDispose(microphone.dispose);
  return microphone;
});
