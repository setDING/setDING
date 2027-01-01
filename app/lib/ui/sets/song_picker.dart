import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/arrangement_providers.dart';
import '../../data/band_providers.dart';
import '../../data/database.dart';
import '../../data/play_history_providers.dart';
import '../../data/set_providers.dart';
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../songs/song_language.dart';
import '../songs/song_list.dart';
import 'sets_screen.dart' show formatSetDate;
import '../widgets/dialogs.dart';

/// Lets the user select several songs. Returns their IDs in selection order;
/// a song chosen more than once is in it more than once (#1903).
/// With [bandId], each song says when that band last played it (ADR-0046).
Future<List<String>> pickSongs(BuildContext context, {String? bandId}) async =>
    await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _SongPicker(bandId: bandId),
      ),
    ) ??
    const [];

/// Lets the user select one song, e.g. for a preview; null when the picker
/// was closed without a choice.
Future<String?> pickSong(BuildContext context, {required String title}) async {
  final ids = await Navigator.push<List<String>>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _SongPicker(single: true, title: title),
    ),
  );
  return ids == null || ids.isEmpty ? null : ids.first;
}

/// The songs of the band's library, built like the song list (#884): the
/// same search, order, filters, sections and columns.
class _SongPicker extends ConsumerStatefulWidget {
  const _SongPicker({this.single = false, this.title, this.bandId});

  /// One song: a tap chooses it and closes the picker.
  final bool single;
  final String? title;

  /// The band of the set the songs are for, whose plays are shown.
  final String? bandId;

  @override
  ConsumerState<_SongPicker> createState() => _SongPickerState();
}

class _SongPickerState extends ConsumerState<_SongPicker> {
  final _selected = <String>[];
  final _search = TextEditingController();
  String _query = '';

  /// The chosen filters, as on the song list (#886).
  SongListFilter _filter = const SongListFilter();

