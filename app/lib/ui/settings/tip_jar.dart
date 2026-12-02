import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../tips/tip_jar.dart';
import '../widgets/dialogs.dart';
import 'settings_layout.dart';

/// The section "Support setDING" with the tip jar (ADR-0075), only where
/// the app came from a store ([tipStoreProvider]); otherwise nothing.
SettingsSection? tipJarSection(BuildContext context, WidgetRef ref) {
  if (ref.watch(tipStoreProvider) == null) return null;
  final l10n = AppLocalizations.of(context);
  return SettingsSection(
    title: l10n.tipJarHeading,
    hint: l10n.tipJarHint,
    children: [
      ListTile(
        key: const Key('tip-jar'),
        leading: const Icon(Icons.favorite_outline),
        title: Text(l10n.tipJarGive),
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => const TipJarDialog(),
        ),
      ),
    ],
  );
}

/// The tips with the prices of the store. A tap pays the tip; the dialog
/// waits for the store and closes with a thank-you, or stays open when the
/// person cancelled.
class TipJarDialog extends ConsumerStatefulWidget {
  const TipJarDialog({super.key});

  @override
  ConsumerState<TipJarDialog> createState() => _TipJarDialogState();
}

class _TipJarDialogState extends ConsumerState<TipJarDialog> {
  StreamSubscription<TipOutcome>? _outcomes;

  /// The tip being paid, while the store has it.
  String? _buying;

  @override
  void initState() {
    super.initState();
    _outcomes = ref.read(tipStoreProvider)?.outcomes.listen(_outcome);
  }

  @override
  void dispose() {
    unawaited(_outcomes?.cancel());
    super.dispose();
  }

  void _outcome(TipOutcome outcome) {
    if (!mounted || _buying == null) return;
    final l10n = AppLocalizations.of(context);
    if (outcome == TipOutcome.canceled) {
      setState(() => _buying = null);
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).pop();
    showMessageOn(messenger, switch (outcome) {
      TipOutcome.thanked => l10n.tipJarThanks,
      TipOutcome.pending => l10n.tipJarPending,
      _ => l10n.tipJarFailed,
    }, key: const Key('tip-jar-message'));
  }

  Future<void> _buy(TipProduct tip) async {
    setState(() => _buying = tip.id);
    await ref.read(tipStoreProvider)?.buy(tip.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final products = ref.watch(tipProductsProvider);
    return AlertDialog(
      title: Text(l10n.tipJarGive),
      content: SizedBox(
        width: 420,
        child: products.hasError
            ? Text(
                l10n.tipJarUnavailable,
                key: const Key('tip-jar-unavailable'),
              )
            : AsyncBody(
                value: products,
                data: (tips) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.tipJarHint),
                    const SizedBox(height: 8),
                    for (final tip in tips)
                      ListTile(
                        key: Key('tip-${tip.id}'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.favorite_outline),
                        title: Text(_label(l10n, tip.id)),
                        trailing: _buying == tip.id
                            ? const SizedBox.square(
                                dimension: 24,
                                child: CircularProgressIndicator(),
                              )
                            : Text(
                                tip.price,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                        enabled: _buying == null,
                        onTap: () => _buy(tip),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.tipJarPaymentNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

String _label(AppLocalizations l10n, String id) => switch (id) {
  'app.setding.tip.small' => l10n.tipJarSmall,
  'app.setding.tip.medium' => l10n.tipJarMedium,
  _ => l10n.tipJarLarge,
};
