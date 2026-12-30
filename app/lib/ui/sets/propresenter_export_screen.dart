import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/band_providers.dart';
import '../../data/database.dart';
import '../../data/set_providers.dart';
import '../../data/set_repository.dart';
import '../../data/text.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/web_client.dart';
import '../../propresenter/propresenter_client.dart';
import '../../propresenter/propresenter_matches.dart';
import '../../propresenter/propresenter_playlist.dart';
import '../../settings/settings.dart';
import '../../util/log.dart';
import '../settings/propresenter_settings.dart';
import '../theme.dart';
import '../widgets/centered_spinner.dart';
import '../widgets/dialogs.dart';
import '../widgets/docs_link.dart';
import '../widgets/page_width.dart';
import '../widgets/section_header.dart';
import '../widgets/select_all_on_focus.dart';
import 'set_item_label.dart';

/// Whether sets of the current band can be exported to ProPresenter
/// (ADR-0086 §5): switched on in the settings, by someone who may edit the
/// sets, and not in the browser, which may not call plain HTTP. The server
/// takes no part in it, so this only decides what the app shows.
final proPresenterExportProvider = Provider<bool>(
  (ref) =>
      !ref.watch(webClientProvider) &&
      ref.watch(settingsProvider.select((s) => s.proPresenterEnabled)) &&
      ref.watch(currentBandProvider.select((b) => b.canManageSets)),
);

enum _Phase { connecting, unreachable, preview, exporting, done }

/// Turns a set into a new playlist in ProPresenter (ADR-0086 §6): connects to
/// the stored address, shows which presentation each song gets, creates the
/// playlist and says what needs attention there.
class ProPresenterExportScreen extends ConsumerStatefulWidget {
  const ProPresenterExportScreen({super.key, required this.setId});

  final String setId;

  @override
  ConsumerState<ProPresenterExportScreen> createState() =>
      _ProPresenterExportScreenState();
}

