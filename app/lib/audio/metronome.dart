import 'dart:async';
import 'dart:math' as math;

import 'package:chordpro/chordpro.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings.dart';
import '../util/log.dart';
import 'beat_timeline.dart';
import 'click_output.dart';
import 'click_sound.dart';

export 'beat_timeline.dart' show BeatPosition;

/// How the click sounds (ADR-0026), from the settings.
@immutable
class ClickConfig {
  const ClickConfig({
    this.enabled = false,
    this.volume = 0.8,
    this.sound = ClickSound.click,
    this.pitch = 0,
    this.accent = true,
    this.subdivision = Subdivision.standard,
    this.latency = Duration.zero,
  });

  factory ClickConfig.of(AppSettings s) => ClickConfig(
    enabled: s.playClick,
    volume: s.clickVolume,
    sound: s.clickSound,
    pitch: s.clickPitch,
    accent: s.clickAccent,
    subdivision: s.clickSubdivision,
    latency: Duration(milliseconds: s.audioLatencyMs),
  );

  final bool enabled;

  /// 0 to [AppSettings.maxClickVolume]: up to 1 the volume of the audio
  /// engine, above it the [gain] of the rendered bar (#1789).
  final double volume;

  /// Gain of the rendered bar: 1 up to a volume of 100 %, the volume above.
  double get gain => math.max(1, volume);

  /// Volume of the audio engine: the volume up to 100 %, else 1.
  double get playVolume => math.min(1, volume);
  final ClickSound sound;

  /// Semitones the sound is shifted by (#2185).
  final int pitch;
  final bool accent;
  final Subdivision subdivision;

  /// The same with the given values instead: a song's personal
  /// subdivisions (#698) and accent on the 1 (#1666), a new volume.
  ClickConfig copyWith({
    double? volume,
    bool? accent,
    Subdivision? subdivision,
  }) => ClickConfig(
    enabled: enabled,
    volume: volume ?? this.volume,
    sound: sound,
    pitch: pitch,
    accent: accent ?? this.accent,
    subdivision: subdivision ?? this.subdivision,
    latency: latency,
  );

  /// Delay of the audio output; the display is shifted by it.
  final Duration latency;
}

/// What the sounds of a bar depend on.
typedef _SoundKey = ({
  Meter meter,
  int bpm,
  ClickSound sound,
  int pitch,
  bool accent,
  Subdivision subdivision,
  double gain,
});

/// The loaded sounds of a bar: the whole [bar] for the loop and its
/// [clicks] one by one.
class _Sounds {
  _Sounds({
    required this.key,
    required this.hits,
    required this.bar,
    required this.clicks,
  });

  final _SoundKey key;
  final List<ClickHit> hits;

  /// Replaced by a tempo change.
  Object bar;
  final Map<ClickLevel, Object> clicks;
}

/// Beat and click of live mode (ADR-0026). The audio engine is the clock
/// while the click plays: one bar is rendered and looped by the engine, and
/// the display reads the engine's time. Without a click (or without audio)
/// a monotonic clock takes its place. Either way, positions are computed
/// from the start, so the beat never drifts and a slow frame only delays
/// the drawing.
class Metronome {
  Metronome({
    ClickOutput? output,
    Duration Function()? wallClock,
    this.readyTimeout = const Duration(seconds: 3),
  }) : _output = output, // ignore: prefer_initializing_formals
       _wallClock = wallClock ?? _defaultWallClock();

  static const _log = Log('metronome');

  /// Time between an automatic start and the first beat, so the first click
  /// is never scheduled in the past. A start by hand has no lead (#2012).
  static const lead = Duration(milliseconds: 120);

  static const minBpm = 20;
  static const maxBpm = 400;

  /// How long the start waits for the audio output. Some devices never
  /// answer (the audio engine hangs while it opens the device); the beat
  /// then runs without the click instead of not at all.
  final Duration readyTimeout;

  static Duration Function() _defaultWallClock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  final ClickOutput? _output;
  final Duration Function() _wallClock;

  /// Whether a beat runs (also during the count-in).
  final running = ValueNotifier<bool>(false);

  /// The current tempo while running (changed on stage), else null.
  final tempo = ValueNotifier<int?>(null);

