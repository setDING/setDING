import 'dart:async';
import 'dart:developer' show Timeline;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../render/song_view.dart';
import 'live_renew.dart';
import 'live_reorder.dart';

/// How far a page of live mode is built (issue #296, ADR-0007).
///
/// A page starts as an empty placeholder. [LivePreparation] builds the
/// neighbours of the current page in idle time, in steps that each fit into
/// a frame: first the header, then the fit (outside of frames, see
/// [pending]), then the song a few lines per frame ([body]). The page on
/// stage and the target of a turn are always [complete].
class PagePreparation extends ChangeNotifier {
  PagePreparation({this.warmOnly = false});

  /// A page that is only built to fit its song ahead, never shown
  /// ([LivePreparation.warming]): it builds no song.
  final bool warmOnly;

  bool _started = false;
  bool _complete = false;
  bool _onStage = false;
  VoidCallback? _onPending;
  VoidCallback? _onMiss;

  /// Something of the page is built; otherwise it is an empty placeholder.
  bool get started => _started;

  /// Everything is built, as if the page had been built at once.
  bool get complete => _complete;

  /// The blocks of the song body that are built.
  final body = BodyProgress();

  /// Whether the page fits its song in the frame that needs it: the page
  /// on stage and the target of a turn. Its neighbours wait for a step
  /// outside of frames, also when they were complete before (a rotation,
  /// another font size).
  bool get fitsAtOnce => _complete && _onStage;

  /// Whether the page still reads its data, so its layout cannot say yet
  /// whether there is work [pending]. Set by the page.
  bool loading = false;
  int _waits = 0;

  /// Steps a page is waited for while it is [loading].
  static const _maxWaits = 60;

  /// Whether a step waits for the page to read its data.
  bool get _wait => loading && ++_waits <= _maxWaits;

  /// Work the page needs before it can be built further (fitting the song):
  /// run by [LivePreparation] outside of frames. Set while the page is laid
  /// out ([later]); the page shows nothing below the header until it has
  /// run.
  VoidCallback? pending;

  /// The page needs [work] before it can be built further; called while
  /// it is laid out.
  void later(VoidCallback work) {
    pending = work;
    body.total = null;
    // A page that was built already takes the step again.
    _complete = false;
    _onPending?.call();
  }

  /// The page on stage found no fit and measured the song in its frame:
  /// the fits of the other songs are probably missing too.
  void missed() => _onMiss?.call();

  /// Whether the page is built (it listens).
  bool get _mounted => hasListeners;

  void _changed() => notifyListeners();

  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }
}

/// Prepares the pages of live mode around the current one (issue #296,
/// ADR-0007): the direct neighbours are built before the next turn, but not
/// in the frames of a turn animation, where a long frame would be a visible
/// stutter.
///
/// The work runs when no animation is running, one step per frame: a step
/// starts a page (its header), runs its fit (outside of frames, it measures
/// every line of the song), or builds the next [linesPerStep] lines of its
/// song. Pages that are no neighbours any more are kept until idle time and
/// then taken down the same way, so the frames of a turn neither build nor
/// dispose a song. [complete] builds a page at once, for the page a turn
/// goes to: if the musician turns faster than the preparation, the turn
/// still shows the whole song.
class LivePreparation {
  LivePreparation({
    required this._length,
    required int current,
    this.linesPerStep = 4,
    this.warmAhead = false,
  }) : _current = current {
    complete(current);
  }

  /// Number of pages.
  int get length => _length;
  int _length;

  /// Whether the songs further away are fitted ahead ([warming]); the live
  /// screen builds the page for it.
  final bool warmAhead;

  /// Lines of a song built (or taken down) per step and frame.
  final int linesPerStep;

  int _current;
  final _pages = <int, PagePreparation>{};
  bool _scheduled = false;
  bool _disposed = false;

  /// Lines of a body that is complete.
  static const _all = 1 << 30;

  /// The preparation of page [index].
  PagePreparation operator [](int index) => _pages.putIfAbsent(
    index,
    () => PagePreparation()
      .._onPending = _schedule
      .._onMiss = _rewarm,
  );

