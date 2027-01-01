import 'dart:async';

import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/song_providers.dart';
import '../../data/text_diff.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../../sync/auth_providers.dart';
import '../../sync/sync_backend.dart';
import '../account/sign_in_screen.dart' show backendErrorText;
import '../overview/recent_changes.dart' show orgPersonNamesProvider;
import '../routes.dart';
import '../sets/sets_screen.dart' show formatGigTime;
import '../widgets/centered_spinner.dart';
import '../widgets/day_grouped.dart';
import '../widgets/dialogs.dart';
import '../widgets/page_width.dart';
import 'text_comparison.dart';

/// The icon of the change history, in the menus and lists that open it.
const songChangesIcon = Icons.manage_history;

/// The change history (ADR-0092) of a library or of one song: who changed
/// what when, by day and newest first. A changed text opens to the lines
/// before and after. It comes from the server and is not kept on the
/// device.
class SongChangesScreen extends ConsumerWidget {
  const SongChangesScreen.library({
    super.key,
    required String this.organizationId,
  }) : songId = null;
  const SongChangesScreen.song({super.key, required String this.songId})
    : organizationId = null;

  /// The library; null for one song, which names its own.
  final String? organizationId;
  final String? songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final id = songId;
    final song = id == null ? null : ref.watch(songProvider(id)).value;
    final organizationId = this.organizationId ?? song?.libraryId;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          song == null
              ? l10n.songChanges
              : l10n.songChangesOf(
                  song.title.isEmpty ? l10n.untitled : song.title,
                ),
        ),
      ),
      body: organizationId == null
          ? const CenteredSpinner()
          : _Changes(organizationId: organizationId, songId: id),
    );
  }
}

class _Changes extends ConsumerStatefulWidget {
  const _Changes({required this.organizationId, this.songId});

  final String organizationId;
  final String? songId;

  @override
  ConsumerState<_Changes> createState() => _ChangesState();
}

