import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// The layout the shown strokes were drawn for, when it is not the current one.
enum AnnotationOtherLayout { landscape, portrait, other }

/// Hints while drawing: strokes drawn for another layout (placed at their
/// lines), strokes whose line is gone, and annotations that are (nearly)
/// full.
class AnnotationHints extends StatelessWidget {
  const AnnotationHints({
    super.key,
    required this.otherLayout,
    required this.orphans,
    required this.fill,
  });

  final AnnotationOtherLayout? otherLayout;
  final int orphans;

  /// Share of [annotationMaxBytes] used when nearly full, 1 when full;
  /// null otherwise.
  final double? fill;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget chip(IconData icon, String text, Key key, {bool error = false}) {
      final background = error
          ? theme.colorScheme.errorContainer
          : theme.colorScheme.secondaryContainer;
      final foreground = error
          ? theme.colorScheme.onErrorContainer
          : theme.colorScheme.onSecondaryContainer;
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          key: key,
          color: background,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: foreground),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    text,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (otherLayout case final other?)
            chip(Icons.devices_other, switch (other) {
              AnnotationOtherLayout.landscape =>
                l10n.annotationsOtherLayoutLandscape,
              AnnotationOtherLayout.portrait =>
                l10n.annotationsOtherLayoutPortrait,
              AnnotationOtherLayout.other => l10n.annotationsOtherLayout,
            }, const Key('annotations-other-layout')),
          if (orphans > 0)
            chip(
              Icons.link_off,
              l10n.annotationsOrphaned(orphans),
              const Key('annotations-orphaned'),
            ),
          if (fill case final f?)
            f >= 1
                ? chip(
                    Icons.block,
                    l10n.annotationsFull,
                    const Key('annotations-full'),
                    error: true,
                  )
                : chip(
                    Icons.warning_amber,
                    l10n.annotationsNearlyFull((f * 100).floor()),
                    const Key('annotations-nearly-full'),
                  ),
        ],
      ),
    );
  }
}