  /// The page whose song is fitted ahead, or null: after the neighbours,
  /// the songs of the whole set are fitted one by one, the nearest first,
  /// so a jump from the set list finds its fit (#2023). The live screen
  /// builds this page with [warmPage] where it is laid out like the page
  /// on stage, but not shown.
  final warming = ValueNotifier<int?>(null);

  /// The preparation of the page [warming].
  late final warmPage = PagePreparation(warmOnly: true)
    .._started = true
    .._onPending = _schedule;

  final _warmed = <int>{};
  void _rewarm() {
    if (_warmed.isEmpty) return;
    _warmed.clear();
    _schedule();
  }

  int? _nextWarm() {
    if (!warmAhead) return null;
    for (var d = 2; d < length; d++) {
      for (final i in [_current + d, _current - d]) {
        if (i >= 0 && i < length && !_warmed.contains(i)) return i;
      }
    }
    return null;
  }

  void _endWarm({required bool done}) {
    if (done) _warmed.add(warming.value!);
    warmPage
      ..pending = null
      ..loading = false
      .._waits = 0;
    warming.value = null;
  }

  /// Does one step of fitting the songs further away; with [dryRun] only
  /// tells whether there is one.
  bool _warmStep({bool dryRun = false}) {
    final index = warming.value;
    if (index == null) {
      final next = _nextWarm();
      if (next == null) return false;
      if (dryRun) return true;
      warming.value = next;
      return true;
    }
    if (dryRun) return true;
    if (wanted(index)) {
      // A neighbour now: prepared as one.
      _endWarm(done: false);
    } else if (warmPage.pending case final work?) {
      warmPage.pending = null;
      Timeline.timeSync('LivePreparation.warm', work);
      _endWarm(done: true);
    } else if (!warmPage._wait) {
      // Nothing to fit (a marker, a PDF, a fit that is there already).
      _endWarm(done: true);
    }
    return true;
  }

  /// The page on stage is now [index]: it is built at once, its neighbours
  /// are prepared in idle time and pages further away taken down.
  void focus(int index) {
    _current = index;
    for (final e in _pages.entries) {
      if (e.key != index) e.value._onStage = false;
    }
    complete(index);
    _schedule();
  }

  /// Builds page [index] at once (the page on stage or a turn's target).
  void complete(int index) {
    final page = this[index];
    page._onStage = true;
    if (page._complete) return;
    // Timeline marker for profiling (docs/development/performance.md): a
    // page built at once, not prepared in idle time.
    Timeline.instantSync(
      'LivePreparation.complete',
      arguments: {'index': '$index', 'started': '${page._started}'},
    );
    page
      .._started = true
      .._complete = true
      ..pending = null;
    page.body.value = _all;
    page._changed();
    _schedule();
  }

  /// An item moved (#1732): its preparation moves with it; [current] is
  /// the page on stage afterwards. New neighbours are prepared, pages no
  /// longer next to it taken down, in idle time.
  void move(LiveMove move, int current) {
    moveInMap(_pages, move);
    if (warming.value != null) _endWarm(done: false);
    _warmed.clear();
    focus(current);
  }

