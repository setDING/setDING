import 'package:chordpro/chordpro.dart' hide Key;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../sync/sync_controller.dart';
import '../../data/attachment_lookup.dart';
import '../../data/attachment_storage.dart';
import '../../data/database.dart';
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../data/storage_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../annotations/annotated_page.dart';
import '../annotations/annotation_editor.dart';
import '../platform/stored_file_view.dart';
import '../render/render_cache.dart';
import '../sets/set_item_label.dart';
import 'live_preparation.dart';
import 'pdf_crop.dart' show pdfCropStoreProvider;
import 'pdf_spread_view.dart';
import 'live_chordpro_page.dart';
import 'song_page_controller.dart';
import 'live_hidden_parts.dart';
import 'live_item.dart';

/// One item of the set on stage: a song as ChordPro or PDF, or a marker.
class LiveItemPage extends ConsumerWidget {
  const LiveItemPage({
    super.key,
    required this.item,
    required this.index,
    required this.scrollController,
    required this.pdfController,
    required this.spreadController,
    required this.fitController,
    required this.songPageController,
    required this.preparation,
    required this.onTap,
    required this.annotations,
    required this.shownHiddenParts,
  });

  final LiveItem item;

  /// Position of the item in the set.
  final int index;
  final ScrollController scrollController;
  final PdfViewerController pdfController;

  /// How far the page is built (issue #296).
  final PagePreparation preparation;

  /// Position when the PDF is shown as two pages side by side (landscape).
  final PdfSpreadController spreadController;

  /// Tap at a position of the page; the viewer of a PDF handles taps itself,
  /// so it forwards them to the tap zones of the live screen.
  final ValueChanged<Offset> onTap;

  /// Measures the font scale that fits the song to the page.
  final LiveFitController fitController;

  /// Page of a song split into pages.
  final SongPageController songPageController;

  /// Drawing mode for freehand annotations (ADR-0032).
  final AnnotationEditor annotations;

  /// The songs whose hidden parts are shown for now (#1981); the live
  /// screen builds the page again when they change.
  final ShownHiddenParts shownHiddenParts;

  /// Freehand annotations on page [number] of the PDF [attachmentId].
  Widget _pdfAnnotations(
    String songId,
    String attachmentId,
    int number, {
    required bool hidden,
  }) => AnnotatedPage(
    key: ValueKey(('pdf-annotations', attachmentId, number)),
    songId: songId,
    target: attachmentId,
    page: number,
    editor: annotations,
    hidden: hidden,
    child: const SizedBox.expand(),
  );

