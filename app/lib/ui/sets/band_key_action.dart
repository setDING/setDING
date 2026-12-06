import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/set_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';

/// Makes the key the set item [itemId] is played in, shown as [keyLabel],
/// the band's key (ADR-0025, #1592), from the key choice of a set or of
/// live mode. It changes the band's other sets with the song, so it asks
/// first and says how many.
///
/// Returns the band whose key changed, or null when the user cancelled.
Future<String?> useSetKeyForBand(
  BuildContext context,
  WidgetRef ref, {
  required String itemId,
  required String keyLabel,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final repo = ref.read(setRepositoryProvider);
  final others = await repo.otherSetsFollowingBandKey(itemId);
  if (!context.mounted) return null;
  final confirmed = await confirm(
    context,
    title: l10n.keyUseForBandTitle(keyLabel),
    message: [
      l10n.keyUseForBandMessage,
      if (others > 0) l10n.keyUseForBandOtherSets(others),
    ].join(' '),
    action: l10n.keyUseForBandAction,
    destructive: false,
  );
  if (!confirmed) return null;
  final band = await repo.useItemKeyForBand(itemId);
  if (band != null) showMessageOn(messenger, l10n.keyUseForBandDone(keyLabel));
  return band;
}
