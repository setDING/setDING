import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../util/log.dart';
import 'engine_clock.dart';

/// Audio output for the click (ADR-0026). The time is the engine's own
/// clock: a bar scheduled for a time starts exactly then, sample-accurate.
abstract class ClickOutput {
  /// Prepares the audio device and starts it; false if there is no audio
  /// (e.g. no device, or the device does not start). On web, the browser starts the audio only after a user
  /// gesture; the beat is started by a tap.
  Future<bool> ensureReady();

  /// Keeps the audio device running while nothing plays, so a start needs
  /// not wake it (#2012); off, it sleeps again when idle.
  void keepAwake(bool on);

  /// Makes [now] as exact as possible: at once while the output was kept
  /// awake ([keepAwake]); else it waits for the next step of the engine's
  /// time (at most two audio buffers), which can be a few hundredths off.
  Future<void> sync();

  /// The engine time of the sound now reaching the speakers or headphones,
  /// smoothed between audio buffers.
  Duration now();

  /// Loads one rendered bar ([wav]); the result is passed to [play].
  Future<Object> load(Uint8List wav);

  /// Plays [bar] from [at] (engine time; at once if past) on, in a loop
  /// unless [loop] is false, until [until] if given; returns a handle for [stopAt] and [setVolume].
  Object play(
    Object bar,
    Duration at, {
    required double volume,
    Duration? until,
    bool loop = true,
  });

  /// Stops [handle] at [at] (engine time); a time in the past stops it now.
  void stopAt(Object handle, Duration at);

  void setVolume(Object handle, double volume);

  /// Frees a loaded bar.
  Future<void> unload(Object bar);
}

/// [ClickOutput] on SoLoud (`flutter_soloud`, MIT; SoLoud zlib).
class SoLoudClickOutput implements ClickOutput {
  SoLoudClickOutput({SoLoud? soloud}) : _soloud = soloud ?? SoLoud.instance;

  static const _log = Log('click');

  /// More than the clicks of any bar, e.g. 24 for sixteenths in 12/8.
  static const _maxVoices = 64;

  static const _bufferSize = 2048;

  /// Frames the engine mixes at a time. On Android 512 let the click sound
  /// 30 ms sooner than 2048, without gaps on the reference tablet (#2022);
  /// not measured elsewhere, where a small one can crackle.
  @visibleForTesting
  static int bufferSizeOn(TargetPlatform platform) =>
      platform == TargetPlatform.android ? 512 : _bufferSize;

  final SoLoud _soloud;
  Future<void>? _engine;
  late final _clock = EngineClock(engine: _soloud.getPlayheadTime);
  var _loads = 0;

  @override
  Future<bool> ensureReady() async {
    try {
      await (_engine ??= _init());
      // The engine stops the device when it is idle and starts it again for
      // a voice off the UI thread, where a failure only leaves silence and a
      // standing engine clock. Starting it here reports the failure.
      await _soloud.startAudioDevice();
      // The engine may have stood since the last click: the time starts
      // again from the engine's time now (#545).
      _clock.resetIfStood();
      return true;
    } catch (e) {
      _log.warning('No audio output for the click', e);
      return false;
    }
  }

  Future<void> _init() async {
    try {
      if (!_soloud.isInitialized) {
        try {
          await _start();
        } catch (e) {
          // On a cold Android tablet the device sometimes does not reach the
          // state "started" the first time, and does right after (#2164).
          _log.warning('The audio engine did not start, trying again', e);
          await _start();
        }
      }
      // The clicks of a whole bar can be scheduled one by one (#2012); a
      // voice above the engine's default of 16 would come late.
      _soloud.setMaxActiveVoiceCount(_maxVoices);
    } catch (_) {
      _engine = null;
      rethrow;
    }
  }

  Future<void> _start() => _soloud.init(
    sampleRate: 44100,
    bufferSize: kIsWeb ? _bufferSize : bufferSizeOn(defaultTargetPlatform),
  );

  /// The engine's own idle time before it stops the device.
  static const _idle = Duration(milliseconds: 500);

  @override
  void keepAwake(bool on) {
    _soloud.setAudioDeviceIdleTimeout(on ? null : _idle);
    // Reading the clock measures it, so it is exact at the start.
    if (!on) {
      _measuring?.cancel();
      _measuring = null;
    } else {
      _measuring ??= Timer.periodic(const Duration(milliseconds: 15), (_) {
        if (_soloud.isInitialized) _clock.now();
      });
    }
  }

  Timer? _measuring;

  @override
  Future<void> sync() async {
    if (_clock.measured) return;
    final before = _soloud.getPlayheadTime();
    final watch = Stopwatch()..start();
    while (_soloud.getPlayheadTime() == before &&
        watch.elapsed < _clock.maxExtrapolation) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    _clock.now();
  }

  @override
  Duration now() => _clock.now();

  @override
  Future<Object> load(Uint8List wav) =>
      _soloud.loadMem('click-${_loads++}.wav', wav);

  @override
  Object play(
    Object bar,
    Duration at, {
    required double volume,
    Duration? until,
    bool loop = true,
  }) => _Handle(
    _soloud.playScheduled(
      bar as AudioSource,
      at,
      duration: until == null ? null : until - at,
      volume: volume,
      looping: loop,
    ),
  );

  @override
  void stopAt(Object handle, Duration at) =>
      _soloud.stopScheduled((handle as _Handle).handle, at);

  @override
  void setVolume(Object handle, double volume) =>
      _soloud.setVolume((handle as _Handle).handle, volume);

  @override
  Future<void> unload(Object bar) => _soloud.disposeSource(bar as AudioSource);
}

/// A [SoundHandle] (an extension type) as an object.
class _Handle {
  const _Handle(this.handle);

  final SoundHandle handle;
}
