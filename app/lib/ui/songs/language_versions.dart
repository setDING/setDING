import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/band_providers.dart';
import '../../data/database.dart';
import '../../data/outbox.dart' show songVersionLabelMaxLength;
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/breakpoint_builder.dart';
import '../widgets/dialogs.dart';
import '../widgets/page_width.dart';
import '../widgets/section_header.dart';
import '../widgets/select_all_on_focus.dart';
import 'song_language.dart';
import 'song_list.dart';
import '../routes.dart';

/// The versions of the work of a song (language versions, ADR-0053, and
/// others, ADR-0077), the song included and not in the trash; empty while
/// it has no group.
final languageVersionsProvider = StreamProvider.autoDispose
    .family<List<SongEntry>, String>(
      (ref, songId) =>
          ref.watch(songRepositoryProvider).watchLanguageVersions(songId),
    );

/// The language of a song: set by hand, else detected.
String? _languageOf(SongEntry song) => song.language ?? song.detectedLanguage;

/// The language that can name a version: not unknown and not *other*.
String? _namedLanguage(SongEntry song) => switch (_languageOf(song)) {
  null || 'other' => null,
  final l => l,
};

/// [versions] in the order of the version chips: the language of the UI
/// ([uiLanguage]) first, then by language code, songs without a language
/// last; within a language the version without a label first, then by
/// label and title.
List<SongEntry> orderedLanguageVersions(
  List<SongEntry> versions,
  String uiLanguage,
) {
  int rank(SongEntry s) => switch (_languageOf(s)) {
    final l? when l == uiLanguage => 0,
    null => 2,
    _ => 1,
  };
  return [...versions]..sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    final c = (_languageOf(a) ?? '').compareTo(_languageOf(b) ?? '');
    if (c != 0) return c;
    final l = (a.versionLabel ?? '').toLowerCase().compareTo(
      (b.versionLabel ?? '').toLowerCase(),
    );
    return l != 0 ? l : a.title.compareTo(b.title);
  });
}

/// The name of the version [version] among [versions], from what sets it
/// apart in its group (ADR-0077):
///
/// - its language, when no other version has that language;
/// - among versions that share a language, its label, with the language in
///   front unless every version has that language ("German · Acoustic");
///   the one version without a label is named by the language alone;
/// - its title otherwise (no label or the same label as another version,
///   language unknown or *other*).
String versionName(
  AppLocalizations l10n,
  SongEntry version,
  List<SongEntry> versions,
) {
  final language = _namedLanguage(version);
  final label = version.versionLabel;
  final sharing = [
    for (final v in versions)
      if (_namedLanguage(v) == language) v,
  ];
  final languageName = language == null
      ? null
      : songLanguageName(l10n, language);
  if (languageName != null && sharing.length == 1) return languageName;
  final labelUnique = sharing.where((v) => v.versionLabel == label).length == 1;
  if (labelUnique) {
    final oneLanguage = sharing.length == versions.length;
    if (label != null) {
      return oneLanguage || languageName == null
          ? label
          : '$languageName · $label';
    }
    if (!oneLanguage && languageName != null) return languageName;
  }
  return version.title.isEmpty ? l10n.untitled : version.title;
}

/// The versions of [song] below its header (ADR-0053, ADR-0077): one chip
/// per version, named by [versionName]; a tap opens that version.
/// Nothing while the song has no other versions.
class LanguageVersionChips extends ConsumerWidget {
  const LanguageVersionChips({super.key, required this.song});

  final SongEntry song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final versions =
        ref.watch(languageVersionsProvider(song.id)).value ?? const [];
    if (versions.length < 2) return const SizedBox.shrink();
    final ordered = orderedLanguageVersions(
      versions,
      Localizations.localeOf(context).languageCode,
    );
    String label(SongEntry v) => versionName(l10n, v, versions);
    final languages = {for (final v in versions) _languageOf(v)}.length > 1;

    return Semantics(
      container: true,
      label: l10n.languageVersions,
      child: Padding(
        key: const Key('language-versions'),
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(
              versionsIcon(languages: languages),
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            for (final v in ordered)
              ChoiceChip(
                key: ValueKey('language-version-${v.id}'),
                label: Text(label(v)),
                tooltip: v.title,
                selected: v.id == song.id,
                // The current version stays selected (not disabled).
                onSelected: (_) => v.id == song.id
                    ? null
                    : context.pushReplacement(AppPaths.song(v.id)),
              ),
          ],
        ),
      ),
    );
  }
}

