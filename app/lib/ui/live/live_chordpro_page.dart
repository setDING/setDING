import 'dart:collection';
import 'dart:developer' show Timeline;
import 'dart:math' as math;

import 'package:chordpro/chordpro.dart' hide Key;
import 'package:flutter/gestures.dart' show Drag;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/annotation.dart' show LayoutFingerprint, textHash;
import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../annotations/annotated_page.dart';
import '../annotations/annotation_editor.dart';
import '../render/line_marks.dart';
import '../render/song_header.dart';
import '../render/chord_diagram.dart';
import '../render/render_cache.dart';
import '../render/song_image.dart';
import '../render/song_view.dart';
import 'live_preparation.dart';
import 'live_beat.dart';
import 'live_hidden_parts.dart';
import 'part_note_dialog.dart';
import 'song_map_view.dart';
import 'song_page_controller.dart';

/// A song shown as ChordPro in live mode (ADR-0007): the header, then the
/// song fitted to the page, split into pages or scrolling.
class LiveChordProPage extends ConsumerWidget {
  const LiveChordProPage({
    super.key,
    required this.index,
    required this.annotations,
    required this.shownSequence,
    required this.songMap,
    required this.song,
    required this.parsed,
    required this.fullSong,
    required this.chorusOnce,
    required this.hiddenParts,
    required this.hiddenPartsShown,
    required this.onToggleHiddenParts,
    required this.dimSection,
    required this.overlay,
    required this.transpose,
    this.temporaryKeyNote,
    required this.setSequence,
    required this.bandSequence,
    required this.bandTempo,
    required this.scrollController,
    required this.fitController,
    required this.songPageController,
    required this.preparation,
    required this.attachments,
    required this.imageLookup,
  });

  /// Position of the item in the set.
  final int index;

  /// Drawing mode for freehand annotations (ADR-0032).
  final AnnotationEditor annotations;

  /// The sequence shown (set, band or song), empty for all parts: part of
  /// the layout annotations are drawn on.
  final String shownSequence;

  /// The song map instead of the song (drums, ADR-0026); null for the song.
  final List<SongMapEntry>? songMap;
  final SongEntry song;
  final Song parsed;

  /// The song with all its parts as written, which names the parts as the
  /// sequence does.
  final Song fullSong;

  /// Whether [parsed] leaves out choruses written out again (#955): part
  /// of the layout annotations are drawn on.
  final bool chorusOnce;

  /// The parts the settings hide, named in the header; while
  /// [hiddenPartsShown], [parsed] has them all the same (#1981).
  final HiddenParts hiddenParts;
  final bool hiddenPartsShown;
  final VoidCallback onToggleHiddenParts;

  /// Parts outside the set's sequence, shown dimmed; null for none.
  final bool Function(Section section)? dimSection;
  final SongOverlay overlay;

  /// Semitones to the song as played: band arrangement and set item in a
  /// set, the personal key otherwise ([LiveItem.transposeWith]).
  final int transpose;

  /// Says on the stage that the key is one for now and names the set's
  /// (#1602); null when the song is played in the key of the set.
  final String? temporaryKeyNote;
  final String? setSequence;
  final String? bandSequence;
  final int? bandTempo;
  final ScrollController scrollController;
  final LiveFitController fitController;
  final SongPageController songPageController;

  /// How far the page is built: a page that is not complete fits the song
  /// outside of frames and builds it in steps (issue #296).
  final PagePreparation preparation;

