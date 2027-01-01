// The song list as the songs tab and the song picker of a set show it
// (#884, #886): the search field, the filters, the filtering, sections,
// columns and the song tile. Both screens use only these parts for their
// list, so a change here reaches both; song_list_parity_test.dart checks
// that they offer the same filters and show the same songs.

import 'dart:async';

import 'package:chordpro/chordpro.dart' as cp;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart' show BandArrangement;
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../data/text.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/app_shortcuts.dart';
import '../widgets/breakpoint_builder.dart';
import '../widgets/section_header.dart';
import '../widgets/select_all_on_focus.dart';

export 'song_list_filters.dart';
export 'song_tile.dart';

/// Delay before a changed search text is applied, so that typing does not
/// start a database query per keystroke.
const songSearchDelay = Duration(milliseconds: 250);

/// The songs of a list in their [sections] (see [songSection]), one
/// column, or two from [songListTwoColumnWidth] (#251): the song list and
/// the song picker of a set (#884). With two or more sections an index bar
/// at the side jumps to a section (#1901).
class SongListView extends StatefulWidget {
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
  State<SongListView> createState() => _SongListViewState();
}

class _SongListViewState extends State<SongListView> {
  final _scroll = ScrollController();

  /// The rows that are laid out now, so that a jump can find its row
  /// (the rows have different heights, so their offsets are not known).
  final _built = <int, BuildContext>{};

  /// Counts the jumps, so that a newer one stops an older one.
  var _jump = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Scrolls row [target] of [rowCount] to the top: from the row nearest
  /// to it that is laid out, by the average row height, until the row
  /// itself is laid out, then exactly.
  void _jumpTo(int target, int rowCount) {
    final jump = ++_jump;
    void step(int left) {
      if (jump != _jump || !mounted || !_scroll.hasClients) return;
      if (_built[target] case final row? when row.mounted) {
        unawaited(
          Scrollable.ensureVisible(
            row,
            alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
          ),
        );
        return;
      }
      if (left == 0) return;
      final position = _scroll.position;
      final average =
          (position.maxScrollExtent + position.viewportDimension) / rowCount;
      var offset = target * average;
      int? nearest;
      for (final MapEntry(key: row, value: context) in _built.entries) {
        if (!context.mounted) continue;
        if (nearest == null ||
            (row - target).abs() < (nearest - target).abs()) {
          nearest = row;
        }
      }
      if (nearest != null) {
        final render = _built[nearest]!.findRenderObject();
        if (render != null && render.attached) {
          final viewport = RenderAbstractViewport.of(render);
          offset =
              viewport.getOffsetToReveal(render, 0).offset +
              (target - nearest) * average;
        }
      }
      position.jumpTo(
        offset.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) => step(left - 1));
      WidgetsBinding.instance.scheduleFrame();
    }