class _ChangesState extends ConsumerState<_Changes> {
  final _changes = <_Change>[];
  int? _next;
  bool _loading = false;
  BackendErrorKind? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Loads the first page, or the one after those shown.
  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    BackendErrorKind? error;
    try {
      final page = await ref
          .read(syncBackendProvider)
          .fetchSongChanges(
            widget.organizationId,
            songId: widget.songId,
            before: _next,
          );
      _changes.addAll(page.changes.map(_Change.new));
      _next = page.next;
    } on BackendException catch (e) {
      error = e.kind;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = switch (_error) {
      null => null,
      BackendErrorKind.network => l10n.songChangesOffline,
      // Also a server from before the history.
      BackendErrorKind.notAllowed => l10n.songChangesUnavailable,
      final kind => backendErrorText(l10n, kind),
    };
    final retry = TextButton(
      key: const Key('song-changes-retry'),
      onPressed: _load,
      child: Text(l10n.songChangesRetry),
    );
    if (_changes.isEmpty) {
      if (_loading) return const CenteredSpinner();
      return EmptyState(
        icon: error == null ? songChangesIcon : Icons.cloud_off_outlined,
        message: error ?? l10n.songChangesEmpty,
        action: error == null ? null : retry,
      );
    }
    final names = ref.watch(orgPersonNamesProvider(widget.organizationId));
    return PageWidth(
      child: ListView.builder(
        key: const Key('song-changes-list'),
        padding: const EdgeInsets.only(bottom: 32),
        itemCount: _changes.length + 1,
        itemBuilder: (context, i) {
          if (i < _changes.length) {
            final change = _changes[i];
            return DayGrouped(
              day: change.entry.at,
              previous: i == 0 ? null : _changes[i - 1].entry.at,
              child: _ChangeTile(
                change,
                key: ValueKey('song-change-${change.entry.id}'),
                person: names[change.entry.userId] ?? l10n.songChangeUnknown,
                withSong: widget.songId == null,
              ),
            );
          }
          if (error == null && _next == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (_loading)
                  const CenteredSpinner()
                else if (error != null) ...[
                  Text(error, textAlign: TextAlign.center),
                  retry,
                ] else
                  OutlinedButton(
                    key: const Key('song-changes-more'),
                    onPressed: _load,
                    child: Text(l10n.songChangesMore),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// An entry with what is worked out from its texts, once it is shown.
class _Change {
  _Change(this.entry);

  final RemoteSongChange entry;

  late final List<LineDiff> rows = switch (entry.previous) {
    final before? => diffLines(before.chordpro, entry.chordpro),
    null => const [],
  };

  late final int changedLines = rows
      .where((r) => r.kind != LineDiffKind.same)
      .length;

  late final _before = entry.previous == null
      ? null
      : cp.parseChordPro(entry.previous!.chordpro);
  late final _after = entry.previous == null
      ? null
      : cp.parseChordPro(entry.chordpro);

  /// What changed in short, e.g. "Key A instead of G, 3 lines
  /// changed".
  String describe(AppLocalizations l10n, cp.ChordNotation notation) {
    final attachment = entry.attachment ?? '';
    return switch (entry.kind) {
      SongChangeKind.baseline => l10n.songChangeBaseline,
      SongChangeKind.created => l10n.changeSongAdded,
      SongChangeKind.attachmentAdded => l10n.songChangeAttachmentAdded(
        attachment,
      ),
      SongChangeKind.attachmentRemoved => l10n.songChangeAttachmentRemoved(
        attachment,
      ),
      SongChangeKind.text => _describeText(l10n, notation),
    };
  }

  String _describeText(AppLocalizations l10n, cp.ChordNotation notation) {
    final before = _before;
    final after = _after;
    if (before == null || after == null) return l10n.changeSongText;
    String key(String? name) => name == null || name.isEmpty
        ? '–'
        : cp.Key.tryParse(name)?.format(notation) ?? name;
    String value(Object? v) => v == null || v == '' ? '–' : '$v';
    final parts = [
      if (entry.previous!.title != entry.title)
        l10n.songChangeTitle(value(entry.previous!.title), value(entry.title)),
      if (before.keyName != after.keyName)
        l10n.songChangeKey(key(before.keyName), key(after.keyName)),
      if (before.tempo != after.tempo)
        l10n.songChangeTempo(value(before.tempo), value(after.tempo)),
      if (changedLines > 0) l10n.songChangeLines(changedLines),
    ];
    return parts.isEmpty ? l10n.changeSongText : parts.join(', ');
  }
}

class _ChangeTile extends ConsumerStatefulWidget {
  const _ChangeTile(
    this.change, {
    super.key,
    required this.person,
    required this.withSong,
  });

  final _Change change;
  final String person;

  /// Names the song and offers to open it: the history of a library.
  final bool withSong;

  @override
  ConsumerState<_ChangeTile> createState() => _ChangeTileState();
}

class _ChangeTileState extends ConsumerState<_ChangeTile> {
  /// Folded runs of equal lines the user opened, by their first row.
  final _unfolded = <int>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final change = widget.change;
    final entry = change.entry;
    final what = change.describe(
      l10n,
      ref.watch(settingsProvider.select((s) => s.notation)),
    );
    final time = formatGigTime(context, entry.at);
    final leading = Icon(switch (entry.kind) {
      SongChangeKind.baseline => Icons.history,
      SongChangeKind.created => Icons.library_add_outlined,
      SongChangeKind.text => Icons.edit_note,
      SongChangeKind.attachmentAdded => Icons.attach_file,
      SongChangeKind.attachmentRemoved => Icons.link_off,
    });
    void open() => context.push<void>(AppPaths.song(entry.songId));
    final Widget title;
    final Widget subtitle;
    if (widget.withSong) {
      // An entry of an attachment has no title of its own.
      final shown = entry.title.isNotEmpty
          ? entry.title
          : ref.watch(songProvider(entry.songId)).value?.title ?? '';
      title = Text(shown.isEmpty ? l10n.untitled : shown);
      subtitle = Text('$what\n${widget.person} · $time');
    } else {
      title = Text(what);
      subtitle = Text('${widget.person} · $time');
    }
    if (change.changedLines == 0) {
      return ListTile(
        leading: leading,
        title: title,
        subtitle: subtitle,
        onTap: widget.withSong ? open : null,
      );
    }
    return ExpansionTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      shape: const Border(),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      children: [
        SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in comparisonItems(change.rows, _unfolded))
                switch (item) {
                  SameLine(:final row) => ComparisonLine(
                    spans: row.left,
                    kind: row.kind,
                  ),
                  FoldedLines(:final first, :final count) => Align(
                    child: TextButton.icon(
                      key: ValueKey('song-change-fold-$first'),
                      onPressed: () => setState(() => _unfolded.add(first)),
                      icon: const Icon(Icons.unfold_more),
                      label: Text(l10n.conflictSameLines(count)),
                    ),
                  ),
                  Difference(:final rows) => StackedDifference(
                    rows: rows,
                    left: ComparisonSide.before,
                    right: ComparisonSide.after,
                  ),
                },
            ],
          ),
        ),
        if (widget.withSong)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton(
                key: ValueKey('song-change-open-${entry.id}'),
                onPressed: open,
                child: Text(l10n.songChangeOpenSong),
              ),
            ),
          ),
      ],
    );
  }
}
