import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import 'settings_layout.dart';

/// The settings of the ChordPro editor: in the settings and in the panel
/// inside the editor (#1893).
class EditorSettings extends ConsumerWidget {
  const EditorSettings({super.key, this.sample});

  /// Shown below the font size.
  final Widget? sample;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: const Key('settings-editor-font-size'),
          leading: const Icon(Icons.format_size),
          title: Text(l10n.settingsEditorFontSize),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The other settings of the page apply on all devices (#1899).
              Text(l10n.settingsEditorFontSizeHint),
              Slider(
                value: s.editorFontSize,
                min: AppSettings.minEditorFontSize,
                max: AppSettings.maxEditorFontSize,
                divisions:
                    (AppSettings.maxEditorFontSize -
                            AppSettings.minEditorFontSize)
                        .round(),
                label: s.editorFontSize.round().toString(),
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(editorFontSize: v)),
              ),
            ],
          ),
          trailing: Text('${s.editorFontSize.round()}'),
        ),
        ?sample,
        SettingsSwitch(
          tileKey: const Key('settings-editor-command-row'),
          icon: Icons.table_rows_outlined,
          title: l10n.settingsEditorCommandRow,
          hint: l10n.settingsEditorCommandRowHint,
          value: s.editorCommandRow,
          onChanged: (v) =>
              notifier.update((s) => s.copyWith(editorCommandRow: v)),
        ),
        SettingsSwitch(
          tileKey: const Key('settings-editor-typing-aids'),
          icon: Icons.auto_fix_high_outlined,
          title: l10n.settingsEditorTypingAids,
          hint: l10n.settingsEditorTypingAidsHint,
          value: s.editorTypingAids,
          onChanged: (v) =>
              notifier.update((s) => s.copyWith(editorTypingAids: v)),
        ),
      ],
    );
  }
}
