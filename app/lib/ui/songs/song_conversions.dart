import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../data/song_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';
import 'chordpro_problems_badge.dart';

/// Applies every conversion the editor offers to the song [songId]
/// (`applyChordProConversions`, #798) and shows Undo: the magic wand in the
/// song list (#800) and the banner of the song view (#1415).
Future<void> convertSongWithUndo(
  BuildContext context,
  WidgetRef ref, {
  required String songId,
  required String title,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(songRepositoryProvider);
  final before = (await repo.getSong(songId))?.chordproSource;
  if (before == null) return;
  final after = cp.applyChordProConversions(before);
  if (after == before) return;
  await repo.updateSource(songId, after);
  showUndo(
    messenger,
    l10n.songConverted(title),
    undoLabel: l10n.undo,
    onUndo: () => repo.updateSource(songId, before),
  );
}

/// The places of [source] one of the conversions changes, by kind
/// (`countChordProConversions`, #798), as the lines of the editor's hints.
List<String> chordProConversionLines(AppLocalizations l10n, String source) {
  final directives = cp.countSongSelectDirectives(source);
  final footers = cp.findCcliFooters(source).length;
  final grids = cp.findCcliGrids(source).length;
  final marks = cp.findBarMarks(source).length;
  final rows = cp.findLongGridRows(source).length;
  final labels = cp.findLegacySectionLabels(source).length;
  final headings = cp.findCommentHeadings(source).length;
  final german = cp.findGermanSectionLabels(source).length;
  return [
    if (directives > 0) l10n.songSelectDirectivesHint(directives),
    if (footers > 0) l10n.ccliFooterHint,
    if (grids > 0) l10n.ccliGridsHint(grids),
    if (marks > 0) l10n.barMarksHint(marks),
    if (rows > 0) l10n.longGridRowsHint(rows),
    if (labels > 0) l10n.legacyLabelsHint(labels),
    if (headings > 0) l10n.commentHeadingsHint(headings),
    if (german > 0) l10n.germanLabelsHint(german),
  ];
}

/// Shown in the song view to someone who may edit [song] when its ChordPro
/// has places the editor offers to convert (#1415): what they are, and a
/// button that converts them all at once, as the magic wand of the song
/// list does. The song already shows as intended, so it is a quiet hint
/// and goes away once converted.
class ConversionBanner extends ConsumerWidget {
  const ConversionBanner({super.key, required this.song, required this.title});

  final SongEntry song;

  /// Title of the song in the Undo message.
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The count is derived on save (schema 30), so most songs need no scan.
    if (song.chordproConversions == 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final lines = chordProConversionLines(l10n, song.chordproSource);
    if (lines.isEmpty) return const SizedBox.shrink();
    final color = scheme.onTertiaryContainer;
    return Card(
      key: const Key('conversion-banner'),
      color: scheme.tertiaryContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(chordProConversionsIcon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.conversionBannerTitle(song.chordproConversions),
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(color: color),
                      ),
                      for (final line in lines)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(line, style: TextStyle(color: color)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonal(
                key: const Key('conversion-convert'),
                onPressed: () => convertSongWithUndo(
                  context,
                  ref,
                  songId: song.id,
                  title: title,
                ),
                child: Text(l10n.convert),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
