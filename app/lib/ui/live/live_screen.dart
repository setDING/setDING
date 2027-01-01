import 'dart:async';
import 'dart:math' as math;

import 'package:chordpro/chordpro.dart' show ChordView;
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../platform/stage_wake_lock.dart';
import '../../projection/projection_controller.dart';
import '../../projection/projection_token_store.dart';
import '../../sync/auth_providers.dart';
import '../../sync/sync_backend.dart' show BackendErrorKind;
import '../../sync/sync_controller.dart';
import '../account/sign_in_screen.dart' show backendErrorText;
import '../sync_hints.dart' show changesText;
import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../midi/live_midi_sender.dart';
import '../../midi/midi_connection.dart';
import '../introduction/introduction.dart';
import '../routes.dart' show AppPaths;
import '../../settings/settings.dart';
import '../../data/song_review.dart' show SongReportLocation;
import '../songs/song_reports.dart' show reportMistake;
import '../annotations/annotation_editor.dart';
import '../annotations/annotation_zoom.dart';
import '../annotations/annotation_toolbar.dart';
import '../render/render_cache.dart';
import '../widgets/dialogs.dart';
import 'live_midi_sheet.dart';
import 'live_chordpro_page.dart' show reserveLiveFits;
import 'live_preparation.dart';
import '../../audio/metronome.dart';
import '../../data/annotation_providers.dart';
import '../../data/set_providers.dart';
import '../../data/arrangement_providers.dart';
import '../../data/band_providers.dart';
import '../sets/band_key_action.dart';
import '../../data/song_providers.dart';
import '../../platform/web_client.dart';
import 'live_beat.dart';
import 'page_turner.dart';
import 'live_tap_zones.dart';
import 'live_theme.dart';
import 'live_top_bar.dart';
import 'set_progress_bar.dart';
import 'projection_bar.dart';
import 'live_control_bar.dart';
import 'live_clock.dart';
import 'live_hidden_parts.dart';
import 'live_info_bar.dart';
import 'live_item_page.dart';
import 'live_keys.dart';
import 'live_projection.dart';
import 'live_quick_button.dart';
import 'live_stage_layout.dart';
import 'live_stage_pages.dart';
import 'live_turn_area.dart';
import 'live_item.dart';
import 'live_loader.dart';
import 'live_renew.dart';
import 'live_reorder.dart';
import 'live_set_overview.dart';

export 'live_item.dart' show LiveItem;
export 'live_keys.dart' show beatLongPress;
export 'song_page_controller.dart' show SongPageController;

/// Performance mode (ADR-0007): full screen, screen stays on, page turning
/// by tap, swipe, page turner or keyboard. The items are loaded once when
/// live mode starts, so incoming changes never alter what is on stage; only
/// a sync the musician starts there loads them again (ADR-0089).
class LiveScreen extends ConsumerStatefulWidget {
  const LiveScreen({
    super.key,
    required this.items,
    this.initialIndex = 0,
    this.initialSongPage = 0,
    this.playingSince,
    this.onResume,
    this.reload,
  });

  final List<LiveItem> items;
  final int initialIndex;

  /// The page of the song at [initialIndex] to start at, when live mode is
  /// resumed (#1657).
  final int initialSongPage;

  /// Since when the playing time counts; now when null (#1505), the time
  /// of the live mode that was left when it is resumed (#1657).
  final DateTime? playingSince;

  /// Opens live mode again where it was left (#1657); the message after
  /// leaving offers it. Null offers nothing (a single song).
  final void Function(LiveResume resume)? onResume;

  /// Loads the items as they are in the database now, for a sync started in
  /// live mode (ADR-0089); null offers none.
  final Future<List<LiveItem>> Function()? reload;

  /// The live mode open now, asked by the browser's back button, which does
  /// not ask its [PopScope] (ADR-0065).
  static _LiveScreenState? _open;

  /// Whether the open live mode may be left by a back of the system or the
  /// browser (#1657): the first one only says how, a second one leaves.
  static Future<bool> mayLeaveOpenLive() async =>
      await _open?._mayLeaveByBack() ?? true;

  /// Opens the live mode of the set [setId] again at [resume] (#1657): its
  /// items as they were on stage, the same item and page, the playing time
  /// going on.
  static void resumeSet(GoRouter router, String setId, LiveResume resume) {
    final location = AppPaths.setLive(setId, index: resume.index);
    _loaded[location] = resume.items;
    _resumed[location] = resume;
    unawaited(router.push<void>(location));
  }

  /// Where live mode was left, for [resumeSet]; taken once.
  static final _resumed = <String, LiveResume>{};

  /// The place to resume [location] at, if [resumeSet] opened it.
  static LiveResume? takeResumed(String location) => _resumed.remove(location);

