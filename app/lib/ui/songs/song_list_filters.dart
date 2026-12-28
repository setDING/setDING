// The filters of the song list: the filter state, the filtering and the
// filter bar with its actions (convert all, approve all).
// Part of the shared song list (song_list.dart, #884, #886).

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/backup_providers.dart';
import '../../data/band_providers.dart';
import '../../data/database.dart' show BandArrangement;
import '../../data/play_history.dart' show staleBefore;
import '../../data/song_repository.dart';
import '../../data/song_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';
import '../widgets/menu_padding.dart';
import 'chordpro_problems_badge.dart';
import 'song_attention.dart';
import 'song_language.dart';

/// Songs the band never played, or has not played for a while (ADR-0046).
enum PlayedFilter { never, stale }

/// The filters of a song list, chosen with [SongFilters] and applied with
/// [apply] (the tags already by the database query). One value for the
/// song list and the song picker of a set (#886): a new filter is added
/// here, in [SongFilters] and in [filterSongList], and both get it.
@immutable
class SongListFilter {
  const SongListFilter({
    this.tags = const {},
    this.allTags = false,
    this.untagged = false,
    this.played,
    this.language,
  });

  /// Songs with any of these tags (#816), or with all of them with
  /// [allTags]; empty for all songs. Replaced, never changed in place: the
  /// song providers compare it by identity.
  final Set<String> tags;

  /// Only songs that have every one of [tags] instead of any (#1555).
  final bool allTags;

  /// Only songs without a tag (#1555); [tags] is empty then.
  final bool untagged;

  /// Only songs the band never played, or has not played for a while
  /// (ADR-0046); null for all songs.
  final PlayedFilter? played;

  /// Only songs of this language (ADR-0053), [noSongLanguage] for songs
  /// without one; null for all songs.
  final String? language;

  /// Whether a filter is chosen that narrows the songs on the device,
  /// after the database's filter by any of the tags.
  bool get narrows =>
      played != null ||
      language != null ||
      untagged ||
      (allTags && tags.length > 1);

  /// The filter with these [tags]; ticking a tag ends [untagged].
  SongListFilter withTags(Set<String> tags) => SongListFilter(
    tags: tags,
    allTags: allTags,
    played: played,
    language: language,
  );

  /// The filter with any or all of the chosen tags.
  SongListFilter withAllTags(bool allTags) => SongListFilter(
    tags: tags,
    allTags: allTags,
    untagged: untagged,
    played: played,
    language: language,
  );

  /// The filter for songs without a tag, or for all songs again.
  SongListFilter withUntagged(bool untagged) => SongListFilter(
    allTags: allTags,
    untagged: untagged,
    played: played,
    language: language,
  );

  SongListFilter withPlayed(PlayedFilter? played) => SongListFilter(
    tags: tags,
    allTags: allTags,
    untagged: untagged,
    played: played,
    language: language,
  );

  SongListFilter withLanguage(String? language) => SongListFilter(
    tags: tags,
    allTags: allTags,
    untagged: untagged,
    played: played,
    language: language,
  );

  /// [songs] with the language and plays filters (see [filterSongList]).
  List<SongListEntry> apply(
    List<SongListEntry> songs, {
    Map<String, DateTime>? lastPlayed,
    int staleAfterMonths = 0,
    bool byLastPlayed = false,
    Map<String, BandArrangement>? byBandKey,
  }) => filterSongList(
    songs,
    allTags: allTags ? tags : const {},
    untagged: untagged,
    language: language,
    played: played,
    lastPlayed: lastPlayed,
    staleAfterMonths: staleAfterMonths,
    byLastPlayed: byLastPlayed,
    byBandKey: byBandKey,
  );
}