  /// Whether the click was asked for but there is no audio output.
  final clickUnavailable = ValueNotifier<bool>(false);

  BeatTimeline? _timeline;
  ClickConfig _config = const ClickConfig();
  bool _audio = false;
  bool _countInOnly = false;

  /// What the running beat plays, and what [prepare] holds ready.
  _Sounds? _sounds;
  _Sounds? _prepared;
  var _prepareGeneration = 0;
  bool _awake = false;

  /// The loop, from [_loopFrom] on, and the single clicks before it.
  Object? _handle;
  var _loopFrom = Duration.zero;
  final _clicks = <Object>[];
  var _generation = 0;

  Duration _clock() => _audio ? _output!.now() : _wallClock();

  /// The timeline while running, for tests and the latency calibration.
  @visibleForTesting
  BeatTimeline? get timeline => _timeline;

  /// Who keeps the audio device awake and its clock measured: live mode
  /// through [prepare], and [holdClock].
  var _holds = 0;

  void _hold() {
    if (_holds++ == 0) _output?.keepAwake(true);
  }

  void _letGo() {
    if (_holds == 0) return;
    if (--_holds == 0) _output?.keepAwake(false);
  }

  var _clockHeld = false;

  /// Keeps the clock of the audio engine measured until [releaseClock], for
  /// the latency calibration: read only at the taps, the clock is behind,
  /// and the measured delay too small (#2019).
  void holdClock() {
    if (_clockHeld) return;
    _clockHeld = true;
    _hold();
  }

  void releaseClock() {
    if (!_clockHeld) return;
    _clockHeld = false;
    try {
      _letGo();
    } catch (e) {
      _log.warning('Cannot release the clock of the click', e);
    }
  }

  /// The time of a touch now, for `tappedAt` of [start].
  Duration touchTime() => _wallClock();

  /// Gets the audio ready for a start by hand (#2012): the device stays
  /// awake and the clicks are loaded, until [release].
  Future<void> prepare({
    required Meter meter,
    required int bpm,
    required ClickConfig config,
  }) async {
    final output = _output;
    if (output == null) return;
    if (!config.enabled) return release();
    final generation = ++_prepareGeneration;
    try {
      if (!_awake) _hold();
      _awake = true;
      final ready = await output.ensureReady().timeout(
        readyTimeout,
        onTimeout: () => false,
      );
      if (!ready || generation != _prepareGeneration) return;
      final clamped = bpm.clamp(minBpm, maxBpm);
      if (_prepared?.key == _keyOf(meter, clamped, config)) return;
      final sounds = await _load(meter, clamped, config, single: true);
      if (generation != _prepareGeneration) return await _unload(sounds);
      final old = _prepared;
      _prepared = sounds;
      if (old != null) await _unload(old);
    } catch (e) {
      _log.warning('Cannot prepare the click', e);
    }
  }

  /// Ends [prepare]: frees the clicks and lets the audio device sleep.
  Future<void> release() async {
    _prepareGeneration++;
    final old = _prepared;
    _prepared = null;
    try {
      // Without a click the audio engine is never touched.
      final awake = _awake;
      _awake = false;
      if (awake) _letGo();
      if (old != null) await _unload(old);
    } catch (e) {
      _log.warning('Cannot release the click', e);
    }
  }

  _SoundKey _keyOf(Meter meter, int bpm, ClickConfig c) => (
    meter: meter,
    bpm: bpm,
    sound: c.sound,
    pitch: c.pitch,
    accent: c.accent,
    subdivision: c.subdivision,
    gain: c.gain,
  );

  /// Loads the looped bar and, with [single], its clicks one by one.
  Future<_Sounds> _load(
    Meter meter,
    int bpm,
    ClickConfig config, {
    required bool single,
  }) async {
    final hits = clickHits(
      meter,
      bpm,
      accent: config.accent,
      subdivision: config.subdivision,
    );
    return _Sounds(
      key: _keyOf(meter, bpm, config),
      hits: hits,
      bar: await _output!.load(_render(meter, bpm, config)),
      clicks: {
        if (single)
          for (final level in {for (final h in hits) h.level})
            level: await _output.load(
              renderClick(
                level,
                sound: config.sound,
                pitch: config.pitch,
                gain: config.gain,
              ),
            ),
      },
    );
  }

