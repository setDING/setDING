import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../support/support_link.dart';

/// Opens the page *Support setDING* in the browser, in the language of the
/// app (ADR-0075).
Future<void> openSupportPage(BuildContext context) => launchUrl(
  supportPageUrl(Localizations.localeOf(context)),
  mode: LaunchMode.externalApplication,
);

/// The entry *Support setDING* in *Storage & info*; only where
/// [supportLinkEnabledProvider] allows it.
class SupportTile extends StatelessWidget {
  const SupportTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(Icons.favorite_outline),
      title: Text(l10n.supportTitle),
      subtitle: Text(l10n.supportHint),
      trailing: const Icon(Icons.open_in_new),
      onTap: () => openSupportPage(context),
    );
  }
}