/// [songs] that have every one of [allTags] (matched without case, #1555)
/// or, with [untagged], no tag at all, of the [language] ([noSongLanguage]
/// for songs without one, null
/// for all) and the [played] filter by the band's plays [lastPlayed]
/// (songs not played for [staleAfterMonths] are stale), the most recently
/// played first with [byLastPlayed] (ADR-0046, ADR-0053), or by the key the
/// band plays them in with its arrangements [byBandKey] (#1965). Shared by the
/// song list and the song picker of a set (#884).
List<SongListEntry> filterSongList(
  List<SongListEntry> songs, {
  Set<String> allTags = const {},
  bool untagged = false,
  String? language,
  PlayedFilter? played,
  Map<String, DateTime>? lastPlayed,
  int staleAfterMonths = 0,
  bool byLastPlayed = false,
  Map<String, BandArrangement>? byBandKey,
  DateTime? now,
}) {
  var list = songs;
  if (untagged) {
    list = [
      for (final s in list)
        if (s.tagList.isEmpty) s,
    ];
  } else if (allTags.length > 1) {
    final wanted = {for (final t in allTags) t.toLowerCase()};
    list = [
      for (final s in list)
        if ({for (final t in s.tagList) t.toLowerCase()}.containsAll(wanted)) s,
    ];
  }
  if (language != null) {
    list = [
      for (final s in list)
        if ((s.language ?? noSongLanguage) == language) s,
    ];
  }
  if (played != null && lastPlayed != null) {
    final before = staleBefore(now ?? DateTime.now(), staleAfterMonths);
    list = [
      for (final s in list)
        if (switch (played) {
          PlayedFilter.never => !lastPlayed.containsKey(s.id),
          PlayedFilter.stale => lastPlayed[s.id]?.isBefore(before) ?? false,
        })
          s,
    ];
  }
  if (byLastPlayed && lastPlayed != null) {
    // Stable: songs played on the same day, and those never played,
    // keep the order by title.
    final order = {for (final (i, s) in list.indexed) s.id: i};
    list = [...list]
      ..sort((a, b) {
        final x = lastPlayed[a.id], y = lastPlayed[b.id];
        final c = x == null
            ? (y == null ? 0 : 1)
            : (y == null ? -1 : y.compareTo(x));
        return c != 0 ? c : order[a.id]!.compareTo(order[b.id]!);
      });
  }
  if (byBandKey != null) list = list.sortedByBandKey(byBandKey);
  return list;
}

/// Chips above the list: the order (a menu, see [SongSort]) and the
/// filters, among them the tags used in the library (`{tag}`, a menu with
/// several choices, #816) and, last, the band's plays (a menu). The song
/// list and the song picker of a set (#884).
class SongFilters extends ConsumerWidget {
  const SongFilters({
    super.key,
    required this.filter,
    required this.onChanged,
    required this.usedTags,
    this.attentionFilters = true,
    this.attention,
    required this.showPlayed,
    required this.showBandKey,
    required this.usedLanguages,
  });

  /// The chosen filters.
  final SongListFilter filter;
  final ValueChanged<SongListFilter> onChanged;

  /// The tags used in the library.
  final List<String> usedTags;

  /// Offer the filters of the overview's To do card (ADR-0045): not in
  /// the song picker, which is for choosing songs, not for fixing them.
  final bool attentionFilters;

  /// Offer the order and filters by the band's plays (ADR-0046).
  final bool showPlayed;

  /// Offer the order by the band's key besides the song's (#1965): only
  /// with a band that plays from the library.
  final bool showBandKey;

  /// The languages of the library's songs, [noSongLanguage] for songs
  /// without one (ADR-0053); the filter is offered when the library has
  /// more than one, *No language* only when songs have none (#843).
  final Set<String> usedLanguages;