  /// Opens the set [setId] at its item [index], or with [firstSong] at its
  /// first song, skipping pauses and texts before it (the overview's *Start
  /// live*, ADR-0045). The route loads the set ([loadSet], ADR-0065).
  static Future<void> openSet(
    BuildContext context,
    String setId, {
    int index = 0,
    bool firstSong = false,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final loaded = await loadSet(
      container,
      setId,
      index: index,
      firstSong: firstSong,
    );
    if (loaded.items.isEmpty || !context.mounted) return;
    final location = AppPaths.setLive(setId, index: loaded.start);
    _loaded[location] = loaded.items;
    await context.push<void>(location);
  }

  /// Items [openSet] and [openSong] loaded before opening the route, so
  /// [LiveRoute] does not load them again; taken once.
  static final _loaded = <String, List<LiveItem>>{};

  /// The items loaded for [location] by [openSet] or [openSong], once.
  static List<LiveItem>? takeLoaded(String location) =>
      _loaded.remove(location);

  /// The items of the set [setId] and the index to start at: [index], or
  /// with [firstSong] its first song. Empty when the set has no items.
  static Future<({List<LiveItem> items, int start})> loadSet(
    ProviderContainer container,
    String setId, {
    int index = 0,
    bool firstSong = false,
  }) => loadLiveSet(container, setId, index: index, firstSong: firstSong);

  /// Opens a song by itself; [attachmentId] shows that PDF attachment
  /// instead of the personal live view choice (#507).
  static Future<void> openSong(
    BuildContext context,
    String songId, {
    String? attachmentId,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final items = await loadSong(container, songId, attachmentId: attachmentId);
    if (items.isEmpty || !context.mounted) return;
    final location = AppPaths.songLive(songId, attachmentId: attachmentId);
    _loaded[location] = items;
    await context.push<void>(location);
  }

  /// The song [songId] alone as a live item, or no item if it is missing.
  static Future<List<LiveItem>> loadSong(
    ProviderContainer container,
    String songId, {
    String? attachmentId,
  }) => loadLiveSong(container, songId, attachmentId: attachmentId);

  @override
  ConsumerState<LiveScreen> createState() => _LiveScreenState();
}

/// Where live mode stood when it was left (#1657): its items as shown
/// (keys changed on stage included), the item and the page of its song, and
/// since when the playing time counts.
typedef LiveResume = ({
  List<LiveItem> items,
  int index,
  int songPage,
  DateTime playingSince,
});

/// Below this width of the stage the projection bar in the middle and the
/// quick button in the corner do not fit side by side (#2097).
const _projectionBesideQuick = 600.0;

/// How soon a second back of the system must follow the first to leave
/// live mode (#1657).
const liveBackAgainWithin = Duration(seconds: 3);

class _LiveScreenState extends ConsumerState<LiveScreen> {
  late int _index = widget.initialIndex;

  /// Where each item stands and how turns move on (ADR-0007).
  late final LiveStagePages _stage = LiveStagePages(
    items: _items,
    initialIndex: widget.initialIndex,
    current: () => _index,
    preparation: _preparation,
    step: () => _step,
    turnSlide: _turnSlide,
    onSongPage: _followSongPage,
    onEnd: _onEnd,
  );

  /// What the person sees, for the screenshot of a report (ADR-0060).
  final _view = GlobalKey();
  bool _controls = false;

  /// The menu the quick button opened the control bar for (#2097).
  LiveControlMenu? _controlMenu;

  /// Whether the quick button shows its actions (#2097).
  bool _quickOpen = false;

  void _openQuick(bool open) {
    if (_quickOpen != open) setState(() => _quickOpen = open);
  }

  /// A turn closes the controls (#1660): whoever turns is playing again,
  /// and the bars at the top and the bottom cover the page.
  void _closeControls() {
    _hideZones();
    _openQuick(false);
    if (_controls) setState(() => _controls = false);
  }

  /// Whether the tap zones are drawn over the stage (#1662): with the
  /// first-visit hint, until it goes or the first tap or turn.
  bool _zonesShown = false;

  void _hideZones() {
    if (_zonesShown && mounted) setState(() => _zonesShown = false);
  }

  /// Turns forward: by tap, swipe, page turner or keyboard (ADR-0007).
  void _next() {
    _closeControls();
    _annotations.zoom.reset();
    _stage.next();
  }

  /// Turns back, like [_next].
  void _previous() {
    _closeControls();
    _annotations.zoom.reset();
    _stage.previous();
  }

  /// Jumps to item [target] (set overview, set list of the wide song map,
  /// progress bar).
  void _jumpTo(int target) {
    _closeControls();
    _annotations.zoom.reset();
    _stage.jumpTo(target);
  }

  /// Builds the neighbours of the page on stage in idle time (issue #296).
  late final LivePreparation _preparation = LivePreparation(
    length: widget.items.length,
    current: widget.initialIndex,
    warmAhead: true,
  );

  /// Controllers of the page that is fitted ahead; it shows nothing.
  final _warm = WarmControllers();

  /// The pages as built, so that rebuilding the live screen (e.g. when the
  /// page changes) does not build the songs again.
  final _pageWidgets = <int, Widget>{};

  /// Hidden parts shown until live mode is left (#1981).
  final _shownHiddenParts = ShownHiddenParts();

  /// The route of live mode: keys are handled only while it is on top.
  ModalRoute<Object?>? _route;

  /// Items as shown; the key of a set item and the order can be changed
  /// during live mode.
  late final List<LiveItem> _items = [...widget.items];

  /// A number per item that moves with it (#1732): the key of its page,
  /// so a page keeps its state when the order changes.
  late final List<int> _slots = [
    for (var i = 0; i < _items.length; i++) _nextSlot++,
  ];

  int _nextSlot = 0;

  /// The automatic sync is paused on stage: nothing changes what is shown by
  /// itself (ADR-0007).
  late final SyncController _sync = ref.read(syncControllerProvider.notifier);

  /// Beat, count-in and click of this device (ADR-0026).
  late final LiveBeat _beat = LiveBeat(
    metronome: ref.read(metronomeProvider),
    items: _items,
    settings: () => ref.read(settingsProvider),
    loadOverlay: (songId) =>
        ref.read(songRepositoryProvider).getOverlay(songId),
  );

  /// Sends the keyboard program of the current song (ADR-0039).
  late final LiveMidiSender _midi = LiveMidiSender(
    enabled: () => ref.read(midiConnectionProvider).enabled,
    // The program of this device's profile (ADR-0042).
    program: (songId) => ref
        .read(songRepositoryProvider)
        .midiProgram(songId, ref.read(midiProfileProvider).id),
    send: (program) => ref.read(midiConnectionProvider.notifier).send(program),
  );

  /// The screen stays on while live mode is open (ADR-0007).
  late final StageWakeLock _wakeLock = ref.read(stageWakeLockProvider);

  /// Drawing mode for freehand annotations (ADR-0032); the pages share it.
  late final AnnotationEditor _annotations =
      AnnotationEditor(ref.read(annotationRepositoryProvider))
        ..fingerDraws = ref.read(settingsProvider).annotationFinger
        ..addListener(_onAnnotations);

  void _onAnnotations() {
    // Drawing with a finger is a device setting (ADR-0032).
    final finger = _annotations.fingerDraws;
    if (finger != ref.read(settingsProvider).annotationFinger) {
      unawaited(
        ref
            .read(settingsProvider.notifier)
            .update((s) => s.copyWith(annotationFinger: finger)),
      );
    }
    if (_drawing != _annotations.active) {
      setState(() => _drawing = _annotations.active);
      // A sync that ended meanwhile (ADR-0089).
      if (!_drawing) unawaited(_settle());
    }
  }

  bool _drawing = false;

  /// Deletes all annotations of a song, with "Undo" (#267).
  Future<void> _deleteAnnotations(String songId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(annotationRepositoryProvider);
    final removed = await repo.deleteAll(songId);
    if (removed.isEmpty) return;
    showUndo(
      messenger,
      l10n.annotationsDeleted,
      undoLabel: l10n.undo,
      onUndo: () => repo.restoreAll(songId, removed),
    );
  }

  /// Sets the wake lock again when the app returns to the foreground: not
  /// every platform keeps it while the app is in the background. Stops the
  /// beat when the app is hidden, unless the settings keep it (#424).
  late final AppLifecycleListener _lifecycle;

  /// Since when the playing time counts (#1505): since live mode opened,
  /// or since the last tap on it.
  late DateTime _playingSince =
      widget.playingSince ?? ref.read(liveNowProvider)();

  /// Starts the playing time again at zero, with an undo: a tap on the
  /// info line can happen by accident on stage.
  void _restartElapsed() {
    final before = _playingSince;
    setState(() => _playingSince = ref.read(liveNowProvider)());
    final l10n = AppLocalizations.of(context);
    showUndo(
      ScaffoldMessenger.of(context),
      l10n.liveElapsedRestarted,
      undoLabel: l10n.undo,
      onUndo: () async {
        if (mounted) setState(() => _playingSince = before);
      },
    );
  }

  /// Set once live mode is being left on purpose, so the route's guards
  /// let it go.
  bool _leaving = false;

  /// When the last back of the system came, which did not leave yet.
  DateTime? _backAt;

  /// The messenger and the item names of the screen below, for the message
  /// after leaving (#1657).
  ScaffoldMessengerState? _messenger;

  /// A back of the system (gesture, back button, browser; #1657): on stage
  /// a swipe from the edge can be one by accident, and leaving ends the
  /// projection, the beat and the playing time. The first one only says
  /// how to leave, a second one within [liveBackAgainWithin] leaves.
  Future<bool> _mayLeaveByBack() async {
    if (_leaving) return true;
    if (_quickOpen) {
      _openQuick(false);
      return false;
    }
    final now = ref.read(liveNowProvider)();
    final at = _backAt;
    if (at == null || now.difference(at) > liveBackAgainWithin) {
      _backAt = now;
      showMessageOn(
        _messenger,
        AppLocalizations.of(context).liveBackAgain,
        key: const Key('live-back-again'),
        duration: liveBackAgainWithin,
      );
      return false;
    }
    _backAt = null;
    return _mayLeave();
  }

  /// Every way out (#1657): asks first while the lyrics are projected,
  /// since leaving ends the projection the audience sees (ADR-0051: ask
  /// before something that affects others).
  Future<bool> _mayLeave() async {
    if (_leaving) return true;
    if (_projection.running) {
      final l10n = AppLocalizations.of(context);
      final leave = await confirm(
        context,
        title: l10n.liveLeaveProjectingTitle,
        message: l10n.liveLeaveProjectingMessage,
        action: l10n.liveLabelExit,
      );
      if (!leave || !mounted) return false;
    }
    _leaving = true;
    _offerResume();
    return true;
  }

  /// Leaves live mode on purpose: the back arrow, Escape, *Leave* at the
  /// end of the set.
  Future<void> _leave() async {
    if (await _mayLeave() && mounted) Navigator.pop(context);
  }

  /// After leaving, says where live mode stood and offers to resume it
  /// there (#1657): leaving by accident costs one tap (ADR-0051: undo
  /// rather than ask).
  void _offerResume() {
    final resume = widget.onResume;
    if (resume == null) return;
    final state = (
      items: List<LiveItem>.of(_items),
      index: _index,
      songPage: _stage.songPage(_index)?.page ?? 0,
      playingSince: _playingSince,
    );
    final l10n = AppLocalizations.of(context);
    final messenger = _messenger;
    final message = l10n.liveEnded(_items[_index].title(l10n));
    // After the frame, once live mode's own messages are gone with it.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => showMessageOn(
        // Gone with the app, e.g. when it closes.
        messenger != null && messenger.mounted ? messenger : null,
        message,
        key: const Key('live-ended'),
        action: (
          label: l10n.liveResume,
          onPressed: () => resume(state),
          key: const Key('live-resume'),
        ),
      ),
    );
  }