  /// Attachments of the song; [imageLookup] finds images among them.
  final List<AttachmentEntry> attachments;
  final ImageLookup imageLookup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l10n = AppLocalizations.of(context);
    final formatter = ChordFormatter.forSong(
      parsed,
      transpose: transpose,
      capo: overlay.capoFret,
      notation: settings.notation,
      view: overlay.chordView ?? settings.chordView,
      numeralSpelling: settings.numeralSpelling,
      style: settings.chordStyle,
      superscript: settings.chordSuperscript,
    );
    final lyricsOnly = settings.displayMode == DisplayMode.lyricsOnly;
    final resolver = DiagramResolver(
      parsed,
      formatter,
      diagramInstrumentFor(
        settings.instrument,
        bassStrings: settings.bassStrings,
        violinChords: settings.violinChords,
      ),
      showTones: settings.chordTones,
    );
    final diagrams = diagramsPosition(
      parsed.diagrams,
      settings.diagrams,
      choice: overlay.diagrams,
    );
    // The margins belong to the scroll view (and the header to the drag
    // area below), so drags on empty areas scroll the song too.
    return _DragToScroll(
      controller: scrollController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(_margin, 12, _margin, 12),
            child: SongHeader(
              title: song.title.isEmpty ? l10n.untitled : song.title,
              artist: song.artist,
              song: parsed,
              formatter: formatter,
              compact: true,
              stage: true,
              stageKeyNote: temporaryKeyNote,
              setSequence: setSequence,
              bandSequence: bandSequence,
              bandTempo: bandTempo,
              hiddenParts: hiddenParts.isEmpty
                  ? null
                  : HiddenPartsChip(
                      count: hiddenParts.count,
                      names: hiddenParts.names(l10n),
                      shown: hiddenPartsShown,
                      onTap: onToggleHiddenParts,
                    ),
              // Drummer mode (ADR-0026): the tempo as played tonight
              // starts the beat; the dots follow it.
              stageTempo: (bandTempo ?? parsed.tempo) == null
                  ? null
                  : StageTempoChip(index: index),
              stageBeat: BeatDots(index: index),
              // The song map is shown with the drum panel, which shows the
              // beat large; its blocks are the sequence (#1719), and the
              // drummer needs neither key nor authors (#2176).
              titleOnly: songMap != null,
            ),
          ),
          Expanded(
            // Rebuilt when the preparation goes on, e.g. once the fit is
            // there.
            child: ListenableBuilder(
              listenable: preparation,
              builder: (context, _) => LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(
                    constraints.maxWidth - 2 * _margin,
                    constraints.maxHeight,
                  );
                  final scale = overlay.fontScale;
                  final textScaler = MediaQuery.textScalerOf(context);
                  // Space for notes below the sequence (ADR-0082).
                  final noteSpace = overlay.noteSpaceOn(settings);
                  double gapAt(double font) =>
                      noteSpaceHeight(noteSpace.lines, font, textScaler);
                  final baseStyle = DefaultTextStyle.of(context).style;
                  // By content: the list is loaded anew after the page was
                  // disposed.
                  final attachmentsKey = [
                    for (final a in attachments)
                      '${a.id}/${a.name}/${a.fileName}',
                  ].join('\n');
                  final locale = Localizations.localeOf(context);
                  final map = songMap;
                  // Fitted ahead (#2023): only the song map needs no fit.
                  if (map != null && preparation.warmOnly) {
                    return const SizedBox.shrink();
                  }
                  if (map != null) {
                    songPageController.attach(1);
                    fitController.fontScale = null;
                    return SongMapView(
                      entries: map,
                      notes: overlay.partNotes,
                      onNote: (anchor, here) => editPartNote(
                        context,
                        ref,
                        songId: song.id,
                        notes: overlay.partNotes,
                        anchor: anchor,
                        here: here,
                      ),
                      // One font for the drummer view (#1757), not the
                      // song's own.
                      scale: settings.drumFontScale,
                      controller: scrollController,
                      padding: EdgeInsets.fromLTRB(
                        _margin,
                        0,
                        _margin,
                        size.height * 0.25,
                      ),
                    );
                  }
                  if (!settings.autoFit) {
                    songPageController.attach(1);
                    final columns = settings.columns == ColumnMode.auto
                        ? 1
                        : settings.maxColumns;
                    final collapse =
                        settings.chorusRepeat == ChorusRepeat.label;
                    // Fit to page keeps the columns and the chorus display and
                    // only measures the font scale (on demand: it measures
                    // every line of the song).
                    fitController.fontScale = () {
                      final fit = fitSong(
                        parsed,
                        formatter: formatter,
                        lyricsOnly: lyricsOnly,
                        labeler: sectionLabeler(l10n),
                        notes: overlay.notes,
                        baseFontSize: settings.fontSize,
                        maxFontSize: settings.fontSize * maxLiveFontScale,
                        minFontSize: settings.fontSize * minLiveFontScale,
                        size: size,
                        textScaler: textScaler,
                        baseStyle: baseStyle,
                        minColumns: columns,
                        maxColumns: columns,
                        chorusRepeat: collapse
                            ? ChorusRepeat.label
                            : ChorusRepeat.full,
                        diagramResolver: resolver,
                        diagramsPosition: diagrams,
                        imageLookup: imageLookup,
                        display: settings.songDisplay,
                        noteLines: noteSpace.lines,
                      );
                      return fit.fits
                          // A small margin for measurement differences, which
                          // the fitted view absorbs with a FittedBox.
                          ? fit.fontSize / settings.fontSize * 0.98
                          : minLiveFontScale;
                    };
                    // Several columns are measured to split the song; the
                    // measurement does not depend on the font size.
                    final layoutKey = (
                      parsed,
                      formatter.transpose,
                      formatter.capo,
                      formatter.notation,
                      formatter.view,
                      formatter.numeralSpelling,
                      formatter.style,
                      formatter.superscript,
                      lyricsOnly,
                      overlay.notes,
                      collapse,
                      diagrams,
                      settings.instrument,
                      resolver.cacheKey,
                      textScaler,
                      baseStyle,
                      attachmentsKey,
                      locale,
                      settings.songDisplay,
                    );
                    SongLayout measure() => layoutSong(
                      parsed,
                      formatter: formatter,
                      lyricsOnly: lyricsOnly,
                      labeler: sectionLabeler(l10n),
                      notes: overlay.notes,
                      collapseRecalls: collapse,
                      diagramResolver: resolver,
                      diagramsPosition: diagrams,
                      textScaler: textScaler,
                      baseStyle: baseStyle,
                      imageLookup: imageLookup,
                      display: settings.songDisplay,
                    );
                    SongLayout? layout;
                    if (columns > 1) {
                      layout = preparation.fitsAtOnce
                          ? _layouts.get(layoutKey, () {
                              preparation.missed();
                              return measure();
                            })
                          : _layouts.lookup(layoutKey);
                      if (layout == null) {
                        return _later(() => _layouts.get(layoutKey, measure));
                      }
                    }
                    if (preparation.warmOnly) return const SizedBox.shrink();
                    return _scrolling(
                      size,
                      noteSpace,
                      gapAt(settings.fontSize * scale),
                      _options(
                        formatter,
                        lyricsOnly,
                        settings.fontSize * scale,
                        columns,
                        collapse,
                        resolver,
                        diagrams,
                        settings.songDisplay,
                        layout: layout,
                      ),
                      settings,
                    );
                  }
                  final songColumns =
                      settings.columns == ColumnMode.auto &&
                          parsed.columns != null
                      ? parsed.columns!.clamp(1, 4)
                      : null;
                  // Rebuilds (page changes, overlay events) reuse the fit:
                  // fitting measures every line of the song.
                  final fitKey = (
                    parsed,
                    formatter.transpose,
                    formatter.capo,
                    formatter.notation,
                    formatter.view,
                    formatter.numeralSpelling,
                    formatter.style,
                    formatter.superscript,
                    lyricsOnly,
                    overlay.notes,
                    settings.fontSize,
                    songColumns,
                    settings.maxColumns,
                    settings.chorusRepeat,
                    diagrams,
                    settings.instrument,
                    resolver.cacheKey,
                    size,
                    textScaler,
                    baseStyle,
                    attachmentsKey,
                    locale,
                    settings.songDisplay,
                    noteSpace,
                  );
                  SongFit fitNow() => fitSong(
                    parsed,
                    formatter: formatter,
                    lyricsOnly: lyricsOnly,
                    labeler: sectionLabeler(l10n),
                    notes: overlay.notes,
                    baseFontSize: settings.fontSize,
                    maxFontSize: settings.fontSize * 2,
                    minFontSize: AppSettings.minFontSize,
                    size: size,
                    textScaler: textScaler,
                    baseStyle: baseStyle,
                    // {columns} in the song wins over the automatic choice.
                    minColumns: songColumns ?? 1,
                    maxColumns: songColumns ?? settings.maxColumns,
                    chorusRepeat: settings.chorusRepeat,
                    diagramResolver: resolver,
                    diagramsPosition: diagrams,
                    imageLookup: imageLookup,
                    maxPages: _maxSongPages,
                    display: settings.songDisplay,
                    noteLines: noteSpace.lines,
                  );
                  // A page that is prepared ahead fits the song outside of
                  // frames (issue #296); the page on stage at once.
                  final fit = preparation.fitsAtOnce
                      ? _fits.get(fitKey, () {
                          preparation.missed();
                          return _countFit(fitNow);
                        })
                      : _fits.lookup(fitKey);
                  if (fit == null) {
                    return _later(() => _fits.get(fitKey, fitNow));
                  }
                  if (preparation.warmOnly) return const SizedBox.shrink();
                  if (!fit.fits) {
                    songPageController.attach(1);
                    return _scrolling(
                      size,
                      noteSpace,
                      gapAt(fit.fontSize * scale),
                      _options(
                        formatter,
                        lyricsOnly,
                        fit.fontSize * scale,
                        fit.columns,
                        fit.collapseRecalls,
                        resolver,
                        diagrams,
                        settings.songDisplay,
                      ),
                      settings,
                    );
                  }
                  final gap = gapAt(fit.fontSize * scale);
                  final pages = _songPages(fit, scale, size, gap);
                  // Measured at the reference size: valid for any scale.
                  SongRenderOptions options(SongLayout? layout) => _options(
                    formatter,
                    lyricsOnly,
                    fit.fontSize * scale,
                    pages?.columns ?? fit.columns,
                    fit.collapseRecalls,
                    resolver,
                    diagrams,
                    settings.songDisplay,
                    layout: layout,
                    pageHeight: pages == null ? null : size.height - gap,
                  );
                  // Does not fit on pages (e.g. a section taller than the
                  // page at a large personal font scale): scrolling.
                  if (pages == null) {
                    songPageController.attach(1);
                    return _scrolling(
                      size,
                      noteSpace,
                      gap,
                      options(fit.layout),
                      settings,
                    );
                  }
                  songPageController.attach(
                    pages.ends.length,
                    sections: _firstSections(fit.layout, pages.ends),
                    parts: pages.ends.length == 1
                        ? const []
                        : pageParts(
                            fullSong,
                            fit.layout?.blocks ?? const [],
                            pages.ends,
                            outside: dimSection,
                          ),
                  );
                  // All pages of the song are built (and prepared ahead),
                  // so turning a page of the song only shows another one.
                  // Fits: no scrolling. FittedBox only shrinks, as a safety
                  // net for small measurement differences (e.g. wrapped
                  // notes).
                  final layout = fit.layout;
                  final pageLayouts = [
                    for (final (page, end) in pages.ends.indexed)
                      layout == null || pages.ends.length == 1
                          ? layout
                          : layoutPart(
                              layout,
                              page == 0 ? 0 : pages.ends[page - 1],
                              end,
                            ),
                  ];
                  final uneven = unevenColumns([
                    for (final part in pageLayouts)
                      if (part != null)
                        arrangeColumns(
                          part,
                          columns: pages.columns,
                          fontSize: fit.fontSize * scale,
                          width: size.width,
                          height: size.height - gap,
                        ),
                  ]);
                  final pageBodies = <Widget>[];
                  var firstLine = 0;
                  final font = fit.fontSize * scale;
                  final content = textHash(song.chordproSource);
                  final songLines = songLineMarks(parsed);
                  for (final (page, pageLayout) in pageLayouts.indexed) {
                    pageBodies.add(
                      // Freehand annotations of this page (ADR-0032).
                      AnnotatedPage(
                        key: ValueKey(('song-page-annotations', page)),
                        songId: song.id,
                        page: page,
                        layout: LayoutFingerprint(
                          mode: 'page',
                          pages: pages.ends.length,
                          width: size.width,
                          height: size.height,
                          font: font,
                          columns: pages.columns,
                          unevenColumns: uneven,
                          lyricsOnly: lyricsOnly,
                          verseChords: overlay.verseChordsOn(settings).name,
                          stackedChoruses: overlay.stackedChorusesOn(settings),
                          chorusOnce: chorusOnce,
                          content: content,
                          sequence: shownSequence,
                          noteSpace: noteSpace.name,
                        ),
                        font: font,
                        songLines: songLines,
                        editor: annotations,
                        hidden: overlay.hideAnnotations,
                        // The space for notes stays free above the song,
                        // and the song stands at the bottom of the page, so
                        // leftover space adds to it (ADR-0082).
                        child: Padding(
                          padding: EdgeInsets.only(top: gap),
                          child: Align(
                            alignment: noteSpace == NoteSpace.none
                                ? Alignment.topLeft
                                : Alignment.bottomLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topLeft,
                              child: SizedBox(
                                width: size.width,
                                child: SongBody(
                                  key: ValueKey(('song-page', page)),
                                  song: parsed,
                                  options: options(pageLayout),
                                  progress: preparation.body,
                                  firstLine: firstLine,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                    for (final b in pageLayout?.blocks ?? const <SongBlock>[]) {
                      firstLine += songBlockLines(b);
                    }
                  }
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _margin),
                    child: ListenableBuilder(
                      listenable: songPageController,
                      builder: (context, _) => IndexedStack(
                        index: math.min(
                          songPageController.page,
                          pageBodies.length - 1,
                        ),
                        sizing: StackFit.expand,
                        children: pageBodies,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Nothing below the header yet: [work] (fitting or measuring the song)
  /// runs outside of frames first (issue #296).
  Widget _later(VoidCallback work) {
    preparation.later(work);
    return const SizedBox.shrink();
  }

  SongRenderOptions _options(
    ChordFormatter formatter,
    bool lyricsOnly,
    double fontSize,
    int columns,
    bool collapseRecalls,
    DiagramResolver resolver,
    DiagramsPosition diagrams,
    SongDisplay display, {
    SongLayout? layout,
    double? pageHeight,
  }) => SongRenderOptions(
    formatter: formatter,
    lyricsOnly: lyricsOnly,
    fontSize: fontSize,
    columns: columns,
    pageHeight: pageHeight,
    notes: overlay.notes,
    collapseRecalls: collapseRecalls,
    diagramResolver: resolver,
    diagramsPosition: diagrams,
    imageLookup: imageLookup,
    layout: layout,
    display: display,
    dimSection: dimSection,
  );

  /// Columns and pages of a fitted song at the personal font [scale] below
  /// the space for notes of height [gap]; null when it does not fit on
  /// pages and must scroll.
  ({int columns, List<int> ends})? _songPages(
    SongFit fit,
    double scale,
    Size size,
    double gap,
  ) {
    final layout = fit.layout;
    if (layout == null || layout.blocks.isEmpty) {
      return (columns: fit.columns, ends: [layout?.blocks.length ?? 0]);
    }
    // Breaks in the song decide the columns: one page, as fitted.
    if (forcedColumns(layout.blocks) != null) {
      return scale <= 1.0
          ? (columns: fit.columns, ends: [layout.blocks.length])
          : null;
    }
    // Larger text may need fewer columns: songPages uses up to as many.
    final ends = songPages(
      layout,
      columns: fit.columns,
      fontSize: fit.fontSize * scale,
      // The space for notes is kept free on every page (ADR-0082).
      size: Size(size.width, size.height - gap),
    );
    return ends == null ? null : (columns: fit.columns, ends: ends);
  }

  /// A song that scrolls, with the space for notes of height [gap] once
  /// above it (ADR-0082).
  Widget _scrolling(
    Size size,
    NoteSpace noteSpace,
    double gap,
    SongRenderOptions options,
    AppSettings settings,
  ) => SingleChildScrollView(
    controller: scrollController,
    padding: EdgeInsets.fromLTRB(_margin, 0, _margin, size.height * 0.25),
    // Freehand annotations of the scrolled song (ADR-0032).
    child: AnnotatedPage(
      songId: song.id,
      page: 0,
      layout: LayoutFingerprint(
        mode: 'scroll',
        width: size.width,
        height: size.height,
        font: options.fontSize,
        columns: options.columns,
        unevenColumns: switch (options.layout) {
          final layout? when options.columns > 1 => unevenColumns([
            arrangeColumns(
              layout,
              columns: options.columns,
              fontSize: options.fontSize,
              width: size.width,
            ),
          ]),
          _ => '',
        },
        lyricsOnly: options.lyricsOnly,
        verseChords: overlay.verseChordsOn(settings).name,
        stackedChoruses: overlay.stackedChorusesOn(settings),
        chorusOnce: chorusOnce,
        content: textHash(song.chordproSource),
        sequence: shownSequence,
        noteSpace: noteSpace.name,
      ),
      font: options.fontSize,
      songLines: songLineMarks(parsed),
      editor: annotations,
      hidden: overlay.hideAnnotations,
      child: Padding(
        padding: EdgeInsets.only(top: gap),
        child: SongBody(
          song: parsed,
          options: options,
          progress: preparation.body,
        ),
      ),
    ),
  );
}

/// Entries of the caches of fits outside of a set.
const _defaultFits = 16;

/// Results of [fitSong] for the songs of live mode.
final _fits = LruCache<Object, SongFit>(_defaultFits);

/// Measured songs for scrolling with several columns.
final _layouts = LruCache<Object, SongLayout>(_defaultFits);

/// Makes room for the fits of a set of [items] in live mode, in both
/// orientations (null: as before), so a long set does not push out its own
/// start (#2023).
void reserveLiveFits(int? items) {
  final capacity = items == null
      ? _defaultFits
      : math.max(_defaultFits, 2 * items + 4);
  _fits.capacity = capacity;
  _layouts.capacity = capacity;
  reserveParsedSongs(items);
}

/// Songs fitted in the frame that showed them, for tests and profiling: a
/// fit that was not prepared ahead.
@visibleForTesting
int debugFitsInFrame = 0;

SongFit _countFit(SongFit Function() fit) {
  debugFitsInFrame++;
  return Timeline.timeSync('LiveChordProPage.fitInFrame', fit);
}

/// Most pages a song is split into to fit it in live mode (ADR-0007).
const _maxSongPages = 4;

/// The source line of the first section on each page of a song split at
/// [ends] (block indices), for the lyrics projection (ADR-0068 §6).
List<int?> _firstSections(SongLayout? layout, List<int> ends) {
  final blocks = layout?.blocks;
  if (blocks == null) return const [];
  return [
    for (var page = 0; page < ends.length; page++)
      () {
        for (var b = page == 0 ? 0 : ends[page - 1]; b < ends[page]; b++) {
          if (blocks[b].shownSection case final section?) {
            return sourceLineOf(section);
          }
        }
        return null;
      }(),
  ];
}

/// The parts of [song] on each page as sequence codes (`C2, Tag`, #2180),
/// without those [outside] the sequence. [blocks] are shown, each page up to
/// one of [ends]; they may leave out or stack sections of [song], so they are
/// found by their source lines.
@visibleForTesting
List<String> pageParts(
  Song song,
  List<SongBlock> blocks,
  List<int> ends, {
  bool Function(Section section)? outside,
}) {
  final codes = SplayTreeMap<int, String>();
  for (final (:part, :section) in playedParts(song, const [])) {
    final line = section == null ? null : sourceLineOf(section);
    if (line != null) codes[line] = part.code;
  }
  Iterable<String> partsOf(Section section) sync* {
    if (codes[sourceLineOf(section)] case final code?) yield code;
    // Stacked verses: each row is a line of its own verse.
    for (final line in section.lines.whereType<StackedLine>()) {
      for (final row in line.rows) {
        final source = sourceLineOf(row.line);
        final start = source == null ? null : codes.lastKeyBefore(source);
        if (start != null) yield codes[start]!;
      }
    }
  }

  return [
    for (final (page, end) in ends.indexed)
      {
        for (final block in blocks.sublist(page == 0 ? 0 : ends[page - 1], end))
          if (block.shownSection case final section?
              when !(outside?.call(section) ?? false))
            ...partsOf(section),
      }.join(', '),
  ];
}

/// Range of the personal font scale (ADR-0006).
const minLiveFontScale = 0.5;
const maxLiveFontScale = 2.5;

/// Lets the control bar fit the song of a page to the page.
class LiveFitController {
  /// Font scale at which the song fits the page; null when the page cannot
  /// be fitted (e.g. a PDF).
  double Function()? fontScale;
}

/// Horizontal page margin of a song in live mode.
const _margin = 20.0;

/// Lets vertical drags outside the scroll view (e.g. on the header) scroll
/// the song, with the same physics as a drag inside it. Drags that start in
/// the scroll view are handled there, as it wins the gesture arena.
class _DragToScroll extends StatefulWidget {
  const _DragToScroll({required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  @override
  State<_DragToScroll> createState() => _DragToScrollState();
}

class _DragToScrollState extends State<_DragToScroll> {
  Drag? _drag;
  ScrollHoldController? _hold;

  ScrollPosition? get _position =>
      widget.controller.hasClients ? widget.controller.position : null;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onVerticalDragDown: (_) => _hold = _position?.hold(() => _hold = null),
    onVerticalDragStart: (details) =>
        _drag = _position?.drag(details, () => _drag = null),
    onVerticalDragUpdate: (details) => _drag?.update(details),
    onVerticalDragEnd: (details) => _drag?.end(details),
    onVerticalDragCancel: () {
      _hold?.cancel();
      _drag?.cancel();
    },
    child: widget.child,
  );
}
