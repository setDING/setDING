import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../platform/self_update.dart';
import '../../sync/update_check.dart' show releasePageUrl;
import '../../update/app_update.dart';
import '../../update/update_providers.dart';
import '../../util/log.dart';
import 'dialogs.dart';

const _log = Log('update');

/// Downloads and installs [version] after asking (ADR-0035, ADR-0038,
/// ADR-0072):
/// setDING closes, the new version is installed and starts again. Never
/// without a tap, so an update never restarts the app during a performance.
Future<void> installAppUpdate(BuildContext context, String version) async {
  final l10n = AppLocalizations.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final kind = container.read(selfUpdateKindProvider);
  if (kind == null) return;
  final ok = await confirm(
    context,
    title: l10n.appUpdateInstallTitle(version),
    message: l10n.appUpdateInstallBody,
    action: l10n.appUpdateInstall,
    destructive: false,
  );
  if (!ok || !context.mounted) return;

  final progress = ValueNotifier<double?>(null);
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        key: const Key('app-update-progress'),
        title: Text(l10n.appUpdateDownloading),
        content: ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (context, value, _) => LinearProgressIndicator(value: value),
        ),
      ),
    ),
  );
  final client = container.read(updateHttpClientProvider)();
  try {
    final update = await fetchUpdate(client, version, kind);
    _log.info('Installing $version (${kind.name})');
    await installUpdateAndExit(
      client,
      update,
      kind,
      onProgress: (v) => progress.value = v,
    );
  } catch (e) {
    _log.warning('Update $version not installed', e);
    navigator.pop();
    if (!context.mounted) return;
    if (e is UpdateNotVerifiedException) {
      showMessageWithAction(
        context,
        l10n.appUpdateNotVerified(version),
        actionLabel: l10n.updateAvailableDetails,
        onAction: () => launchUrl(
          releasePageUrl(version),
          mode: LaunchMode.externalApplication,
        ),
      );
    } else {
      showMessage(
        context,
        e is UpdateNotReadyException
            ? l10n.appUpdateNotReady(version)
            : l10n.appUpdateFailed,
      );
    }
  } finally {
    client.close();
  }
}
