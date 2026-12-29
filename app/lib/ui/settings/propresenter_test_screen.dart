import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../data/set_dates.dart';
import '../../data/set_providers.dart';
import '../../data/set_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../propresenter/propresenter_client.dart';
import '../../propresenter/propresenter_playlist.dart';
import '../../settings/settings.dart';
import '../../util/log.dart';
import '../account/account_section.dart' show isLocalHost;
import '../sets/set_item_label.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/centered_spinner.dart';
import '../widgets/page_width.dart';
import '../widgets/section_header.dart';

/// Prototype of ADR-0086 (#1806): turns a set into a new playlist of a
/// ProPresenter in the same network and shows what ProPresenter accepts, to
/// check its network API on site before the export is designed.
class ProPresenterTestScreen extends ConsumerStatefulWidget {
  const ProPresenterTestScreen({super.key});

  @override
  ConsumerState<ProPresenterTestScreen> createState() =>
      _ProPresenterTestScreenState();
}

class _ProPresenterTestScreenState
    extends ConsumerState<ProPresenterTestScreen> {
  static const _appLog = Log('propresenter-test');

  final _address = TextEditingController();
  final _log = <String>[];
  ProPresenterClient? _client;
  var _invalid = false;
  var _busy = false;
  String? _error;

  /// What the connected ProPresenter calls itself, and its presentations.
  String? _host;
  var _libraries = 0;
  List<ProPresenterItem>? _presentations;

  String? _setId;
  PlaylistTestResult? _result;
  ArrangementTestResult? _arrangements;

  /// The arrangement test found no arrangement to try.
  var _noArrangements = false;

  @override
  void dispose() {
    _client?.close();
    _address.dispose();
    super.dispose();
  }

  void _add(String line) {
    _appLog.info(line);
    if (mounted) setState(() => _log.add(line));
  }

  /// Runs [action] with the buttons off and shows its error.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _clearResults();
    });
    try {
      await action();
    } on ProPresenterException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _clearResults() {
    _result = null;
    _arrangements = null;
    _noArrangements = false;
  }

  Future<void> _connect() async {
    final base = parseProPresenterAddress(_address.text);
    // Plain HTTP stays in the local network (issue #1199).
    final valid = base != null && isLocalHost(base.host);
    setState(() {
      _invalid = !valid;
      _presentations = null;
    });
    if (!valid) return;
    _client?.close();
    final client = _client = ProPresenterClient(
      ref.read(proPresenterHttpProvider)(),
      base,
      onLog: _add,
    );
    await _run(() async {
      final version = await client.version();
      final libraries = await client.libraries();
      final presentations = [
        for (final library in libraries) ...await client.presentations(library),
      ];
      if (!mounted) return;
      setState(() {
        _host = '${version['host_description'] ?? version['name'] ?? ''}';
        _libraries = libraries.length;
        _presentations = presentations;
      });
    });
  }

  /// The name of the playlist for [set]: by the [pattern], or that of the
  /// test with the time without one. Of several dates the next one counts.
  String _playlistName(String pattern, SetlistEntry set) {
    final now = DateTime.now();
    return playlistName(pattern, set.name, set.nextDate(now) ?? set.lastDate) ??
        'setDING Test – ${set.name} ${_time(now)}';
  }

  static String _time(DateTime t) {
    String two(int n) => '$n'.padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}';
  }

  Future<void> _editPlaylistName(String pattern) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(settingsProvider.notifier);
    final edited = await askText(
      context,
      title: l10n.proPresenterPlaylistName,
      initial: pattern,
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

  Future<void> _test(SetSummary set, List<PlaylistEntry> entries) =>
      _run(() async {
        final pattern = ref.read(settingsProvider).proPresenterPlaylistName;
        final result = await runPlaylistTest(
          _client!,
          _playlistName(pattern, set.set),
          entries,
        );
        if (mounted) setState(() => _result = result);
      });

  Future<void> _testArrangements(SetSummary set, List<PlaylistEntry> entries) =>
      _run(() async {
        final result = await runArrangementTest(
          _client!,
          'setDING Arrangements – ${set.set.name} ${_time(DateTime.now())}',
          entries,
        );
        if (!mounted) return;
        setState(() {
          _arrangements = result;
          _noArrangements = result == null || result.ways.isEmpty;
        });
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final presentations = _presentations;
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.proPresenterTestTitle)),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            ListTile(subtitle: Text(l10n.proPresenterTestHint)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                key: const Key('propresenter-address'),
                controller: _address,
                keyboardType: TextInputType.url,
                autocorrect: false,
                onSubmitted: _busy ? null : (_) => _connect(),
                decoration: InputDecoration(
                  labelText: l10n.proPresenterTestAddress,
                  hintText: '192.168.1.50:$proPresenterPort',
                  helperText: l10n.proPresenterTestAddressHint,
                  helperMaxLines: 3,
                  errorText: _invalid
                      ? l10n.proPresenterTestAddressInvalid
                      : null,
                  errorMaxLines: 3,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  key: const Key('propresenter-connect'),
                  onPressed: _busy ? null : _connect,
                  icon: const Icon(Icons.cast_connected),
                  label: Text(l10n.midiTestConnect),
                ),
              ),
            ),
            if (presentations != null) ...[
              ListTile(
                leading: Icon(
                  Icons.check_circle_outline,
                  color: StatusColors.of(context).success,
                ),
                title: Text(_host ?? ''),
                subtitle: Text(
                  l10n.proPresenterTestConnected(
                    presentations.length,
                    _libraries,
                  ),
                ),
              ),
              ..._setSection(l10n, presentations),
            ],
            if (_busy) const CenteredSpinner(),
            if (error != null)
              ListTile(
                leading: Icon(
                  Icons.error_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(l10n.midiTestError(error)),
                subtitle: Text(l10n.proPresenterTestErrorHint),
              ),
            if (_result case final result?) ..._resultSection(l10n, result),
            if (_noArrangements)
              ListTile(
                key: const Key('propresenter-no-arrangements'),
                leading: const Icon(Icons.info_outline),
                title: Text(l10n.proPresenterTestArrangementsNone),
              ),
            if (_arrangements case final result?)
              ..._arrangementSection(l10n, result),
            const Divider(),
            SectionHeader(
              l10n.midiTestLog,
              trailing: Wrap(
                spacing: 8,
                children: [
                  IconButton(
                    key: const Key('propresenter-copy'),
                    tooltip: l10n.midiTestCopy,
                    icon: const Icon(Icons.copy),
                    onPressed: _log.isEmpty
                        ? null
                        : () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await Clipboard.setData(
                              ClipboardData(text: _log.join('\n')),
                            );
                            showMessageOn(messenger, l10n.midiTestCopied);
                          },
                  ),
                  IconButton(
                    tooltip: l10n.midiTestClear,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: _log.isEmpty ? null : () => setState(_log.clear),
                  ),
                ],
              ),
            ),
            // Newest first, as in the MIDI test; copied in order.
            for (final line in _log.reversed)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                child: SelectableText(
                  line,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The choice of the set, what becomes of its items and the start button.
  List<Widget> _setSection(
    AppLocalizations l10n,
    List<ProPresenterItem> presentations,
  ) {
    final groups = groupSets(
      ref.watch(setsProvider).value ?? const [],
      DateTime.now(),
    );
    final sets = [...groups.upcoming, ...groups.undated, ...groups.past];
    final set = sets.where((s) => s.set.id == _setId).firstOrNull;
    final header = SectionHeader(l10n.proPresenterTestSet);
    final pattern = ref.watch(
      settingsProvider.select((s) => s.proPresenterPlaylistName),
    );
    if (sets.isEmpty) {
      return [header, ListTile(subtitle: Text(l10n.proPresenterTestNoSets))];
    }
    final entries = set == null
        ? const <PlaylistEntry>[]
        : [
            for (final view
                in ref.watch(setItemsProvider(set.set.id)).value ??
                    const <SetItemView>[])
              _entry(l10n, view, presentations),
          ];
    return [
      header,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: DropdownButtonFormField<String>(
          key: const Key('propresenter-set'),
          initialValue: set?.set.id,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.proPresenterTestSet),
          items: [
            for (final s in sets)
              DropdownMenuItem(
                value: s.set.id,
                child: Text(s.set.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: _busy
              ? null
              : (v) => setState(() {
                  _setId = v;
                  _clearResults();
                }),
        ),
      ),
      if (set != null)
        ListTile(
          key: const Key('propresenter-playlist-name'),
          leading: const Icon(Icons.playlist_play),
          title: Text(l10n.proPresenterPlaylistName),
          subtitle: Text(_playlistName(pattern, set.set)),
          trailing: const Icon(Icons.edit_outlined),
          onTap: _busy ? null : () => _editPlaylistName(pattern),
        ),
      for (final e in entries)
        ListTile(
          dense: true,
          leading: Icon(
            !e.isSong
                ? Icons.label_outline
                : e.presentation == null
                ? Icons.help_outline
                : Icons.check,
            color: e.isSong && e.presentation == null
                ? StatusColors.of(context).warning
                : null,
          ),
          title: Text(e.name),
          subtitle: !e.isSong
              ? Text(l10n.proPresenterTestKindHeader)
              : Text(e.presentation?.name ?? l10n.proPresenterTestSongMissing),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(
            key: const Key('propresenter-run'),
            onPressed: _busy || set == null || entries.isEmpty
                ? null
                : () => _test(set, entries),
            icon: const Icon(Icons.playlist_add),
            label: Text(l10n.proPresenterTestRun),
          ),
        ),
      ),
      ListTile(subtitle: Text(l10n.proPresenterTestArrangementsHint)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: const Key('propresenter-run-arrangements'),
            onPressed:
                _busy ||
                    set == null ||
                    entries.every((e) => e.presentation == null)
                ? null
                : () => _testArrangements(set, entries),
            icon: const Icon(Icons.format_list_numbered),
            label: Text(l10n.proPresenterTestArrangementsRun),
          ),
        ),
      ),
    ];
  }

  PlaylistEntry _entry(
    AppLocalizations l10n,
    SetItemView view,
    List<ProPresenterItem> presentations,
  ) {
    final item = view.item;
    final song = view.song;
    if (song != null) {
      return PlaylistEntry.song(
        song.title,
        findPresentation(song.title, presentations),
      );
    }
    if (item.type == SetItemType.song) {
      return PlaylistEntry.song(l10n.songMissing, null);
    }
    return PlaylistEntry.marker(markerTitle(l10n, item.icon, item.note));
  }

  List<Widget> _arrangementSection(
    AppLocalizations l10n,
    ArrangementTestResult r,
  ) {
    final ok = StatusColors.of(context).success;
    final refused = Theme.of(context).colorScheme.error;
    ListTile tile(Key key, String title, bool accepted, {String? note}) =>
        ListTile(
          key: key,
          dense: true,
          leading: Icon(
            accepted ? Icons.check : Icons.close,
            color: accepted ? ok : refused,
          ),
          title: Text(title),
          subtitle: Text(
            [
              accepted
                  ? l10n.proPresenterTestAccepted
                  : l10n.proPresenterTestRefused,
              ?note,
            ].join(' · '),
          ),
        );
    final kept = r.checks.where((c) => c.kept).length;
    return [
      SectionHeader(l10n.proPresenterTestResult),
      ListTile(
        key: const Key('propresenter-arrangements-result'),
        leading: Icon(
          kept == r.checks.length
              ? Icons.check_circle_outline
              : Icons.error_outline,
          color: kept == r.checks.length ? ok : refused,
        ),
        title: Text(
          l10n.proPresenterTestArrangementsStored(kept, r.checks.length),
        ),
        subtitle: Text(l10n.proPresenterTestArrangementsLook(r.playlistName)),
      ),
      for (final MapEntry(key: way, value: accepted) in r.ways.entries)
        tile(
          Key('propresenter-way-${way.name}'),
          l10n.proPresenterTestArrangementsWay(way.index + 1),
          accepted,
        ),
      for (final (i, c) in r.checks.indexed)
        tile(
          Key('propresenter-arrangement-$i'),
          '${c.song} – ${c.arrangement}',
          c.kept,
          note: c.isDefault ? l10n.proPresenterTestArrangementsDefault : null,
        ),
    ];
  }

  List<Widget> _resultSection(AppLocalizations l10n, PlaylistTestResult r) {
    final ok = StatusColors.of(context).success;
    final refused = Theme.of(context).colorScheme.error;
    return [
      SectionHeader(l10n.proPresenterTestResult),
      ListTile(
        key: const Key('propresenter-result'),
        leading: Icon(
          r.complete ? Icons.check_circle_outline : Icons.error_outline,
          color: r.complete ? ok : refused,
        ),
        title: Text(l10n.proPresenterTestStored(r.stored, r.total)),
        subtitle: Text(l10n.proPresenterTestLook(r.playlistName)),
      ),
      for (final MapEntry(key: kind, value: accepted) in r.accepted.entries)
        ListTile(
          key: Key('propresenter-kind-${kind.name}'),
          dense: true,
          leading: Icon(
            accepted ? Icons.check : Icons.close,
            color: accepted ? ok : refused,
          ),
          title: Text(switch (kind) {
            PlaylistItemKind.header => l10n.proPresenterTestKindHeader,
            PlaylistItemKind.presentation => l10n.proPresenterTestKindSong(1),
            PlaylistItemKind.presentationInfo => l10n.proPresenterTestKindSong(
              2,
            ),
            PlaylistItemKind.placeholder =>
              l10n.proPresenterTestKindPlaceholder,
          }),
          subtitle: Text(
            accepted
                ? l10n.proPresenterTestAccepted
                : l10n.proPresenterTestRefused,
          ),
        ),
    ];
  }
}
