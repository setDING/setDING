import 'package:chordpro/chordpro.dart' show sourceTags;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/song_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../routes.dart';

/// The tags of a song in the song view; a tap on one opens the song list
/// filtered by it (#1556). Nothing while the song has no tags.
class SongTagChips extends ConsumerWidget {
  const SongTagChips({super.key, required this.source});

  /// The ChordPro text of the song.
  final String source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = sourceTags(source);
    if (tags.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: l10n.songTags,
      child: Padding(
        key: const Key('song-tags'),
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(
              Icons.sell_outlined,
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            for (final tag in tags)
              ActionChip(
                key: ValueKey('song-tag-$tag'),
                label: Text(tag),
                tooltip: l10n.showSongsWithTag(tag),
                onPressed: () {
                  ref.read(requestedTagProvider.notifier).request(tag);
                  context.go(AppPaths.songs);
                },
              ),
          ],
        ),
      ),
    );
  }
}
