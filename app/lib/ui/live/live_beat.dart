import 'dart:async';
import 'dart:math' as math;

import 'package:chordpro/chordpro.dart' hide Key;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart'
    show ValueListenable, kIsWeb, listEquals;
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/beat_timeline.dart' show barDuration;
import '../../audio/metronome.dart';
import '../../data/database.dart' show SongOverlay;
import '../theme.dart';
import '../widgets/click_pickers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../render/render_cache.dart';
import '../render/song_header.dart' show StageChip, tempoText;
import '../render/song_style.dart' show StageColors;
import 'live_item.dart';
import 'live_renew.dart';
import 'live_reorder.dart';
import 'set_progress_bar.dart' show SetProgressScrubber;

/// The beat of live mode (ADR-0026): which item's beat runs, the tempo on
/// stage (only until live mode is left) and the start and stop rules.
/// Every member of the set navigates on their own (ADR-0007); this is only
/// the beat of this device.
class LiveBeat extends ChangeNotifier {
  LiveBeat({
    required this.metronome,
    required List<LiveItem> items,
    required AppSettings Function() settings,
    Future<SongOverlay?> Function(String songId)? loadOverlay,
    Duration Function()? clock,
  }) : _items = items, // ignore: prefer_initializing_formals
       _settings = settings, // ignore: prefer_initializing_formals
       _loadOverlay = loadOverlay ?? _noOverlay,
       _clock = clock ?? _stopwatch() {
    metronome.running.addListener(_onRunning);
  }

  static Duration Function() _stopwatch() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  final Metronome metronome;
  final List<LiveItem> _items;
  final AppSettings Function() _settings;

  /// Loads the personal adjustments of a song, for its grouping and
  /// subdivisions (#698); kept in [_overlays] and updated by
  /// [overlayChanged].
  final Future<SongOverlay?> Function(String songId) _loadOverlay;
  final _overlays = <String, SongOverlay?>{};
  final Duration Function() _clock;

  static Future<SongOverlay?> _noOverlay(String _) async => null;

  /// Set by [dispose]; the loading of an overlay may finish afterwards.
  bool _disposed = false;

  /// Loads the personal adjustments of [index]: once before a start, again
  /// each time the item is shown ([reload]; a sync may have changed them).
  Future<void> _ensureOverlay(int index, {bool reload = false}) async {
    final id = _items[index].song?.id;
    if (id == null || (!reload && _overlays.containsKey(id))) return;
    final before = _overlays[id];
    final overlay = await _loadOverlay(id);
    // Live mode may have been left meanwhile (#825).
    if (_disposed) return;
    // A change reported meanwhile is newer.
    if (!identical(_overlays[id], before)) return;
    _overlays[id] = overlay;
    notifyListeners();
  }

  /// Tempo changed on stage per item; forgotten when live mode is left.
  final _stageTempo = <int, int>{};

  /// An item moved (#1732): its tempo for tonight and a running beat move
  /// with it.
  void move(LiveMove move) {
    moveInMap(_stageTempo, move);
    if (_active case final active?) _active = movedIndex(active, move);
    if (_shownIndex case final shown?) _shownIndex = movedIndex(shown, move);
    notifyListeners();
  }

  /// The items were renewed (ADR-0089): the tempo for tonight and a running
  /// beat go to where [to] says their item stands now. A running beat keeps
  /// its tempo; a changed one of the song applies from the next start.
  void renew(int? Function(int index) to) {
    renewMap(_stageTempo, to);
    if (_shownIndex case final shown?) _shownIndex = to(shown);
    if (_active case final active?) {
      _active = to(active);
      if (_active == null) unawaited(metronome.stop());
    }
    notifyListeners();
    _prepare();
  }

  final _tapTempo = TapTempo();
  int? _active;
  bool _largeBeat = false;

  /// Whether the beat is shown large beside the song map (wide screens,
  /// ADR-0026); the dots of the header are hidden then.
  bool get largeBeat => _largeBeat;
  set largeBeat(bool value) {
    if (value == _largeBeat) return;
    _largeBeat = value;
    notifyListeners();
  }

  /// The item whose beat runs, or null.
  int? get activeIndex => _active;

  AppSettings get settings => _settings();

  /// Starts under way: the metronome stops a running beat before it starts
  /// the new one, which is not the end of the beat (#2016).
  var _starting = 0;

  void _onRunning() {
    if (_starting > 0) return;
    // The count-in only stops by itself.
    if (!metronome.running.value && _active != null) {
      _active = null;
      notifyListeners();
      _prepare();
    }
  }

  /// The item on stage; its click is held ready.
  int? _shownIndex;

  /// The app is in the background.
  bool _hidden = false;

  /// Holds the click of the song on stage ready for a start by hand
  /// (#2012), or lets the audio device sleep when there is none.
  void _prepare() {
    if (_disposed || _active != null) return;
    final index = _shownIndex;
    if (_hidden || index == null || !canBeat(index) || !settings.playClick) {
      unawaited(metronome.release());
      return;
    }
    unawaited(
      metronome.prepare(
        meter: meterOf(index),
        bpm: tempoOf(index)!,
        config: _configOf(index),
      ),
    );
  }

  ClickConfig _configOf(int index) =>
      ClickConfig.of(settings)
          .copyWith(subdivision: subdivisionOf(index), accent: accentOf(index));

  /// The app went to the background: the beat stops unless the setting
  /// keeps it playing (#424); the audio device may sleep.
  Future<void> onHide() async {
    _hidden = true;
    if (settings.clickInBackground == ClickInBackground.stop) await stop();
    _prepare();
  }

  /// The app is visible again.
  void onShow() {
    _hidden = false;
    _prepare();
  }

  Song? _song(int index) {
    final entry = _items[index].song;
    return entry == null ? null : parseChordProCached(entry.chordproSource);
  }

  /// The tempo of the song or of the band's arrangement (ADR-0025).
  int? baseTempo(int index) {
    final arrangement = _items[index].arrangement?.tempo;
    if (arrangement != null && arrangement > 0) return arrangement;
    return _song(index)?.tempo;
  }

  /// The tempo as played tonight.
  int? tempoOf(int index) => _stageTempo[index] ?? baseTempo(index);

  bool tempoChanged(int index) => _stageTempo.containsKey(index);

  SongOverlay? _overlayOf(int index) => _overlays[_items[index].song?.id];

  /// The meter as written in the song.
  Meter songMeterOf(int index) => _song(index)?.meter ?? Meter.common;

  /// The personal grouping of the song; null = as in the song (#698).
  String? groupingChoiceOf(int index) => _overlayOf(index)?.clickGrouping;

  /// The personal subdivisions of the song; null = the setting (#698).
  Subdivision? subdivisionChoiceOf(int index) =>
      _overlayOf(index)?.clickSubdivision;

  /// The personal accent on the 1 of the song; null = the setting (#1666).
  bool? accentChoiceOf(int index) => _overlayOf(index)?.clickAccent;

  /// The accent on the 1 of the click: the song's personal choice, else
  /// the setting (#1666).
  bool accentOf(int index) =>
      _overlayOf(index)?.clickAccent ?? settings.clickAccent;

