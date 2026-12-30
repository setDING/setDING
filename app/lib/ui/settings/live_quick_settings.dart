import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../live/live_quick_button.dart';
import 'settings_layout.dart';

/// The settings of the quick button of live mode (ADR-0007, #2097).
class LiveQuickSettings extends ConsumerWidget {
  const LiveQuickSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (on, actions, labels, left) = ref.watch(
      settingsProvider.select(
        (s) => (
          s.liveQuickButton,
          s.liveQuickActions,
          s.liveQuickLabels,
          s.liveQuickButtonLeft,
        ),
      ),
    );
    final notifier = ref.read(settingsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSwitch(
          tileKey: const Key('settings-live-quick'),
          icon: Icons.more_horiz,
          title: l10n.settingsLiveQuickButton,
          hint: l10n.settingsLiveQuickButtonHint,
          value: on,
          onChanged: (v) =>
              notifier.update((s) => s.copyWith(liveQuickButton: v)),
        ),
        ListTile(
          key: const Key('settings-live-quick-actions'),
          enabled: on,
          leading: const Icon(Icons.checklist),
          title: Text(l10n.settingsLiveQuickActions),
          subtitle: Text(
            actions.map((a) => liveQuickActionLabel(l10n, a)).join(' · '),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => const _ActionsDialog(),
          ),
        ),
        SettingsSwitch(
          tileKey: const Key('settings-live-quick-labels'),
          icon: Icons.label_outline,
          title: l10n.settingsLiveQuickLabels,
          hint: l10n.settingsLiveQuickLabelsHint,
          value: labels,
          onChanged: on
              ? (v) => notifier.update((s) => s.copyWith(liveQuickLabels: v))
              : null,
        ),
        SettingsSwitch(
          tileKey: const Key('settings-live-quick-left'),
          icon: Icons.align_horizontal_left,
          title: l10n.settingsLiveQuickButtonLeft,
          hint: l10n.settingsLiveQuickButtonLeftHint,
          value: left,
          onChanged: on
              ? (v) =>
                    notifier.update((s) => s.copyWith(liveQuickButtonLeft: v))
              : null,
        ),
      ],
    );
  }
}

/// Chooses and orders the actions: the chosen ones first, in their order,
/// then the others. Every change applies at once, like the other settings.
class _ActionsDialog extends ConsumerWidget {
  const _ActionsDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final chosen = ref.watch(
      settingsProvider.select((s) => s.liveQuickActions),
    );
    void store(List<LiveQuickAction> actions) => ref
        .read(settingsProvider.notifier)
        .update(
          (s) => s.copyWith(liveQuickActions: List.unmodifiable(actions)),
        );
    final full = chosen.length >= AppSettings.maxLiveQuickActions;
    Widget tile(LiveQuickAction action, {int? index}) => ListTile(
      key: ValueKey('live-quick-choice-${action.name}'),
      contentPadding: EdgeInsets.zero,
      leading: Checkbox(
        semanticLabel: liveQuickActionLabel(l10n, action),
        value: index != null,
        // At least one action stays; without the button is switched off.
        onChanged: index == null
            ? (full ? null : (_) => store([...chosen, action]))
            : (chosen.length == 1
                  ? null
                  : (_) => store([...chosen]..remove(action))),
      ),
      title: Row(
        children: [
          Icon(liveQuickActionIcon(action), size: 20),
          const SizedBox(width: 8),
          Flexible(child: Text(liveQuickActionLabel(l10n, action))),
        ],
      ),
      trailing: index == null
          ? null
          : ReorderableDragStartListener(
              index: index,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(
                  Icons.drag_handle,
                  semanticLabel: l10n.liveQuickMove,
                ),
              ),
            ),
    );
    return AlertDialog(
      title: Text(l10n.settingsLiveQuickActions),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.settingsLiveQuickActionsHint),
              const SizedBox(height: 8),
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorderItem: (from, to) {
                  final actions = [...chosen];
                  actions.insert(to, actions.removeAt(from));
                  store(actions);
                },
                children: [
                  for (final (i, action) in chosen.indexed)
                    tile(action, index: i),
                ],
              ),
              const Divider(),
              for (final action in LiveQuickAction.values)
                if (!chosen.contains(action)) tile(action),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}
