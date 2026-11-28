import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/annotation_providers.dart';
import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';

/// Freehand annotations in the personal panel (ADR-0032): how many there
/// are, whether they are shown for this song, and deleting them all.
class SongAnnotationsSection extends ConsumerWidget {
  const SongAnnotationsSection({
    super.key,
    required this.songId,
    required this.overlay,
    required this.onChanged,
  });

  final String songId;
  final SongOverlay overlay;
  final Future<void> Function(SongOverlay Function(SongOverlay)) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final count = ref.watch(annotationCountProvider(songId)).value ?? 0;
    return Column(
      key: const Key('annotations-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.draw_outlined, size: 20),
            const SizedBox(width: 8),
            // Wraps in narrow panels (phones).
            Flexible(
              child: Text(
                l10n.annotationsPanelTitle,
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.annotationsCount(count),
          key: const Key('annotations-count'),
          style: theme.textTheme.bodySmall,
        ),
        if (count > 0) ...[
          SwitchListTile(
            key: const Key('annotations-show'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.annotationsPanelShow),
            value: !overlay.hideAnnotations,
            onChanged: (show) =>
                onChanged((o) => o.copyWith(hideAnnotations: !show)),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('annotations-delete-all'),
              icon: const Icon(Icons.delete_outline),
              label: Text(l10n.annotationsDeleteAll),
              onPressed: () async {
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
              },
            ),
          ),
        ],
      ],
    );
  }
}
