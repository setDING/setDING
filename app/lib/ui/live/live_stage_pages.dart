import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../theme.dart';
import 'live_chordpro_page.dart';
import 'live_item.dart';
import 'live_preparation.dart';
import 'live_renew.dart';
import 'live_reorder.dart';
import 'pdf_spread_view.dart';
import 'set_progress_bar.dart';
import 'song_page_controller.dart';

/// Where each item of live mode stands (scroll offset, page of the song,
/// PDF page or spread) and how a turn moves on (ADR-0007): within the item
/// first, then to the next or previous one. Feeds the progress bar.
class LiveStagePages {
  LiveStagePages({
    required this.items,
    required int initialIndex,
    required this._current,
    required this._preparation,
    required this._step,
    required this._turnSlide,
    required this._onSongPage,
    required this._onEnd,
  }) : pageView = PageController(initialPage: initialIndex);

  /// The items of live mode as shown.
  final List<LiveItem> items;

  /// The pages of the set.
  final PageController pageView;

  /// The item on stage.
  int get current => _current();
  final int Function() _current;
  final LivePreparation _preparation;

  /// How far a turn scrolls, as a part of the screen.
  final double Function() _step;

  /// Lets the projection take a turn first (#1181); true when it did.
  final bool Function({required bool forward}) _turnSlide;

  /// The page of the song [index] changed.
  final void Function(int index) _onSongPage;

  /// A forward turn found nothing more to turn to: the end of the last
  /// item (#1657).
  final VoidCallback _onEnd;

  final _scroll = <int, ScrollController>{};
  final _pdf = <int, PdfViewerController>{};
  final _spread = <int, PdfSpreadController>{};
  final _fit = <int, LiveFitController>{};
  final _songPages = <int, SongPageController>{};
  bool _disposed = false;

  /// Whether a turn goes to the next song, never scrolls (drummer mode,
  /// ADR-0026): on phones, and in the drum panel while it shows the set
  /// (#974).
  bool compact = false;

  /// The scroll controller of item [index], if it was built.
  ScrollController? scroll(int index) => _scroll[index];

  /// The page controller of song [index], if it was built.
  SongPageController? songPage(int index) => _songPages[index];

  // Every position of a song (scroll offset, page, PDF page or spread)
  // moves the progress bar.
  ScrollController scrollFor(int index) => _scroll.putIfAbsent(
    index,
    () => ScrollController()..addListener(scheduleProgress),
  );
  PdfViewerController pdfFor(int index) => _pdf.putIfAbsent(index, () {
    final controller = PdfViewerController()..addListener(scheduleProgress);
    controller.visibleRenderState.addListener(scheduleProgress);
    return controller;
  });
  PdfSpreadController spreadFor(int index) => _spread.putIfAbsent(
    index,
    () => PdfSpreadController()..addListener(scheduleProgress),
  );
  LiveFitController fitFor(int index) =>
      _fit.putIfAbsent(index, LiveFitController.new);
  SongPageController songPageFor(int index) =>
      _songPages.putIfAbsent(index, () {
        final controller = SongPageController()..addListener(scheduleProgress);
        // Looked up at each change: the item may have moved (#1732).
        return controller..addListener(() {
          for (final e in _songPages.entries) {
            if (identical(e.value, controller)) return _onSongPage(e.key);
          }
        });
      });

  /// An item moved (#1732): its controllers move with it, so it keeps its
  /// place in the song. The caller moves the page view to the item on
  /// stage.
  void move(LiveMove move) {
    moveInMap(_scroll, move);
    moveInMap(_pdf, move);
    moveInMap(_spread, move);
    moveInMap(_fit, move);
    moveInMap(_songPages, move);
    scheduleProgress();
  }

