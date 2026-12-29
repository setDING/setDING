import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../propresenter/propresenter_client.dart';
import '../../propresenter/propresenter_playlist.dart';
import '../../settings/settings.dart';
import '../../util/log.dart';
import '../account/account_section.dart' show isLocalHost;
import '../theme.dart';
import '../widgets/dialogs.dart';
import 'settings_layout.dart';

const _log = Log('propresenter');

/// The address in [input] with its port; null if it is none in the local
/// network, where plain HTTP has to stay (#1199).
Uri? localProPresenterAddress(String input) {
  final uri = parseProPresenterAddress(input);
  return uri != null && isLocalHost(uri.host) ? uri : null;
}

/// [address] as the settings keep it, always with its port and an IPv6 host
/// in brackets, so that [parseProPresenterAddress] reads the same again.
String storedProPresenterAddress(Uri address) {
  final host = address.host;
  return '${host.contains(':') ? '[$host]' : host}:${address.port}';
}

/// A client for the stored address, null without a usable one. The caller
/// closes it.
ProPresenterClient? proPresenterClient(WidgetRef ref) {
  final base = localProPresenterAddress(
    ref.read(settingsProvider).proPresenterAddress,
  );
  return base == null
      ? null
      : ProPresenterClient(
          ref.read(proPresenterHttpProvider)(),
          base,
          onLog: _log.info,
        );
}

/// Asks for the address of ProPresenter and stores it with its port; false
/// when nothing changed.
Future<bool> editProPresenterAddress(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final notifier = ref.read(settingsProvider.notifier);
  final before = ref.read(settingsProvider).proPresenterAddress;
  final edited = await askText(
    context,
    title: l10n.proPresenterTestAddress,
    initial: before,
    label: l10n.proPresenterAddressLabel,
    hint: '192.168.1.50:$proPresenterPort',
    allowEmpty: true,
    maxLength: 100,
    validate: (text) =>
        text.trim().isEmpty || localProPresenterAddress(text) != null
        ? null
        : l10n.proPresenterTestAddressInvalid,
  );
  if (edited == null) return false;
  final uri = localProPresenterAddress(edited);
  final address = uri == null ? '' : storedProPresenterAddress(uri);
  if (address == before) return false;
  await notifier.update((s) => s.copyWith(proPresenterAddress: address));
  return true;
}

/// Asks for the pattern of the playlist names (#1858).
Future<void> editProPresenterPlaylistName(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final notifier = ref.read(settingsProvider.notifier);
  final edited = await askText(
    context,
    title: l10n.proPresenterPlaylistName,
    initial: ref.read(settingsProvider).proPresenterPlaylistName,
    label: l10n.proPresenterPlaylistNameHint(
      playlistNamePlaceholders.join(' '),
    ),
    hint: '{yyyy}-{mm}-{dd}-{name}',
    allowEmpty: true,
    maxLength: 100,
  );
  if (edited == null) return;
  await notifier.update(
    (s) => s.copyWith(proPresenterPlaylistName: edited.trim()),
  );
}

/// The settings of the export to ProPresenter (ADR-0086 §7), only in the
/// native apps: on or off, the address with a test of the connection, and
/// the names of the playlists.
class ProPresenterSettings extends ConsumerStatefulWidget {
  const ProPresenterSettings({super.key});

  @override
  ConsumerState<ProPresenterSettings> createState() =>
      _ProPresenterSettingsState();
}

class _ProPresenterSettingsState extends ConsumerState<ProPresenterSettings> {
  ProPresenterClient? _client;
  ProPresenterConnection? _found;
  var _failed = false;

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  Future<void> _editAddress() async {
    if (await editProPresenterAddress(context, ref) && mounted) {
      setState(() {
        _found = null;
        _failed = false;
      });
    }
  }

  Future<void> _test() async {
    final client = proPresenterClient(ref);
    if (client == null) return;
    setState(() {
      _client = client;
      _found = null;
      _failed = false;
    });
    ProPresenterConnection? found;
    try {
      found = await client.connect();
    } on ProPresenterException catch (e) {
      _log.warning('Connection test failed', e);
    }
    client.close();
    if (!mounted) return;
    setState(() {
      _client = null;
      _found = found;
      _failed = found == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final testing = _client != null;
    final found = _found;
    return SettingsSection(
      key: const Key('settings-propresenter'),
      title: l10n.proPresenterTitle,
      children: [
        SettingsSwitch(
          tileKey: const Key('settings-propresenter-enabled'),
          icon: Icons.cast_outlined,
          title: l10n.proPresenterEnabled,
          hint: l10n.proPresenterEnabledHint,
          value: s.proPresenterEnabled,
          onChanged: (v) => ref
              .read(settingsProvider.notifier)
              .update((s) => s.copyWith(proPresenterEnabled: v)),
        ),
        if (s.proPresenterEnabled) ...[
          ListTile(
            key: const Key('settings-propresenter-address'),
            leading: const Icon(Icons.lan_outlined),
            title: Text(l10n.proPresenterTestAddress),
            subtitle: Text(
              s.proPresenterAddress.isEmpty
                  ? l10n.proPresenterTestAddressHint
                  : s.proPresenterAddress,
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: testing ? null : _editAddress,
          ),
          ListTile(
            key: const Key('settings-propresenter-connection'),
            leading: Icon(
              found != null
                  ? Icons.check_circle_outline
                  : _failed
                  ? Icons.error_outline
                  : Icons.network_check,
              color: found != null
                  ? StatusColors.of(context).success
                  : _failed
                  ? Theme.of(context).colorScheme.error
                  : null,
            ),
            title: Text(l10n.proPresenterConnection),
            subtitle: Text(
              testing
                  ? l10n.proPresenterConnecting
                  : found != null
                  ? '${found.version}\n${l10n.proPresenterTestConnected(found.presentations.length, found.libraries)}'
                  : _failed
                  ? l10n.proPresenterUnreachable(s.proPresenterAddress)
                  : l10n.proPresenterConnectionHint,
            ),
            trailing: OutlinedButton(
              key: const Key('settings-propresenter-connection-test'),
              onPressed: testing || s.proPresenterAddress.isEmpty
                  ? null
                  : _test,
              child: Text(l10n.proPresenterConnectionTest),
            ),
          ),
          ListTile(
            key: const Key('settings-propresenter-name'),
            leading: const Icon(Icons.playlist_play),
            title: Text(l10n.proPresenterPlaylistName),
            subtitle: Text(
              s.proPresenterPlaylistName.isEmpty
                  ? l10n.proPresenterPlaylistNameEmpty
                  : s.proPresenterPlaylistName,
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => editProPresenterPlaylistName(context, ref),
          ),
        ],
      ],
    );
  }
}
