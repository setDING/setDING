import 'dart:async';
import 'dart:typed_data';

import 'package:setding/audio/click_output.dart';

typedef Played = ({
  Object bar,
  Duration at,
  double volume,
  Duration? until,
  bool loop,
});

/// A [ClickOutput] without audio: a clock the test moves and a record of
/// what was played and stopped.
class FakeClickOutput implements ClickOutput {
  FakeClickOutput({this.available = true});

  bool available;

  /// While set, [ensureReady] waits for it (an audio device that hangs).
  Completer<bool>? ready;
  Duration time = Duration.zero;
  final loaded = <Uint8List>[];
  final unloaded = <Object>[];
  final plays = <Played>[];
  final stops = <({Object handle, Duration at})>[];
  final volumes = <double>[];

  /// The loops played, without the single clicks of the first bar after a
  /// tap, and the stops of these loops.
  List<Played> get loops => [...plays.where((p) => p.loop)];
  List<({Object handle, Duration at})> get loopStops => [
    ...stops.where((s) => plays[_index(s.handle)].loop),
  ];

  /// What the loop [play] sounds like.
  Uint8List wavOf(Played play) => loaded[play.bar as int];

  static int _index(Object handle) => int.parse('$handle'.split('-').last);

  @override
  Future<bool> ensureReady() async => ready?.future ?? available;

  bool awake = false;

  /// While set, [sync] waits for it.
  Completer<void>? syncing;

  @override
  void keepAwake(bool on) => awake = on;

  @override
  Future<void> sync() async => syncing?.future;

  @override
  Duration now() => time;

  /// While set, [load] waits for it (a bar that takes long to render and
  /// load).
  Completer<void>? loading;

  @override
  Future<Object> load(Uint8List wav) async {
    await loading?.future;
    loaded.add(wav);
    return loaded.length - 1;
  }

  @override
  Object play(
    Object bar,
    Duration at, {
    required double volume,
    Duration? until,
    bool loop = true,
  }) {
    plays.add((bar: bar, at: at, volume: volume, until: until, loop: loop));
    return 'handle-${plays.length - 1}';
  }

  @override
  void stopAt(Object handle, Duration at) =>
      stops.add((handle: handle, at: at));

  @override
  void setVolume(Object handle, double volume) => volumes.add(volume);

  @override
  Future<void> unload(Object bar) async => unloaded.add(bar);
}