  /// The song's meter with the personal grouping (#698).
  Meter meterOf(int index) =>
      _song(index)?.meter.withGrouping(_overlayOf(index)?.clickGrouping) ??
      Meter.common;

  /// The subdivisions of the click: the song's personal choice, else the
  /// setting (#698).
  Subdivision subdivisionOf(int index) =>
      _overlayOf(index)?.clickSubdivision ?? settings.clickSubdivision;

  /// The subdivision shown between the beats of the large beat display:
  /// the setting, or the click's subdivision of the song (#1743).
  Subdivision shownSubdivisionOf(int index) =>
      settings.beatSubdivision.resolve(subdivisionOf(index));

  /// Subdivision steps per beat shown in the large beat display (1 = the
  /// beats only), as many as the click plays for that subdivision; compound
  /// meters always show at least their eighths, six dots in 6/8 (#1961).
  int shownStepsOf(int index) {
    final meter = meterOf(index);
    final steps = meter.stepsPerBeat(shownSubdivisionOf(index));
    return meter.kind == MeterKind.compound
        ? math.max(steps, meter.subdivisions)
        : steps;
  }

  /// How the subdivisions are shown: the setting, which is offered only
  /// while subdivisions are chosen; else dots (the eighths of 6/8, #1961).
  BeatSubdivisionStyle get shownStyle =>
      settings.beatSubdivision == BeatSubdivision.off
      ? BeatSubdivisionStyle.dots
      : settings.beatSubdivisionStyle;

  /// The personal adjustments of a song changed: a running beat of it takes
  /// the new grouping, subdivisions (#698) and accent on the 1 (#1666) at
  /// the next bar line.
  Future<void> overlayChanged(SongOverlay overlay) async {
    _overlays[overlay.songId] = overlay;
    notifyListeners();
    final index = _active;
    if (index == null) return _prepare();
    if (_items[index].song?.id != overlay.songId) return;
    await metronome.changeBar(
      meter: meterOf(index),
      subdivision: subdivisionOf(index),
      accent: accentOf(index),
    );
  }

  /// Whether the item can have a beat: a song with a tempo, and a beat
  /// display or click switched on.
  bool canBeat(int index) =>
      index >= 0 &&
      index < _items.length &&
      (tempoOf(index) ?? 0) > 0 &&
      settings.beatEnabled;

  bool isRunning(int index) => _active == index;

  /// Starts the beat of [index] with the count-in of the settings; with
  /// [tappedAt] ([Metronome.touchTime]) it counts from that touch (#2012).
  Future<void> start(int index, {Duration? tappedAt}) async {
    if (!canBeat(index)) return;
    await _ensureOverlay(index);
    if (_disposed) return;
    final s = settings;
    _active = index;
    notifyListeners();
    _starting++;
    try {
      await metronome.start(
        meter: meterOf(index),
        bpm: tempoOf(index)!,
        countInBars: s.countInBars,
        countInOnly: s.clickDuration == ClickDuration.countIn,
        config: _configOf(index),
        tappedAt: tappedAt,
      );
    } finally {
      _starting--;
    }
    // A start that did not get to run, or that a stop overtook.
    if (!_disposed) _onRunning();
  }

  Future<void> stop() async {
    if (_active == null && !metronome.running.value) return;
    await _stop();
    _prepare();
  }

  Future<void> _stop() async {
    _active = null;
    notifyListeners();
    await metronome.stop();
  }

  /// Start or stop: a tap on the tempo, a long press of the forward pedal
  /// or Enter. The beat counts from [tappedAt], when the finger or foot came down,
  /// else from now.
  Future<void> toggle(int index, {Duration? tappedAt}) => isRunning(index)
      ? stop()
      : start(index, tappedAt: tappedAt ?? metronome.touchTime());

  /// Another item of the set is shown: its beat stops; with the automatic
  /// start the new one counts in.
  Future<void> onItemShown(int index) async {
    _shownIndex = index;
    if (index >= 0 && index < _items.length) {
      await _ensureOverlay(index, reload: true);
    }
    // Turned on meanwhile: the call for the item now on stage decides
    // (#2017).
    if (_disposed || index != _shownIndex) return;
    if (_active != null && _active != index) await _stop();
    if (_disposed || index != _shownIndex) return;
    if (settings.beatStart == ClickStart.automatic &&
        _active != index &&
        canBeat(index)) {
      await start(index);
    } else {
      _prepare();
    }
  }

  /// Sets the tempo for tonight; a running beat changes at the next bar.
  Future<void> setTempo(int index, int bpm) async {
    final clamped = bpm.clamp(Metronome.minBpm, Metronome.maxBpm);
    if (clamped == baseTempo(index)) {
      _stageTempo.remove(index);
    } else {
      _stageTempo[index] = clamped;
    }
    notifyListeners();
    if (isRunning(index)) {
      await metronome.setTempo(clamped);
    } else {
      _prepare();
    }
  }

  Future<void> nudge(int index, int delta) async {
    final tempo = tempoOf(index);
    if (tempo != null) await setTempo(index, tempo + delta);
  }

  /// Tap tempo: the mean of the last intervals; a pause of two seconds
  /// starts again.
  Future<void> tap(int index) async {
    final bpm = _tapTempo.add(_clock());
    if (bpm != null) await setTempo(index, bpm);
  }

  Future<void> resetTempo(int index) async {
    final base = baseTempo(index);
    if (base != null) await setTempo(index, base);
  }

  @override
  void dispose() {
    _disposed = true;
    metronome.running.removeListener(_onRunning);
    unawaited(metronome.stop());
    unawaited(metronome.release());
    super.dispose();
  }
}

/// Tempo from taps: the mean interval of the last five taps; a pause of
/// two seconds starts again.
class TapTempo {
  final _taps = <Duration>[];

  /// Adds a tap at [now]; the tempo once there are two taps.
  int? add(Duration now) {
    if (_taps.isNotEmpty && now - _taps.last > const Duration(seconds: 2)) {
      _taps.clear();
    }
    _taps.add(now);
    if (_taps.length > 5) _taps.removeAt(0);
    if (_taps.length < 2) return null;
    final interval =
        (_taps.last - _taps.first).inMicroseconds / (_taps.length - 1);
    return (60000000 / interval).round();
  }
}

/// Remembers when the finger came down on a button that acts on the tap, so
/// the beat counts from the touch, not from the release (#2012).
class TouchTime extends StatefulWidget {
  const TouchTime({super.key, required this.clock, required this.builder});

  /// [Metronome.touchTime].
  final Duration Function() clock;

  /// `take` returns the time of the touch once; null without a touch (a
  /// screen reader or the keyboard).
  final Widget Function(BuildContext context, Duration? Function() take)
  builder;

  @override
  State<TouchTime> createState() => _TouchTimeState();
}

class _TouchTimeState extends State<TouchTime> {
  Duration? _downAt;

  Duration? _take() {
    final at = _downAt;
    _downAt = null;
    return at;
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _downAt = widget.clock(),
    onPointerCancel: (_) => _downAt = null,
    child: widget.builder(context, _take),
  );
}

