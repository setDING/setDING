import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// Where the left tap zone of the stage ends, as a part of its width
/// (ADR-0007): the left 30 % turn back, the right 30 % forward, the middle
/// shows the controls.
const liveTapZoneEdge = 0.3;

/// The tap zones of live mode drawn over the stage (#1662), while the
/// first-visit hint shows (ADR-0076): in their real widths, each with what
/// a tap there does. They never take a tap, so a tap does what it would do
/// without them.
class LiveTapZones extends StatelessWidget {
  const LiveTapZones({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget zone({
      required Key key,
      required int flex,
      required IconData icon,
      required String label,
      required Color color,
      required Color onColor,
    }) => Expanded(
      flex: flex,
      child: Container(
        key: key,
        // Edge to edge, as the zones are: no song shows between them.
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.9),
          border: Border.symmetric(
            vertical: BorderSide(color: onColor.withValues(alpha: 0.4)),
          ),
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: onColor),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: onColor),
            ),
          ],
        ),
      ),
    );
    final edge = (liveTapZoneEdge * 100).round();
    // The hint at the bottom says the same for screen readers.
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            zone(
              key: const Key('live-tap-zone-previous'),
              flex: edge,
              icon: Icons.chevron_left,
              label: l10n.liveZonePrevious,
              color: scheme.primaryContainer,
              onColor: scheme.onPrimaryContainer,
            ),
            zone(
              key: const Key('live-tap-zone-controls'),
              flex: 100 - 2 * edge,
              icon: Icons.touch_app_outlined,
              label: l10n.liveZoneControls,
              color: scheme.secondaryContainer,
              onColor: scheme.onSecondaryContainer,
            ),
            zone(
              key: const Key('live-tap-zone-next'),
              flex: edge,
              icon: Icons.chevron_right,
              label: l10n.liveZoneNext,
              color: scheme.primaryContainer,
              onColor: scheme.onPrimaryContainer,
            ),
          ],
        ),
      ),
    );
  }
}