  Future<void> _unload(_Sounds sounds) async {
    await _output!.unload(sounds.bar);
    for (final click in sounds.clicks.values) {
      await _output.unload(click);
    }
  }

  /// How late the first click may sound after the tap: a quarter of the
  /// time to the next click, at most this. A later one (e.g. on Bluetooth)
  /// is left out, as it would sound like a beat of its own.
  static const maxFirstClickDelay = Duration(milliseconds: 100);

  /// Starts the beat with [countInBars] count-in bars. With [countInOnly]
  /// it stops by itself after the count-in.
  ///
  /// With [tappedAt] ([touchTime]) the beat counts from that touch (#2012):
  /// every beat is heard a whole number of beats after it, the audio delay
  /// taken off. Without it (the automatic start) the beat begins shortly
  /// after the call ([lead]), with its first click.
  Future<void> start({
    required Meter meter,
    required int bpm,
    int countInBars = 0,
    bool countInOnly = false,
    ClickConfig config = const ClickConfig(),
    Duration? tappedAt,
  }) async {
    // A stop or another start while this one waits for the old sounds to be
    // freed cancels it too (#2074).
    final stopped = stop();
    final generation = _generation;
    await stopped;
    if (generation != _generation) return;
    _config = config;
    _countInOnly = countInOnly && countInBars > 0;
    final clamped = bpm.clamp(minBpm, maxBpm);
    var audio = false;
    if (config.enabled && _output != null) {
      audio = await _output.ensureReady().timeout(
        readyTimeout,
        onTimeout: () {
          _log.warning('The audio output did not answer; beat without click');
          return false;
        },
      );
    }
    if (generation != _generation) return;
    _Sounds? sounds;
    if (audio) {
      try {
        // Loaded before the beat is placed, so no click is scheduled late.
        if (_prepared?.key == _keyOf(meter, clamped, config)) {
          sounds = _prepared;
          _prepared = null;
        } else {
          sounds = await _load(
            meter,
            clamped,
            config,
            single: tappedAt != null,
          );
        }
      } catch (e) {
        _log.warning('Cannot load the click', e);
        audio = false;
      }
      if (generation != _generation) {
        if (sounds != null) unawaited(_unload(sounds));
        return;
      }
    }
    clickUnavailable.value = config.enabled && _output != null && !audio;
    _audio = audio;
    _sounds = sounds;
    if (tappedAt != null && sounds != null) {
      try {
        final late = _wallClock() - tappedAt + config.latency;
        final step = barDuration(meter, clamped) * (1 / sounds.hits.length);
        final limit = step * 0.25;
        if (late <= (limit < maxFirstClickDelay ? limit : maxFirstClickDelay)) {
          _playClick(sounds, sounds.hits.first.level, _clock());
        }
        await _output!.sync();
      } catch (e) {
        _log.warning('Cannot play the first click', e);
      }
      if (generation != _generation) return;
    }
    final timeline = BeatTimeline(
      meter: meter,
      bpm: clamped,
      start: tappedAt == null
          ? _clock() + lead
          : _clock() -
                (_wallClock() - tappedAt) -
                (audio ? config.latency : Duration.zero),
      countInBars: countInBars,
    );
    _timeline = timeline;
    tempo.value = clamped;
    running.value = true;
    if (sounds == null) return;
    try {
      if (tappedAt == null) {
        _playLoop(sounds.bar, timeline.start);
      } else {
        _joinBar(sounds, timeline);
      }
    } catch (e) {
      _log.warning('Cannot play the click', e);
      clickUnavailable.value = true;
    }
  }

  /// The beat of [timeline] began in the past, at the tap: the rest of the
  /// current bar click by click, the loop from the next bar line on. A loop
  /// started now would begin with the 1 at the wrong time.
  void _joinBar(_Sounds sounds, BeatTimeline timeline) {
    final now = _clock();
    final end = _end(timeline);
    final bar = timeline.positionAt(now)?.bar ?? 0;
    final barStart = timeline.timeOfBar(bar);
    for (final (i, hit) in sounds.hits.indexed) {
      // The very first click was played at once.
      if (bar == 0 && i == 0) continue;
      final at = barStart + samplesDuration(hit.offset);
      if (at < now || (end != null && at >= end)) continue;
      _playClick(sounds, hit.level, at);
    }
    final next = timeline.timeOfBar(bar + 1);
    if (end == null || next < end) _playLoop(sounds.bar, next);
  }