class _ProPresenterExportScreenState
    extends ConsumerState<ProPresenterExportScreen> {
  static const _log = Log('propresenter');

  ProPresenterClient? _client;
  var _phase = _Phase.connecting;
  var _presentations = const <ProPresenterItem>[];

  /// The export stopped half way.
  var _failed = false;
  PlaylistExport? _result;

  @override
  void initState() {
    super.initState();
    unawaited(_connect());
  }

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  Future<void> _connect() async {
    if (!ref.read(proPresenterExportProvider)) return;
    _client?.close();
    final client = _client = proPresenterClient(ref);
    if (client == null) return;
    // Not in initState, which builds with the first phase anyway.
    if (_phase != _Phase.connecting) {
      setState(() => _phase = _Phase.connecting);
    }
    try {
      final found = await client.connect();
      if (!mounted) return;
      setState(() {
        _presentations = found.presentations;
        _phase = _Phase.preview;
      });
    } on ProPresenterException catch (e) {
      _log.warning('Connecting failed', e);
      if (mounted) setState(() => _phase = _Phase.unreachable);
    }
  }

  Future<void> _editAddress() async {
    await editProPresenterAddress(context, ref);
    if (mounted) await _connect();
  }

  Future<void> _export(String name, List<PlaylistEntry> entries) async {
    setState(() {
      _phase = _Phase.exporting;
      _failed = false;
    });
    try {
      final result = await exportPlaylist(_client!, name, entries);
      if (!mounted) return;
      setState(() {
        _result = result;
        _phase = _Phase.done;
      });
    } on ProPresenterException catch (e) {
      _log.warning('Export failed', e);
      if (!mounted) return;
      setState(() {
        _failed = true;
        _phase = _Phase.preview;
      });
    }
  }

  Future<void> _choose(SongEntry song) async {
    final matches = ref.read(proPresenterMatchesProvider.notifier);
    final uuid = await showDialog<String>(
      context: context,
      builder: (_) =>
          _PresentationPicker(title: song.title, presentations: _presentations),
    );
    if (uuid != null) await matches.choose(song.id, uuid);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final allowed = ref.watch(proPresenterExportProvider);
    final address = ref.watch(
      settingsProvider.select((s) => s.proPresenterAddress),
    );
    final set = ref.watch(setProvider(widget.setId)).value;
    final items = ref.watch(setItemsProvider(widget.setId)).value;
    final entries = [
      if (items != null)
        for (final view in items) _entry(l10n, view),
    ];
    final pattern = ref.watch(
      settingsProvider.select((s) => s.proPresenterPlaylistName),
    );
    final name = set == null ? '' : setPlaylistName(pattern, set) ?? set.name;
    final Widget body;
    if (!allowed) {
      body = EmptyState(
        icon: Icons.cast_outlined,
        message: l10n.proPresenterNotAvailable,
      );
    } else if (address.isEmpty) {
      body = EmptyState(
        icon: Icons.lan_outlined,
        message: l10n.proPresenterTestAddressHint,
        action: FilledButton(
          key: const Key('propresenter-enter-address'),
          onPressed: _editAddress,
          child: Text(l10n.proPresenterEnterAddress),
        ),
      );
    } else {
      body = switch (_phase) {
        _Phase.connecting => _Progress(l10n.proPresenterConnecting),
        _Phase.exporting => _Progress(l10n.proPresenterExporting),
        _Phase.unreachable => EmptyState(
          icon: Icons.cloud_off_outlined,
          message:
              '${l10n.proPresenterUnreachable(address)}\n\n'
              '${l10n.proPresenterUnreachableHint}',
          action: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                key: const Key('propresenter-change-address'),
                onPressed: _editAddress,
                child: Text(l10n.proPresenterChangeAddress),
              ),
              FilledButton(
                key: const Key('propresenter-retry'),
                onPressed: _connect,
                child: Text(l10n.tunerRetry),
              ),
            ],
          ),
        ),
        _Phase.preview => _preview(l10n, name, items ?? const [], entries),
        _Phase.done => _done(l10n, _result!),
      };
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.proPresenterExportTitle),
        actions: [
          DocsHelpButton(
            page: DocsPage.proPresenter,
            topic: l10n.proPresenterTitle,
          ),
        ],
      ),
      body: body,
      floatingActionButton:
          allowed && _phase == _Phase.preview && entries.isNotEmpty
          ? FloatingActionButton.extended(
              key: const Key('propresenter-export'),
              onPressed: () => _export(name, entries),
              icon: const Icon(Icons.playlist_add),
              label: Text(l10n.proPresenterExportStart),
            )
          : null,
    );
  }

  PlaylistEntry _entry(AppLocalizations l10n, SetItemView view) {
    final item = view.item;
    final song = view.song;
    if (song != null) {
      return PlaylistEntry.song(
        song.title,
        matchPresentation(
          song.title,
          ref.watch(proPresenterMatchesProvider)[song.id],
          _presentations,
        ),
      );
    }
    return item.type == SetItemType.song
        ? PlaylistEntry.song(l10n.songMissing, null)
        : PlaylistEntry.marker(markerTitle(l10n, item.icon, item.note));
  }

  /// Every entry with what it becomes; a tap on a song chooses another
  /// presentation.
  Widget _preview(
    AppLocalizations l10n,
    String name,
    List<SetItemView> items,
    List<PlaylistEntry> entries,
  ) {
    final songs = entries.where((e) => e.isSong);
    final found = songs.where((e) => e.presentation != null).length;
    final warning = StatusColors.of(context).warning;
    return PageWidth(
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 88),
        children: [
          if (_failed)
            ListTile(
              key: const Key('propresenter-export-failed'),
              leading: Icon(
                Icons.error_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(l10n.proPresenterExportFailed),
              subtitle: Text(l10n.proPresenterExportFailedHint),
            ),
          ListTile(
            key: const Key('propresenter-playlist-name'),
            leading: const Icon(Icons.playlist_play),
            title: Text(name),
            subtitle: Text(l10n.proPresenterNewPlaylist),
          ),
          SectionHeader(
            l10n.proPresenterSongsFound(found, songs.length),
            divider: true,
          ),
          for (final (i, e) in entries.indexed)
            ListTile(
              key: Key('propresenter-entry-$i'),
              leading: Icon(
                !e.isSong
                    ? Icons.label_outline
                    : e.presentation == null
                    ? Icons.help_outline
                    : Icons.check,
                color: e.isSong && e.presentation == null ? warning : null,
              ),
              title: Text(e.name),
              subtitle: Text(
                !e.isSong
                    ? l10n.proPresenterTestKindHeader
                    : e.presentation?.name ?? l10n.proPresenterSongMissing,
              ),
              trailing: items[i].song == null
                  ? null
                  : const Icon(Icons.edit_outlined),
              onTap: switch (items[i].song) {
                final song? => () => _choose(song),
                null => null,
              },
            ),
        ],
      ),
    );
  }

  Widget _done(AppLocalizations l10n, PlaylistExport result) {
    final colors = StatusColors.of(context);
    final attention = result.attention.toList();
    return PageWidth(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          ListTile(
            key: const Key('propresenter-exported'),
            leading: Icon(Icons.check_circle_outline, color: colors.success),
            title: Text(l10n.proPresenterExported(result.playlistName)),
            subtitle: Text(
              l10n.proPresenterTestStored(result.stored, result.entries.length),
            ),
          ),
          if (attention.isNotEmpty) ...[
            SectionHeader(l10n.proPresenterAttention, divider: true),
            for (final (entry, exported) in attention)
              ListTile(
                leading: exported == ExportedAs.refused
                    ? Icon(
                        Icons.error_outline,
                        color: Theme.of(context).colorScheme.error,
                      )
                    : Icon(Icons.help_outline, color: colors.warning),
                title: Text(entry.name),
                subtitle: Text(
                  exported == ExportedAs.refused
                      ? l10n.proPresenterEntryRefused
                      : l10n.proPresenterEntryPlaceholder,
                ),
              ),
          ],
          Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                key: const Key('propresenter-done'),
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.annotationDone),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the app is waiting for.
class _Progress extends StatelessWidget {
  const _Progress(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CenteredSpinner(),
        const SizedBox(height: 16),
        Text(text),
      ],
    ),
  );
}