/// How alike [a] and [b] look: one point each for the same artist, key,
/// tempo and sequence. Candidates for a language version come first.
int languageVersionLikeness(SongListEntry a, SongListEntry b) {
  bool same(String? x, String? y) =>
      x != null &&
      y != null &&
      x.trim().toLowerCase() == y.trim().toLowerCase();
  return [
    same(a.artist, b.artist),
    same(a.songKey, b.songKey),
    a.tempo != null && a.tempo == b.tempo,
    same(a.sequence, b.sequence),
  ].where((x) => x).length;
}

/// Lets the person choose the language versions of [song] in a two-pane
/// dialog (ADR-0053, #851): the songs of the library with a search on one
/// side, the chosen versions on the other, where they can be removed again.
/// Saving links the added songs and removes the others from the group, with
/// Undo. Only songs the person may edit are offered or can be removed.
Future<void> linkLanguageVersion(
  BuildContext context,
  WidgetRef ref,
  SongEntry song,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final change = await Navigator.push<_VersionChange>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _LanguageVersionPicker(song: song),
    ),
  );
  if (change == null ||
      (change.add.isEmpty && change.remove.isEmpty && change.labels.isEmpty)) {
    return;
  }
  final library = ref.read(currentLibraryProvider);
  final repo = ref.read(songRepositoryProvider);
  final result = await repo.updateLanguageVersions(
    song.id,
    add: change.add,
    remove: change.remove,
    mayEdit: library.canEditSong,
  );
  // A song that was not linked keeps its label.
  final labelsBefore = <String, String?>{};
  for (final MapEntry(:key, :value) in change.labels.entries) {
    final labelled = await repo.getSong(key);
    if (labelled == null || result.notLinked.contains(key)) continue;
    labelsBefore[key] = labelled.versionLabel;
    await repo.setVersionLabel(key, value);
  }
  final notLinked = result.notLinked.length;
  showUndo(
    messenger,
    notLinked == 0
        ? l10n.languageVersionsSaved
        : l10n.languageVersionsNotAllowed(notLinked),
    undoLabel: l10n.undo,
    onUndo: () async {
      for (final MapEntry(:key, :value) in result.before.entries) {
        await repo.setWorkId(key, value);
      }
      for (final MapEntry(:key, :value) in labelsBefore.entries) {
        await repo.setVersionLabel(key, value);
      }
    },
  );
}

/// The labels offered for a version in the group [versions] (ADR-0077): the
/// ones already used there and a few common ones.
List<String> versionLabelSuggestions(
  AppLocalizations l10n,
  Iterable<String?> used,
) {
  final own = {for (final l in used) ?l}.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return {
    ...own,
    l10n.versionLabelAcoustic,
    l10n.versionLabelShort,
    l10n.versionLabelSimplified,
    l10n.versionLabelLive,
  }.take(8).toList();
}

/// *Create version …* (ADR-0077, #1516): asks for the label, copies the
/// ChordPro text of [song] into a new song of its versions and opens it in
/// the editor. Attachments and band arrangements stay with [song].
Future<void> createSongVersion(
  BuildContext context,
  WidgetRef ref,
  SongEntry song,
) async {
  final l10n = AppLocalizations.of(context);
  final router = GoRouter.of(context);
  final repo = ref.read(librarySongRepositoryProvider(song.libraryId));
  final versions = await repo.languageVersions(song.id);
  if (!context.mounted) return;
  final label = await askText(
    context,
    title: l10n.createVersionTitle(
      song.title.isEmpty ? l10n.untitled : song.title,
    ),
    label: l10n.versionLabelField,
    allowEmpty: true,
    maxLength: songVersionLabelMaxLength,
    suggestions: versionLabelSuggestions(l10n, [
      song.versionLabel,
      for (final v in versions) v.versionLabel,
    ]),
  );
  if (label == null) return;
  final id = await repo.createVersion(song.id, label: label);
  if (id == null) return;
  // The new version under the editor, so closing it shows the version.
  unawaited(router.push(AppPaths.song(id)));
  unawaited(
    router.push(
      AppPaths.songEdit(id),
      extra: editorExtra(initialSource: song.chordproSource),
    ),
  );
}

/// Removes [song] from its language versions, with Undo (ADR-0053).
Future<void> unlinkLanguageVersion(
  BuildContext context,
  WidgetRef ref,
  SongEntry song,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(songRepositoryProvider);
  final work = song.workId;
  await repo.unlinkLanguageVersion(song.id);
  showUndo(
    messenger,
    l10n.languageVersionUnlinked,
    undoLabel: l10n.undo,
    onUndo: () => repo.setWorkId(song.id, work),
  );
}

/// The songs to link to and to remove from a group of versions, and the
/// new labels of the versions whose label changed (null = no label).
typedef _VersionChange = ({
  Set<String> add,
  Set<String> remove,
  Map<String, String?> labels,
});

