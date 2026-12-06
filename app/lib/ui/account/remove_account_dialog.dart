import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../sync/sync_backend.dart';
import '../../sync/sync_controller.dart';
import '../widgets/dialogs.dart';
import 'sign_in_screen.dart' show backendErrorText;

/// Asks before [account] is removed from this device and removes it
/// (ADR-0078). Returns true when it was removed.
Future<bool> showRemoveAccountDialog(
  BuildContext context,
  WidgetRef ref,
  AuthUser account,
) async {
  // Read once: the choice to send first is offered only when there is
  // something to send.
  final pending = await ref
      .read(syncControllerProvider.notifier)
      .hasPending(account.id);
  if (!context.mounted) return false;
  return await showDialog<bool>(
        context: context,
        builder: (_) => RemoveAccountDialog(account: account, pending: pending),
      ) ??
      false;
}

class RemoveAccountDialog extends ConsumerStatefulWidget {
  const RemoveAccountDialog({
    super.key,
    required this.account,
    required this.pending,
  });

  final AuthUser account;

  /// Whether the account has changes that are not on the server yet.
  final bool pending;

  @override
  ConsumerState<RemoveAccountDialog> createState() =>
      _RemoveAccountDialogState();
}

class _RemoveAccountDialogState extends ConsumerState<RemoveAccountDialog> {
  late bool _sendFirst = widget.pending;
  bool _deletePersonal = false;
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref
        .read(syncControllerProvider.notifier)
        .removeAccount(
          widget.account.id,
          sendFirst: _sendFirst,
          deletePersonalData: _deletePersonal,
        );
    if (!mounted) return;
    if (result.removed) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _error = [
        l10n.accountRemoveNotSent,
        switch (result.error) {
          null => l10n.accountRemoveRefused,
          BackendErrorKind.network => l10n.syncOffline,
          final kind => backendErrorText(l10n, kind),
        },
      ].join(' ');
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.accountRemoveTitle(widget.account.displayName)),
      contentPadding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(l10n.accountRemoveMessage),
            ),
            const SizedBox(height: 8),
            if (widget.pending)
              CheckboxListTile(
                key: const Key('account-remove-send-first'),
                controlAffinity: ListTileControlAffinity.leading,
                value: _sendFirst,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _sendFirst = v ?? false),
                title: Text(l10n.accountRemoveSendFirst),
                subtitle: Text(l10n.accountRemoveSendFirstHint),
              ),
            CheckboxListTile(
              key: const Key('account-remove-delete-personal'),
              controlAffinity: ListTileControlAffinity.leading,
              value: _deletePersonal,
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _deletePersonal = v ?? false),
              title: Text(l10n.accountRemoveDeletePersonal),
            ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Text(
                  error,
                  key: const Key('account-remove-error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('account-remove-confirm'),
          style: destructiveButtonStyle(context),
          onPressed: _busy ? null : _submit,
          child: Text(l10n.accountRemove),
        ),
      ],
    );
  }
}
