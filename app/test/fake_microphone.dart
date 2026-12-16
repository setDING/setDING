import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:setding/audio/microphone.dart';

/// A [Microphone] without a device: [play] sounds a string.
class FakeMicrophone implements Microphone {
  /// Thrown by [start] instead of listening.
  MicrophoneProblem? problem;

  var starts = 0;
  // Closed by [stop].
  // ignore: close_sinks
  StreamController<Uint8List>? _sound;

  bool get running => _sound != null;

  @override
  Future<Stream<Uint8List>> start() async {
    starts++;
    if (problem case final problem?) throw MicrophoneException(problem);
    return (_sound = StreamController<Uint8List>()).stream;
  }

  @override
  Future<void> stop() async {
    final sound = _sound;
    _sound = null;
    unawaited(sound?.close());
  }

  @override
  Future<void> dispose() => stop();

  /// The microphone is unplugged.
  void unplug() => unawaited(stop());

  /// One second of [frequency]; 0 is silence.
  void play(double frequency) {
    final data = ByteData(Microphone.sampleRate * 2);
    for (var i = 0; i < Microphone.sampleRate; i++) {
      var s = 0.0;
      if (frequency > 0) {
        for (var h = 1; h <= 4; h++) {
          final angle = 2 * math.pi * h * frequency * i / Microphone.sampleRate;
          s += math.sin(angle) / h;
        }
      }
      data.setInt16(i * 2, (s * 6000).round(), Endian.little);
    }
    _sound!.add(data.buffer.asUint8List());
  }
}
