import 'dart:typed_data';

import 'package:chordpro/chordpro.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/attachment_lookup.dart';
import '../../data/database.dart';
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../data/storage_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/web_client.dart';
import '../../settings/settings.dart';
import '../../sync/sync_controller.dart' show attachmentFetcherProvider;
import '../render/diagram_data.dart';
import '../render/render_cache.dart' show songWithVerseChords;
import '../render/song_blocks.dart';
import '../render/song_header.dart' show keyAndCapoText, tempoText;
import '../render/song_image.dart';
import 'song_pdf.dart';

/// Where a song of a song PDF comes from: the song, the band's arrangement
/// and, from a set, the set's transposition and sequence (ADR-0074 §3).
class SongPdfSource {
  const SongPdfSource(
    this.song, {
    this.arrangement,
    this.setTranspose = 0,
    this.setSequence,
    this.inSet = false,
  });

  final SongEntry song;
  final BandArrangement? arrangement;
  final int setTranspose;
  final String? setSequence;

  /// Whether the song comes from a set.
  final bool inSet;

  /// Whether the band's key applies: from a set or with the band's
  /// arrangement. The personal key is then ignored (#1406).
  bool get bandKey => inSet || arrangement != null;
}

/// The songs of [sources] prepared for [songsPdf] as the band plays them:
/// the shared song, the band's arrangement and the set's transposition and
/// sequence, every part once (ADR-0074 §11), in the chord notation of the
/// person's settings and the same section style for everyone (§5). Personal adjustments (ADR-0006) only
/// [withAdjustments] (§3); freehand annotations never.
Future<List<SongPdfSong>> prepareSongPdfs(
  WidgetRef ref,
  AppLocalizations l10n,
  List<SongPdfSource> sources, {
  bool withAdjustments = false,
}) async {
  final settings = ref.read(settingsProvider);
  final repo = ref.read(songRepositoryProvider);
  final selectors = ref.read(selectorsProvider);
  final result = <SongPdfSong>[];
  for (final source in sources) {
    final id = source.song.id;
    final parsed = parseChordPro(
      source.song.chordproSource,
      selectors: selectors,
    );
    result.add(
      songPdfSong(
        source,
        l10n: l10n,
        settings: settings,
        selectors: selectors,
        overlay: withAdjustments ? await repo.getOverlay(id) : null,
        images: await _images(ref, parsed, await repo.getAttachments(id)),
      ),
    );
  }
  return result;
}

/// [source] prepared for [songsPdf] (see [prepareSongPdfs]), with the
/// personal [overlay] (null = none) and the [images] of its `{image}` lines.
SongPdfSong songPdfSong(
  SongPdfSource source, {
  required AppLocalizations l10n,
  required AppSettings settings,
  SelectorContext selectors = const SelectorContext(),
  SongOverlay? overlay,
  Map<String, SongPdfImage> images = const {},
}) {
  final entry = source.song;
  final adjustments = overlay ?? SongRepository.defaultOverlay(entry.id);
  final parsed = parseChordPro(entry.chordproSource, selectors: selectors);
  final arrangement = source.arrangement;
  final sequence =
      source.setSequence ??
      arrangement?.sequence ??
      parsed.metaValue('x_sequence');
  // Every part once (ADR-0074 §11); the header keeps the order.
  final song = songWithVerseChords(
    withoutRepeatedSections(parsed),
    adjustments.verseChordsOn(settings),
    stackedChoruses: adjustments.stackedChorusesOn(settings),
  );
  final formatter = ChordFormatter.forSong(
    song,
    transpose:
        (arrangement?.transpose ?? 0) +
        source.setTranspose +
        (source.bandKey ? 0 : adjustments.transpose),
    capo: adjustments.capoFret,
    notation: settings.notation,
    view: adjustments.chordView ?? settings.chordView,
    numeralSpelling: settings.numeralSpelling,
    style: settings.chordStyle,
    superscript: settings.chordSuperscript,
  );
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
    choice: adjustments.diagrams,
  );
  final tempo = arrangement?.tempo ?? song.tempo;
  final copyright = [
    ?song.metaValue('copyright'),
    if (song.metaValue('x_ccli') case final ccli?) 'CCLI $ccli',
  ].join(' · ');
  final lyricsOnly = settings.displayMode == DisplayMode.lyricsOnly;
  return SongPdfSong(
    title: entry.title.isEmpty ? l10n.untitled : entry.title,
    subtitle: [
      if (entry.artist case final a? when a.isNotEmpty) a,
      ?song.subtitle,
    ].join(' · '),
    info: [
      keyAndCapoText(l10n, formatter),
      if (tempo != null) tempoText(l10n, tempo, song.meter),
      ?song.time,
    ].where((s) => s.isNotEmpty).join('   '),
    sequence: sequence ?? printedSequence(parsed),
    copyright: copyright.isEmpty ? null : copyright,
    blocks: buildSongBlocks(
      song,
      lyricsOnly: lyricsOnly,
      labeler: sectionLabeler(l10n),
      notes: adjustments.notes,
      // A repeated chorus is a label (ADR-0074 §11).
      collapseRecalls: true,
      diagrams: diagrams == DiagramsPosition.off
          ? const []
          : resolver.allChords(),
      diagramsOnTop: diagrams == DiagramsPosition.top,
    ),
    formatter: formatter,
    lyricsOnly: lyricsOnly,
    resolver: resolver,
    images: images,
  );
}

/// The images of the `{image}` lines of [song] that are attached to it.
Future<Map<String, SongPdfImage>> _images(
  WidgetRef ref,
  Song song,
  List<AttachmentEntry> attachments,
) async {
  final storage = ref.read(attachmentStorageProvider);
  final web = ref.read(webClientProvider);
  final images = <String, SongPdfImage>{};
  for (final section in song.sections) {
    for (final line in section.lines) {
      if (line is! ImageLine) continue;
      final src = line.src;
      if (src == null || images.containsKey(src)) continue;
      final attachment = imageAttachmentFor(attachments, src);
      if (attachment == null) continue;
      try {
        // The web client loads the files (ADR-0018).
        final file = web
            ? await ref.read(attachmentFetcherProvider).fetch(attachment.id)
            : storage.file(attachment.fileName);
        if (file == null) continue;
        final bytes = await file.readAsBytes();
        final svg = attachment.fileName.toLowerCase().endsWith('.svg');
        final box = resolveImage(line, (_) => file)?.$2;
        images[src] = SongPdfImage(
          bytes,
          svg: svg,
          aspect: box?.aspect ?? _aspect(bytes, svg),
          widthUnits: box?.widthUnits,
          widthFraction: box == null ? 1 : box.widthFraction,
        );
      } on Object {
        // Not readable: printed as a placeholder.
      }
    }
  }
  return images;
}

double _aspect(Uint8List bytes, bool svg) {
  if (svg) return 1;
  final image = pw.MemoryImage(bytes);
  final w = image.width, h = image.height;
  return w == null || h == null || h == 0 ? 1 : w / h;
}

/// The texts of a song PDF in the person's language.
SongPdfTexts songPdfTexts(AppLocalizations l10n) => SongPdfTexts(
  madeWith: l10n.pdfMadeWith,
  delegatePlaceholder: (type) => l10n.pdfNotationPlaceholder(
    type == DelegateType.abc ? 'ABC' : 'LilyPond',
  ),
  imagePlaceholder: l10n.pdfImageMissing,
);
