import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/set_providers.dart';
import '../../data/set_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';

/// Makes the key the set item [itemId] is played in, shown as [keyLabel],
/// the band's key (ADR-0025, #1592), from the key choice of a set or of
/// live mode.
///
/// It asks first, and says how many, only when the band's other sets with
/// the song change with it; otherwise nothing sounds different anywhere,
/// so it takes the key over at once (#1932). Either way the message after
/// it offers Undo, which calls [onUndone] once the old keys are back.
///
/// Returns what changed, or null when the user cancelled.
Future<BandKeyChange?> useSetKeyForBand(
  BuildContext context,
  WidgetRef ref, {
  required String itemId,
  required String keyLabel,
  Future<void> Function(BandKeyChange change)? onUndone,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final repo = ref.read(setRepositoryProvider);
  final others = await repo.otherSetsFollowingBandKey(itemId);
  if (!context.mounted) return null;
  if (others > 0) {
    final confirmed = await confirm(
      context,
      title: l10n.keyUseForBandTitle(keyLabel),
      message: [
        l10n.keyUseForBandMessage,
        l10n.keyUseForBandOtherSets(others),
      ].join(' '),
      action: l10n.keyUseForBandAction,
      destructive: false,
    );
    if (!confirmed) return null;
  }
  final change = await repo.useItemKeyForBand(itemId);
  if (change != null && messenger != null) {
    showUndo(
      messenger,
      l10n.keyUseForBandDone(keyLabel),
      undoLabel: l10n.undo,
      onUndo: () async {
        await repo.undoItemKeyForBand(itemId, change);
        await onUndone?.call(change);
      },
    );
  }
  return change;
}

/// Chooses the key of the set item [itemId] on the set screen (#1937):
/// [transpose] relative to the band's key, shown as [keyLabel]. When no
/// other set and no other item of the song follows the band's key, it
/// becomes the band's key at once (see [SetRepository.chooseItemKey]) and
/// the message offers Undo; otherwise it is this set's key only.
Future<void> chooseSetKey(
  BuildContext context,
  WidgetRef ref, {
  required String itemId,
  required int transpose,
  required String keyLabel,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final repo = ref.read(setRepositoryProvider);
  final change = await repo.chooseItemKey(itemId, transpose);
  if (change == null || messenger == null) return;
  showUndo(
    messenger,
    l10n.keyUseForBandDone(keyLabel),
    undoLabel: l10n.undo,
    onUndo: () => repo.undoItemKeyForBand(itemId, change),
  );
}