  /// Portrait with the white margin kept: one page at a time, fit to
  /// width.
  /// The background around the pages follows the stage appearance.
  Widget _portraitPdf(
    StoredFile file,
    Key key,
    Color background, {
    required Widget Function(int pageNumber) pageOverlay,
  }) => storedPdfViewer(
    file,
    key: key,
    controller: pdfController,
    params: PdfViewerParams(
      backgroundColor: background,
      // No text selection on stage: drags and long presses would
      // select text instead of moving the sheet.
      textSelectionParams: const PdfTextSelectionParams(enabled: false),
      onGeneralTap: (context, controller, details) {
        if (details.type != PdfViewerGeneralTapType.tap) return false;
        onTap(details.localPosition);
        return true;
      },
      pageOverlaysBuilder: (context, pageRect, page) => [
        Positioned.fill(child: pageOverlay(page.pageNumber)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = item.song;
    if (song == null) {
      final details = item.details;
      return details == null || details.isEmpty
          ? _MarkerPage(item: item)
          : _MarkerNotesPage(
              item: item,
              details: details,
              fontSize:
                  ref.watch(settingsProvider.select((s) => s.fontSize)) *
                  _notesScale,
              controller: scrollController,
            );
    }

    final storedOverlay = ref.watch(overlayProvider(song.id));
    final storedAttachments = ref.watch(attachmentsProvider(song.id));
    // Nothing is built before both are read (#2023): with the defaults the
    // song would be fitted, and for a frame shown, in the wrong key or
    // without its PDF, and fitted again once they are there. The live
    // screen reads them for the whole set when it opens, so a turn finds
    // them.
    if (!(storedOverlay.hasValue || storedOverlay.hasError) ||
        !(storedAttachments.hasValue || storedAttachments.hasError)) {
      preparation.loading = true;
      return const SizedBox.expand(key: Key('live-page-loading'));
    }
    preparation.loading = false;
    final overlay =
        storedOverlay.value ?? SongRepository.defaultOverlay(song.id);
    final attachments = storedAttachments.value ?? const <AttachmentEntry>[];
    // The web client loads the images for {image} now (#1227).
    watchWebImages(ref, attachments);
    final parsed = parseChordProCached(
      song.chordproSource,
      selectors: ref.watch(selectorsProvider),
    );

    // Set again below when the song is shown as ChordPro.
    fitController.fontScale = null;
    final pdf = livePdfFor(
      attachments,
      item.attachmentId ?? overlay.liveView,
      hasChordPro: parsed.hasContent,
    );
    // A PDF is not fitted, and not opened ahead (#2023).
    if (pdf != null && preparation.warmOnly) return const SizedBox.shrink();
    if (pdf != null) {
      songPageController.attach(1);
      var file = ref.watch(attachmentStorageProvider).file(pdf.fileName);
      if (!file.existsSync()) {
        // The web client loads the PDF now (ADR-0018); the apps show it
        // once the sync has downloaded it (ADR-0009).
        final fetched = ref.watch(attachmentFileProvider(pdf.id));
        if (fetched.isLoading) {
          return const Center(
            key: Key('pdf-loading'),
            child: CircularProgressIndicator(),
          );
        }
        if (fetched.value case final loaded?) {
          file = loaded;
        } else {
          final l10n = AppLocalizations.of(context);
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                fetched.hasError ? l10n.pdfLoadFailed : l10n.pdfMissing,
                key: const Key('pdf-missing'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          );
        }
      }
      // Landscape: two pages side by side, fitted to the screen (ADR-0009).
      final stored = file;
      final pdfKey = ValueKey(pdf.id);
      Widget annotationsOn(int number) => _pdfAnnotations(
        song.id,
        pdf.id,
        number,
        hidden: overlay.hideAnnotations,
      );
      // Without the white margin unless the person keeps it for this song
      // (#1578): then portrait shows the whole cropped page as well.
      final crop = overlay.cropPdf ?? true;
      final crops = ref.watch(pdfCropStoreProvider);
      return LayoutBuilder(
        builder: (context, constraints) {
          final landscape = constraints.maxWidth > constraints.maxHeight;
          return landscape || crop
              ? PdfSpreadView(
                  key: pdfKey,
                  documentRef: storedPdfDocumentRef(stored),
                  controller: spreadController,
                  pageOverlay: annotationsOn,
                  single: !landscape,
                  crop: crop,
                  knownCrop: crop ? crops.lookup(pdf.id, pdf.sizeBytes) : null,
                  onCropFound: (found) =>
                      crops.save(pdf.id, pdf.sizeBytes, found),
                )
              : _portraitPdf(
                  stored,
                  pdfKey,
                  Theme.of(context).colorScheme.surfaceContainerHighest,
                  pageOverlay: annotationsOn,
                );
        },
      );
    }
    // The parts outside the sequence are shown dimmed or, as a personal
    // setting, hidden; which ones are hidden is shown in the header.
    final sequence = liveSequenceOf(item, parsed);
    final showOutside = ref.watch(
      settingsProvider.select((s) => s.showOutsideSequence),
    );
    final repeatedChorusOnce = ref.watch(
      settingsProvider.select((s) => s.repeatedChorusOnce),
    );
    // What the settings hide is shown for now on demand (#1981): the parts
    // outside the sequence dimmed, every chorus as written.
    final hiddenShown = shownHiddenParts.contains(song.id);
    final keepOutside = showOutside || hiddenShown;
    final chorusOnce = repeatedChorusOnce && !hiddenShown;
    final selection = sequence == null
        ? SequenceSelection(parsed, const [])
        : filterBySequenceCached(parsed, sequence, keepOutside: keepOutside);
    // The verses and choruses of the device unless the song has its own
    // choice (#1493).
    final VerseChords verseChords =
        overlay.verseChords ??
        ref.watch(settingsProvider.select((s) => s.verseChords));
    final bool stackedChoruses =
        overlay.stackedChoruses ??
        ref.watch(settingsProvider.select((s) => s.stackedChoruses));
    // Drummer mode (ADR-0026): the parts as played instead of the chords.
    final map = ref.watch(settingsProvider.select((s) => s.showSongMap))
        ? songMap(
            parsed,
            parseSequence(sequence ?? parsed.metaValue('x_sequence') ?? ''),
          )
        : null;
    final storage = ref.watch(attachmentStorageProvider);
    return LiveChordProPage(
      index: index,
      annotations: annotations,
      // With the parts outside, the layout is that of the whole song.
      shownSequence: keepOutside ? '' : sequence ?? '',
      songMap: map,
      song: song,
      // Choruses written out again left out (#955); chords in the first
      // shown verse only (#518) or the shown verses stacked (#521), and
      // stacked choruses (#953).
      parsed: songForDisplay(
        selection.song,
        verseChords,
        stackedChoruses: stackedChoruses,
        repeatedChorusOnce: chorusOnce,
      ),
      fullSong: parsed,
      chorusOnce: chorusOnce,
      // The song map follows the sequence and hides nothing.
      hiddenParts: map != null
          ? const HiddenParts()
          : HiddenParts.of(
              parsed,
              sequence: sequence,
              keepOutside: showOutside,
              chorusOnce: repeatedChorusOnce,
            ),
      hiddenPartsShown: hiddenShown,
      onToggleHiddenParts: () => shownHiddenParts.toggle(song.id),
      dimSection: selection.outside.isEmpty ? null : selection.isOutside,
      overlay: overlay,
      transpose: item.transposeWith(overlay.transpose),
      temporaryKeyNote: item.temporaryKeyNote(
        AppLocalizations.of(context),
        ref.watch(settingsProvider.select((s) => s.notation)),
      ),
      setSequence: item.setSequence,
      bandSequence: item.arrangement?.sequence,
      bandTempo: item.arrangement?.tempo,
      scrollController: scrollController,
      fitController: fitController,
      songPageController: songPageController,
      preparation: preparation,
      attachments: attachments,
      imageLookup: (src) {
        final image = imageAttachmentFor(attachments, src);
        return image == null ? null : storage.file(image.fileName);
      },
    );
  }
}

class _MarkerPage extends StatelessWidget {
  const _MarkerPage({required this.item});

  final LiveItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              markerIconData(item.icon),
              size: 72,
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(height: 16),
            Text(
              item.title(AppLocalizations.of(context)),
              textAlign: TextAlign.center,
              style: theme.textTheme.displaySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// The font of a marker's notes, relative to the one of the songs: read from
/// a stand, without chords to fit in (ADR-0087).
const _notesScale = 1.25;

/// The page of a marker with longer notes (ADR-0087): its icon and title
/// small at the top, the notes below in large type. Turns scroll to the end
/// of the notes first, as in a song that scrolls (`LiveStagePages.next`).
class _MarkerNotesPage extends StatelessWidget {
  const _MarkerNotesPage({
    required this.item,
    required this.details,
    required this.fontSize,
    required this.controller,
  });

  final LiveItem item;
  final String details;
  final double fontSize;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
      child: Center(
        child: ConstrainedBox(
          // Lines stay short enough to find the next one.
          constraints: BoxConstraints(maxWidth: fontSize * 34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    markerIconData(item.icon),
                    color: theme.colorScheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.title(AppLocalizations.of(context)),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                details,
                key: const Key('marker-notes'),
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: fontSize,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