  /// The items were renewed (ADR-0089): there are [length] now, each
  /// standing where [to] says, [current] on stage. Every song is fitted
  /// ahead again; fits that are still right are found at once.
  void renew(
    int? Function(int index) to, {
    required int length,
    required int current,
  }) {
    if (warming.value != null) _endWarm(done: false);
    _warmed.clear();
    _length = length;
    final gone = renewMap(_pages, to);
    if (gone.isNotEmpty) {
      // Their pages still listen until the next frame.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        for (final page in gone) {
          page.dispose();
        }
      });
    }
    focus(current);
  }

  /// Whether [index] should be built: the page on stage and its neighbours.
  bool wanted(int index) => (index - _current).abs() <= 1;

  /// Whether some page still needs a step.
  bool get busy =>
      _pages.entries.any((e) => _stepFor(e.key, e.value, dryRun: true)) ||
      _warmStep(dryRun: true);

  void _schedule() {
    if (_scheduled || _disposed) return;
    _scheduled = true;
    final binding = SchedulerBinding.instance;
    binding.addPostFrameCallback((_) {
      if (_disposed) return;
      // Not while an animation runs (a turn): the next frame comes anyway.
      if (binding.transientCallbackCount > 0) {
        _scheduled = false;
        _schedule();
        return;
      }
      if (!busy) {
        _scheduled = false;
        return;
      }
      // Between frames, so a long fit is not part of a frame. A frame is
      // scheduled for the step's result (and for tests, which pump while a
      // frame is scheduled).
      Timer.run(() {
        _scheduled = false;
        if (_disposed) return;
        Timeline.timeSync('LivePreparation.step', step);
        if (busy) _schedule();
      });
      binding.scheduleFrame();
    });
    binding.ensureVisualUpdate();
  }

  /// Runs one step of the preparation; false when there was nothing to do.
  /// Neighbours first (the next page before the previous one), then pages
  /// to take down.
  @visibleForTesting
  bool step() {
    final order = [
      _current + 1,
      _current - 1,
      for (final i in _pages.keys)
        if (!wanted(i)) i,
    ];
    for (final i in order) {
      final page = _pages[i];
      if (page != null && _stepFor(i, page)) return true;
    }
    return _warmStep();
  }

  /// Does one step on page [index]; with [dryRun] only tells whether there
  /// is one.
  bool _stepFor(int index, PagePreparation page, {bool dryRun = false}) {
    // Only pages that are built (mounted) can make progress.
    if (!page._mounted && !(page._started && !wanted(index))) {
      return false;
    }
    if (index < 0 || index >= length) return false;
    final body = page.body;
    if (wanted(index)) {
      if (page._complete) return false;
      if (dryRun) return true;
      if (!page._started) {
        page._started = true;
        body.value = linesPerStep;
        page._changed();
      } else if (page.pending case final work?) {
        page.pending = null;
        work();
        page._changed();
      } else if (page._wait) {
        // The page tells what it needs once its data is read.
      } else if (body.total == null || body.value >= body.total!) {
        // All lines built (or nothing to build in steps, e.g. a PDF).
        page._complete = true;
        body.value = _all;
        return step();
      } else {
        body.value += linesPerStep;
      }
      return true;
    }
    if (!page._started) return false;
    if (dryRun) return true;
    // Taken down from the end, then released.
    page._complete = false;
    page.pending = null;
    final built = body.total == null
        ? 0
        : (body.value < body.total! ? body.value : body.total!);
    if (built > linesPerStep) {
      body.value = built - linesPerStep;
    } else {
      page._started = false;
      body
        ..value = 0
        ..total = null;
      page._changed();
    }
    return true;
  }

  void dispose() {
    _disposed = true;
    warming.dispose();
    warmPage.dispose();
    for (final page in _pages.values) {
      page.dispose();
    }
  }
}

/// A page of live mode as far as [preparation] says: an empty placeholder
/// until it is started. A started page is kept while it is taken down, also
/// when it is no longer in the page view's cache, so a turn never disposes
/// a song in its frames.
class PreparedPage extends StatefulWidget {
  const PreparedPage({
    super.key,
    required this.preparation,
    required this.child,
  });

  final PagePreparation preparation;
  final Widget child;

  @override
  State<PreparedPage> createState() => _PreparedPageState();
}

class _PreparedPageState extends State<PreparedPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => widget.preparation.started;

  @override
  void initState() {
    super.initState();
    widget.preparation.addListener(_changed);
  }

  @override
  void didUpdateWidget(PreparedPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preparation != widget.preparation) {
      oldWidget.preparation.removeListener(_changed);
      widget.preparation.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.preparation.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    setState(() {});
    updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.preparation.started
        ? widget.child
        : const SizedBox.expand(key: Key('live-page-placeholder'));
  }
}
