import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../sync/stuck_changes.dart';
import '../../sync/sync_controller.dart';
import '../widgets/dialogs.dart';
import '../widgets/menu_action.dart';
import '../widgets/section_header.dart';
import 'sign_in_screen.dart' show backendErrorText;

/// The changes the server keeps failing on (#2060), each with what it belongs
/// to; the person sends one again or discards it. Nothing while there are
/// none.
class StuckChangesList extends ConsumerWidget {
  const StuckChangesList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changes = ref.watch(stuckChangeListProvider).value ?? const [];
    if (changes.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.stuckTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(l10n.stuckHint),
        ),
        for (final c in changes) _StuckChangeTile(c),
      ],
    );
  }
}

class _StuckChangeTile extends ConsumerWidget {
  const _StuckChangeTile(this.change);

  final StuckChange change;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final kind = l10n.stuckKind(change.kind.name);
    final entry = change.entry;
    return ListTile(
      key: ValueKey('stuck-${entry.collection}-${entry.recordId}'),
      leading: Icon(switch (change.kind) {
        StuckRecord.song => Icons.music_note_outlined,
        StuckRecord.set => Icons.queue_music,
        StuckRecord.attachment => Icons.picture_as_pdf_outlined,
        StuckRecord.adjustment => Icons.tune,
        StuckRecord.annotations => Icons.draw_outlined,
        StuckRecord.arrangement => Icons.piano_outlined,
        StuckRecord.report => Icons.flag_outlined,
        StuckRecord.contact => Icons.person_outline,
        StuckRecord.settings => Icons.settings_outlined,
      }),
      title: Text(change.name.isEmpty ? kind : change.name),
      subtitle: Text(
        [
          if (change.name.isNotEmpty) kind,
          l10n.stuckAttempts(entry.failures),
          backendErrorText(l10n, change.error),
        ].join(' · '),
      ),
      trailing: PopupMenuButton<void>(
        key: ValueKey('stuck-menu-${entry.collection}-${entry.recordId}'),
        itemBuilder: (_) => [
          MenuAction(
            key: const Key('stuck-send-again'),
            icon: Icons.sync,
            label: l10n.stuckSendAgain,
            onTap: () async {
              final sync = ref.read(syncControllerProvider.notifier);
              await ref.read(stuckChangesProvider).sendAgain(entry);
              await sync.syncNow();
            },
          ),
          const PopupMenuDivider(),
          MenuAction(
            key: const Key('stuck-discard'),
            icon: Icons.undo,
            label: l10n.stuckDiscard,
            destructive: true,
            onTap: () => _discard(context, ref, kind),
          ),
        ],
      ),
    );
  }

  Future<void> _discard(
    BuildContext context,
    WidgetRef ref,
    String kind,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sync = ref.read(syncControllerProvider.notifier);
    final stuck = ref.read(stuckChangesProvider);
    final name = change.name.isEmpty ? kind : change.name;
    if (!await confirm(
      context,
      title: l10n.stuckDiscardTitle,
      message: !change.isNew
          ? l10n.stuckDiscardServer(name)
          : change.kind.keptWhenNew
          ? l10n.stuckDiscardKept(name)
          : l10n.stuckDiscardNew(name),
      action: l10n.stuckDiscard,
    )) {
      return;
    }
    await stuck.discard(change.entry);
    showMessageOn(messenger, l10n.stuckDiscarded);
    await sync.syncNow();
  }
}