/// Makes the [LiveBeat] of live mode available to its widgets.
class LiveBeatScope extends InheritedNotifier<LiveBeat> {
  const LiveBeatScope({super.key, required LiveBeat beat, required super.child})
    : super(notifier: beat);

  static LiveBeat? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LiveBeatScope>()?.notifier;
}

/// The beat as seen now: the bar, the beat and whether it is lit.
typedef _Shown = ({int bar, int beat, bool lit, int step, bool stepLit});

/// Redraws while the beat of [index] (any item if null) runs, only when
/// what is shown changes; the beat comes from the metronome's clock, so a
/// slow frame never shifts it. Between two changes no frame is asked for:
/// each one draws the whole screen again on the raster thread, a full load
/// on the reference tablet (#2020).
abstract class _BeatState<T extends StatefulWidget> extends State<T>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);

  /// Until the next change, while the ticker rests.
  Timer? _rest;
  LiveBeat? _beat;
  BeatPosition? position;
  _Shown? _shown;

  /// The item to follow; null for any.
  int? get index;

  /// How long a beat stays lit, as a part of the beat.
  double get litFor => 0.25;

  /// Subdivision steps per beat that are drawn (1 = the beats only).
  int get steps => 1;

  /// Redrawn continuously within the beat, not only when the lit beat or
  /// step changes (the flowing pie, #1745).
  bool get continuous => false;

  /// Redraws per beat while [continuous].
  static const _ticksPerBeat = 60;

  /// The position within the beat while [continuous], for painters that
  /// repaint from it without a rebuild of the widget (#2020).
  final flow = ValueNotifier<BeatPosition?>(null);
  var _tick = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _beat = LiveBeatScope.of(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final beat = _beat;
    final follow =
        beat != null &&
        beat.activeIndex != null &&
        (index == null || beat.activeIndex == index);
    final following = _ticker.isActive || _rest != null;
    // Also from a rest: the tempo or what is drawn may have changed.
    _rest?.cancel();
    _rest = null;
    if (follow && !_ticker.isActive) {
      _ticker.start();
    } else if (!follow && following) {
      _ticker.stop();
      position = null;
      _shown = null;
      flow.value = null;
    }
  }

  void _onTick(Duration _) {
    final p = _beat?.metronome.position();
    final steps = this.steps;
    final step = p?.stepOf(steps) ?? 0;
    final shown = p == null
        ? null
        : (
            bar: p.bar,
            beat: p.beat,
            lit: p.phase < litFor,
            step: step,
            // A subdivision stays lit for half of its step.
            stepLit: step > 0 && p.phase * steps - step < 0.5,
          );
    if (!continuous || p == null) {
      flow.value = null;
    } else {
      final tick = (p.phase * _ticksPerBeat).floor();
      if (tick != _tick || shown != _shown || flow.value == null) {
        _tick = tick;
        flow.value = p;
      }
    }
    if (shown != _shown) {
      setState(() {
        position = p;
        _shown = shown;
      });
    }
    if (p != null && !continuous) _restUntilChange(p);
  }

  /// Stops the ticker until a beat or a step lights or goes out next. The
  /// tempo changes at a bar line only, which is such a moment too.
  void _restUntilChange(BeatPosition p) {
    final steps = this.steps;
    var next = p.phase < litFor ? litFor : 1.0;
    // The lit halves of the steps, which begin after the beat itself.
    final half = (p.phase * steps * 2).floor() + 1;
    if (steps > 1) next = math.min(next, math.max(half, 2) / (steps * 2));
    final beat = barDuration(p.meter, p.bpm) * (1 / p.meter.beatsPerBar);
    _ticker.stop();
    _rest = Timer(
      // Just after the change, or the frame would come too early for it.
      beat * (next - p.phase) + const Duration(milliseconds: 1),
      () {
        _rest = null;
        if (mounted && !_ticker.isActive) _ticker.start();
      },
    );
  }

  @override
  void dispose() {
    _rest?.cancel();
    _ticker.dispose();
    flow.dispose();
    super.dispose();
  }
}

/// The tempo chip of the live header: the tempo as played tonight (marked
/// when changed on stage); a tap starts or stops the beat.
class StageTempoChip extends StatelessWidget {
  const StageTempoChip({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final beat = LiveBeatScope.of(context);
    final tempo = beat?.tempoOf(index);
    if (beat == null || tempo == null) return const SizedBox.shrink();
    final changed = beat.tempoChanged(index);
    final running = beat.isRunning(index);
    final label = tempoText(l10n, tempo, beat.meterOf(index));
    final chip = StageChip(
      changed ? '$label *' : label,
      icon: !beat.canBeat(index)
          ? null
          : running
          ? Icons.stop
          : Icons.play_arrow,
    );
    if (!beat.canBeat(index)) return chip;
    return Semantics(
      button: true,
      label: running ? l10n.beatStop : l10n.beatStart,
      child: TouchTime(
        clock: beat.metronome.touchTime,
        builder: (context, take) => GestureDetector(
          key: const Key('stage-tempo-button'),
          behavior: HitTestBehavior.opaque,
          onTap: () => beat.toggle(index, tappedAt: take()),
          child: chip,
        ),
      ),
    );
  }
}

/// One dot per beat beside the tempo, grouped like the meter; the current
/// beat lights up, the 1 in the chord colour of the stage.
class BeatDots extends StatefulWidget {
  const BeatDots({
    super.key,
    required this.index,
    this.size = 14,
    this.panel = false,
    this.ball = false,
  });

  final int index;

  /// A ball bounces over the dots (#1746); the large beat sets it where
  /// the ball has room above the dots.
  final bool ball;

  /// The room above the dots that the ball's arc takes, in units of the
  /// size.
  static const ballArcUnits = 1.1;

  /// The smallest dot that still gets the ball; smaller ones show dots.
  static const minBallSize = 56.0;

  /// Diameter of a dot; accented dots are larger.
  final double size;

  /// Shown in the large beat of the drum panel or band; otherwise in the
  /// header, where the dots are hidden while the large beat shows them.
  final bool panel;

  /// The width of the dots of [meter] in units of [size]: a dot with its
  /// margins, an accented one larger, the small dots of [steps] per beat
  /// (#1743) or the rings around each dot (#1744) and the gaps between
  /// the groups.
  static double widthFactor(
    Meter meter, {
    int steps = 1,
    BeatSubdivisionStyle style = BeatSubdivisionStyle.dots,
  }) {
    if (_evenEighths(meter, steps, style)) {
      final perBeat = meter.subdivisions;
      return meter.beatsPerBar *
          (1.7 + (perBeat - 1) * _eighthUnits + (steps - perBeat) * _stepUnits);
    }
    var units = 0.6 * (meter.groups.length - 1);
    for (final accent in meter.accents) {
      units += accent == BeatAccent.none ? 1.4 : 1.7;
      units += switch (style) {
        BeatSubdivisionStyle.dots => (steps - 1) * _stepUnits,
        BeatSubdivisionStyle.rings => 2 * ringsFor(steps) * _ringUnits,
        // The pie takes the room of the dot.
        BeatSubdivisionStyle.pie => 0,
        // The ball flies above the dots.
        BeatSubdivisionStyle.ball => 0,
      };
    }
    return units;
  }