  /// The songs last shown, kept while a changed search loads (as on the
  /// song list, #297).
  ({List<SongListEntry> songs, Map<String, SearchHit> hits, SongSort sort})?
  _shown;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final songs = ref.watch(
      bandSongsProvider((query: _query, tags: _filter.tags)),
    );
    final hits = ref.watch(bandSearchHitsProvider(_query));
    final sort = ref.watch(songSortProvider);
    if (songs.hasValue && !songs.isLoading && !hits.isLoading) {
      _shown = (
        songs: songs.requireValue,
        hits: hits.value ?? const {},
        sort: sort,
      );
    }
    final AsyncValue<
      ({List<SongListEntry> songs, Map<String, SearchHit> hits, SongSort sort})
    >
    results = switch (_shown) {
      _ when songs.hasError && !songs.isLoading => AsyncError(
        songs.error!,
        songs.stackTrace ?? StackTrace.empty,
      ),
      final shown? => AsyncData(shown),
      null => const AsyncLoading(),
    };
    final notation = ref.watch(settingsProvider.select((s) => s.notation));
    final currentBand = ref.watch(currentBandProvider);
    final reported =
        ref.watch(reportedSongIdsProvider(currentBand.libraryId)).value ??
        const <String>{};
    final band = ref.watch(arrangementBandProvider(currentBand.libraryId));
    // The next gig of each song, like in the song list (#1467).
    final gigs =
        ref.watch(upcomingGigsProvider(currentBand.libraryId)).value ??
        const {};
    final arrangements = band == null
        ? const <String, BandArrangement>{}
        : ref.watch(bandArrangementsProvider(band.id)).value ?? const {};
    final lastPlayed = widget.bandId == null
        ? null
        : ref.watch(lastPlayedProvider(widget.bandId!)).value ??
              const <String, DateTime>{};
    final byLastPlayed = sort == SongSort.lastPlayed && lastPlayed != null;
    final filter = lastPlayed == null ? _filter.withPlayed(null) : _filter;
    final usedLanguages =
        ref.watch(bandSongLanguagesProvider).value ?? const <String>{};
    final languages = usedLanguages.difference(const {noSongLanguage});
    final list = switch (results.value) {
      (:final songs, hits: _, :final sort) => filter.apply(
        songs,
        lastPlayed: lastPlayed,
        staleAfterMonths: currentBand.id == widget.bandId
            ? currentBand.staleAfterMonths
            : 0,
        byLastPlayed: byLastPlayed,
        byBandKey: sort == SongSort.bandKey ? arrangements : null,
      ),
      null => const <SongListEntry>[],
    };
    return SongSearchShortcuts(
      search: _search,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title ?? l10n.selectSongs),
          actions: [
            if (!widget.single) ...[
              Center(child: Text(l10n.selectedCount(_selected.length))),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton(
                  key: const Key('song-picker-add'),
                  onPressed: _selected.isEmpty
                      ? null
                      : () => Navigator.pop(context, _selected),
                  child: Text(l10n.add),
                ),
              ),
            ],
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SongSearchBar(
                controller: _search,
                onQuery: (query) => setState(() => _query = query),
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            SongCount(
              shown: results.hasValue ? list.length : null,
              total: ref.watch(bandSongCountProvider).value,
            ),
            SongFilters(
              filter: filter,
              onChanged: (filter) => setState(() => _filter = filter),
              usedTags: ref.watch(bandTagsProvider).value ?? const [],
              attentionFilters: false,
              showPlayed: lastPlayed != null,
              showBandKey: band != null,
              usedLanguages: usedLanguages,
            ),
            Expanded(
              child: AsyncBody(
                value: results,
                data: (results) {
                  final (songs: all, :hits, :sort) = results;
                  if (list.isEmpty) {
                    return EmptyState(
                      icon: Icons.library_music_outlined,
                      message: !filter.narrows || all.isEmpty
                          ? l10n.songsEmpty
                          : l10n.songsFilterEmpty,
                    );
                  }
                  final sections = [
                    for (final song in list)
                      songSection(
                        song,
                        byLastPlayed ? SongSort.lastPlayed : sort,
                        arrangement: arrangements[song.id],
                        notation: notation,
                        l10n: l10n,
                      ),
                  ];
                  Widget tile(int i) {
                    final song = list[i];
                    // Every place of the song in the selection: a song can be
                    // played twice in a set (#1903).
                    final places = [
                      for (var i = 0; i < _selected.length; i++)
                        if (_selected[i] == song.id) i + 1,
                    ];
                    final picked = places.isNotEmpty;
                    return SongTile(
                      song: song,
                      reported: reported.contains(song.id),
                      arrangement: arrangements[song.id],
                      bandName: band?.name ?? '',
                      showLanguage: languages.length > 1,
                      hit: hits[song.id],
                      nextGig: gigs[song.id],
                      playedNote: lastPlayed == null
                          ? null
                          : switch (lastPlayed[song.id]) {
                              final date? => l10n.songLastPlayed(
                                formatSetDate(context, date),
                              ),
                              null => l10n.songNeverPlayed,
                            },
                      // The place in the selection on the checkbox itself, so
                      // it belongs to its song also in two columns (#1464).
                      leading: widget.single
                          ? null
                          : Badge(
                              key: ValueKey('song-pick-order-${song.id}'),
                              isLabelVisible: picked,
                              // Not the error colour of a badge: nothing is
                              // wrong, it is the current choice.
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary,
                              textColor: Theme.of(context)
                                  .colorScheme
                                  .onPrimary,
                              label: Text(places.join(', ')),
                              // Several places grow from the start of the
                              // checkbox, not into the key next to it.
                              alignment: places.length > 1
                                  ? AlignmentDirectional.topStart
                                  : null,
                              offset: places.length > 1
                                  ? const Offset(0, 4)
                                  : const Offset(-4, 4),
                              child: Checkbox(
                                value: picked,
                                onChanged: (_) => _toggle(song.id),
                              ),
                            ),
                      // A chosen song can be added once more, e.g. as the
                      // last song of the set again (#1903).
                      trailing: widget.single || !picked
                          ? const SizedBox.shrink()
                          : IconButton(
                              key: ValueKey('song-pick-again-${song.id}'),
                              tooltip: l10n.pickSongAgain,
                              icon: const Icon(Icons.add),
                              onPressed: () =>
                                  setState(() => _selected.add(song.id)),
                            ),
                      onTap: widget.single
                          ? () => Navigator.pop(context, [song.id])
                          : () => _toggle(song.id),
                    );
                  }

                  return SongListView(
                    sections: sections,
                    tile: tile,
                    bottomPadding: 16,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Chooses a song, or takes back its last place in the selection.
  void _toggle(String id) => setState(() {
    final last = _selected.lastIndexOf(id);
    if (last >= 0) {
      _selected.removeAt(last);
    } else {
      _selected.add(id);
    }
  });
}
