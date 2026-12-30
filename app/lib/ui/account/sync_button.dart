import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../platform/web_client.dart';
import '../../sync/auth_providers.dart';
import '../../sync/sync_backend.dart';
import '../../sync/sync_controller.dart';
import '../theme.dart' show StatusColors;
import 'sign_in_screen.dart' show backendErrorText;
import 'sync_refresh.dart' show syncWithMessage;

/// App bar button of the overview that shows how the sync stands and starts
/// one (#2085): up to date, running, changes waiting (their number in the
/// badge), offline, or a problem (conflicts, a failed sync, the last one too
/// long ago). Hidden while signed out and in the web client, like the sync
/// line of *Ready to play* (ADR-0045).
class SyncButton extends ConsumerWidget {
  const SyncButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authProvider.select((u) => u != null));
    if (!signedIn || ref.watch(webClientProvider)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final localizations = MaterialLocalizations.of(context);
    final status = ref.watch(syncControllerProvider);
    final pending = ref.watch(pendingChangesProvider).value ?? 0;
    final conflicts = ref.watch(conflictsProvider).value?.length ?? 0;
    final stale = ref.watch(syncStalenessProvider)?.stale ?? false;
    final error = status.lastReport?.error;
    final last = status.lastSync;
    final warning = StatusColors.of(context).warning;

    final (IconData icon, Color? color) = switch (error) {
      _ when conflicts > 0 => (Icons.sync_problem, warning),
      BackendErrorKind.network => (Icons.cloud_off_outlined, warning),
      _? => (Icons.sync_problem, warning),
      null when stale => (Icons.sync_problem, warning),
      null when pending > 0 => (Icons.cloud_upload_outlined, null),
      null => (Icons.cloud_done_outlined, null),
    };
    final tooltip = status.running
        ? l10n.syncRunning
        : [
            l10n.syncNow,
            last == null
                ? l10n.syncNever
                : l10n.syncLast(
                    '${localizations.formatShortDate(last)} '
                    '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(last))}',
                  ),
            l10n.syncPending(pending),
            if (error == BackendErrorKind.network)
              l10n.syncOffline
            else if (error != null)
              backendErrorText(l10n, error),
            if (conflicts > 0) l10n.syncConflicts(conflicts),
          ].join('\n');

    return IconButton(
      key: const Key('overview-sync'),
      tooltip: tooltip,
      onPressed: status.running ? null : () => syncWithMessage(context, ref),
      icon: status.running
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Badge(
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              child: Icon(icon, color: color),
            ),
    );
  }
}