  void _playClick(_Sounds sounds, ClickLevel level, Duration at) => _clicks.add(
    _output!.play(
      sounds.clicks[level]!,
      at,
      volume: _config.playVolume,
      loop: false,
    ),
  );

  void _playLoop(Object bar, Duration at) {
    _handle = _output!.play(
      bar,
      at,
      volume: _config.playVolume,
      until: _end(_timeline!),
    );
    _loopFrom = at;
  }

  Duration? _end(BeatTimeline timeline) =>
      _countInOnly ? timeline.timeOfBar(timeline.countInBars) : null;

  Uint8List _render(Meter meter, int bpm, ClickConfig config) => renderClickBar(
    meter,
    bpm,
    sound: config.sound,
    pitch: config.pitch,
    accent: config.accent,
    subdivision: config.subdivision,
    gain: config.gain,
  );

  /// Changes the tempo from the next bar line on (tempo on stage, only
  /// until live mode is left).
  Future<void> setTempo(int bpm) {
    if (_timeline == null) return Future.value();
    final clamped = bpm.clamp(minBpm, maxBpm);
    tempo.value = clamped;
    return _changeBar(clamped);
  }

  /// How long before a bar line a new bar must be with the audio engine to
  /// start on it; one that is ready later starts at the bar line after.
  static const changeLead = Duration(milliseconds: 50);

  /// The tempo asked for and not yet taken by [_changeBar].
  int? _wanted;

  /// The bar changes one after the other (#2018): a change that began
  /// while another loaded its bar stopped the same old loop again and left
  /// the loop of the first one playing.
  Future<void> _changing = Future.value();

  /// Renders the bar anew at [bpm], with the meter and the sound as they
  /// are now, and plays it from the next bar line on. Of several calls
  /// while a bar loads, the last one decides.
  Future<void> _changeBar(int bpm) {
    _wanted = bpm;
    final generation = _generation;
    return _changing = _changing.then((_) async {
      final wanted = _wanted;
      if (generation != _generation || wanted == null) return;
      _wanted = null;
      await _switchBar(wanted, generation);
    });
  }

  Future<void> _switchBar(int bpm, int generation) async {
    final timeline = _timeline;
    if (timeline == null) return;
    var at = timeline.changeTempo(bpm, now: _clock());
    final sounds = _sounds;
    if (!_audio || sounds == null || _handle == null) return;
    try {
      final bar = await _output!.load(_render(timeline.meter, bpm, _config));
      final handle = _handle;
      if (generation != _generation || handle == null) {
        unawaited(_output.unload(bar));
        return;
      }
      // The bar line passed while the bar loaded: a loop started now would
      // play beside the display, so the change waits for the next bar
      // line, and the display with it.
      final ready = _clock() + changeLead;
      while (at < ready) {
        at = timeline.postponeChange();
      }
      // After a count-in that plays alone there is nothing to change.
      final end = _end(timeline);
      if (end != null && at >= end) {
        unawaited(_output.unload(bar));
        return;
      }
      // A loop that has not begun yet must not sound at all.
      _output.stopAt(handle, _loopFrom >= at ? Duration.zero : at);
      final oldBar = sounds.bar;
      sounds.bar = bar;
      _playLoop(bar, at);
      _unloadLater(oldBar, at);
    } catch (e) {
      _log.warning('Cannot change the tempo of the click', e);
    }
  }

  /// Changes the grouping ([meter], with the same beats per bar), the
  /// subdivisions or the accent on the 1 of a running beat (a personal
  /// choice of the song, #698, #1666): the display at once, the click from
  /// the next bar line on, like a tempo change.
  Future<void> changeBar({
    required Meter meter,
    required Subdivision subdivision,
    required bool accent,
  }) async {
    final timeline = _timeline;
    if (timeline == null || meter.beatsPerBar != timeline.meter.beatsPerBar) {
      return;
    }
    if (meter == timeline.meter &&
        subdivision == _config.subdivision &&
        accent == _config.accent) {
      return;
    }
    timeline.meter = meter;
    _config = _config.copyWith(subdivision: subdivision, accent: accent);
    await _changeBar(_wanted ?? timeline.bpm);
  }