  /// The filter chosen on the overview (ADR-0045), shown first and
  /// removable.
  final SongAttention? attention;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tags = filter.tags;
    final played = showPlayed ? filter.played : null;
    final language = filter.language;
    final languages = usedLanguages.difference(const {noSongLanguage});
    final withoutLanguage = usedLanguages.contains(noSongLanguage);
    void onTags(Set<String> tags) => onChanged(filter.withTags(tags));
    void onPlayed(PlayedFilter? played) => onChanged(filter.withPlayed(played));
    void onLanguage(String? language) =>
        onChanged(filter.withLanguage(language));
    final used = usedTags;
    final stored = ref.watch(songSortProvider);
    // Without a band its key is the song's.
    final sort = stored == SongSort.bandKey && !showBandKey
        ? SongSort.key
        : stored;
    final counts = attentionFilters
        ? ref.watch(songAttentionCountsProvider)
        : null;
    // A selected tag stays visible (and can be deselected) even when no
    // song uses it any more, e.g. after deleting its last song.
    final offered = [
      ...used,
      for (final t in tags)
        if (!used.contains(t)) t,
    ];
    final chosen = [
      for (final t in offered)
        if (tags.contains(t)) t,
    ];
    String languageLabel(String? l) => switch (l) {
      null => l10n.allLanguages,
      noSongLanguage => l10n.noLanguage,
      _ => songLanguageName(l10n, l),
    };
    Widget item(String? l) => MenuItemButton(
      key: ValueKey(
        'songs-language-${l == noSongLanguage ? 'none' : l ?? 'all'}',
      ),
      onPressed: () => onLanguage(l),
      leadingIcon: l == language
          ? const Icon(Icons.check, size: 18)
          : const SizedBox.square(dimension: 18),
      child: Text(languageLabel(l)),
    );
    final orders = [
      (SongSort.title, l10n.sortByTitle),
      (SongSort.artist, l10n.sortByArtist),
      (SongSort.key, l10n.sortByKey),
      if (showBandKey) (SongSort.bandKey, l10n.sortByBandKey),
      (SongSort.recent, l10n.sortByRecent),
      if (showPlayed) (SongSort.lastPlayed, l10n.sortByLastPlayed),
    ];
    // By title while no band's plays are at hand.
    final current =
        (orders.where((o) => o.$1 == sort).firstOrNull ?? orders.first).$2;
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          // The filters of the overview's To do card (ADR-0045), for
          // the kinds with songs the person may edit, and the one chosen.
          for (final kind in SongAttention.values)
            if (attentionFilters &&
                (kind == attention || (counts?[kind] ?? 0) > 0))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  key: ValueKey('songs-attention-${kind.name}'),
                  avatar: kind == attention
                      ? null
                      : songAttentionIcon(context, kind, size: 16),
                  label: Text(songAttentionLabel(l10n, kind)),
                  selected: kind == attention,
                  onSelected: (on) => ref
                      .read(songAttentionFilterProvider.notifier)
                      .select(on ? kind : null),
                ),
              ),
          if (attention == SongAttention.conversions)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                key: const Key('songs-convert-all'),
                avatar: const Icon(chordProConversionsIcon, size: 18),
                label: Text(l10n.convertAllSongs),
                onPressed: () => _convertAll(context, ref),
              ),
            ),
          if (attention == SongAttention.toReview)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                key: const Key('songs-approve-all'),
                avatar: const Icon(Icons.done_all, size: 18),
                label: Text(l10n.approveAllSongs),
                onPressed: () => _approveAll(context, ref),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: MenuAnchor(
              reservedPadding: menuReservedPadding(context),
              menuChildren: [
                for (final (value, label) in orders)
                  MenuItemButton(
                    key: ValueKey('songs-sort-${value.name}'),
                    onPressed: () =>
                        ref.read(songSortProvider.notifier).select(value),
                    leadingIcon: value == sort
                        ? const Icon(Icons.check, size: 18)
                        : const SizedBox.square(dimension: 18),
                    child: Text(label),
                  ),
              ],
              builder: (context, menu, _) => Tooltip(
                message: l10n.sortSongs,
                child: ActionChip(
                  key: const Key('songs-sort'),
                  avatar: const Icon(Icons.sort, size: 18),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(current),
                      const Icon(Icons.arrow_drop_down, size: 18),
                    ],
                  ),
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                ),
              ),
            ),
          ),
          if (languages.length > 1 || language != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: MenuAnchor(
                reservedPadding: menuReservedPadding(context),
                menuChildren: [
                  item(null),
                  // Offered like the languages: only when songs have none,
                  // or while it is selected (#843).
                  if (withoutLanguage || language == noSongLanguage)
                    item(noSongLanguage),
                  const Divider(height: 1),
                  for (final l in orderedSongLanguages({
                    ...languages,
                    ?language,
                  }))
                    item(l),
                ],
                builder: (context, menu, _) => Tooltip(
                  message: l10n.filterByLanguage,
                  child: FilterChip(
                    key: const Key('songs-language'),
                    avatar: language == null
                        ? const Icon(Icons.translate, size: 16)
                        : null,
                    selected: language != null,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(languageLabel(language)),
                        const Icon(Icons.arrow_drop_down, size: 18),
                      ],
                    ),
                    onSelected: (_) => menu.isOpen ? menu.close() : menu.open(),
                  ),
                ),
              ),
            ),
          if (offered.isNotEmpty || filter.untagged)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: MenuAnchor(
                reservedPadding: menuReservedPadding(context),
                menuChildren: [
                  MenuItemButton(
                    key: const Key('songs-tags-all'),
                    onPressed: () => onChanged(
                      filter.withUntagged(false).withAllTags(false),
                    ),
                    leadingIcon: tags.isEmpty && !filter.untagged
                        ? const Icon(Icons.check, size: 18)
                        : const SizedBox.square(dimension: 18),
                    child: Text(l10n.allTags),
                  ),
                  // Songs no tag was given to yet (#1555).
                  MenuItemButton(
                    key: const Key('songs-tags-none'),
                    onPressed: () => onChanged(filter.withUntagged(true)),
                    leadingIcon: filter.untagged
                        ? const Icon(Icons.check, size: 18)
                        : const SizedBox.square(dimension: 18),
                    child: Text(l10n.tagsNone),
                  ),
                  const Divider(height: 1),
                  // Several tags can be ticked: the menu stays open.
                  for (final t in offered)
                    CheckboxMenuButton(
                      key: ValueKey('songs-tag-$t'),
                      value: tags.contains(t),
                      closeOnActivate: false,
                      onChanged: (on) => onTags({
                        for (final s in tags)
                          if (s != t) s,
                        if (on ?? false) t,
                      }),
                      child: Text(t),
                    ),
                  // Any of the chosen tags, or all of them (#1555).
                  if (offered.length > 1) ...[
                    const Divider(height: 1),
                    CheckboxMenuButton(
                      key: const Key('songs-tags-match-all'),
                      value: filter.allTags,
                      closeOnActivate: false,
                      onChanged: (on) =>
                          onChanged(filter.withAllTags(on ?? false)),
                      child: Text(l10n.tagsMatchAll),
                    ),
                  ],
                ],
                builder: (context, menu, _) => Tooltip(
                  message: l10n.filterByTags,
                  child: FilterChip(
                    key: const Key('songs-tags'),
                    avatar: chosen.isEmpty && !filter.untagged
                        ? const Icon(Icons.sell_outlined, size: 16)
                        : null,
                    selected: chosen.isNotEmpty || filter.untagged,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(switch (chosen) {
                          [] when filter.untagged => l10n.tagsNone,
                          [] => l10n.tagsFilter,
                          [final t] => t,
                          [final t, ...] => l10n.tagsFilterMore(
                            t,
                            chosen.length - 1,
                          ),
                        }),
                        const Icon(Icons.arrow_drop_down, size: 18),
                      ],
                    ),
                    onSelected: (_) => menu.isOpen ? menu.close() : menu.open(),
                  ),
                ),
              ),
            ),
          if (showPlayed)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: MenuAnchor(
                reservedPadding: menuReservedPadding(context),
                menuChildren: [
                  for (final (filter, label) in [
                    (null, l10n.playedAll),
                    (PlayedFilter.never, l10n.repertoireNeverPlayed),
                    (PlayedFilter.stale, l10n.repertoireStale),
                  ]) ...[
                    MenuItemButton(
                      key: ValueKey('songs-played-${filter?.name ?? 'all'}'),
                      onPressed: () => onPlayed(filter),
                      leadingIcon: filter == played
                          ? const Icon(Icons.check, size: 18)
                          : const SizedBox.square(dimension: 18),
                      child: Text(label),
                    ),
                    if (filter == null) const Divider(height: 1),
                  ],
                ],
                builder: (context, menu, _) => Tooltip(
                  message: l10n.filterByPlayed,
                  child: FilterChip(
                    key: const Key('songs-played'),
                    avatar: played == null
                        ? const Icon(Icons.history, size: 16)
                        : null,
                    selected: played != null,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(switch (played) {
                          null => l10n.playedFilter,
                          PlayedFilter.never => l10n.repertoireNeverPlayed,
                          PlayedFilter.stale => l10n.repertoireStale,
                        }),
                        const Icon(Icons.arrow_drop_down, size: 18),
                      ],
                    ),
                    onSelected: (_) => menu.isOpen ? menu.close() : menu.open(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Converts every song of the library the person may edit that has
/// possible conversions (#798), after asking: the songs are shared.
Future<void> _convertAll(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  // All songs of the library, also while a search narrows the list.
  final songs = await ref.read(songRepositoryProvider).watchSongList().first;
  if (!context.mounted) return;
  final library = ref.read(currentLibraryProvider);
  final conflicts = ref.read(conflictSongIdsProvider);
  final ids = [
    for (final s in songs)
      if (needsAttention(
        SongAttention.conversions,
        s,
        library: library,
        conflicts: conflicts,
      ))
        s.id,
  ];
  if (ids.isEmpty) return;
  final messenger = ScaffoldMessenger.of(context);
  if (!await confirm(
    context,
    title: l10n.convertAllSongsTitle,
    message: l10n.convertAllSongsMessage(ids.length),
    action: l10n.convert,
    destructive: false,
  )) {
    return;
  }
  final count = await ref.read(importExportProvider).convertAll(ids);
  showMessageOn(messenger, l10n.songsConverted(count));
}

/// Approves every song of the library the person may approve that waits
/// for a check (ADR-0060), after asking, with Undo.
Future<void> _approveAll(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final songs = await ref.read(songRepositoryProvider).watchSongList().first;
  if (!context.mounted) return;
  final library = ref.read(currentLibraryProvider);
  final ids = [
    for (final s in songs)
      if (needsAttention(
        SongAttention.toReview,
        s,
        library: library,
        conflicts: const {},
      ))
        s.id,
  ];
  if (ids.isEmpty) return;
  final messenger = ScaffoldMessenger.of(context);
  if (!await confirm(
    context,
    title: l10n.approveAllSongsTitle,
    message: l10n.approveAllSongsMessage(ids.length),
    action: l10n.approveSong,
    destructive: false,
  )) {
    return;
  }
  final review = ref.read(songReviewRepositoryProvider);
  final before = await review.approveAll(ids);
  showUndo(
    messenger,
    l10n.songsApproved(before.length),
    undoLabel: l10n.undo,
    onUndo: () => review.restoreReview(before),
  );
}
