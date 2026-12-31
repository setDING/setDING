import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/backup_providers.dart';
import '../../data/band_providers.dart';
import '../../data/song_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart' show sharedPreferencesProvider;
import '../../support/support_link.dart';
import '../../platform/web_client.dart';
import '../../sync/update_check.dart';
import '../../update/app_menu_entry.dart';
import '../../update/older_server.dart';
import '../../util/app_version.dart';
import '../../util/log.dart';
import '../backup/auto_backup_tiles.dart';
import '../backup/full_backup.dart';
import '../backup/local_library_tile.dart';
import '../introduction/introduction.dart';
import '../routes.dart';
import 'app_menu_entry_tile.dart';
import 'settings_layout.dart';
import '../widgets/app_info.dart';
import '../widgets/dialogs.dart';
import '../widgets/docs_link.dart';
import '../widgets/support_tile.dart';

/// Backup, automatic backup and this device; update, diagnostic log and
/// version.
class SettingsAboutSections extends ConsumerWidget {
  const SettingsAboutSections({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final usage = ref.watch(storageUsageProvider).value;
    final version = ref.watch(appVersionProvider).value;
    final whatsNew = ref.watch(recentNotesProvider);
    final web = ref.watch(webClientProvider);
    return SettingsSections([
      // Full backup and restore (#639, ADR-0043).
      SettingsSection(
        title: l10n.settingsHeadingBackup,
        children: const [BackupTiles()],
      ),
      SettingsSection(
        title: l10n.settingsHeadingThisDevice,
        children: [
          ListTile(
            leading: const Icon(Icons.sd_storage_outlined),
            title: Text(l10n.settingsStorageUsed(formatBytes(usage ?? 0))),
          ),
          // Hiding the local library (ADR-0054).
          if (!web) const ShowLocalLibraryTile(),
          // The Linux AppImage in the application menu (#1006).
          if (ref.watch(appMenuEntryProvider) != null) const AppMenuEntryTile(),
        ],
      ),
      // Automatic backup of the local library (ADR-0054), where a folder
      // can be chosen: its own section below the switch of the local
      // library (ADR-0050 rule 5, #891). Hidden with the local library,
      // unless it is still on and must be switched off here.
      if (!web &&
          ref.watch(backupFolderProvider).supported &&
          (ref.watch(localLibraryShownProvider) ||
              ref.watch(autoBackupProvider.select((s) => s.enabled))))
        SettingsSection(
          title: l10n.autoBackup,
          hint: l10n.autoBackupHint,
          children: const [AutoBackupTiles()],
        ),
      SettingsSection(
        title: l10n.settingsHeadingHelp,
        children: [
          // A newer release (ADR-0036).
          if (ref.watch(updateCheckProvider) != null)
            const UpdateAvailableTile(key: Key('update-available')),
          // The server is older than the app (#1947).
          if (ref.watch(olderServerProvider) != null)
            const OlderServerTile(key: Key('older-server')),
          // The user documentation (ADR-0030, #993).
          ListTile(
            key: const Key('settings-docs'),
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(l10n.settingsDocs),
            subtitle: Text(l10n.settingsDocsHint),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => openDocsPage(context, DocsPage.overview),
          ),
          // The welcome pages and first-visit hints again (ADR-0076).
          ListTile(
            key: const Key('settings-introduction'),
            leading: const Icon(Icons.waving_hand_outlined),
            title: Text(l10n.introductionShow),
            subtitle: Text(l10n.introductionShowHint),
            onTap: () async {
              await resetFirstVisitHints(ref.read(sharedPreferencesProvider));
              if (context.mounted) await context.push(AppPaths.introduction);
            },
          ),
          // Tips outside the stores only (ADR-0075).
          if (ref.watch(supportLinkEnabledProvider))
            const SupportTile(key: Key('settings-support')),
          ListTile(
            key: const Key('copy-log'),
            leading: const Icon(Icons.bug_report_outlined),
            title: Text(l10n.settingsLogCopy),
            subtitle: Text(l10n.settingsLogCopyHint),
            onTap: () async {
              await Clipboard.setData(
                ClipboardData(
                  text: [
                    if (version != null) 'setDING $version',
                    Log.export(),
                  ].join('\n'),
                ),
              );
              if (context.mounted) {
                showMessage(context, l10n.settingsLogCopied);
              }
            },
          ),
          // The update check by hand (#1354).
          if (ref.watch(updateCheckEnabledProvider))
            const CheckForUpdateTile(key: Key('check-update')),
          // Pre-releases, too, on Windows and Linux (#2156).
          if (ref.watch(prereleaseUpdatesSupportedProvider))
            const PrereleaseUpdatesTile(),
          ListTile(
            key: const Key('app-version'),
            leading: const Icon(Icons.info_outline),
            title: version == null ? null : Text(l10n.settingsVersion(version)),
            subtitle: Text(l10n.settingsAbout),
            // The notes of the running version, again (ADR-0041).
            trailing: whatsNew != null
                ? const WhatsNewButton(key: Key('whats-new'))
                : null,
          ),
        ],
      ),
    ]);
  }
}
