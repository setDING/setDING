import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../sync/sync_controller.dart';
import '../routes.dart';
import '../widgets/dialogs.dart';

/// Shown on a song changed here and on the server (ADR-0004): the user
/// compares both versions, keeps theirs, takes the server version, or keeps
/// both.
class ConflictBanner extends StatelessWidget {
  const ConflictBanner({super.key, required this.conflict});

  final SongConflict conflict;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      key: const Key('conflict-banner'),
      color: theme.colorScheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.sync_problem,
                  color: theme.colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    conflict.deleted
                        ? l10n.conflictBannerDeleted
                        : l10n.conflictBanner,
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ConflictActions(
              conflict: conflict,
              leading: conflict.deleted
                  ? null
                  : TextButton(
                      key: const Key('conflict-compare'),
                      onPressed: () =>
                          context.push(AppPaths.songConflict(conflict.songId)),
                      child: Text(l10n.conflictCompare),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The ways to resolve a conflict, on the song and in the comparison of
/// both versions.
class ConflictActions extends ConsumerWidget {
  const ConflictActions({
    super.key,
    required this.conflict,
    this.leading,
    this.enabled = true,
    this.onDecided,
    this.closesScreen = false,
  });

  final SongConflict conflict;

  /// An optional button before the others.
  final Widget? leading;

  final bool enabled;

  /// Called when the user has chosen, before the choice is carried out.
  final VoidCallback? onDecided;

  /// Goes back from the current screen once the conflict is resolved.
  final bool closesScreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    Future<void> resolve(
      Future<void> Function(String songId) action, {
      String? message,
    }) async {
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final route = ModalRoute.of(context);
      final sync = ref.read(syncControllerProvider.notifier);
      onDecided?.call();
      await action(conflict.songId);
      // Pushes the decision; the screen does not wait for it.
      unawaited(sync.syncNow());
      if (closesScreen && (route?.isCurrent ?? false)) navigator.pop();
      if (message != null) showMessageOn(messenger, message);
    }

    final engine = ref.read(syncEngineProvider);
    VoidCallback? on(VoidCallback action) => enabled ? action : null;
    // No space between the rows: the buttons' tap areas already keep one.
    return Wrap(
      spacing: 8,
      children: [
        ?leading,
        OutlinedButton(
          key: const Key('conflict-keep-mine'),
          onPressed: on(() => resolve(engine.keepLocal)),
          child: Text(l10n.conflictKeepMine),
        ),
        OutlinedButton(
          key: const Key('conflict-take-server'),
          onPressed: on(() => resolve(engine.takeServer)),
          child: Text(l10n.conflictTakeServer),
        ),
        if (!conflict.deleted)
          OutlinedButton(
            key: const Key('conflict-keep-both'),
            onPressed: on(
              () => resolve(engine.keepBoth, message: l10n.conflictKeptBoth),
            ),
            child: Text(l10n.conflictKeepBoth),
          ),
      ],
    );
  }
}