  /// Whether the dots show every eighth of a compound meter (#1961): the
  /// beats large, the eighths between them smaller, evenly spaced.
  static bool _evenEighths(
    Meter meter,
    int steps,
    BeatSubdivisionStyle style,
  ) =>
      meter.kind == MeterKind.compound &&
      style == BeatSubdivisionStyle.dots &&
      steps > 1;

  /// The dot of an eighth in a compound meter, without and with its
  /// margins, in units of the size.
  static const _eighthSize = 0.8;
  static const _eighthUnits = _eighthSize + 0.4;

  /// A small dot of a subdivision with its margins, in units of the size.
  static const _stepUnits = 0.42;

  /// The width of a ring and of the gap inside it, in units of the size.
  static const _ringWidth = 0.09;
  static const _ringGap = 0.07;
  static const _ringUnits = _ringWidth + _ringGap;

  /// Rings around a beat dot for [steps] per beat (#1744): none for the
  /// beats only, one for a single level (eighths, triplets), two where the
  /// steps halve again (sixteenths): inside the coarser level, outside the
  /// finer one.
  static int ringsFor(int steps) => steps <= 1
      ? 0
      : steps >= 4 && steps.isEven
      ? 2
      : 1;

  /// The ring that lights on [step] of [steps]: 0 none (the beat itself),
  /// 1 the inner ring, 2 the outer ring.
  static int ringOf(int step, int steps) => step <= 0 || steps <= 1
      ? 0
      : ringsFor(steps) == 1 || step.isEven
      ? 1
      : 2;

  @override
  State<BeatDots> createState() => _BeatDotsState();
}

class _BeatDotsState extends _BeatState<BeatDots> {
  @override
  int get index => widget.index;

  /// The subdivisions are shown only in the large beat (#1743); the dots
  /// of the header keep the beats.
  @override
  int get steps => widget.panel ? (_beat?.shownStepsOf(widget.index) ?? 1) : 1;

  /// Each beat a pie (#1745), in the large beat with subdivisions.
  bool get _pie => steps > 1 && _beat?.shownStyle == BeatSubdivisionStyle.pie;

  /// The ball moves every frame (#1746).
  bool get _ball => widget.panel && widget.ball;

  @override
  bool get continuous =>
      _ball || (_pie && (_beat?.settings.beatPieFlowing ?? false));

  @override
  Widget build(BuildContext context) {
    final beat = LiveBeatScope.of(context);
    if (beat == null ||
        !beat.settings.showBeat ||
        !beat.canBeat(widget.index) ||
        (beat.largeBeat && !widget.panel)) {
      return const SizedBox.shrink();
    }
    final size = widget.size;
    final meter = beat.meterOf(widget.index);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final one = theme.extension<StageColors>()?.chord ?? scheme.tertiary;
    final p = position;
    final lit = p != null && p.phase < litFor ? p.beat : -1;
    final steps = this.steps;
    final shown = _shown;
    final litStep = shown != null && shown.stepLit ? shown.step : -1;
    final rings = widget.panel && beat.shownStyle == BeatSubdivisionStyle.rings
        ? BeatDots.ringsFor(steps)
        : 0;
    final litRing = BeatDots.ringOf(litStep, steps);
    final pie = _pie;
    final ball = _ball;
    final flowing = continuous && !ball;
    final accents = meter.accents;
    final evenEighths = BeatDots._evenEighths(meter, steps, beat.shownStyle);
    final dots = <Widget>[];
    var i = 0;
    for (final group in meter.groups) {
      if (dots.isNotEmpty && !evenEighths) {
        dots.add(SizedBox(width: size * 0.6));
      }
      for (var g = 0; g < group; g++, i++) {
        final on = i == lit;
        final accent = evenEighths || accents[i] != BeatAccent.none;
        Widget dot = Container(
          key: on ? const Key('beat-dot-lit') : null,
          width: accent ? size * 1.3 : size,
          height: accent ? size * 1.3 : size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on
                ? (i == 0 ? one : scheme.primary)
                : scheme.surfaceContainerHighest,
            border: Border.all(
              color: i == 0 ? one : scheme.outlineVariant,
              width: size / 7,
            ),
          ),
        );
        final here = p != null && p.beat == i;
        if (pie) {
          // The pie (#1745): the pieces of the beat fill clockwise, the
          // number of the beat in the middle.
          final diameter = accent ? size * 1.3 : size;
          dot = SizedBox(
            width: diameter,
            height: diameter,
            child: CustomPaint(
              key: Key('beat-pie-$i'),
              painter: BeatPiePainter(
                pieces: steps,
                filled: here && !flowing ? p.stepOf(steps) + 1 : 0,
                flow: here && flowing ? flow : null,
                beatColor: i == 0 ? one : scheme.primary,
                pieceColor: scheme.primary.withValues(alpha: 0.55),
                currentColor: scheme.primary,
                offColor: scheme.surfaceContainerHighest,
                backgroundColor: scheme.surface,
                borderColor: i == 0 ? one : scheme.outlineVariant,
              ),
              child: Center(
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontSize: diameter * 0.22,
                    fontWeight: FontWeight.w700,
                    color: i == 0 ? one : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }
        // The rings around the dot (#1744), the inner one first.
        for (var ring = 1; ring <= rings; ring++) {
          final ringOn = here && litRing == ring;
          dot = Container(
            key: ringOn
                ? Key(ring == 1 ? 'beat-ring-lit' : 'beat-ring-outer-lit')
                : null,
            padding: EdgeInsets.all(size * BeatDots._ringGap),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: !ringOn
                    ? scheme.surfaceContainerHighest
                    : ring == 1
                    ? scheme.primary
                    : scheme.primary.withValues(alpha: 0.55),
                width: size * BeatDots._ringWidth,
              ),
            ),
            child: dot,
          );
        }
        dots.add(
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.2),
            child: dot,
          ),
        );
        // The subdivisions after the beat, lit one after the other.
        for (
          var step = 1;
          rings == 0 && !pie && !ball && step < steps;
          step++
        ) {
          final stepOn = p != null && p.beat == i && step == litStep;
          if (evenEighths && step % (steps ~/ meter.subdivisions) == 0) {
            dots.add(
              Container(
                key: stepOn
                    ? const Key('beat-step-lit')
                    : Key('beat-eighth-$i-$step'),
                width: size * BeatDots._eighthSize,
                height: size * BeatDots._eighthSize,
                margin: EdgeInsets.symmetric(horizontal: size * 0.2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stepOn
                      ? scheme.primary
                      : scheme.surfaceContainerHighest,
                  border: Border.all(
                    color: scheme.outlineVariant,
                    width: size / 7,
                  ),
                ),
              ),
            );
            continue;
          }
          // A lit dot grows into its margins, so the row does not move.
          final diameter = size * (stepOn ? 0.36 : 0.3);
          dots.add(
            Container(
              key: stepOn ? const Key('beat-step-lit') : null,
              width: diameter,
              height: diameter,
              margin: EdgeInsets.symmetric(
                horizontal: (size * BeatDots._stepUnits - diameter) / 2,
              ),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: stepOn ? scheme.primary : scheme.outlineVariant,
              ),
            ),
          );
        }
      }
    }
    Widget row = Row(
      key: const Key('beat-dots'),
      mainAxisSize: MainAxisSize.min,
      children: dots,
    );
    if (ball) {
      // The ball (#1746) over the dots: the centres of the dots follow
      // from their sizes, margins and the gaps between the groups.
      final centres = <double>[];
      final diameters = <double>[];
      var x = 0.0;
      var b = 0;
      for (final group in meter.groups) {
        if (b > 0) x += size * 0.6;
        for (var g = 0; g < group; g++, b++) {
          final d = accents[b] != BeatAccent.none ? size * 1.3 : size;
          centres.add(x + size * 0.2 + d / 2);
          diameters.add(d);
          x += d + size * 0.4;
        }
      }
      final rowHeight = diameters.reduce(math.max);
      final arc = size * BeatDots.ballArcUnits;
      row = SizedBox(
        width: x,
        height: arc + rowHeight,
        child: CustomPaint(
          key: const Key('beat-ball'),
          foregroundPainter: BeatBallPainter(
            centres: centres,
            diameters: diameters,
            top: arc,
            rowHeight: rowHeight,
            ballRadius: size * 0.22,
            flow: flow,
            steps: steps,
            ballColor: scheme.primary,
            markColor: scheme.outlineVariant,
            litMarkColor: scheme.primary,
          ),
          child: Align(alignment: Alignment.bottomCenter, child: row),
        ),
      );
    }
    // A layer of its own: the dots change with every beat, the ball with
    // every frame, and the song around them is not painted again (#2020).
    return RepaintBoundary(
      child: Semantics(
        label: AppLocalizations.of(context).beatDisplayLabel,
        child: row,
      ),
    );
  }
}