  /// A forward turn at the end of the last item (#1657): says so, with the
  /// way out, instead of doing nothing; quiet, it goes away by itself.
  void _onEnd() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    showMessageOn(
      ScaffoldMessenger.of(context),
      _items.length > 1 ? l10n.liveSetEnd : l10n.liveSongEnd,
      key: const Key('live-end'),
      action: (
        label: l10n.liveLabelExit,
        onPressed: _leave,
        key: const Key('live-end-leave'),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    LiveScreen._open = this;
    _playingSince;
    // Resumed (#1657): the page of the song it was left at.
    if (widget.initialSongPage > 0) {
      _stage.songPageFor(_index).startAt(widget.initialSongPage);
    }
    _wakeLock.addListener(_onWakeLockChanged);
    unawaited(_wakeLock.acquire());
    // A lock that failed already, e.g. in the previous live view.
    WidgetsBinding.instance.addPostFrameCallback((_) => _reportWakeLock());
    _lifecycle = AppLifecycleListener(
      onResume: _wakeLock.reassert,
      onHide: _onHide,
      onShow: () => _beat.onShow(),
    );
    unawaited(_setFullScreen(true));
    _sync.pause();
    FocusManager.instance.addEarlyKeyEventHandler(_keys.handle);
    reserveLiveFits(widget.items.length);
    // The personal adjustments and attachments of every song are read now
    // and kept, so a page never waits for them at a turn (#2023).
    _keepSongData();
    _preparation.focus(_index);
    // Created with the screen: it reads providers, which dispose must not.
    _projection;
    _midi.show(_index, _items[_index].song?.id);
    // With the automatic start the first song counts in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_beat.onItemShown(_index));
      // The first time on this device: how to turn pages (ADR-0076),
      // with the tap zones drawn while the hint shows (#1662).
      final hint = offerFirstVisitHint(context, ref, FirstVisitHint.live);
      if (hint != null) {
        setState(() => _zonesShown = true);
        unawaited(hint.then((_) => _hideZones()));
      }
    });
  }

  final _keptSongs = <String>{};

  void _keepSongData() {
    for (final item in _items) {
      final id = item.song?.id;
      if (id == null || !_keptSongs.add(id)) continue;
      ref
        ..listenManual(overlayProvider(id), (_, _) {})
        ..listenManual(attachmentsProvider(id), (_, _) {});
    }
  }

  /// The app went to the background (minimised, another app, the screen
  /// locked; not a split screen, where it stays visible).
  void _onHide() => _beat.onHide();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _messenger = ScaffoldMessenger.maybeOf(context);
    // A sheet or menu over live mode closed: a sync may wait (ADR-0089).
    if (_renewDue || _goneSlot != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _settle());
    }
  }

  @override
  void dispose() {
    if (LiveScreen._open == this) LiveScreen._open = null;
    FocusManager.instance.removeEarlyKeyEventHandler(_keys.handle);
    _keys.dispose();
    _sync.resume();
    _lifecycle.dispose();
    _wakeLock.removeListener(_onWakeLockChanged);
    unawaited(_wakeLock.release());
    unawaited(_setFullScreen(false));
    _stage.dispose();
    _preparation.dispose();
    _warm.dispose();
    reserveLiveFits(null);
    _projection
      ..removeListener(_onProjection)
      ..dispose();
    _midi.dispose();
    _beat.dispose();
    _annotations
      ..removeListener(_onAnnotations)
      ..dispose();
    _shownHiddenParts.dispose();
    super.dispose();
  }

  /// Shows or hides the wake lock icon in the info bar, and says once,
  /// when live mode starts, that the screen may turn off: then it can
  /// still be fixed, while playing only the icon stays (#1469).
  void _onWakeLockChanged() {
    setState(() {});
    _reportWakeLock();
  }

  bool _wakeLockReported = false;

  void _reportWakeLock() {
    if (!mounted || _wakeLockReported || !_wakeLock.failed) return;
    _wakeLockReported = true;
    showWakeLockNotice(context);
  }

  Future<void> _setFullScreen(bool on) async {
    await SystemChrome.setEnabledSystemUIMode(
      on ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  /// The lyrics projection (ADR-0068).
  late final LiveProjection _projection = LiveProjection(
    host: ref.read(projectionHostProvider),
    items: _items,
    settings: () => ref.read(settingsProvider),
    l10n: () => AppLocalizations.of(context),
    token: () => ref.read(projectionTokenProvider).token,
    renewToken: () => ref.read(projectionTokenProvider).renew(),
    languageVersions: (songId) =>
        ref.read(songRepositoryProvider).languageVersions(songId),
    parse: (chordpro) =>
        parseChordProCached(chordpro, selectors: ref.read(selectorsProvider)),
    section: (index) => _stage.songPage(index)?.section,
  )..addListener(_onProjection);

  /// Starts the projection and shows its links.
  Future<void> _startProjection(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    try {
      await _projection.start(lang: lang);
    } catch (_) {
      showMessageOn(messenger, l10n.projectionStartFailed);
      return;
    }
    _projection.show(_index);
    if (context.mounted) await _showProjectionLinks(context);
  }

  Future<void> _showProjectionLinks(BuildContext context) =>
      showProjectionSheet(
        context,
        _projection.controller!,
        onRenew: _projection.renew,
      );

  void _onProjection() {
    if (mounted) setState(() {});
  }

  /// The page of the song on stage changed: the projection follows the
  /// section at its top.
  void _followSongPage(int index) {
    if (index != _index) return;
    _projection.followSection(_stage.songPage(index)?.section);
  }

  double get _step =>
      ref.read(settingsProvider).pageTurn == PageTurnMode.half ? 0.5 : 0.85;

  /// With *Turning pages moves the slides* (#1181), a turn while projecting
  /// moves the projected slide first; true when it did. Live mode shows the
  /// page of the slide's section.
  bool _turnSlide({required bool forward}) =>
      _projection.turnSlide(forward: forward, pages: _stage.songPage(_index));

  /// Page turner and keyboard (ADR-0007).
  late final LiveKeys _keys = LiveKeys(
    // Dialogs, sheets and menus opened from live mode are routes on top of
    // it: their keys, text fields included, stay theirs.
    active: () => mounted && (_route?.isCurrent ?? true),
    spaceStartsBeat: () => ref.read(settingsProvider).spaceStartsBeat,
    // For the readiness tile of the overview (#911).
    onPageTurnKey: () => ref.read(pageTurnerProvider.notifier).used(),
    current: () => _index,
    canBeat: _beat.canBeat,
    toggleBeat: _beat.toggle,
    touchTime: _beat.metronome.touchTime,
    next: _next,
    previous: _previous,
    escape: () {
      if (_annotations.active) {
        _annotations.active = false;
      } else if (_quickOpen) {
        _openQuick(false);
      } else {
        // Pressed on purpose: leaves at once, unlike a back of the
        // system (#1657).
        unawaited(_leave());
      }
    },
  );

  /// The pages of the set, kept when the wide song map's panel comes or goes.
  final _pageAreaKey = GlobalKey();

  /// Width of the page area, for the tap zones.
  double _width = 0;

  void _onTap(Offset position) => _onStageTap(position.dx + _pageLeft);

  /// Left edge of the page area on the stage: the width of the panel of the
  /// wide song map, otherwise 0.
  double _pageLeft = 0;

  /// The part of the stage with the tap zones: all of it, or what the beat
  /// area of the drummer view leaves (#2010).
  Rect _zones = Rect.zero;

  /// The tap zones are thirds of the whole stage (ADR-0007), also beside the
  /// panel of the wide song map (ADR-0026, #363); on small stages in
  /// landscape of the half beside the beat area (#2010).
  void _onStageTap(double stageX) {
    final width = _zones.width > 0 ? _zones.width : _width;
    final x = stageX - _zones.left;
    if (x < width * liveTapZoneEdge) {
      _previous();
    } else if (x > width * (1 - liveTapZoneEdge)) {
      _next();
    } else {
      _toggleControls();
    }
  }

  void _toggleControls() {
    _hideZones();
    setState(() {
      _controls = !_controls;
      _controlMenu = null;
    });
  }

  /// Shows the control bar with [menu] open (#2097).
  void _showControls([LiveControlMenu? menu]) {
    setState(() {
      _controls = true;
      _controlMenu = menu;
    });
    // Once: a bar built anew (e.g. the tablet is turned) opens no menu.
    WidgetsBinding.instance.addPostFrameCallback((_) => _controlMenu = null);
  }

  /// What the chosen actions of the quick button do for the item on stage
  /// (#2097), without those not available there; the button knows the beat
  /// itself. [context] is below the stage theme.
  Map<LiveQuickAction, VoidCallback> _quickActions(
    BuildContext context,
    List<LiveQuickAction> chosen, {
    required bool showSongMap,
    required bool midiEnabled,
  }) {
    final song = _items[_index].song;
    // As in the control bar: not for the drummer view, which shows no
    // chord sheet (#1757).
    final sheet = song != null && !showSongMap;
    VoidCallback? runOf(LiveQuickAction action) => switch (action) {
      LiveQuickAction.controls => _showControls,
      LiveQuickAction.overview => () => _showOverview(context),
      LiveQuickAction.leave => _leave,
      LiveQuickAction.draw when sheet => () => _annotations.active = true,
      LiveQuickAction.annotations
          when sheet &&
              (ref.watch(annotationCountProvider(song.id)).value ?? 0) > 0 =>
        () => ref
            .read(settingsProvider.notifier)
            .update((s) => s.copyWith(showAnnotations: !s.showAnnotations)),
      LiveQuickAction.key when sheet => () => _showControls(
        LiveControlMenu.key,
      ),
      LiveQuickAction.capo when sheet => () => _showControls(
        LiveControlMenu.capo,
      ),
      LiveQuickAction.font when sheet || showSongMap => () => _showControls(
        LiveControlMenu.font,
      ),
      LiveQuickAction.chordView
          when sheet &&
              parseChordProCached(
                    song.chordproSource,
                    selectors: ref.watch(selectorsProvider),
                  ).key !=
                  null =>
        _nextChordView,
      LiveQuickAction.sendProgram when midiEnabled && song != null =>
        _midi.sendAgain,
      LiveQuickAction.sync when _watchCanSync() => _syncNow,
      LiveQuickAction.project when ref.watch(projectionAvailableProvider) =>
        () => _project(context),
      LiveQuickAction.report when song != null => () => _report(
        context,
        song.id,
      ),
      _ => null,
    };
    return {for (final action in chosen) action: ?runOf(action)};
  }

  /// Chords, Nashville numbers, numerals, in turn: the personal chord view
  /// of the song, as in the control bar.
  Future<void> _nextChordView() {
    final device = ref.read(settingsProvider).chordView;
    return _adjust((o) {
      final views = ChordView.values;
      final next = views[((o.chordView ?? device).index + 1) % views.length];
      return o.copyWith(chordView: Value(next == device ? null : next));
    });
  }

  /// Everyone may report a mistake (ADR-0060); stored now, synced after the
  /// set.
  void _report(BuildContext context, String songId) => reportMistake(
    context,
    ref,
    songId: songId,
    location: SongReportLocation(page: _stage.songPageFor(_index).page + 1),
    captureKey: _view,
  );

  /// Starts the projection; while it is on, shows its links.
  Future<void> _project(BuildContext context) => _projection.running
      ? _showProjectionLinks(context)
      : _startProjection(context);

  /// [context] is below the stage theme, which the sheet follows. In a
  /// set the items can be moved there (#1732).
  Future<void> _showOverview(BuildContext context) async {
    final inSet = _items.any((item) => item.itemId != null);
    final target = await showLiveSetOverview(
      context,
      items: () => _items,
      current: () => _index,
      onMove: inSet ? _move : null,
      onReset: _resetOrder,
      canEditSet: ref.read(currentBandProvider).canManageSets,
    );
    if (target != null) _jumpTo(target);
    if (_moved) {
      _moved = false;
      _offerSync();
    }
  }

  /// Whether the order of the set was changed in the open set overview.
  bool _moved = false;

  /// Moves an item of the set (#1732). For those who may edit the set the
  /// set's order is stored, for the whole band, like a move in the set
  /// editor. For everyone else it is an order for now: on this device
  /// only, until live mode is left; nothing is stored, so nothing reaches
  /// the server, which would refuse it (as the key, #1602).
  Future<void> _move(LiveMove move) async {
    if (move.from == move.to) return;
    setState(() => _applyMove(move));
    if (!ref.read(currentBandProvider).canManageSets) return;
    _moved = true;
    // Without an item that only stays on stage (ADR-0089).
    final ids = <String>[];
    var position = 0;
    for (var i = 0; i < _items.length; i++) {
      if (_slots[i] == _goneSlot) continue;
      _items[i] = _items[i].withSetPosition(position++);
      if (_items[i].itemId case final id?) ids.add(id);
    }
    await _store(() => ref.read(setRepositoryProvider).reorderSome(ids));
  }

  /// The last change of the set stored here and how many there were, so a
  /// sync that ends meanwhile does not show the set without them.
  Future<void> _stored = Future.value();
  int _changes = 0;

  Future<T> _store<T>(Future<T> Function() change) {
    _changes++;
    final result = change();
    final before = _stored;
    _stored = () async {
      await before;
      try {
        await result;
      } catch (_) {
        // Told by the caller.
      }
    }();
    return result;
  }

  /// After an own change of the set for the band: the others see it only
  /// once it is synced (ADR-0089).
  void _offerSync({bool queue = false}) {
    if (!mounted || !_canSync || ref.read(currentBandProvider).isLocal) return;
    final l10n = AppLocalizations.of(context);
    showMessageOn(
      _messenger,
      l10n.liveSyncOffer,
      key: const Key('live-sync-offer'),
      action: (
        label: l10n.syncNow,
        onPressed: _syncNow,
        key: const Key('live-sync-offer-now'),
      ),
      queue: queue,
    );
  }

  /// [_canSync], followed by the build.
  bool _watchCanSync() =>
      widget.reload != null && ref.watch(authProvider.select((u) => u != null));

  bool get _canSync => widget.reload != null && ref.read(authProvider) != null;

  /// *Sync now* on stage (ADR-0089): one run, what it brought is shown at
  /// once, and one message says how it ended.
  Future<void> _syncNow() async {
    if (!mounted) {
      // The offer was tapped after leaving live mode.
      await _sync.syncNow();
      return;
    }
    final l10n = AppLocalizations.of(context);
    showMessageOn(
      _messenger,
      l10n.syncRunning,
      key: const Key('live-sync-running'),
    );
    final report = await _sync.syncInLive(onStored: _renew);
    if (!mounted || report == null || report.stopped) return;
    // What was stored before an error, or changed after the first look.
    _renew();
    final error = report.error;
    // Refused changes and lost bands have their own messages.
    final told =
        report.settingsTakenOver ||
        report.goneBands.isNotEmpty ||
        report.closedOrganizations.isNotEmpty ||
        report.refusedUploads.isNotEmpty ||
        report.undoneChanges.isNotEmpty;
    // Also the one that the sync runs, when it still waits to be shown.
    if (!told) _messenger?.clearSnackBars();
    showMessageOn(
      _messenger,
      switch (error) {
        null => changesText(l10n, report.changes) ?? l10n.liveSyncUpToDate,
        BackendErrorKind.network => l10n.syncOffline,
        final kind => backendErrorText(l10n, kind),
      },
      key: const Key('live-sync-done'),
      queue: told,
    );
  }

  /// Items were loaded again by a sync and wait to be shown.
  bool _renewDue = false;
  bool _renewing = false;

  /// The page of an item that is no longer in the set; it goes with the
  /// next turn.
  int? _goneSlot;

  void _renew() {
    _renewDue = true;
    unawaited(_settle());
  }

  /// Not while drawing, under an open sheet or menu (it knows the items by
  /// their place), or during a turn.
  bool get _maySettle =>
      mounted &&
      !_leaving &&
      !_drawing &&
      (_route?.isCurrent ?? true) &&
      !_stage.turning;

  /// Shows what a sync brought (ADR-0089) and drops an item that is gone,
  /// as soon as nothing is in the way; called again when that may be.
  Future<void> _settle() async {
    if (_renewing) return;
    _renewing = true;
    try {
      while (_maySettle) {
        if (_goneSlot != null && _slots[_index] != _goneSlot) _dropGone();
        if (!_renewDue) return;
        _renewDue = false;
        await _stored;
        final changes = _changes;
        final loaded = await widget.reload!();
        if (!_maySettle || changes != _changes) {
          _renewDue = true;
          continue;
        }
        _show(
          renewItems(
            _items,
            loaded,
            current: _index,
            keepOrder:
                !ref.read(currentBandProvider).canManageSets &&
                isTemporaryOrder(_items),
          ),
        );
        _goneSlot =
            loaded.isNotEmpty &&
                _items[_index].itemId != null &&
                loaded.every((l) => l.itemId != _items[_index].itemId)
            ? _slots[_index]
            : null;
      }
    } finally {
      _renewing = false;
    }
    if (mounted && _stage.turning) _stage.afterTurn(_settle);
  }

  /// The item that is gone was turned away from.
  void _dropGone() {
    final kept = [
      for (final (i, slot) in _slots.indexed)
        if (slot != _goneSlot) i,
    ];
    _goneSlot = null;
    if (kept.length == _items.length) return;
    _show((items: [for (final i in kept) _items[i]], from: kept));
  }

  /// Puts [renewed] on stage: everything kept per item goes with it, and the
  /// item on stage stays, at its place in the song.
  void _show(RenewedItems renewed) {
    final (:items, :from) = renewed;
    final to = newIndexOf(from);
    final before = _items[_index];
    setState(() {
      final slots = [
        for (final old in from) old == null ? _nextSlot++ : _slots[old],
      ];
      _items
        ..clear()
        ..addAll(items);
      _slots
        ..clear()
        ..addAll(slots);
      _index = to(_index)!;
      reserveLiveFits(_items.length);
      _keepSongData();
      _stage.renew(to);
      _beat.renew(to);
      _preparation.renew(to, length: _items.length, current: _index);
      _midi.moved(_index);
      _pageWidgets.clear();
      _stage.place(_index, length: _items.length);
    });
    if (!_sameProjected(before, _items[_index])) {
      // Once the song is laid out: the projection follows its page.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _projection.show(_index);
      });
    }
  }

  /// Whether the projection shows the same for [a] and [b]; showing it again
  /// would start at the first slide.
  static bool _sameProjected(LiveItem a, LiveItem b) =>
      a.song?.chordproSource == b.song?.chordproSource &&
      a.song?.title == b.song?.title &&
      a.setSequence == b.setSequence &&
      a.arrangement?.sequence == b.arrangement?.sequence &&
      a.icon == b.icon &&
      a.label == b.label;

  /// Puts the set's order back after an order for now (#1732).
  void _resetOrder() => setState(() {
    for (final move in movesToSetOrder(_items)) {
      _applyMove(move);
    }
  });

  /// Moves an item and everything kept per item with it; the item on stage
  /// stays on stage, where it was in its song, and nothing is sent or
  /// started again for it.
  void _applyMove(LiveMove move) {
    moveInList(_items, move);
    moveInList(_slots, move);
    _stage.move(move);
    _beat.move(move);
    final current = movedIndex(_index, move);
    _index = current;
    _preparation.move(move, current);
    _midi.moved(current);
    // The pages know their index; they are built again, their state kept
    // by their keys.
    _pageWidgets.clear();
    final view = _stage.pageView;
    if (view.hasClients && view.page?.round() != current) {
      view.jumpToPage(current);
    }
  }

  /// The keyboard program of the current song (#607); [context] is below
  /// the stage theme, which the sheet follows.
  Future<void> _editProgram(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final song = _items[_index].song!;
    return showLiveMidiSheet(
      context,
      ref,
      songId: song.id,
      earlier: [
        for (var i = _index - 1; i >= 0; i--)
          if (_items[i].song case final s?)
            (id: s.id, title: _items[i].title(l10n)),
      ],
      sendAgain: _midi.sendAgain,
    );
  }

  /// Changes the key of the current set item. For those who may edit the
  /// set it is stored on the set item, for the whole band (the song itself
  /// stays unchanged). For everyone else it is a key for now (#1602): on
  /// this device only, until live mode is left; nothing is stored, so
  /// nothing reaches the server, which would refuse it.
  Future<void> _setKey(int transpose) async {
    final item = _items[_index];
    final id = item.setItemId;
    if (id == null) return;
    if (!ref.read(currentBandProvider).canManageSets) {
      setState(() {
        _items[_index] = item.withTemporaryKey(
          transpose == item.setTranspose ? null : transpose,
        );
        _pageWidgets.remove(_index);
      });
      return;
    }
    setState(() {
      _items[_index] = item.withSetTranspose(transpose);
      _pageWidgets.remove(_index);
    });
    await _store(
      () => ref.read(setRepositoryProvider).setItemTranspose(id, transpose),
    );
    _offerSync();
  }

  /// Makes the key of the current set item, shown as [keyLabel], the
  /// band's key (#1592): every item of the song in this set gets the
  /// band's new arrangement, this one loses its own transposition. Undo
  /// (#1932) brings back the old arrangement and this item's
  /// transposition.
  Future<void> _useKeyForBand(String keyLabel) async {
    final item = _items[_index];
    final id = item.setItemId, song = item.song;
    if (id == null || song == null) return;
    final change = await useSetKeyForBand(
      context,
      ref,
      itemId: id,
      keyLabel: keyLabel,
      onUndone: (change) => _showBandKey(
        change.band,
        song.id,
        itemId: id,
        setTranspose: change.itemTranspose,
      ),
    );
    if (change == null) return;
    await _showBandKey(change.band, song.id, itemId: id, setTranspose: 0);
    // After the message with Undo.
    _offerSync(queue: true);
  }

  /// Shows the band's current arrangement of [songId] on every item of the
  /// song in this set, and [setTranspose] as the set item [itemId]'s own.
  Future<void> _showBandKey(
    String band,
    String songId, {
    required String itemId,
    required int setTranspose,
  }) async {
    if (!mounted) return;
    _changes++;
    final arrangement = await ref
        .read(arrangementRepositoryProvider)
        .get(band, songId);
    if (!mounted) return;
    setState(() {
      for (final (i, other) in _items.indexed) {
        if (other.song?.id != songId || other.setItemId == null) continue;
        _items[i] = other.withBandKey(
          arrangement,
          setTranspose: other.setItemId == itemId ? setTranspose : null,
        );
        _pageWidgets.remove(i);
      }
    });
  }

  Future<void> _adjust(SongOverlay Function(SongOverlay) change) async {
    final song = _items[_index].song;
    if (song == null) return;
    final repo = ref.read(songRepositoryProvider);
    await repo.saveOverlay(change(await repo.getOverlay(song.id)));
  }

  /// Fits the current song to the page: with fitting on, 100 % is the fitted
  /// size (ADR-0007); without, the font scale that fits the page is measured.
  Future<void> _fitToPage() async {
    final scale = ref.read(settingsProvider).autoFit
        ? 1.0
        : _stage.fitFor(_index).fontScale?.call();
    if (scale == null) return;
    await _adjust((o) => o.copyWith(fontScale: scale));
  }

  @override
  Widget build(BuildContext context) {
    // The projection follows its settings (ADR-0068 §11).
    ref.listen(
      settingsProvider,
      (previous, next) => _projection.settingsChanged(previous, next, _index),
    );
    // The current song's grouping and subdivisions of the click (#698).
    final currentSong = _items[_index].song;
    if (currentSong != null) {
      ref.listen(overlayProvider(currentSong.id), (_, next) {
        final overlay = next.value;
        if (overlay != null) unawaited(_beat.overlayChanged(overlay));
      });
    }
    final (appearance, accent) = ref.watch(
      settingsProvider.select((s) => (s.liveAppearance, s.accent)),
    );
    _annotations.repository = ref.watch(annotationRepositoryProvider);
    // The stage appearance is independent of the app theme (ADR-0007); the
    // control bar, the bottom bar and the sheets follow it too.
    return Theme(
      data: liveTheme(Theme.of(context), appearance, accent),
      child: LiveBeatScope(
        beat: _beat,
        child: Builder(builder: _buildStage),
      ),
    );
  }

  Widget _buildStage(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = _items;
    final next = _index < items.length - 1 ? items[_index + 1] : null;
    final showProgress = ref.watch(
      settingsProvider.select((s) => s.setProgress),
    );
    _stage.scheduleProgress();
    final showSongMap = ref.watch(
      settingsProvider.select((s) => s.showSongMap),
    );
    // Set or song map beside the beat on small screens (#952).
    final drumView = ref.watch(settingsProvider.select((s) => s.drumPanelView));
    final web = ref.watch(webClientProvider);
    final midi = ref.watch(midiConnectionProvider);
    // Time of day and playing time in the info line (#1505).
    final clock = ref.watch(
      settingsProvider.select(
        (s) => (s.liveClock, s.liveClockFormat, s.liveElapsed, s.liveBattery),
      ),
    );
    final quick = ref.watch(
      settingsProvider.select(
        (s) => (
          s.liveQuickButton,
          s.liveQuickActions,
          s.liveQuickButtonLeft,
          s.showAnnotations,
          s.liveQuickLabels,
        ),
      ),
    );
    // Small screens in landscape (ADR-0026): the set list shows what comes
    // next; the line below only shows for its notices, so the set has room.
    final screen = MediaQuery.sizeOf(context);
    final compactLandscape =
        showSongMap &&
        screen.shortestSide < _compactDrums &&
        screen.width > screen.height;

    // A back of the system leaves only when repeated (#1657).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _mayLeaveByBack() && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        // The on-screen keyboard of a text annotation (#570) covers the page
        // instead of shrinking it: a smaller page would lay the song out
        // anew. The text field lifts itself above the keyboard.
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Column(
            children: [
              // The control bar overlays the page, so showing it does not
              // change the page size (and does not fit the song again).
              // Below the page the progress bar of the set: where the set
              // stands, seen at a glance, and held to jump (#979); below the
              // page, so it never covers text.
              Expanded(
                child: SetProgressScrubber(
                  showBar: showProgress,
                  // The control bar and the drawing tools cover the bottom of
                  // the page and have their own long presses.
                  enabled: !_controls && !_drawing && !_quickOpen,
                  background: _controls || _drawing
                      ? Theme.of(context).colorScheme.surfaceContainerHigh
                      : null,
                  markers: [for (final item in items) item.song == null],
                  progress: _stage.progress,
                  labelOf: (i) => _nextLabel(i, l10n),
                  onJump: _jumpTo,
                  child: LayoutBuilder(
                    builder: (context, outer) {
                      // Phones (ADR-0026): every turn is a song.
                      final phone =
                          showSongMap &&
                          math.min(outer.maxWidth, outer.maxHeight) <
                              _compactDrums;
                      // Wide song map (ADR-0026): the beat as a band on top,
                      // the set on the left, the song map on the right.
                      final wide =
                          showSongMap &&
                          !phone &&
                          outer.maxWidth >= _wideSongMap;
                      // Below the wide song map (phones, tablets in portrait):
                      // the drum panel fills the stage, the beat with the set
                      // or the song map (#421, #952, #974).
                      final compact = showSongMap && !wide;
                      // Wide stages: the set and the song map half and half
                      // below the beat band (#1719).
                      final panelWidth = (outer.maxWidth - 1) / 2;
                      // The drum panel shows the song map of the current song
                      // instead of the set on demand (#952); the beat stays.
                      final compactMap =
                          compact && drumView == DrumPanelView.songMap;
                      // On tablets the pedal scrolls the song map and turns at
                      // its end (#974); on phones and beside the set it turns
                      // songs.
                      _stage.compact = phone || (compact && !compactMap);
                      final compactLandscapeStage =
                          outer.maxWidth > outer.maxHeight;
                      _zones = wide || compact
                          ? LiveStageLayout.tapZones(
                              outer.biggest,
                              wide: wide,
                              landscape: compactLandscapeStage,
                            )
                          : Offset.zero & outer.biggest;
                      // The divider after the panel is one pixel wide; on a
                      // small screen in landscape the beat takes half of it.
                      _pageLeft = wide
                          ? panelWidth + 1
                          : compactMap && compactLandscapeStage
                          ? (outer.maxWidth + 1) / 2
                          : 0;
                      final largeBeat = wide || compact;
                      if (_beat.largeBeat != largeBeat) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _beat.largeBeat = largeBeat;
                        });
                      }
                      // Keeps the pages (and their state) when the panel comes
                      // or goes, e.g. when the tablet is turned.
                      final page = KeyedSubtree(
                        key: _pageAreaKey,
                        // While the page is zoomed for drawing, fingers move
                        // it instead of turning (#1790).
                        child: ListenableBuilder(
                          listenable: _annotations.zoom,
                          builder: (context, child) => LiveTurnArea(
                            onTap: _onTap,
                            onNext: _next,
                            onPrevious: _previous,
                            onWidth: (width) => _width = width,
                            enabled:
                                !_annotations.zoom.zoomed &&
                                !_annotations.zoom.pinching,
                            child: child!,
                          ),
                          // A song laid out anew (e.g. larger text) may
                          // scroll further or no longer scroll at all.
                          child: NotificationListener<ScrollMetricsNotification>(
                            onNotification: (_) {
                              _stage.scheduleProgress();
                              return false;
                            },
                            child: AnnotationZoom(
                              controller: _annotations.zoom,
                              enabled: _drawing,
                              fingerDraws: () => _annotations.fingerDraws,
                              child: RepaintBoundary(
                                key: _view,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    // A song further away, laid out like a
                                    // page but never shown: its fit is
                                    // measured ahead (#2023).
                                    ValueListenableBuilder(
                                      valueListenable: _preparation.warming,
                                      builder: (context, i, _) =>
                                          i == null || i >= items.length
                                          ? const SizedBox.shrink()
                                          : Offstage(
                                              child: ExcludeFocus(
                                                child: LiveItemPage(
                                                  key: ValueKey((
                                                    'live-warm',
                                                    _slots[i],
                                                  )),
                                                  item: items[i],
                                                  index: i,
                                                  scrollController:
                                                      _warm.scroll,
                                                  pdfController: _warm.pdf,
                                                  spreadController:
                                                      _warm.spread,
                                                  fitController: _warm.fit,
                                                  songPageController:
                                                      _warm.songPage,
                                                  preparation:
                                                      _preparation.warmPage,
                                                  onTap: (_) {},
                                                  annotations: _annotations,
                                                  shownHiddenParts:
                                                      _shownHiddenParts,
                                                ),
                                              ),
                                            ),
                                    ),
                                    PageView.builder(
                                      controller: _stage.pageView,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      // The direct neighbours are built ahead (one
                                      // page of cache on each side): the next song is
                                      // fitted and its PDF opened (landscape: its
                                      // pages rendered) before the turn, in idle
                                      // time after the previous turn (issue #296).
                                      // Items further away are not kept, so memory
                                      // stays bounded in long sets.
                                      allowImplicitScrolling: true,
                                      itemCount: items.length,
                                      // The pages move with the items (#1732).
                                      findChildIndexCallback: (key) =>
                                          switch (key) {
                                            ValueKey<(String, int)>(
                                              value: (_, final slot),
                                            ) =>
                                              _slots.contains(slot)
                                                  ? _slots.indexOf(slot)
                                                  : null,
                                            _ => null,
                                          },
                                      onPageChanged: (i) {
                                        // A move keeps the item on stage (#1732).
                                        if (i == _index) return;
                                        setState(() {
                                          // A song turned to from the front starts at
                                          // its first page.
                                          if (i > _index) {
                                            _stage.songPageFor(i).first();
                                          }
                                          // Small screens turn songs only: the song
                                          // map of each starts at the top (#952).
                                          if (_stage.compact) {
                                            final sc = _stage.scroll(i);
                                            if (sc != null && sc.hasClients) {
                                              sc.jumpTo(0);
                                            }
                                          }
                                          final back = i < _index;
                                          _index = i;
                                          _preparation.focus(i);
                                          // The projection follows (ADR-0068);
                                          // turning back into a song whose slides
                                          // the turns move ends at its last slide
                                          // (#1181).
                                          _projection.itemShown(i, back: back);
                                          // Only another set item sends its
                                          // keyboard program, never a page within a
                                          // song or a prepared neighbour (ADR-0039).
                                          _midi.show(i, items[i].song?.id);
                                          // Another item stops the beat (ADR-0026).
                                          unawaited(_beat.onItemShown(i));
                                        });
                                        // An item that is gone was left
                                        // (ADR-0089).
                                        if (_goneSlot != null || _renewDue) {
                                          WidgetsBinding.instance
                                              .addPostFrameCallback(
                                                (_) => _settle(),
                                              );
                                        }
                                      },
                                      itemBuilder: (context, i) =>
                                          _pageWidgets.putIfAbsent(
                                            i,
                                            () => PreparedPage(
                                              key: ValueKey((
                                                'live-page',
                                                _slots[i],
                                              )),
                                              preparation: _preparation[i],
                                              child: ListenableBuilder(
                                                listenable: _shownHiddenParts,
                                                builder: (context, _) =>
                                                    LiveItemPage(
                                                      item: items[i],
                                                      index: i,
                                                      scrollController: _stage
                                                          .scrollFor(i),
                                                      pdfController: _stage
                                                          .pdfFor(i),
                                                      spreadController: _stage
                                                          .spreadFor(i),
                                                      fitController: _stage
                                                          .fitFor(i),
                                                      songPageController: _stage
                                                          .songPageFor(i),
                                                      preparation:
                                                          _preparation[i],
                                                      onTap: _onTap,
                                                      annotations: _annotations,
                                                      shownHiddenParts:
                                                          _shownHiddenParts,
                                                    ),
                                              ),
                                            ),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: LiveStageLayout(
                              page: page,
                              items: items,
                              current: _index,
                              onSelect: _jumpTo,
                              onStageTap: _onStageTap,
                              onControls: _toggleControls,
                              compact: compact,
                              compactMap: compactMap,
                              wide: wide,
                              landscape: compactLandscapeStage,
                              panelWidth: panelWidth,
                              drumView: drumView,
                              fontScale: ref.watch(
                                settingsProvider.select((s) => s.drumFontScale),
                              ),
                              onView: (view) => ref
                                  .read(settingsProvider.notifier)
                                  .update(
                                    (s) => s.copyWith(drumPanelView: view),
                                  ),
                            ),
                          ),
                          // Beat of the drummer mode (ADR-0026); take no taps.
                          const Positioned.fill(child: EdgeFlash()),
                          // The tap zones with the first-visit hint (#1662);
                          // they take no taps.
                          if (_zonesShown)
                            Positioned.fromRect(
                              rect: _zones,
                              child: const LiveTapZones(),
                            ),
                          const Positioned.fill(child: CountInOverlay()),
                          // The projection bar while projecting (ADR-0068), at
                          // the bottom centre, clear of the song's header
                          // (key, tempo, time); the controls take its place
                          // while they are open.
                          if (_projection.controller case final projection?
                              when projection.running &&
                                  !_controls &&
                                  !_drawing)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 8,
                              child: SafeArea(
                                child: Center(
                                  child: ProjectionBar(
                                    controller: projection,
                                    onShowLinks: () =>
                                        _showProjectionLinks(context),
                                  ),
                                ),
                              ),
                            ),
                          // The quick button (#2097); the controls and
                          // the drawing tools take its place.
                          if (quick.$1 &&
                              !_controls &&
                              !_drawing &&
                              !_zonesShown)
                            Positioned.fill(
                              child: LiveQuickButton(
                                actions: quick.$2,
                                run: _quickActions(
                                  context,
                                  quick.$2,
                                  showSongMap: showSongMap,
                                  midiEnabled: midi.enabled,
                                ),
                                index: _index,
                                left: quick.$3,
                                labels: quick.$5,
                                raised:
                                    _projection.running &&
                                    outer.maxWidth < _projectionBesideQuick,
                                open: _quickOpen,
                                onOpen: _openQuick,
                                onNext: _next,
                                onPrevious: _previous,
                                annotationsShown: quick.$4,
                                projecting: _projection.running,
                              ),
                            ),
                          // Drawing mode (ADR-0032): the tools instead of the
                          // controls, until "Done".
                          if (_drawing)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: AnnotationToolbar(
                                editor: _annotations,
                                onDone: () => _annotations.active = false,
                                onDeleteAll: switch (items[_index].song) {
                                  final song? => () => _deleteAnnotations(
                                    song.id,
                                  ),
                                  null => null,
                                },
                              ),
                            )
                          else if (_controls) ...[
                            // The way out at the top left, where every app
                            // has it (#1657).
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              child: LiveTopBar(
                                item: items[_index],
                                onExit: _leave,
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: LiveControlBar(
                                openMenu: _controlMenu,
                                shownHiddenParts: _shownHiddenParts,
                                item: items[_index],
                                index: _index,
                                onOverview: () => _showOverview(context),
                                // The controls of the chord sheet (key,
                                // capo, chord view, verses, font) change
                                // the song, which the drummer view does
                                // not show: it shows the set and the song
                                // map (ADR-0026, #421, #974, #1757).
                                onAdjust:
                                    items[_index].song == null || showSongMap
                                    ? null
                                    : _adjust,
                                drummerView: showSongMap,
                                // The click also on small screens (#698).
                                onAdjustClick: items[_index].song == null
                                    ? null
                                    : _adjust,
                                onFit: _fitToPage,
                                onSetKey: _setKey,
                                canEditSet: ref.watch(
                                  currentBandProvider.select(
                                    (b) => b.canManageSets,
                                  ),
                                ),
                                // Leaders and set planners (ADR-0023).
                                onUseKeyForBand:
                                    ref.watch(
                                      currentBandProvider.select(
                                        (b) => b.canManageSets,
                                      ),
                                    )
                                    ? _useKeyForBand
                                    : null,
                                onDraw:
                                    items[_index].song == null || showSongMap
                                    ? null
                                    : () => _annotations.active = true,
                                onReport: switch (items[_index].song) {
                                  null => null,
                                  final song => () => _report(context, song.id),
                                },
                                // By hand only (ADR-0089).
                                onSync: _watchCanSync() ? _syncNow : null,
                                // Only while MIDI program changes are on
                                // (ADR-0039).
                                onSendProgram:
                                    midi.enabled && items[_index].song != null
                                    ? _midi.sendAgain
                                    : null,
                                onEditProgram:
                                    midi.enabled && items[_index].song != null
                                    ? () => _editProgram(context)
                                    : null,
                                // Native apps, where switched on (ADR-0068);
                                // while projecting it shows the links.
                                onProject:
                                    !ref.watch(projectionAvailableProvider)
                                    ? null
                                    : () => _project(context),
                                projecting: _projection.running,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
              LiveInfoBar(
                beat: _beat,
                compactLandscape: compactLandscape,
                web: web,
                midi: midi,
                wakeLockFailed: _wakeLock.failed,
                nextLabel: next == null ? null : _nextLabel(_index + 1, l10n),
                songPages: _stage.songPageFor(_index),
                progress: _stage.progress,
                song: items[_index].song,
                index: _index,
                count: items.length,
                clock: clock.$1 ? clock.$2 : null,
                elapsedSince: clock.$3 ? _playingSince : null,
                onRestartElapsed: _restartElapsed,
                battery: clock.$4,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _nextLabel(int index, AppLocalizations l10n) => liveItemLabel(
    _items[index],
    l10n,
    beat: _beat,
    index: index,
    notation: ref.read(settingsProvider).notation,
  );
}

/// Minimum width of the stage for the wide song map: beat and set on the
/// left, the song on the right (ADR-0026; the breakpoint of the app's other
/// two-column layouts).
const _wideSongMap = 900.0;

/// Below this shortest side of the stage (phones), drummer mode shows only
/// the beat and the set, no song map (ADR-0026, #421).
const _compactDrums = 600.0;