/// Chooses the presentation of the song [title]; returns its UUID, or
/// [proPresenterPlaceholder].
class _PresentationPicker extends StatefulWidget {
  const _PresentationPicker({required this.title, required this.presentations});

  final String title;
  final List<ProPresenterItem> presentations;

  @override
  State<_PresentationPicker> createState() => _PresentationPickerState();
}

class _PresentationPickerState extends State<_PresentationPicker> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  late final _selectAll = SelectAllOnFocus(_focus, _query);
  late final _sorted = [
    for (final p in widget.presentations) (foldForSort(p.name), p),
  ]..sort((a, b) => a.$1.compareTo(b.$1));

  @override
  void initState() {
    super.initState();
    _selectAll;
  }

  @override
  void dispose() {
    _selectAll.dispose();
    _focus.dispose();
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final words = foldForSort(_query.text)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty);
    final hits = [
      for (final (folded, p) in _sorted)
        if (words.every(folded.contains)) p,
    ];
    return AlertDialog(
      title: Text(l10n.proPresenterChoose(widget.title)),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      content: SizedBox(
        width: 480,
        height: 480,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                key: const Key('propresenter-search'),
                controller: _query,
                focusNode: _focus,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.proPresenterSearch,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              // The tiles draw on the nearest Material.
              child: Material(
                type: MaterialType.transparency,
                child: ListView.builder(
                  itemCount: hits.length + 1,
                  itemBuilder: (context, i) => i == 0
                      ? ListTile(
                          key: const Key('propresenter-use-placeholder'),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 24,
                          ),
                          leading: const Icon(Icons.help_outline),
                          title: Text(l10n.proPresenterUsePlaceholder),
                          onTap: () =>
                              Navigator.pop(context, proPresenterPlaceholder),
                        )
                      : ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 24,
                          ),
                          title: Text(hits[i - 1].name),
                          onTap: () => Navigator.pop(context, hits[i - 1].uuid),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