/// From this width the picker shows the library and the chosen versions
/// side by side; below it, the chosen versions are chips above the list.
const _twoPaneWidth = 840.0;

class _LanguageVersionPicker extends ConsumerStatefulWidget {
  const _LanguageVersionPicker({required this.song});

  final SongEntry song;

  @override
  ConsumerState<_LanguageVersionPicker> createState() =>
      _LanguageVersionPickerState();
}

class _LanguageVersionPickerState
    extends ConsumerState<_LanguageVersionPicker> {
  String _query = '';
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  /// A tap in the search selects its text (#1935).
  late final SelectAllOnFocus _selectAll;

  @override
  void initState() {
    super.initState();
    _selectAll = SelectAllOnFocus(_searchFocus, _search);
  }

  @override
  void dispose() {
    _selectAll.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// The versions of the song when the picker opened, without the song.
  Set<String>? _initial;

  /// The versions chosen now, in the order they were chosen.
  final _selected = <String>{};

  /// The labels changed in the picker (ADR-0077); null removes a label.
  final _labels = <String, String?>{};

  void _toggle(String id) => setState(
    () => _selected.contains(id) ? _selected.remove(id) : _selected.add(id),
  );

  bool get _linksChanged =>
      _initial != null &&
      (_initial!.length != _selected.length ||
          !_initial!.containsAll(_selected));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final song = widget.song;
    final library = ref.watch(currentLibraryProvider);
    final everything = ref.watch(songsProvider((query: '', tags: const {})));
    final found = ref.watch(songsProvider((query: _query, tags: const {})));
    final all = everything.value ?? const <SongListEntry>[];
    final byId = {for (final s in all) s.id: s};
    final work = song.workId;
    if (_initial == null && everything.hasValue) {
      _initial = {
        for (final s in all)
          if (work != null && s.workId == work && s.id != song.id) s.id,
      };
      _selected.addAll(_initial!);
    }
    bool mayEdit(SongListEntry s) =>
        library.canEditSongBy(createdBy: s.createdBy, updatedBy: s.updatedBy);
    // A version of the song the person may not edit stays.
    bool locked(SongListEntry s) => _initial!.contains(s.id) && !mayEdit(s);
    int otherVersions(SongListEntry s) => s.workId == null || s.workId == work
        ? 0
        : all.where((o) => o.workId == s.workId).length - 1;
    bool otherLanguages(SongListEntry s) =>
        s.workId != null &&
        {
              for (final o in all)
                if (o.workId == s.workId) o.language,
            }.length >
            1;

    final self = byId[song.id];
    final candidates = [
      for (final s in found.value ?? const <SongListEntry>[])
        if (s.id != song.id && (mayEdit(s) || _selected.contains(s.id))) s,
    ];
    if (self != null) {
      final order = {for (final (i, s) in candidates.indexed) s.id: i};
      candidates.sort((a, b) {
        final c = languageVersionLikeness(
          self,
          b,
        ).compareTo(languageVersionLikeness(self, a));
        return c != 0 ? c : order[a.id]!.compareTo(order[b.id]!);
      });
    }
    final chosen = [for (final id in _selected) ?byId[id]];

    String? labelOf(SongListEntry s) =>
        _labels.containsKey(s.id) ? _labels[s.id] : s.versionLabel;
    // The labels to save: of the song and the chosen versions only.
    final changedLabels = {
      for (final s in [?self, ...chosen])
        if (_labels.containsKey(s.id) && _labels[s.id] != s.versionLabel)
          s.id: _labels[s.id],
    };
    final changed = _linksChanged || changedLabels.isNotEmpty;
    String titleOf(SongListEntry s) =>
        s.title.isEmpty ? l10n.untitled : s.title;

    Future<void> editLabel(SongListEntry s) async {
      final text = await askText(
        context,
        title: l10n.versionLabelOf(titleOf(s)),
        initial: labelOf(s) ?? '',
        label: l10n.versionLabelField,
        allowEmpty: true,
        maxLength: songVersionLabelMaxLength,
        suggestions: versionLabelSuggestions(l10n, [
          for (final o in all) o.versionLabel,
          ..._labels.values,
        ]),
      );
      if (text == null || !mounted) return;
      setState(() => _labels[s.id] = text.isEmpty ? null : text);
    }

    // The label of a version, to tap for a change by whoever may edit it.
    Widget labelChip(SongListEntry s) => ActionChip(
      key: ValueKey('version-label-${s.id}'),
      avatar: const Icon(Icons.label_outline, size: 18),
      label: Text(labelOf(s) ?? l10n.versionLabelSet),
      tooltip: l10n.versionLabel,
      onPressed: mayEdit(s) ? () => editLabel(s) : null,
    );

    // Wide, the chosen songs are listed on the right only: a tap on the
    // left adds a song (#860). Narrow, tick boxes show what is chosen.
    Widget libraryPane({required bool wide}) {
      final shown = wide
          ? [
              for (final s in candidates)
                if (!_selected.contains(s.id)) s,
            ]
          : candidates;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchBar(
              key: const Key('language-version-search'),
              controller: _search,
              focusNode: _searchFocus,
              hintText: l10n.searchSongs,
              leading: const Icon(Icons.search),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: AsyncBody(
              value: found,
              data: (_) => shown.isEmpty
                  ? EmptyState(
                      icon: Icons.translate,
                      message: l10n.languageVersionPickerEmpty,
                    )
                  : ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (context, i) {
                        final s = shown[i];
                        final fixed = locked(s);
                        return SongTile(
                          key: ValueKey('language-version-candidate-${s.id}'),
                          song: s,
                          showLanguage: true,
                          otherVersions: otherVersions(s),
                          otherLanguages: otherLanguages(s),
                          leading: wide
                              ? null
                              : Checkbox(
                                  value: _selected.contains(s.id),
                                  onChanged: fixed
                                      ? null
                                      : (_) => _toggle(s.id),
                                ),
                          onTap: fixed ? null : () => _toggle(s.id),
                        );
                      },
                    ),
            ),
          ),
        ],
      );
    }

    Widget removeButton(SongListEntry s) => IconButton(
      key: ValueKey('language-version-remove-${s.id}'),
      tooltip: l10n.remove,
      icon: const Icon(Icons.close),
      onPressed: () => _toggle(s.id),
    );

    final header = SectionHeader(
      l10n.languageVersionsChosen(chosen.length),
      icon: Icons.translate,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.languageVersionsOf(
            song.title.isEmpty ? l10n.untitled : song.title,
          ),
        ),
        actions: [
          TextButton(
            key: const Key('language-versions-save'),
            onPressed: changed
                ? () => Navigator.pop<_VersionChange>(context, (
                    add: _selected.difference(_initial!),
                    remove: _initial!.difference(_selected),
                    labels: changedLabels,
                  ))
                : null,
            child: Text(l10n.save),
          ),
        ],
      ),
      body: BreakpointBuilder<bool>(
        select: (c) => c.maxWidth >= _twoPaneWidth,
        builder: (context, wide) => wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: libraryPane(wide: true)),
                  const VerticalDivider(width: 1),
                  SizedBox(
                    width: 360,
                    child: Column(
                      key: const Key('language-versions-chosen'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        Expanded(
                          child: ListView(
                            children: [
                              if (self != null) ...[
                                SongTile(
                                  key: const Key('language-version-self'),
                                  song: self,
                                  showLanguage: true,
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    8,
                                  ),
                                  child: Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      labelChip(self),
                                      Text(
                                        l10n.versionThisSong,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                              ],
                              if (chosen.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(l10n.languageVersionsChosenEmpty),
                                ),
                              for (final s in chosen) ...[
                                SongTile(
                                  key: ValueKey(
                                    'language-version-chosen-${s.id}',
                                  ),
                                  song: s,
                                  showLanguage: true,
                                  trailing: locked(s) ? null : removeButton(s),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    8,
                                  ),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: labelChip(s),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : PageWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    Padding(
                      key: const Key('language-versions-chosen'),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              // A tap on a chip names the version.
                              if (self != null)
                                InputChip(
                                  key: const Key('language-version-self'),
                                  avatar: const Icon(
                                    Icons.label_outline,
                                    size: 18,
                                  ),
                                  label: Text(
                                    [
                                      l10n.versionThisSong,
                                      ?labelOf(self),
                                    ].join(' · '),
                                  ),
                                  tooltip: l10n.versionLabel,
                                  onPressed: mayEdit(self)
                                      ? () => editLabel(self)
                                      : null,
                                ),
                              for (final s in chosen)
                                InputChip(
                                  key: ValueKey(
                                    'language-version-chosen-${s.id}',
                                  ),
                                  label: Text(
                                    [titleOf(s), ?labelOf(s)].join(' · '),
                                  ),
                                  tooltip: l10n.versionLabel,
                                  onPressed: mayEdit(s)
                                      ? () => editLabel(s)
                                      : null,
                                  onDeleted: locked(s)
                                      ? null
                                      : () => _toggle(s.id),
                                  deleteButtonTooltipMessage: l10n.remove,
                                ),
                            ],
                          ),
                          if (chosen.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(l10n.languageVersionsChosenEmpty),
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 24),
                    Expanded(child: libraryPane(wide: false)),
                  ],
                ),
              ),
      ),
    );
  }
}
