import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../platform/web_client.dart';
import '../../sync/auth_providers.dart';
import '../../sync/sync_backend.dart' show AuthUser;
import '../../sync/sync_controller.dart';
import '../routes.dart';
import '../settings/settings_category.dart';
import '../widgets/dialogs.dart';
import '../widgets/menu_action.dart';

/// Below this width the button shows only the icon, so the title and the
/// band switcher keep their place on a phone.
const _nameFromWidth = 600.0;

/// App bar button of the overview showing who is signed in; its menu
/// switches to another account remembered on this device, without a
/// password and also offline (ADR-0078). Hidden while nobody is signed in
/// and in the web client, which remembers one account only.
class AccountSwitcher extends ConsumerWidget {
  const AccountSwitcher({super.key});

  static const _add = '\u0000add';
  static const _manage = '\u0000manage';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider);
    if (user == null || ref.watch(webClientProvider)) {
      return const SizedBox.shrink();
    }
    final others = ref.watch(rememberedAccountsProvider);
    final wide = MediaQuery.sizeOf(context).width >= _nameFromWidth;

    return PopupMenuButton<String>(
      key: const Key('account-switcher'),
      tooltip: l10n.accountSwitch,
      onSelected: (id) async {
        if (id == _add) {
          unawaited(context.push<bool>(AppPaths.signIn));
        } else if (id == _manage) {
          unawaited(
            context.push<void>(
              AppPaths.settingsCategory(SettingsCategory.account),
            ),
          );
        } else if (id != user.id) {
          await switchToAccount(
            ScaffoldMessenger.of(context),
            l10n,
            ref.read(syncControllerProvider.notifier),
            others.firstWhere((a) => a.id == id),
          );
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: user.id,
          child: AccountMenuRow(account: user, chosen: true),
        ),
        for (final account in others)
          PopupMenuItem(
            key: Key('account-switch-${account.id}'),
            value: account.id,
            child: AccountMenuRow(account: account, chosen: false),
          ),
        const PopupMenuDivider(),
        MenuAction(
          key: const Key('account-switcher-add'),
          value: _add,
          icon: Icons.person_add_alt,
          label: l10n.accountAdd,
        ),
        MenuAction(
          key: const Key('account-switcher-manage'),
          value: _manage,
          icon: Icons.settings_outlined,
          label: l10n.accountManage,
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Chip(
          avatar: const Icon(Icons.account_circle_outlined, size: 18),
          labelPadding: wide ? null : EdgeInsets.zero,
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (wide)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(
                    user.displayName,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const Icon(Icons.arrow_drop_down, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Switches to [account] and says who is signed in now (ADR-0078).
Future<void> switchToAccount(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  SyncController controller,
  AuthUser account,
) async {
  await controller.switchAccount(account.id);
  showMessageOn(messenger, l10n.accountSwitched(account.displayName));
}

/// An account in the account switcher: the name, the bands it sees on this
/// device, and a mark when it has changes that are not sent yet.
class AccountMenuRow extends ConsumerWidget {
  const AccountMenuRow({
    super.key,
    required this.account,
    required this.chosen,
  });

  final AuthUser account;
  final bool chosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      selected: chosen,
      leading: Icon(
        chosen ? Icons.account_circle : Icons.account_circle_outlined,
      ),
      title: Text(account.displayName),
      subtitle: AccountDetails(account: account),
      trailing: SizedBox(
        width: 24,
        child: chosen
            ? Icon(Icons.check, color: theme.colorScheme.primary)
            : null,
      ),
    );
  }
}

/// The second line of an account: its bands on this device (the e-mail
/// address while it has none) and the mark for changes not sent yet.
class AccountDetails extends ConsumerWidget {
  const AccountDetails({super.key, required this.account});

  final AuthUser account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bands =
        ref.watch(accountBandNamesProvider(account.id)).value ?? const [];
    final pending =
        ref.watch(accountPendingProvider(account.id)).value ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          bands.isEmpty ? account.email : bands.join(', '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (pending)
          Row(
            key: Key('account-pending-${account.id}'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_upload_outlined,
                size: 16,
                color: theme.colorScheme.tertiary,
              ),
              const SizedBox(width: 4),
              Flexible(child: Text(l10n.accountPendingMark)),
            ],
          ),
      ],
    );
  }
}
