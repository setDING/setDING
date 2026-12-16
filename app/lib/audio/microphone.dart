import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../util/log.dart';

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

  static const _log = Log('microphone');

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
  Future<void> stop() async {
    if (_recorder case final recorder?) await _stop(recorder);
  }

  Future<void> _stop(AudioRecorder recorder) async {
    await recorder.stop();
    // `record` sets the audio session of the whole app to play and record
    // and leaves it there; the click (ADR-0026) would then play from the
    // speaker instead of Bluetooth in-ears. Back to what iOS gives an app
    // that, like setDING, sets nothing itself.
    await recorder.ios?.setAudioSessionCategory(
      category: IosAudioCategory.soloAmbient,
      options: const [],
    );
  }

  @override
  Future<void> dispose() async {
    final recorder = _recorder;
    _recorder = null;
    if (recorder == null) return;
    try {
      await _stop(recorder);
    } catch (e) {
      _log.warning('Cannot switch the microphone off cleanly', e);
    } finally {
      await recorder.dispose();
    }
  }
}

final microphoneProvider = Provider.autoDispose<Microphone>((ref) {
  final microphone = RecordMicrophone();
  ref.onDispose(microphone.dispose);
  return microphone;
});
