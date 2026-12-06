import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../sync/auth_providers.dart';
import '../../sync/sync_backend.dart';
import '../account/sign_in_screen.dart' show backendErrorText;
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

/// The signed-in account's request for an organization that waits for the
/// operator's decision (ADR-0079, stage 2); null without one, signed out,
/// when the server takes no requests or cannot be asked.
final organizationRequestProvider = FutureProvider<OrganizationRequest?>((
  ref,
) async {
  if (ref.watch(authProvider) == null) return null;
  final config = await ref.watch(serverConfigProvider.future);
  if (!config.sendsOrganizationRequests) return null;
  try {
    return await ref.watch(syncBackendProvider).fetchOrganizationRequest();
  } on BackendException {
    return null;
  }
});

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

typedef _Request = ({String name, String note, String person, String email});

/// *Request an organization* (ADR-0079): asks for the name and an optional
/// note. Where the server takes requests (stage 2) the app sends it there,
/// for a person without an account with their name and mail address, and
/// the operator's answer comes by mail. Otherwise (stage 1) it opens the
/// device's mail app with a prepared mail to the operator; the app then
/// sends and stores nothing, and without a mail app the text is copied and
/// the address shown.
Future<void> requestOrganization(BuildContext context, WidgetRef ref) async {
  final config = ref.read(serverConfigProvider).value;
  final address = config?.operatorContact;
  if (config == null || address == null) return;
  final l10n = AppLocalizations.of(context);
  final user = ref.read(authProvider);

  if (config.sendsOrganizationRequests) {
    final backend = ref.read(syncBackendProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _RequestOrganizationDialog(
        intro: l10n.orgRequestServerIntro,
        action: l10n.orgRequestSend,
        askWho: user == null,
        onSubmit: (request) => backend.requestOrganization(
          name: request.name,
          note: request.note,
          locale: locale,
          requesterName: user == null ? request.person : null,
          email: user == null ? request.email : null,
        ),
      ),
    );
    if (sent != true || !context.mounted) return;
    ref.invalidate(organizationRequestProvider);
    showMessage(context, l10n.orgRequestSent);
    return;
  }

  final request = await showDialog<_Request>(
    context: context,
    builder: (_) => _RequestOrganizationDialog(
      intro: l10n.orgRequestIntro(address),
      action: l10n.orgRequestWriteMail,
    ),
  );
  if (request == null || !context.mounted) return;
  final mail = organizationRequestMail(
    l10n,
    name: request.name,
    note: request.note,
    user: user,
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

/// Asks whether to withdraw the open request, and withdraws it.
Future<void> withdrawOrganizationRequest(
  BuildContext context,
  WidgetRef ref,
  OrganizationRequest request,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await confirm(
    context,
    title: l10n.orgRequestWithdrawTitle,
    message: l10n.orgRequestWithdrawMessage(request.name),
    action: l10n.orgRequestWithdraw,
  );
  if (!ok) return;
  try {
    await ref.read(syncBackendProvider).withdrawOrganizationRequest();
    showMessageOn(messenger, l10n.orgRequestWithdrawn);
  } on BackendException catch (e) {
    showMessageOn(messenger, backendErrorText(l10n, e.kind));
  }
  ref.invalidate(organizationRequestProvider);
}

/// The dialog of *Request an organization*. Without [onSubmit] it returns
/// what was entered; with it, it sends the request itself, shows a refusal
/// of the server in place and returns true once it was sent.
class _RequestOrganizationDialog extends StatefulWidget {
  const _RequestOrganizationDialog({
    required this.intro,
    required this.action,
    this.askWho = false,
    this.onSubmit,
  });

  final String intro;

  /// The label of the button that submits.
  final String action;

  /// Whether to ask for the person's name and mail address (no account).
  final bool askWho;

  final Future<void> Function(_Request request)? onSubmit;

  @override
  State<_RequestOrganizationDialog> createState() =>
      _RequestOrganizationDialogState();
}

class _RequestOrganizationDialogState
    extends State<_RequestOrganizationDialog> {
  final _name = TextEditingController();
  final _note = TextEditingController();
  final _person = TextEditingController();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final field in [_name, _person, _email]) {
      field.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _person.dispose();
    _email.dispose();
    super.dispose();
  }

  bool get _complete =>
      _name.text.trim().isNotEmpty &&
      (!widget.askWho ||
          (_person.text.trim().isNotEmpty && _email.text.trim().contains('@')));

  Future<void> _submit() async {
    if (!_complete || _busy) return;
    final request = (
      name: _name.text.trim(),
      note: _note.text.trim(),
      person: _person.text.trim(),
      email: _email.text.trim(),
    );
    final send = widget.onSubmit;
    if (send == null) {
      Navigator.pop(context, request);
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await send(request);
      if (mounted) Navigator.pop(context, true);
    } on BackendException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = backendErrorText(l10n, e.kind);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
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
              Text(widget.intro),
              const SizedBox(height: 16),
              TextField(
                key: const Key('org-request-name'),
                controller: _name,
                autofocus: true,
                enabled: !_busy,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.orgRequestName),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('org-request-note'),
                controller: _note,
                enabled: !_busy,
                minLines: 2,
                maxLines: 4,
                maxLength: widget.onSubmit == null ? null : 500,
                decoration: InputDecoration(labelText: l10n.orgRequestNote),
              ),
              if (widget.askWho) ...[
                const SizedBox(height: 16),
                TextField(
                  key: const Key('org-request-person'),
                  controller: _person,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: InputDecoration(labelText: l10n.orgRequestPerson),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('org-request-email'),
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: l10n.accountEmail,
                    helperText: l10n.orgRequestEmailHint,
                    helperMaxLines: 2,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  key: const Key('org-request-error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('org-request-mail'),
          onPressed: _complete && !_busy ? _submit : null,
          child: Text(widget.action),
        ),
      ],
    );
  }
}