  /// Bars replaced by a tempo change, freed once their end has passed
  /// (at the next change or the stop), without timers.
  final _retired = <({Object bar, Duration until})>[];

  void _unloadLater(Object bar, Duration at) {
    final now = _clock();
    _retired.removeWhere((r) {
      if (r.until > now) return false;
      unawaited(_output!.unload(r.bar).catchError((_) {}));
      return true;
    });
    _retired.add((bar: bar, until: at));
  }

  /// Changes the volume of a running click: up to 100 % at once, above it
  /// with a new bar from the next bar line on (#1789).
  Future<void> setVolume(double volume) async {
    final gain = _config.gain;
    _config = _config.copyWith(volume: volume);
    final handle = _handle;
    if (!_audio || handle == null) return;
    for (final h in [..._clicks, handle]) {
      _output!.setVolume(h, _config.playVolume);
    }
    final timeline = _timeline;
    if (timeline != null && _config.gain != gain) {
      await _changeBar(_wanted ?? timeline.bpm);
    }
  }

  /// Stops the beat and the click at once.
  Future<void> stop() async {
    _generation++;
    _wanted = null;
    final handle = _handle;
    final sounds = _sounds;
    final clicks = [..._clicks];
    _clicks.clear();
    _handle = null;
    _sounds = null;
    _timeline = null;
    running.value = false;
    tempo.value = null;
    final audio = _audio;
    _audio = false;
    if (audio && sounds != null) {
      try {
        for (final h in [...clicks, ?handle]) {
          _output!.stopAt(h, Duration.zero);
        }
        final retired = [..._retired];
        _retired.clear();
        await _unload(sounds);
        for (final r in retired) {
          await _output!.unload(r.bar);
        }
      } catch (e) {
        _log.warning('Cannot stop the click', e);
      }
    }
  }

  /// The beat as it is heard now (the audio delay taken into account), or
  /// null while not running or before the first beat. Ends the beat after
  /// the count-in when only the count-in plays.
  BeatPosition? position() {
    final timeline = _timeline;
    if (timeline == null) return null;
    final now = _clock();
    final end = _end(timeline);
    if (end != null &&
        now >= end + (_audio ? _config.latency : Duration.zero)) {
      unawaited(stop());
      return null;
    }
    return timeline.positionAt(
      now - (_audio ? _config.latency : Duration.zero),
    );
  }

  /// Offset of a tap (by the clock of the beat, not shifted by the audio
  /// delay) from the nearest beat, for the latency calibration: positive
  /// when the tap comes after the beat.
  Duration? tapOffset() {
    final timeline = _timeline;
    if (timeline == null) return null;
    final now = _clock();
    final p = timeline.positionAt(now);
    if (p == null) return null;
    final beat = timeline.barLength(p.bpm) * (1 / p.meter.beatsPerBar);
    final sinceBeat = beat * p.phase;
    return p.phase <= 0.5 ? sinceBeat : sinceBeat - beat;
  }

  void dispose() {
    unawaited(stop());
    unawaited(release());
    running.dispose();
    tempo.dispose();
    clickUnavailable.dispose();
  }
}

/// The audio delay from the tap offsets of a calibration ([Metronome.tapOffset]):
/// the median, between 0 and [AppSettings.maxAudioLatencyMs]; null with
/// fewer than four taps.
int? latencyFromTaps(List<Duration> offsets) {
  if (offsets.length < 4) return null;
  final sorted = [...offsets.map((d) => d.inMicroseconds)]..sort();
  final mid = sorted.length ~/ 2;
  final median = sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) ~/ 2;
  return (median / 1000).round().clamp(0, AppSettings.maxAudioLatencyMs);
}

/// The metronome of the app; tests replace its audio output.
final clickOutputProvider = Provider<ClickOutput?>(
  (ref) => SoLoudClickOutput(),
);

final metronomeProvider = Provider<Metronome>((ref) {
  final metronome = Metronome(output: ref.watch(clickOutputProvider));
  ref.onDispose(metronome.dispose);
  return metronome;
});
