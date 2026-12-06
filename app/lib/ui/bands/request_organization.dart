import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../sync/auth_providers.dart';
import '../../sync/sync_backend.dart';
import '../sets/notify_lineup.dart' show lineupMailUri;
import '../widgets/dialogs.dart';

/// The mail address of the server's operator when the app offers *Request
/// an organization* (ADR-0079): on an invite-only server whose operator set
/// one. Null on open servers (people found organizations themselves), while
/// the mode is unknown (issue #829) and without an address.
String? organizationRequestContact(WidgetRef ref) {
  final config = ref.watch(serverConfigProvider).value;
  return (config?.canRequestOrganization ?? false)
      ? config!.operatorContact
      : null;
}

/// The prepared mail that asks the operator for the organization [name]:
/// the name, the optional [note] and, when signed in, who asks.
({String subject, String body}) organizationRequestMail(
  AppLocalizations l10n, {
  required String name,
  String note = '',
  AuthUser? user,
}) {
  final person = user == null
      ? ''
      : [
          user.firstName ?? '',
          user.lastName ?? '',
        ].where((part) => part.trim().isNotEmpty).join(' ');
  final from = person.isNotEmpty ? person : (user?.name ?? '');
  return (
    subject: l10n.orgRequestMailSubject(name),
    body: [
      l10n.orgRequestMailIntro,
      '',
      '${l10n.orgRequestName}: $name',
      if (note.isNotEmpty) '${l10n.orgRequestMailNote}: $note',
      if (from.isNotEmpty) '${l10n.orgRequestMailFrom}: $from',
    ].join('\n'),
  );
}

/// *Request an organization* (ADR-0079, stage 1): asks for the name and an
/// optional note and opens the device's mail app with a prepared mail to
/// the operator. The app sends nothing itself and stores nothing; without
/// a mail app the text is copied and the address shown.
Future<void> requestOrganization(BuildContext context, WidgetRef ref) async {
  final address = ref.read(serverConfigProvider).value?.operatorContact;
  if (address == null) return;
  final l10n = AppLocalizations.of(context);
  final request = await showDialog<({String name, String note})>(
    context: context,
    builder: (_) => _RequestOrganizationDialog(address: address),
  );
  if (request == null || !context.mounted) return;
  final mail = organizationRequestMail(
    l10n,
    name: request.name,
    note: request.note,
    user: ref.read(authProvider),
  );
  var opened = false;
  try {
    opened = await launchUrl(lineupMailUri([address], mail.subject, mail.body));
  } on Exception {
    opened = false;
  }
  if (opened) return;
  await Clipboard.setData(ClipboardData(text: mail.body));
  if (context.mounted) {
    showMessage(context, l10n.orgRequestNoMailApp(address));
  }
}

class _RequestOrganizationDialog extends StatefulWidget {
  const _RequestOrganizationDialog({required this.address});

  final String address;

  @override
  State<_RequestOrganizationDialog> createState() =>
      _RequestOrganizationDialogState();
}

class _RequestOrganizationDialogState
    extends State<_RequestOrganizationDialog> {
  final _name = TextEditingController();
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, (name: name, note: _note.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      key: const Key('org-request-dialog'),
      title: Text(l10n.orgRequestTitle),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.orgRequestIntro(widget.address)),
              const SizedBox(height: 16),
              TextField(
                key: const Key('org-request-name'),
                controller: _name,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.orgRequestName),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('org-request-note'),
                controller: _note,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(labelText: l10n.orgRequestNote),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('org-request-mail'),
          onPressed: _name.text.trim().isEmpty ? null : _submit,
          child: Text(l10n.orgRequestWriteMail),
        ),
      ],
    );
  }
}
