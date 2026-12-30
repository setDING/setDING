import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/storage_providers.dart' show databaseProvider;
import '../../l10n/generated/app_localizations.dart';
import '../../sync/auth_providers.dart';
import '../../sync/sync_backend.dart';
import '../../sync/sync_controller.dart';
import '../../sync/sync_engine.dart' show SyncReport;
import 'sign_in_screen.dart' show backendErrorText;
import '../widgets/dialogs.dart';

/// Starts a sync, like "Sync now" in the settings, and reports a failed one
/// in a snack bar; an outdated app is left to the update banner (ADR-0029).
/// Returns the report; null when the sync waits for the end of live mode.
Future<SyncReport?> syncAndReportError(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final report = await ref.read(syncControllerProvider.notifier).syncNow();
  final error = report?.error;
  if (error == null || error == BackendErrorKind.updateRequired) return report;
  showMessageOn(
    messenger,
    error == BackendErrorKind.network
        ? l10n.syncOffline
        : backendErrorText(l10n, error),
  );
  return report;
}

/// [syncAndReportError] for a button (#2085): also says that everything is
/// on the server, or which conflicts wait for a decision. What the run has
/// to tell about itself (refused changes, a lost band, taken over settings)
/// has its own message, which this one leaves alone.
Future<void> syncWithMessage(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final database = ref.read(databaseProvider);
  final report = await syncAndReportError(context, ref);
  if (report == null ||
      report.error != null ||
      report.stopped ||
      report.settingsTakenOver ||
      report.goneBands.isNotEmpty ||
      report.closedOrganizations.isNotEmpty ||
      report.refusedUploads.isNotEmpty ||
      report.undoneChanges.isNotEmpty) {
    return;
  }
  final conflicts = await openConflicts(database);
  showMessageOn(
    messenger,
    conflicts > 0 ? l10n.syncConflicts(conflicts) : l10n.syncPending(0),
    // After the hint on an open song or set someone else changed (#691).
    queue: report.changes.isNotEmpty,
  );
}

/// Pull to refresh on a list (#384): pulling down and releasing starts a
/// sync, like "Sync now" in the settings. A failed sync is reported in a
/// snack bar; an outdated app is left to the update banner (ADR-0029).
///
/// [child] is a scrollable, or with [scrollable] false a fixed widget (an
/// empty state) that is made scrollable so it can be pulled too. Signed out
/// there is nothing to sync and [child] is shown as it is.
class SyncRefresh extends ConsumerWidget {
  const SyncRefresh({super.key, required this.child, this.scrollable = true});

  final Widget child;
  final bool scrollable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authProvider.select((u) => u != null));
    final content = scrollable
        ? child
        : LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(child: child),
              ),
            ),
          );
    if (!signedIn) return content;
    return RefreshIndicator(
      key: const Key('sync-refresh'),
      onRefresh: () => syncAndReportError(context, ref),
      child: content,
    );
  }
}