    step(10);
  }

  @override
  Widget build(BuildContext context) => BreakpointBuilder(
    select: (constraints) =>
        constraints.maxWidth >= songListTwoColumnWidth ? 2 : 1,
    builder: (context, columns) {
      final rows = songListRows(widget.sections, columns);
      final list = ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: widget.bottomPadding),
        itemCount: rows.length,
        itemBuilder: (context, r) => _BuiltRow(
          row: r,
          built: _built,
          child: _row(rows[r], columns, first: r == 0),
        ),
      );
      final entries = [
        for (final (r, row) in rows.indexed)
          if (row.header case final header?) (label: header, row: r),
      ];
      if (entries.length < 2) return list;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: list),
          // Ends where the room for a floating button starts.
          Padding(
            padding: EdgeInsets.only(bottom: widget.bottomPadding),
            child: SongIndexBar(
              entries: entries,
              onSelect: (row) => _jumpTo(row, rows.length),
            ),
          ),
        ],
      );
    },
  );

  Widget _row(SongListRow row, int columns, {required bool first}) {
    if (row.header case final header?) {
      return SongSectionHeader(header, divider: !first);
    }
    if (columns == 1) return widget.tile(row.songs.single);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var c = 0; c < columns; c++)
          Expanded(
            child: c < row.songs.length
                ? widget.tile(row.songs[c])
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

/// A row of the song list that is in [built] while it is laid out.
class _BuiltRow extends StatefulWidget {
  const _BuiltRow({
    required this.row,
    required this.built,
    required this.child,
  });

  final int row;
  final Map<int, BuildContext> built;
  final Widget child;

  @override
  State<_BuiltRow> createState() => _BuiltRowState();
}

class _BuiltRowState extends State<_BuiltRow> {
  @override
  void initState() {
    super.initState();
    widget.built[widget.row] = context;
  }

  @override
  void didUpdateWidget(_BuiltRow old) {
    super.didUpdateWidget(old);
    if (old.row != widget.row) {
      if (identical(old.built[old.row], context)) old.built.remove(old.row);
      widget.built[widget.row] = context;
    }
  }

  @override
  void dispose() {
    if (identical(widget.built[widget.row], context)) {
      widget.built.remove(widget.row);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// An entry of the [SongIndexBar]: a section [label] and the [row] of the
/// song list where it starts.
typedef SongIndexEntry = ({String label, int row});

/// The entries of the index bar for the [sections] of a song list, at most
/// [max]: the sections themselves, or, when there are more (e.g. artists),
/// their first letters (see [songSection]), each at its first section.
List<SongIndexEntry> songIndexEntries(List<SongIndexEntry> sections, int max) {
  if (sections.length <= max) return sections;
  final initials = <SongIndexEntry>[];
  for (final section in sections) {
    final initial = _initial(section.label);
    if (initials.isEmpty || initials.last.label != initial) {
      initials.add((label: initial, row: section.row));
    }
  }
  return initials;
}

/// The index bar beside the song list (#1901), like the alphabet of a
/// contact list: a tap on an entry or a drag along the bar jumps to its
/// section, and a bubble shows the entry under the finger.
class SongIndexBar extends StatefulWidget {
  const SongIndexBar({
    super.key,
    required this.entries,
    required this.onSelect,
  });

  /// The sections of the list, in their order.
  final List<SongIndexEntry> entries;

  /// Called with the row of the chosen entry.
  final ValueChanged<int> onSelect;

  /// The width of the bar.
  static const width = 28.0;

  /// The least height of an entry with its label.
  static const entryHeight = 16.0;

  @override
  State<SongIndexBar> createState() => _SongIndexBarState();
}

class _SongIndexBarState extends State<SongIndexBar> {
  /// The entry under the finger, null while the bar is not touched.
  int? _active;

  /// Where the finger is, from the top of the bar.
  double _y = 0;

  void _touch(double y, double height, List<SongIndexEntry> entries) {
    final i = (y / height * entries.length).floor().clamp(
      0,
      entries.length - 1,
    );
    setState(() => _y = y.clamp(0, height));
    if (i == _active) return;
    setState(() => _active = i);
    widget.onSelect(entries[i].row);
  }

  void _release() => setState(() => _active = null);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final max = (height / SongIndexBar.entryHeight).floor();
        final entries = songIndexEntries(widget.entries, max);
        // Too many letters for the height: every n-th shows its label, the
        // others a dot, and all can still be reached by dragging.
        final every = max <= 0 ? entries.length : (entries.length / max).ceil();
        final active = _active == null || _active! >= entries.length
            ? null
            : _active;
        return SizedBox(
          key: const ValueKey('song-index-bar'),
          width: SongIndexBar.width,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Raw pointer events, so that the bubble shows at once on
              // a touch; the drag recognizer only keeps the drag from the
              // widgets around (e.g. a swipe between tabs).
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) =>
                    _touch(e.localPosition.dy, height, entries),
                onPointerMove: (e) =>
                    _touch(e.localPosition.dy, height, entries),
                onPointerUp: (_) => _release(),
                onPointerCancel: (_) => _release(),
                child: GestureDetector(
                  onVerticalDragUpdate: (_) {},
                  child: Column(
                    children: [
                      for (final (i, entry) in entries.indexed)
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: l10n.songIndexJump(entry.label),
                            excludeSemantics: true,
                            onTap: () => widget.onSelect(entry.row),
                            child: Center(
                              child: Text(
                                i % every == 0 ? entry.label : '•',
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: i == active
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                  fontWeight: i == active
                                      ? FontWeight.bold
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (active != null)
                Positioned(
                  right: SongIndexBar.width + 8,
                  top: (_y - 32).clamp(0, (height - 64).clamp(0, height)),
                  child: _IndexBubble(entries[active].label),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The bubble beside the index bar with the entry under the finger.
class _IndexBubble extends StatelessWidget {
  const _IndexBubble(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return IgnorePointer(
      child: Material(
        key: const ValueKey('song-index-bubble'),
        color: scheme.primaryContainer,
        elevation: 4,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(32)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The search field above a song list (#886): applies the text after
/// [songSearchDelay], has a button to clear it and a toggle to search only
/// the titles and subtitles (#1930, #2202). With [autoFocus] it takes the
/// focus whenever its screen is shown: when opened, and on a tab when the tab is chosen again.
class SongSearchBar extends ConsumerStatefulWidget {
  const SongSearchBar({
    super.key,
    required this.onQuery,
    this.controller,
    this.focusNode,
    this.autoFocus = true,
  });

  /// Called with the search text once typing pauses, at once when cleared.
  final ValueChanged<String> onQuery;

  /// The search text; clearing it clears the search, e.g. with Esc
  /// ([SongSearchShortcuts]).
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autoFocus;

  @override
  ConsumerState<SongSearchBar> createState() => _SongSearchBarState();
}

class _SongSearchBarState extends ConsumerState<SongSearchBar> {
  TextEditingController? _ownSearch;
  Timer? _debounce;

  /// The text at the last change; the controller also tells about changes of
  /// the selection only.
  late String _text;
  FocusNode? _ownFocus;

  /// Whether the screen was shown at the last change of the dependencies:
  /// a tab that is not chosen has its tickers off.
  var _shown = false;

  TextEditingController get _search =>
      widget.controller ?? (_ownSearch ??= TextEditingController());

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  /// A tap in the field selects the search text, so that typing replaces
  /// it (#1935).
  late final SelectAllOnFocus _selectAll;

  @override
  void initState() {
    super.initState();
    _text = _search.text;
    _search.addListener(_onSearch);
    _selectAll = SelectAllOnFocus(_focus, _search);
  }

  void _onSearch() {
    final text = _search.text;
    if (text == _text) return;
    setState(() => _text = text);
    _debounce?.cancel();
    if (text.isEmpty) {
      widget.onQuery('');
    } else {
      _debounce = Timer(songSearchDelay, () {
        if (mounted) widget.onQuery(text);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (widget.autoFocus && shown && !_shown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && TickerMode.valuesOf(context).enabled) {
          _focus.requestFocus();
        }
      });
    }
    _shown = shown;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _selectAll.dispose();
    _search.removeListener(_onSearch);
    _ownSearch?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titleOnly = ref.watch(songSearchTitleOnlyProvider);
    return SearchBar(
      // The full width, so that it starts where the filters and the list
      // start; the default caps it at 800 and centres it (#1468).
      constraints: const BoxConstraints(minHeight: 56),
      controller: _search,
      focusNode: _focus,
      hintText: titleOnly ? l10n.searchSongTitles : l10n.searchSongs,
      leading: const Icon(Icons.search),
      autoFocus: false,
      trailing: [
        if (_text.isNotEmpty)
          IconButton(
            tooltip: l10n.searchClear,
            icon: const Icon(Icons.clear),
            onPressed: _search.clear,
          ),
        IconButton(
          key: const Key('song-search-title-only'),
          tooltip: l10n.searchTitlesOnly,
          isSelected: titleOnly,
          // Tinted while on, so that it is seen at a glance that the
          // search leaves out artists and lyrics.
          style: titleOnly
              ? IconButton.styleFrom(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  foregroundColor: Theme.of(context)
                      .colorScheme
                      .onPrimaryContainer,
                )
              : null,
          icon: const Icon(Icons.title),
          onPressed: () =>
              ref.read(songSearchTitleOnlyProvider.notifier).toggle(),
        ),
      ],
    );
  }
}

/// The line between the search field and the filters (#2199): how many
/// songs the list shows, and of how many while a search or filter narrows
/// it. Always there, so that nothing moves when the list changes.
class SongCount extends StatelessWidget {
  const SongCount({super.key, required this.shown, required this.total});

  /// The songs the list shows, null while they load.
  final int? shown;

  /// The songs of the library, null while they load.
  final int? total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          switch ((shown, total)) {
            (final shown?, final total?) when shown < total => l10n.songsShown(
              shown,
              total,
            ),
            (final shown?, _?) => l10n.overviewSongCount(shown),
            // Keeps the height of the line.
            _ => ' ',
          },
          key: const Key('song-count'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// The keyboard shortcuts of a screen with a [SongSearchBar] (ADR-0049):
/// Esc clears the [search] like its X (#2200), wherever the focus is on the
/// screen. [onEscape] goes first, e.g. to close the selection (#739); with
/// nothing to clear, Esc goes back.
class SongSearchShortcuts extends StatelessWidget {
  const SongSearchShortcuts({
    super.key,
    required this.search,
    this.onEscape,
    this.bindings = const {},
    required this.child,
  });

  final TextEditingController search;
  final VoidCallback? onEscape;
  final Map<ShortcutActivator, VoidCallback?> bindings;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: search,
    builder: (context, child) => PageShortcuts(
      bindings: {
        ...bindings,
        escapeShortcut: onEscape ?? (search.text.isEmpty ? null : search.clear),
      },
      whileTyping: const {escapeShortcut},
      child: child!,
    ),
    // A focus scope of its own, so that the focus stays below the shortcuts
    // when a click beside the search field takes it from there. Otherwise
    // Esc would reach only the late key handlers, which all run: it would
    // clear the search and go back at once.
    child: FocusScope(child: child),
  );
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
/// key in [notation], with [SongSort.bandKey] the one the band plays it in by
/// its [arrangement]. Null when sorted by last edit (no sections).
String? songSection(
  SongListEntry song,
  SongSort sort, {
  BandArrangement? arrangement,
  required cp.ChordNotation notation,
  required AppLocalizations l10n,
}) => switch (sort) {
  SongSort.title => _initial(song.sortTitle ?? song.title),
  SongSort.artist => song.artist ?? l10n.noArtist,
  SongSort.key =>
    song.songKey == null
        ? l10n.noKey
        : cp.Key.tryParse(song.songKey!)?.format(notation) ?? l10n.noKey,
  SongSort.bandKey =>
    bandSongKey(song, arrangement)?.format(notation) ?? l10n.noKey,
  SongSort.recent || SongSort.lastPlayed => null,
};

String _initial(String title) {
  final folded = foldForSort(title.trim());
  final c = folded.isEmpty ? '' : folded[0].toUpperCase();
  return RegExp(r'^[A-Z]$').hasMatch(c) ? c : '#';
}

/// Header of a section in the song list.
class SongSectionHeader extends StatelessWidget {
  const SongSectionHeader(this.label, {super.key, this.divider = false});

  final String label;

  /// A full-width divider above the header, so a new letter (artist, key)
  /// stands out; every section but the first has one (#1917).
  final bool divider;

  @override
  Widget build(BuildContext context) => SectionHeader(
    label,
    key: const ValueKey('song-section-header'),
    divider: divider,
  );
}