  /// The items were renewed (ADR-0089): the controllers go to where [to]
  /// says their item stands now, those of items that are gone are disposed
  /// once their pages are.
  void renew(int? Function(int index) to) {
    final gone = <ChangeNotifier>[
      ...renewMap<ScrollController>(_scroll, to),
      ...renewMap<PdfSpreadController>(_spread, to),
      ...renewMap<SongPageController>(_songPages, to),
    ];
    renewMap(_pdf, to);
    renewMap(_fit, to);
    if (gone.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final controller in gone) {
          controller.dispose();
        }
      });
    }
    scheduleProgress();
  }

  /// Shows item [index] after the items changed, without a turn; there are
  /// [length] now.
  void place(int index, {required int length}) {
    if (!pageView.hasClients || pageView.page?.round() == index) return;
    final position = pageView.position;
    final end = (length - 1) * position.viewportDimension;
    // The page view learns of new items only with the next frame and would
    // go back to its old end until then.
    if (end > position.maxScrollExtent) {
      position.applyContentDimensions(position.minScrollExtent, end);
    }
    pageView.jumpToPage(index);
  }

  /// Whether a turn to another item is still moving.
  bool get turning =>
      pageView.hasClients && pageView.position.isScrollingNotifier.value;

  /// Runs [then] once the turn under way has ended.
  void afterTurn(VoidCallback then) {
    final moving = pageView.position.isScrollingNotifier;
    late final VoidCallback listener;
    listener = () {
      if (moving.value) return;
      moving.removeListener(listener);
      // Not within the scrolling that ends now.
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => then())
        ..ensureVisualUpdate();
    };
    moving.addListener(listener);
  }

  /// Where the set and the current song stand, for the progress bar and the
  /// bottom bar
  /// (ADR-0007).
  late final progress = ValueNotifier<StageProgress>((
    index: current,
    pages: 1,
    page: 0,
    scroll: null,
  ));
  bool _progressScheduled = false;

  /// Updates [progress] after the frame, once the song is laid out (the
  /// scroll extent and the PDF pages are known only then).
  void scheduleProgress() {
    if (_progressScheduled) return;
    _progressScheduled = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _progressScheduled = false;
        if (!_disposed) progress.value = currentProgress();
      })
      ..ensureVisualUpdate();
  }

  /// The position within the current item, in the order [next] turns.
  StageProgress currentProgress() {
    StageProgress pages(int count, int page) =>
        (index: current, pages: count, page: page, scroll: null);
    // Small screens of the drummer mode turn songs, never pages.
    if (items[current].song == null || compact) return pages(1, 0);
    final sc = _scroll[current];
    if (sc != null && sc.hasClients && sc.position.hasContentDimensions) {
      final pos = sc.position;
      if (pos.maxScrollExtent > 2) {
        // Seen so far: up to the bottom of the screen, in steps of 1 %.
        final seen =
            (pos.pixels + pos.viewportDimension) /
            (pos.maxScrollExtent + pos.viewportDimension);
        return (
          index: current,
          pages: 1,
          page: 0,
          scroll: (seen.clamp(0.0, 1.0) * 100).round() / 100,
        );
      }
    }
    final songPages = _songPages[current];
    if (songPages != null && songPages.count > 1) {
      return pages(songPages.count, songPages.page);
    }
    final spread = _spread[current];
    if (spread != null && spread.isReady) {
      return pages(spread.spreadCount, spread.spread);
    }
    final pdf = _pdf[current];
    if (pdf != null && pdf.isReady) {
      return pages(pdf.pageCount, (pdf.pageNumber ?? 1) - 1);
    }
    return pages(1, 0);
  }

  void next() {
    if (_turnSlide(forward: true)) return;
    // Small screens show no song (ADR-0026): every turn is a song.
    if (compact) {
      if (current < items.length - 1) {
        jumpTo(current + 1);
      } else {
        _onEnd();
      }
      return;
    }
    final sc = _scroll[current];
    if (sc != null && sc.hasClients) {
      final pos = sc.position;
      if (pos.pixels < pos.maxScrollExtent - 2) {
        sc.animateTo(
          math.min(
            pos.pixels + pos.viewportDimension * _step(),
            pos.maxScrollExtent,
          ),
          duration: shortAnimation,
          curve: Curves.easeOut,
        );
        return;
      }
    }
    if (_songPages[current]?.next() ?? false) return;
    if (_spread[current]?.next() ?? false) return;
    final pdf = _pdf[current];
    if (pdf != null && pdf.isReady) {
      final page = pdf.pageNumber ?? 1;
      if (page < pdf.pageCount) {
        unawaited(pdf.goToPage(pageNumber: page + 1));
        return;
      }
    }
    if (current < items.length - 1) {
      // The next song starts at its first page. It is built already, unless
      // the turns are faster than the preparation.
      _songPages[current + 1]?.first();
      _preparation.complete(current + 1);
      pageView.nextPage(duration: pageAnimation, curve: Curves.easeOut);
    } else {
      _onEnd();
    }
  }

  void previous() {
    if (_turnSlide(forward: false)) return;
    if (compact) {
      if (current > 0) jumpTo(current - 1);
      return;
    }
    final sc = _scroll[current];
    if (sc != null && sc.hasClients && sc.position.pixels > 2) {
      final pos = sc.position;
      sc.animateTo(
        math.max(pos.pixels - pos.viewportDimension * _step(), 0),
        duration: shortAnimation,
        curve: Curves.easeOut,
      );
      return;
    }
    if (_songPages[current]?.previous() ?? false) return;
    if (_spread[current]?.previous() ?? false) return;
    final pdf = _pdf[current];
    if (pdf != null && pdf.isReady && (pdf.pageNumber ?? 1) > 1) {
      unawaited(pdf.goToPage(pageNumber: pdf.pageNumber! - 1));
      return;
    }
    if (current > 0) {
      _preparation.complete(current - 1);
      pageView.previousPage(duration: pageAnimation, curve: Curves.easeOut);
    }
  }

  /// Turns to item [target] of the set at once (set overview, set list of
  /// the wide song map).
  void jumpTo(int target) {
    if (target == current) return;
    _preparation.complete(target);
    pageView.jumpToPage(target);
  }

  void dispose() {
    _disposed = true;
    pageView.dispose();
    progress.dispose();
    for (final c in _scroll.values) {
      c.dispose();
    }
    for (final c in _spread.values) {
      c.dispose();
    }
    for (final c in _songPages.values) {
      c.dispose();
    }
  }
}

/// The controllers a page needs that is only laid out to fit its song ahead
/// ([LivePreparation.warming]): it builds no song, so they stay unused.
class WarmControllers {
  final scroll = ScrollController();
  final pdf = PdfViewerController();
  final spread = PdfSpreadController();
  final fit = LiveFitController();
  final songPage = SongPageController();

  void dispose() {
    scroll.dispose();
    spread.dispose();
    songPage.dispose();
  }
}
