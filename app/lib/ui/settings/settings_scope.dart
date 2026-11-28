import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../../sync/auth_providers.dart';

/// Icon of personal (synced) and device settings (ADR-0027).
IconData scopeIcon(SettingSyncScope scope) => switch (scope) {
  SettingSyncScope.personal => Icons.cloud_outlined,
  SettingSyncScope.device => Icons.devices_outlined,
};

/// Explains at the top of a category whether its settings are synced: a
/// tonal banner, so it is not taken for a setting (ADR-0050).
class SettingsScopeNote extends ConsumerWidget {
  const SettingsScopeNote(this.scope, {super.key});

  final SettingSyncScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final signedIn = ref.watch(authProvider.select((u) => u != null));
    final color = theme.colorScheme.onSurfaceVariant;
    return Container(
      key: Key('settings-scope-${scope.name}'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(scopeIcon(scope), size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(switch (scope) {
              SettingSyncScope.personal when signedIn =>
                l10n.settingsScopePersonalHint,
              SettingSyncScope.personal =>
                l10n.settingsScopePersonalSignedOutHint,
              SettingSyncScope.device => l10n.settingsScopeDeviceHint,
            }, style: theme.textTheme.bodySmall?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
