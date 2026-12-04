// The song list as the songs tab and the song picker of a set show it
// (#884, #886): the search field, the filters, the filtering, sections,
// columns and the song tile. Both screens use only these parts for their
// list, so a change here reaches both; song_list_parity_test.dart checks
// that they offer the same filters and show the same songs.

import 'dart:async';

import 'package:chordpro/chordpro.dart' as cp;
import 'package:material_ui/material_ui.dart';

import '../../data/song_repository.dart';
import '../../data/text.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/breakpoint_builder.dart';
import '../widgets/section_header.dart';

export 'song_list_filters.dart';
export 'song_tile.dart';

/// Delay before a changed search text is applied, so that typing does not
/// start a database query per keystroke.
const songSearchDelay = Duration(milliseconds: 250);

/// The songs of a list in their [sections] (see [songSection]), one
/// column, or two from [songListTwoColumnWidth] (#251): the song list and
/// the song picker of a set (#884).
class SongListView extends StatelessWidget {
  const SongListView({
    super.key,
    required this.sections,
    required this.tile,
    this.bottomPadding = 88,
  });

  /// The section of each song, null for none.
  final List<String?> sections;

  /// The tile of the song at an index.
  final Widget Function(int song) tile;

  /// Room below the last song, e.g. for a floating action button.
  final double bottomPadding;

  @override
  Widget build(BuildContext context) => BreakpointBuilder(
    select: (constraints) =>
        constraints.maxWidth >= songListTwoColumnWidth ? 2 : 1,
    builder: (context, columns) {
      final rows = songListRows(sections, columns);
      return ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: bottomPadding),
        itemCount: rows.length,
        itemBuilder: (context, r) {
          final row = rows[r];
          if (row.header case final header?) return SongSectionHeader(header);
          if (columns == 1) return tile(row.songs.single);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var c = 0; c < columns; c++)
                Expanded(
                  child: c < row.songs.length
                      ? tile(row.songs[c])
                      : const SizedBox.shrink(),
                ),
            ],
          );
        },
      );
    },
  );
}

/// The search field above a song list (#886): applies the text after
/// [songSearchDelay] and has a button to clear it.
class SongSearchBar extends StatefulWidget {
  const SongSearchBar({super.key, required this.onQuery, this.focusNode});

  /// Called with the search text once typing pauses, at once when cleared.
  final ValueChanged<String> onQuery;
  final FocusNode? focusNode;

  @override
  State<SongSearchBar> createState() => _SongSearchBarState();
}

class _SongSearchBarState extends State<SongSearchBar> {
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SearchBar(
      // The full width, so that it starts where the filters and the list
      // start; the default caps it at 800 and centres it (#1468).
      constraints: const BoxConstraints(minHeight: 56),
      controller: _search,
      focusNode: widget.focusNode,
      hintText: l10n.searchSongs,
      leading: const Icon(Icons.search),
      autoFocus: false,
      trailing: [
        if (_search.text.isNotEmpty)
          IconButton(
            tooltip: l10n.searchClear,
            icon: const Icon(Icons.clear),
            onPressed: () {
              _debounce?.cancel();
              _search.clear();
              setState(() {});
              widget.onQuery('');
            },
          ),
      ],
      onChanged: (value) {
        setState(() {});
        _debounce?.cancel();
        _debounce = Timer(songSearchDelay, () {
          if (mounted) widget.onQuery(value);
        });
      },
    );
  }
}

/// From this width the song list has two columns (#251).
const songListTwoColumnWidth = 900.0;

/// A row of the song list: a section [header], or the indexes of up to
/// `columns` [songs].
typedef SongListRow = ({String? header, List<int> songs});

/// The rows of a song list whose songs belong to [sections] (see
/// [songSection]; null = no sections): a header row where a section starts,
/// then the songs of the section, [columns] per row. A section starts a new
/// row, so its header spans all columns.
List<SongListRow> songListRows(List<String?> sections, int columns) {
  final rows = <SongListRow>[];
  var current = <int>[];
  void flush() {
    if (current.isEmpty) return;
    rows.add((header: null, songs: current));
    current = <int>[];
  }

  for (final (i, section) in sections.indexed) {
    if (section != null && (i == 0 || sections[i - 1] != section)) {
      flush();
      rows.add((header: section, songs: const <int>[]));
    }
    current.add(i);
    if (current.length == columns) flush();
  }
  flush();
  return rows;
}

/// Section header of [song] in the list sorted by [sort]: the first letter
/// of the title (without accents; `#` for anything else), the artist, or the
/// key in [notation]. Null when sorted by last edit (no sections).
String? songSection(
  SongListEntry song,
  SongSort sort, {
  required cp.ChordNotation notation,
  required AppLocalizations l10n,
}) => switch (sort) {
  SongSort.title => _initial(song.sortTitle ?? song.title),
  SongSort.artist => song.artist ?? l10n.noArtist,
  SongSort.key =>
    song.songKey == null
        ? l10n.noKey
        : cp.Key.tryParse(song.songKey!)?.format(notation) ?? l10n.noKey,
  SongSort.recent || SongSort.lastPlayed => null,
};

String _initial(String title) {
  final folded = foldForSort(title.trim());
  final c = folded.isEmpty ? '' : folded[0].toUpperCase();
  return RegExp(r'^[A-Z]$').hasMatch(c) ? c : '#';
}

/// Header of a section in the song list.
class SongSectionHeader extends StatelessWidget {
  const SongSectionHeader(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) =>
      SectionHeader(label, key: const ValueKey('song-section-header'));
}
