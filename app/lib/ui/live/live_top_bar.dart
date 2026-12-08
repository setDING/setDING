import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'live_item.dart';

/// The bar at the top of live mode, shown together with the control bar
/// (#1657): the way out where every app has it, at the top left, the item
/// on stage. Where it stands in the set is in the info bar below.
class LiveTopBar extends StatelessWidget {
  const LiveTopBar({super.key, required this.item, required this.onExit});

  final LiveItem item;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      key: const Key('live-top-bar'),
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
        child: Row(
          children: [
            IconButton(
              key: const Key('live-exit'),
              tooltip: l10n.liveExit,
              icon: const BackButtonIcon(),
              onPressed: onExit,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                item.title(l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