/// The bouncing ball (#1746): from the dot of [beat] to the next one (from
/// the last back to the first), landing exactly on the beat; the top of the
/// arc is the "and". Marks along the arcs show the [steps] subdivisions and
/// light once the ball has passed them; the "and" of sixteenths is larger.
class BeatBallPainter extends CustomPainter {
  const BeatBallPainter({
    required this.centres,
    required this.diameters,
    required this.top,
    required this.rowHeight,
    required this.ballRadius,
    int? beat,
    double phase = 0,
    this.flow,
    required this.steps,
    required this.ballColor,
    required this.markColor,
    required this.litMarkColor,
  }) : _beat = beat, // ignore: prefer_initializing_formals
       _phase = phase, // ignore: prefer_initializing_formals
       super(repaint: flow);

  /// The horizontal centres and the diameters of the dots.
  final List<double> centres;
  final List<double> diameters;

  /// Where the row of the dots starts, and its height.
  final double top;
  final double rowHeight;
  final double ballRadius;

  /// The running position: the painter repaints from it, without a
  /// rebuild of its widget. Without it the ball stands at the beat and
  /// phase given.
  final ValueListenable<BeatPosition?>? flow;
  final int? _beat;
  final double _phase;

  /// The beat the ball jumps from; null while the beat stands.
  int? get beat => flow == null ? _beat : flow!.value?.beat;
  double get phase => flow == null ? _phase : flow!.value?.phase ?? 0;
  final int steps;
  final Color ballColor;
  final Color markColor;
  final Color litMarkColor;

  /// Where the ball lands on the dot of beat [i].
  Offset landing(int i) =>
      Offset(centres[i], top + (rowHeight - diameters[i]) / 2 - ballRadius);

  /// The point of the arc from beat [from] at [t] (0 to 1) of the jump.
  Offset arcAt(int from, double t) {
    final a = landing(from);
    final b = landing((from + 1) % centres.length);
    final peak = ballRadius;
    final base = a.dy + (b.dy - a.dy) * t;
    return Offset(
      a.dx + (b.dx - a.dx) * t,
      base - (base - peak) * 4 * t * (1 - t),
    );
  }

  /// The centre of the ball; on the first dot while the beat stands.
  Offset get ball => switch (beat) {
    final b? => arcAt(b, phase),
    null => landing(0),
  };

  /// The marks of the current jump that the ball has passed.
  int get litMarks => beat == null || steps <= 1
      ? 0
      : (phase * steps).floor().clamp(0, steps - 1);

  @override
  void paint(Canvas canvas, Size size) {
    final n = centres.length;
    final markRadius = ballRadius * 0.45;
    for (var from = 0; from < n; from++) {
      // The long jump back to the first beat only while it is flown.
      if (from == n - 1 && n > 1 && from != beat) continue;
      for (var k = 1; k < steps; k++) {
        final lit = from == beat && k <= litMarks;
        final major = steps.isEven && steps > 2 && k * 2 == steps;
        canvas.drawCircle(
          arcAt(from, k / steps),
          major ? markRadius * 1.5 : markRadius,
          Paint()..color = lit ? litMarkColor : markColor,
        );
      }
    }
    canvas.drawCircle(ball, ballRadius, Paint()..color = ballColor);
  }

  @override
  bool shouldRepaint(BeatBallPainter old) =>
      old.flow != flow ||
      old._beat != _beat ||
      old._phase != _phase ||
      old.steps != steps ||
      old.top != top ||
      old.ballRadius != ballRadius ||
      old.ballColor != ballColor ||
      old.markColor != markColor ||
      old.litMarkColor != litMarkColor ||
      !listEquals(old.centres, centres) ||
      !listEquals(old.diameters, diameters);
}

/// A beat as a pie (#1745): [pieces] pieces from the top, clockwise; the
/// first [filled] of them filled (in steps), or filled up to [sweep] of the
/// circle (flowing). The first piece in [beatColor], the last filled one in
/// [currentColor], the others in [pieceColor]; a hole in the middle for
/// the number of the beat.
class BeatPiePainter extends CustomPainter {
  const BeatPiePainter({
    required this.pieces,
    required this.filled,
    double? sweep,
    this.flow,
    required this.beatColor,
    required this.pieceColor,
    required this.currentColor,
    required this.offColor,
    required this.backgroundColor,
    required this.borderColor,
  }) : _sweep = sweep, // ignore: prefer_initializing_formals
       super(repaint: flow);

  final int pieces;
  final int filled;

