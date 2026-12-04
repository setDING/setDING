import 'dart:math' as math;

import 'package:chordpro/chordpro.dart' hide Key;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/annotation.dart' show LayoutFingerprint, textHash;
import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../annotations/annotated_page.dart';
import '../render/chord_diagram.dart';
import '../render/render_cache.dart';
import '../render/song_image.dart';
import '../render/song_view.dart';

/// Fits the song to [page] like live mode (ADR-0007): with automatic
/// fitting, font size and columns are chosen so that the whole song fits;
/// the personal font scale applies on top. When it does not fit (or without
/// automatic fitting) the song keeps the base font size and is split into as
/// many columns as needed, up to what the width allows, and scrolls.
class FittedSongBody extends ConsumerWidget {
  const FittedSongBody({
    super.key,
    required this.songId,
    required this.source,
    required this.song,
    required this.overlay,
    required this.formatter,
    required this.page,
    required this.attachments,
    required this.imageLookup,
  });

  final String songId;

  /// The ChordPro text, for the layout of freehand annotations.
  final String source;
  final Song song;
  final SongOverlay overlay;
  final ChordFormatter formatter;
  final Size page;
  final List<AttachmentEntry> attachments;
  final ImageLookup imageLookup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l10n = AppLocalizations.of(context);
    final lyricsOnly = settings.displayMode == DisplayMode.lyricsOnly;
    final resolver = DiagramResolver(
      song,
      formatter,
      diagramInstrumentFor(
        settings.instrument,
        bassStrings: settings.bassStrings,
        violinChords: settings.violinChords,
      ),
      showTones: settings.chordTones,
    );
    final diagrams = diagramsPosition(
      song.diagrams,
      settings.diagrams,
      choice: overlay.diagrams,
    );
    final textScaler = MediaQuery.textScalerOf(context);
    final baseStyle = DefaultTextStyle.of(context).style;
    final scale = overlay.fontScale;
    // {columns} in the song wins over the automatic choice.
    final songColumns =
        settings.columns == ColumnMode.auto && song.columns != null
        ? song.columns!.clamp(1, 4)
        : null;
    final maxColumns = songColumns ?? settings.maxColumns;
    // By content: the list is loaded anew on every change.
    final key = (
      song,
      formatter.transpose,
      formatter.capo,
      formatter.notation,
      formatter.view,
      formatter.numeralSpelling,
      lyricsOnly,
      overlay.notes,
      diagrams,
      settings.instrument,
      resolver.cacheKey,
      textScaler,
      baseStyle,
      [for (final a in attachments) '${a.id}/${a.name}/${a.fileName}']
          .join('\n'),
      Localizations.localeOf(context),
      settings.songDisplay,
    );

    SongRenderOptions options(
      double fontSize,
      int columns,
      bool collapse,
      SongLayout layout,
    ) => SongRenderOptions(
      formatter: formatter,
      lyricsOnly: lyricsOnly,
      fontSize: fontSize,
      columns: columns,
      notes: overlay.notes,
      collapseRecalls: collapse,
      diagramResolver: resolver,
      diagramsPosition: diagrams,
      imageLookup: imageLookup,
      layout: layout,
      display: settings.songDisplay,
    );

    if (settings.autoFit && page.width > 0 && page.height > 0) {
      final fit = _fits.get(
        (
          key,
          settings.fontSize,
          songColumns,
          settings.maxColumns,
          settings.chorusRepeat,
          page,
        ),
        () => fitSong(
          song,
          formatter: formatter,
          lyricsOnly: lyricsOnly,
          labeler: sectionLabeler(l10n),
          notes: overlay.notes,
          baseFontSize: settings.fontSize,
          maxFontSize: settings.fontSize * 2,
          minFontSize: AppSettings.minFontSize,
          size: page,
          textScaler: textScaler,
          baseStyle: baseStyle,
          minColumns: songColumns ?? 1,
          maxColumns: maxColumns,
          chorusRepeat: settings.chorusRepeat,
          diagramResolver: resolver,
          diagramsPosition: diagrams,
          imageLookup: imageLookup,
          display: settings.songDisplay,
        ),
      );
      if (fit.fits && fit.layout != null) {
        final layout = fit.layout!;
        final font = fit.fontSize * scale;
        // A larger personal scale may need fewer columns: chord lines must
        // fit (breaks in the song keep their columns).
        var columns = fit.columns;
        if (forcedColumns(layout.blocks) == null) {
          final widest = layout.metrics.fold<double>(
            0,
            (w, m) => math.max(w, m.minWidth),
          );
          while (columns > 1 &&
              columnWidth(page.width, columns, font) < widest * font) {
            columns--;
          }
        }
        return _annotated(
          settings,
          font,
          columns,
          lyricsOnly,
          SongBody(
            song: song,
            options: options(font, columns, fit.collapseRecalls, layout),
          ),
        );
      }
    }

    // Does not fit (or no automatic fitting): base font size, columns.
    final collapse = settings.chorusRepeat == ChorusRepeat.label;
    final layout = _layouts.get(
      (key, collapse),
      () => layoutSong(
        song,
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
      ),
    );
    final font = settings.fontSize * scale;
    final columns = scrollColumns(
      layout,
      fontSize: font,
      size: page,
      maxColumns: maxColumns,
    );
    return _annotated(
      settings,
      font,
      columns,
      lyricsOnly,
      SongBody(song: song, options: options(font, columns, collapse, layout)),
    );
  }

  /// The person's freehand annotations over [body], shown at their lines:
  /// they are drawn in live mode, whose pages this screen does not have
  /// (ADR-0032).
  Widget _annotated(
    AppSettings settings,
    double font,
    int columns,
    bool lyricsOnly,
    Widget body,
  ) => AnnotatedPage(
    songId: songId,
    page: 0,
    layout: LayoutFingerprint(
      mode: 'screen',
      width: page.width,
      height: page.height,
      font: font,
      columns: columns,
      lyricsOnly: lyricsOnly,
      verseChords: overlay.verseChordsOn(settings).name,
      stackedChoruses: overlay.stackedChorusesOn(settings),
      content: textHash(source),
    ),
    font: font,
    hidden: overlay.hideAnnotations,
    child: body,
  );
}

/// Results of [fitSong] for the song screen.
final _fits = LruCache<Object, SongFit>(8);

/// Measured songs for the song screen when they do not fit.
final _layouts = LruCache<Object, SongLayout>(8);
