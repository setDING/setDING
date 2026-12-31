/// The time of the audio engine, smoothed between audio buffers
/// (ADR-0026, #545).
///
/// The engine's playhead moves in steps of an audio buffer; in between, a
/// wall clock fills the gap. The gap is filled for at most
/// [maxExtrapolation]: while the engine stands (not started yet, or its
/// device stopped after idling), the time stands too instead of running
/// ahead of the engine, so a click scheduled from it is never scheduled
/// in the future by the time the engine stood.
class EngineClock {
  EngineClock({
    required Duration Function() engine,
    Duration Function()? wall,
    this.maxExtrapolation = const Duration(milliseconds: 100),
  }) : _engine = engine, // ignore: prefer_initializing_formals
       _wall = wall ?? _stopwatch();

  static Duration Function() _stopwatch() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  /// How far the time runs ahead of the last engine time: at least two
  /// audio buffers (up to 2048 frames at 44.1 kHz).
  final Duration maxExtrapolation;

  final Duration Function() _engine;
  final Duration Function() _wall;
  Duration? _lastEngine;
  Duration _lastEngineWall = Duration.zero;
  Duration _lastReturned = Duration.zero;

  /// How far the measured time may run ahead of the engine before the engine
  /// counts as standing: more than any uneven run of its buffers.
  static const _standing = Duration(milliseconds: 250);

  /// The offset is measured over this and the previous stretch of time, so
  /// it follows the slow drift between the two clocks.
  static const _stretch = Duration(seconds: 10);

  /// The time after which the offset counts as measured.
  static const _measuring = Duration(milliseconds: 500);

  /// The offset of the engine from the wall clock (#2012): the largest one
  /// seen. The engine's steps come unevenly (measured: up to 40 ms off), as
  /// the device asks for its buffers in its own rhythm; the largest offset
  /// is the same whenever it is measured, a single step is not.
  Duration? _offset;
  Duration? _previousOffset;
  Duration _stretchStart = Duration.zero;
  Duration _measuredSince = Duration.zero;
  var _samples = 0;

  /// Whether [now] is exact: it was read often enough while the engine ran.
  bool get measured =>
      _offset != null &&
      _samples >= 20 &&
      _wall() - _measuredSince >= _measuring;

  void _forget() {
    _offset = null;
    _previousOffset = null;
    _samples = 0;
  }

  /// The engine time now. It never runs backwards until [reset].
  Duration now() {
    final engine = _engine();
    final wall = _wall();
    if (engine != _lastEngine) {
      _lastEngine = engine;
      _lastEngineWall = wall;
    }
    var t = _measuredTime(engine, wall);
    if (t == null) {
      var gap = wall - _lastEngineWall;
      if (gap > maxExtrapolation) gap = maxExtrapolation;
      t = engine + gap;
    }
    if (t < _lastReturned) t = _lastReturned;
    return _lastReturned = t;
  }

  /// The time by the measured offset; null while the engine stands.
  Duration? _measuredTime(Duration engine, Duration wall) {
    if (wall - _lastEngineWall > maxExtrapolation) {
      _forget();
      return null;
    }
    final offset = engine - wall;
    if (_offset == null) {
      _measuredSince = _stretchStart = wall;
    } else if (wall - _stretchStart >= _stretch) {
      _previousOffset = _offset;
      _offset = null;
      _stretchStart = wall;
    }
    _samples++;
    var best = _offset ?? offset;
    if (offset > best) best = offset;
    _offset = best;
    final previous = _previousOffset;
    if (previous != null && previous > best) best = previous;
    final t = wall + best;
    if (t - engine > _standing) {
      _forget();
      return null;
    }
    return t;
  }

  /// [reset], unless the engine kept running and its offset is known.
  void resetIfStood() {
    now();
    if (!measured) reset();
  }

  /// Takes the engine time as it is now as the new reference, e.g. after
  /// the engine was started again; nothing may be scheduled from the old
  /// time any more.
  void reset() {
    _forget();
    _lastEngine = _engine();
    _lastEngineWall = _wall();
    _lastReturned = _lastEngine!;
  }
}