  /// The running position of the beat of this pie: it fills from it,
  /// without a rebuild of its widget. Without it, [sweep] as given.
  final ValueListenable<BeatPosition?>? flow;
  final double? _sweep;
  double? get sweep => flow == null ? _sweep : flow!.value?.phase;
  final Color beatColor;
  final Color pieceColor;
  final Color currentColor;
  final Color offColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final border = radius / 7;
    final inner = radius - border / 2;
    final rect = Rect.fromCircle(center: center, radius: inner);
    const top = -math.pi / 2;
    final piece = 2 * math.pi / pieces;
    canvas.drawCircle(center, inner, Paint()..color = offColor);
    final sweep = this.sweep;
    Color colorOf(int k) => k == 0
        ? beatColor
        : sweep == null && k == filled - 1
        ? currentColor
        : pieceColor;
    for (var k = 0; k < pieces; k++) {
      final double part = switch (sweep) {
        final s? => (s * pieces - k).clamp(0.0, 1.0),
        null => k < filled ? 1.0 : 0.0,
      };
      if (part <= 0) continue;
      canvas.drawArc(
        rect,
        top + k * piece,
        piece * part,
        true,
        Paint()..color = colorOf(k),
      );
    }
    // The gaps between the pieces.
    final gap = Paint()
      ..color = backgroundColor
      ..strokeWidth = radius * 0.06;
    for (var k = 0; k < pieces; k++) {
      final angle = top + k * piece;
      canvas.drawLine(
        center,
        center + Offset(math.cos(angle), math.sin(angle)) * inner,
        gap,
      );
    }
    canvas.drawCircle(
      center,
      inner,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = border,
    );
    canvas.drawCircle(center, radius * 0.42, Paint()..color = backgroundColor);
  }

  @override
  bool shouldRepaint(BeatPiePainter old) =>
      old.pieces != pieces ||
      old.filled != filled ||
      old.flow != flow ||
      old._sweep != _sweep ||
      old.beatColor != beatColor ||
      old.pieceColor != pieceColor ||
      old.currentColor != currentColor ||
      old.offColor != offColor ||
      old.backgroundColor != backgroundColor ||
      old.borderColor != borderColor;
}

/// The count-in over the page (ADR-0026): large numbers and the bar; takes
/// no taps and fades out after the count-in.
class CountInOverlay extends StatefulWidget {
  const CountInOverlay({super.key});

  @override
  State<CountInOverlay> createState() => _CountInOverlayState();
}

class _CountInOverlayState extends _BeatState<CountInOverlay> {
  @override
  int? get index => null;

  @override
  double get litFor => 0.5;

  @override
  Widget build(BuildContext context) {
    final beat = LiveBeatScope.of(context);
    final p = position;
    final show =
        beat != null && beat.settings.showBeat && p != null && p.inCountIn;
    final theme = Theme.of(context);
    final one =
        theme.extension<StageColors>()?.chord ?? theme.colorScheme.tertiary;
    return IgnorePointer(
      // A layer of its own: the page below is not painted again with
      // every number (#2020).
      child: RepaintBoundary(
        child: AnimatedOpacity(
          opacity: show ? 1 : 0,
          duration: shortAnimation,
          child: !show
              ? const SizedBox.expand()
              : ColoredBox(
                  color: theme.colorScheme.surface.withValues(alpha: 0.85),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          child: Text(
                            '${p.beat + 1}',
                            key: const Key('count-in-number'),
                            style: theme.textTheme.displayLarge?.copyWith(
                              fontSize: 200,
                              fontWeight: FontWeight.w800,
                              color: p.beat == 0
                                  ? one
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          AppLocalizations.of(context)
                              .countInBar(p.bar + 1, p.countInBars),
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// The edge of the screen flashes on each beat, the 1 in the chord colour
/// of the stage (drums, ADR-0026); for the corner of the eye.
class EdgeFlash extends StatefulWidget {
  const EdgeFlash({super.key});

  @override
  State<EdgeFlash> createState() => _EdgeFlashState();
}

class _EdgeFlashState extends _BeatState<EdgeFlash> {
  @override
  int? get index => null;

  @override
  double get litFor => 0.2;

  @override
  Widget build(BuildContext context) {
    final beat = LiveBeatScope.of(context);
    final p = position;
    final on =
        beat != null &&
        beat.settings.showEdgeFlash &&
        p != null &&
        p.phase < litFor;
    final theme = Theme.of(context);
    final one =
        theme.extension<StageColors>()?.chord ?? theme.colorScheme.tertiary;
    return IgnorePointer(
      // A layer of its own: the page below is not painted again with
      // every flash (#2020).
      child: RepaintBoundary(
        child: DecoratedBox(
          key: on ? const Key('edge-flash-on') : null,
          decoration: BoxDecoration(
            border: on
                ? Border.all(
                    color: p.beat == 0 ? one : theme.colorScheme.primary,
                    width: 10,
                  )
                : null,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Tempo on stage in the control bar: slower, faster, tap tempo, back to
/// the song's tempo, start and stop; with [onAdjust] also the song's
/// personal grouping and subdivisions of the click (#698), which are
/// stored, unlike the tempo on stage.
class StageTempoControls extends StatelessWidget {
  const StageTempoControls({super.key, required this.index, this.onAdjust});

  final int index;
  final Future<void> Function(SongOverlay Function(SongOverlay))? onAdjust;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final beat = LiveBeatScope.of(context);
    if (beat == null || !beat.canBeat(index)) return const SizedBox.shrink();
    final tempo = beat.tempoOf(index)!;
    final running = beat.isRunning(index);
    final adjust = onAdjust;
    final songMeter = beat.songMeterOf(index);
    return Row(
      key: const Key('stage-tempo-controls'),
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('tempo-slower'),
          tooltip: l10n.tempoSlower,
          icon: const Icon(Icons.remove),
          onPressed: () => beat.nudge(index, -1),
        ),
        SizedBox(
          width: 88,
          child: Text(
            tempoText(l10n, tempo, songMeter),
            key: const Key('stage-tempo-value'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          key: const Key('tempo-faster'),
          tooltip: l10n.tempoFaster,
          icon: const Icon(Icons.add),
          onPressed: () => beat.nudge(index, 1),
        ),
        TextButton(
          key: const Key('tempo-tap'),
          onPressed: () => beat.tap(index),
          child: Text(l10n.tapTempo),
        ),
        if (beat.tempoChanged(index))
          IconButton(
            key: const Key('tempo-reset'),
            tooltip: l10n.tempoReset,
            icon: const Icon(Icons.undo),
            onPressed: () => beat.resetTempo(index),
          ),
        TouchTime(
          clock: beat.metronome.touchTime,
          builder: (context, take) => IconButton(
            key: const Key('beat-toggle'),
            tooltip: running ? l10n.beatStop : l10n.beatStart,
            icon: Icon(
              running ? Icons.stop_circle_outlined : Icons.timer_outlined,
            ),
            onPressed: () => beat.toggle(index, tappedAt: take()),
          ),
        ),
        if (adjust != null && songMeter.groupingChoices().isNotEmpty)
          ClickGroupingPicker(
            songMeter: songMeter,
            grouping: beat.groupingChoiceOf(index),
            compact: true,
            onChanged: (grouping) =>
                adjust((o) => o.copyWith(clickGrouping: Value(grouping))),
          ),
        if (adjust != null &&
            (beat.settings.usesClickSubdivision ||
                beat.subdivisionChoiceOf(index) != null))
          ClickSubdivisionPicker(
            meter: beat.meterOf(index),
            subdivision: beat.subdivisionChoiceOf(index),
            setting: beat.settings.clickSubdivision,
            compact: true,
            onChanged: (subdivision) =>
                adjust((o) => o.copyWith(clickSubdivision: Value(subdivision))),
          ),
        if (adjust != null &&
            (beat.settings.playClick || beat.accentChoiceOf(index) != null))
          ClickAccentPicker(
            accent: beat.accentChoiceOf(index),
            setting: beat.settings.clickAccent,
            compact: true,
            onChanged: (accent) =>
                adjust((o) => o.copyWith(clickAccent: Value(accent))),
          ),
      ],
    );
  }
}

/// The stage of the drummer below the wide layout (ADR-0026; phones and
/// tablets in portrait): above, the beat of the current song large; below,
/// the set with tempo and time signature of each song. A tap on an item of
/// the set turns to it. In landscape ([Axis.horizontal]) the beat on the
/// left and the set on the right. Wide stages show the beat as a band
/// instead (`LiveStageLayout`, #1719). With a [songMap] and [onView] (small screens,
/// #952), a segmented button switches the set for the song map of the
/// current song; the beat stays.
class DrumPanel extends StatelessWidget {
  const DrumPanel({
    super.key,
    required this.items,
    required this.current,
    required this.onSelect,
    this.direction = Axis.vertical,
    this.view = DrumPanelView.set,
    this.onView,
    this.onControls,
    this.songMap,
    this.fontScale = 1.0,
  });

  final List<LiveItem> items;
  final int current;
  final ValueChanged<int> onSelect;

  /// Beat and set one above the other or side by side.
  final Axis direction;

  /// Whether the set or the [songMap] is shown beside the beat.
  final DrumPanelView view;

  /// Switches between the set and the song map; without it, only the set.
  final ValueChanged<DrumPanelView>? onView;

  /// Shows or hides the live controls: the beat area takes no page taps and
  /// a long set leaves no empty area for them (#2010).
  final VoidCallback? onControls;

  /// The song map of the current song, shown for [DrumPanelView.songMap].
  final Widget? songMap;

  /// The font scale of the drummer view for the set list (#1757).
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final set = DrumSetList(
      items: items,
      current: current,
      onSelect: onSelect,
      fontScale: fontScale,
    );
    final onView = this.onView;
    final songMap = this.songMap;
    // Above each other (phones in portrait, the panel of tablets) the beat
    // takes a third of the height, the set or the song map two thirds
    // (#961, #965, #968); the beat scales down to fit.
    final listRoom = direction == Axis.vertical;
    return Flex(
      key: const Key('drum-panel'),
      direction: direction,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LargeBeat(
            index: current,
            atBottom: direction == Axis.horizontal,
          ),
        ),
        if (direction == Axis.vertical)
          const Divider(height: 1)
        else
          const VerticalDivider(width: 1),
        Expanded(
          flex: listRoom ? 2 : 1,
          child: onView == null
              ? set
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: _DrumPanelSwitch(view: view, onView: onView),
                          ),
                          if (onControls case final onControls?) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              key: const Key('drum-panel-controls'),
                              tooltip: l10n.liveZoneControls,
                              onPressed: onControls,
                              icon: const Icon(Icons.tune),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: view == DrumPanelView.set
                          ? set
                          : songMap ?? const SizedBox.shrink(),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// The switch between the set and the song map; without icons where the
/// labels need the room (small phones).
class _DrumPanelSwitch extends StatelessWidget {
  const _DrumPanelSwitch({required this.view, required this.onView});

  final DrumPanelView view;
  final ValueChanged<DrumPanelView> onView;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final icons = constraints.maxWidth >= 340;
        return SegmentedButton<DrumPanelView>(
          key: const Key('drum-panel-view'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: DrumPanelView.set,
              icon: icons ? const Icon(Icons.queue_music) : null,
              label: Text(l10n.drumPanelSet),
            ),
            ButtonSegment(
              value: DrumPanelView.songMap,
              icon: icons ? const Icon(Icons.view_agenda_outlined) : null,
              label: Text(l10n.drumPanelSongMap),
            ),
          ],
          selected: {view},
          onSelectionChanged: (s) => onView(s.single),
        );
      },
    );
  }
}

/// The area of the large beat as one button (#2010): a touch anywhere in it
/// starts or stops the beat of the item [index], so a drummer hits it while
/// playing. It never turns a page; without a beat to start it does nothing.
///
/// It acts when the finger comes down, so a hasty, smeared tap counts too,
/// and ignores a second touch within [guard]. On the web it acts on the tap:
/// browsers unlock the audio only then.
class BeatToggleArea extends StatefulWidget {
  const BeatToggleArea({
    super.key,
    required this.index,
    required this.child,
    this.atBottom = false,
  });

  final int index;
  final Widget child;

  /// The area reaches the bottom of the stage, where holding the progress
  /// bar jumps in the set (#979): there it acts on the tap, not on the
  /// touch.
  final bool atBottom;

  /// A second touch within this time is a bounce or a double tap.
  static const guard = Duration(milliseconds: 500);

  @override
  State<BeatToggleArea> createState() => _BeatToggleAreaState();
}

class _BeatToggleAreaState extends State<BeatToggleArea> {
  Timer? _guard;

  /// The current touch was handled when it came down.
  bool _handled = false;

  @override
  void didUpdateWidget(BeatToggleArea old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _guard?.cancel();
  }

  @override
  void dispose() {
    _guard?.cancel();
    super.dispose();
  }

  /// When the finger came down, for a touch that acts on the tap.
  Duration? _downAt;

  void _toggle(LiveBeat beat) {
    final tappedAt = _downAt;
    _downAt = null;
    if (_guard?.isActive ?? false) return;
    _guard = Timer(BeatToggleArea.guard, () {});
    unawaited(beat.toggle(widget.index, tappedAt: tappedAt));
  }

  void _onDown(PointerDownEvent event, LiveBeat beat) {
    _downAt = beat.metronome.touchTime();
    final height = context.size?.height ?? 0;
    _handled =
        !kIsWeb &&
        event.buttons == kPrimaryButton &&
        !(widget.atBottom &&
            event.localPosition.dy > height - SetProgressScrubber.touchHeight);
    if (_handled) _toggle(beat);
  }

  @override
  Widget build(BuildContext context) {
    final beat = LiveBeatScope.of(context);
    if (beat == null || !beat.canBeat(widget.index)) {
      // Takes the taps, so none turns a page by surprise.
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () {},
        child: widget.child,
      );
    }
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final running = beat.isRunning(widget.index);
    return Semantics(
      container: true,
      button: true,
      label: running ? l10n.beatStop : l10n.beatStart,
      onTap: () => _toggle(beat),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Listener(
          onPointerDown: (event) => _onDown(event, beat),
          child: GestureDetector(
            key: const Key('large-beat-toggle'),
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: () {
              if (!_handled) _toggle(beat);
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: running ? scheme.primary : scheme.outlineVariant,
                        width: running ? 4 : 2,
                      ),
                    ),
                  ),
                ),
                widget.child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What a touch on the beat area does, in the look of a button; the whole
/// [BeatToggleArea] around it takes the touch.
class _BeatToggleLabel extends StatelessWidget {
  const _BeatToggleLabel({required this.running, required this.large});

  final bool running;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = running ? scheme.onPrimary : scheme.onSecondaryContainer;
    return ExcludeSemantics(
      child: Container(
        height: large ? 64 : 40,
        padding: EdgeInsets.symmetric(horizontal: large ? 24 : 16),
        decoration: ShapeDecoration(
          color: running ? scheme.primary : scheme.secondaryContainer,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              running ? Icons.stop : Icons.play_arrow,
              size: large ? 32 : 24,
              color: color,
            ),
            const SizedBox(width: 8),
            Text(
              running ? l10n.beatStop : l10n.beatStart,
              style:
                  (large
                          ? theme.textTheme.titleLarge
                          : theme.textTheme.titleMedium)
                      ?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// The beat of the current song, large (ADR-0026): tempo, time signature
/// and grouping, the dots and start/stop. One above the other in the drum
/// panel; side by side as the [band] across the top of the wide stage
/// (#1719). The dots are as large as the room allows, in width and height,
/// so they can be read from the drum kit. All of it is the button that
/// starts and stops the beat ([BeatToggleArea], #2010).
class LargeBeat extends StatelessWidget {
  const LargeBeat({
    super.key,
    required this.index,
    this.band = false,
    this.atBottom = false,
  });

  final int index;

  /// Side by side: tempo, dots and start in one row.
  final bool band;

  /// Reaches the bottom of the stage ([BeatToggleArea.atBottom]).
  final bool atBottom;

  @override
  Widget build(BuildContext context) => BeatToggleArea(
    index: index,
    atBottom: atBottom,
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final beat = LiveBeatScope.of(context);
    final tempo = beat?.tempoOf(index);
    if (beat == null || tempo == null) {
      return Center(
        child: Text(l10n.songMapNoTempo, style: theme.textTheme.titleMedium),
      );
    }
    final meter = beat.meterOf(index);
    final running = beat.isRunning(index);
    final tempoLabel = tempoText(l10n, tempo, meter);
    final tempoWidget = Text(
      beat.tempoChanged(index) ? '$tempoLabel *' : tempoLabel,
      style:
          (band ? theme.textTheme.displayMedium : theme.textTheme.displaySmall)
              ?.copyWith(fontWeight: FontWeight.w800),
    );
    final meterText = Text(
      [meter.toString(), ?meter.groupingLabel].join('  ·  '),
      style: band
          ? theme.textTheme.headlineMedium
          : theme.textTheme.headlineSmall,
    );
    final toggle = beat.canBeat(index)
        ? _BeatToggleLabel(running: running, large: band)
        : null;
    final units = BeatDots.widthFactor(
      meter,
      steps: beat.shownStepsOf(index),
      style: beat.shownStyle,
    );
    final wantsBall = beat.shownStyle == BeatSubdivisionStyle.ball;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (band) {
          // The dots take the middle of the band: as wide as half the
          // stage allows, as high as most of the band.
          // The ball needs its arc above the dots (#1746).
          final ballSize = math.min(
            constraints.maxWidth * 0.5 / units,
            constraints.maxHeight * 0.8 / (1.3 + BeatDots.ballArcUnits),
          );
          final ball = wantsBall && ballSize >= BeatDots.minBallSize;
          final size = ball
              ? ballSize.clamp(16.0, 200.0)
              : math
                    .min(
                      constraints.maxWidth * 0.5 / units,
                      constraints.maxHeight * 0.55,
                    )
                    .clamp(16.0, 200.0);
          return Padding(
            key: const Key('large-beat'),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Row(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [tempoWidget, meterText],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: BeatDots(
                        index: index,
                        size: size,
                        panel: true,
                        ball: ball,
                      ),
                    ),
                  ),
                ),
                ?toggle,
              ],
            ),
          );
        }
        // As large as the width allows for the dots of the bar, and as a
        // part of the height; scaled down where the height is short, e.g.
        // a third of a small phone beside the song map (#961).
        final ballSize = math.min(
          (constraints.maxWidth - 32) / units,
          constraints.maxHeight * 0.45 / (1.3 + BeatDots.ballArcUnits),
        );
        final ball = wantsBall && ballSize >= BeatDots.minBallSize;
        final size = ball
            ? ballSize.clamp(16.0, 160.0)
            : math
                  .min(
                    (constraints.maxWidth - 32) / units,
                    constraints.maxHeight * 0.35,
                  )
                  .clamp(16.0, 160.0);
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                key: const Key('large-beat'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  tempoWidget,
                  meterText,
                  const SizedBox(height: 16),
                  BeatDots(index: index, size: size, panel: true, ball: ball),
                  const SizedBox(height: 16),
                  ?toggle,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The set of the drummer (ADR-0026): title, tempo and time signature per
/// item, large enough to be read from the drum kit (#1719); the current
/// item highlighted. A tap turns to an item.
class DrumSetList extends StatelessWidget {
  const DrumSetList({
    super.key,
    required this.items,
    required this.current,
    required this.onSelect,
    this.fontScale = 1.0,
  });

  final List<LiveItem> items;
  final int current;
  final ValueChanged<int> onSelect;

  /// The font scale of the drummer view (#1757).
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final beat = LiveBeatScope.of(context);
    TextStyle? scaled(TextStyle? style) => style?.copyWith(
      fontSize: style.fontSize == null ? null : style.fontSize! * fontScale,
    );
    final large = scaled(theme.textTheme.headlineMedium);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Narrow lists (phones in portrait) put tempo and time signature
        // below the title, so the title keeps its room.
        final beside = constraints.maxWidth >= _detailsBeside;
        return ListView.builder(
          key: const Key('drum-set-list'),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final item = items[i];
            final selected = i == current;
            final tempo = item.song == null ? null : beat?.tempoOf(i);
            final details = [
              if (tempo != null) tempoText(l10n, tempo, beat!.meterOf(i)),
              if (item.song != null && beat != null) '${beat.meterOf(i)}',
            ].join(' · ');
            final weight = selected ? FontWeight.w800 : FontWeight.w500;
            final detailsText = details.isEmpty
                ? null
                : Text(
                    details,
                    style:
                        (beside ? large : scaled(theme.textTheme.headlineSmall))
                            ?.copyWith(fontWeight: weight),
                  );
            return ListTile(
              key: Key('drum-set-$i'),
              selected: selected,
              selectedTileColor: theme.colorScheme.secondaryContainer,
              selectedColor: theme.colorScheme.onSecondaryContainer,
              minVerticalPadding: 12,
              leading: Text(
                '${i + 1}',
                style: large?.copyWith(fontWeight: weight),
              ),
              title: Text(
                item.title(l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: large?.copyWith(
                  fontWeight: weight,
                  fontStyle: item.song == null ? FontStyle.italic : null,
                ),
              ),
              subtitle: beside ? null : detailsText,
              trailing: beside ? detailsText : null,
              onTap: () => onSelect(i),
            );
          },
        );
      },
    );
  }
}

/// Minimum width of the drum set list for tempo and time signature beside
/// the title.
const _detailsBeside = 480.0;
