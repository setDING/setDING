import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../data/song_providers.dart';
import '../../data/text_diff.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../sync/auth_providers.dart';
import '../../sync/sync_controller.dart';
import '../overview/recent_changes.dart' show personNamesProvider;
import '../widgets/breakpoint_builder.dart';
import '../widgets/centered_spinner.dart';
import '../widgets/dialogs.dart';
import 'conflict_banner.dart';

/// From this width on, the versions stand side by side; below, each
/// difference shows one version above the other.
const _sideBySideWidth = 700.0;

/// Equal lines shown around a difference; longer runs are folded.
const _contextLines = 3;

/// Both versions of a song with a sync conflict (ADR-0004, #1895): the
/// ChordPro text of this device and of the server, line by line, with the
/// differences marked by a sign, underlined words and a colour, and the
/// choices of the [ConflictBanner].
class ConflictScreen extends ConsumerStatefulWidget {
  const ConflictScreen({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<ConflictScreen> createState() => _ConflictScreenState();
}

class _ConflictScreenState extends ConsumerState<ConflictScreen> {
  /// The versions shown; kept after the decision, so they do not change
  /// while the screen closes.
  ({SongEntry song, SongConflict conflict})? _shown;
  bool _decided = false;

  List<LineDiff> _rows = const [];
  (String, String)? _compared;

  /// Folded runs of equal lines the user opened, by their first row.
  final _unfolded = <int>{};

  void _compare(String mine, String server) {
    if (_compared == (mine, server)) return;
    _compared = (mine, server);
    _rows = diffLines(mine, server);
    _unfolded.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final song = ref.watch(songProvider(widget.songId));
    final conflict = ref.watch(songConflictProvider(widget.songId));
    if (!_decided) {
      _shown = switch ((song.value, conflict.value)) {
        (final song?, final conflict?) => (song: song, conflict: conflict),
        _ => null,
      };
    }
    final shown = _shown;
    final appBar = AppBar(title: Text(l10n.conflictCompare));
    if (shown == null) {
      return Scaffold(
        appBar: appBar,
        body: song.hasValue && conflict.hasValue
            ? EmptyState(
                icon: Icons.check_circle_outline,
                message: l10n.conflictNone,
              )
            : const CenteredSpinner(),
      );
    }
    final Widget body;
    if (shown.conflict.deleted) {
      body = EmptyState(
        icon: Icons.sync_problem,
        message: l10n.conflictBannerDeleted,
      );
    } else {
      _compare(shown.song.chordproSource, shown.conflict.chordproSource);
      final changedBy = _changedBy(l10n, shown.conflict.updatedBy);
      body = BreakpointBuilder(
        select: (constraints) => constraints.maxWidth >= _sideBySideWidth,
        builder: (context, wide) =>
            _comparison(shown.song, changedBy: changedBy, wide: wide),
      );
    }
    return Scaffold(
      appBar: appBar,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: body),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ConflictActions(
                conflict: shown.conflict,
                enabled: !_decided,
                onDecided: () => setState(() => _decided = true),
                closesScreen: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _comparison(
    SongEntry song, {
    required String? changedBy,
    required bool wide,
  }) {
    final l10n = AppLocalizations.of(context);
    final mine = _VersionHeader(
      side: _Side.mine,
      detail: l10n.conflictChangedAt(
        DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
            .add_Hm()
            .format(song.updatedAt),
      ),
    );
    final server = _VersionHeader(side: _Side.server, detail: changedBy);
    final items = _items();
    final summary = _Summary(
      title: song.title.isEmpty ? l10n.untitled : song.title,
      differences: items.whereType<_Difference>().length,
    );
    Widget item(_Item item) => switch (item) {
      _Same(:final row) => _pair(row, wide: wide),
      _Fold(:final first, :final count) => Align(
        child: TextButton.icon(
          key: ValueKey('conflict-fold-$first'),
          onPressed: () => setState(() => _unfolded.add(first)),
          icon: const Icon(Icons.unfold_more),
          label: Text(l10n.conflictSameLines(count)),
        ),
      ),
      _Difference(:final rows) when wide => Column(
        children: [for (final row in rows) _pair(row, wide: true)],
      ),
      _Difference(:final rows) => _StackedDifference(rows: rows),
    };
    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: mine),
                Expanded(child: server),
              ],
            ),
          Expanded(
            child: ListView.builder(
              key: const Key('conflict-lines'),
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: items.length + 1,
              itemBuilder: (context, i) => i > 0
                  ? item(items[i - 1])
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!wide) ...[mine, server],
                        summary,
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Who changed the song on the server, if this device knows.
  String? _changedBy(AppLocalizations l10n, String? id) {
    if (id == null) return null;
    if (id == ref.watch(authProvider.select((u) => u?.id))) {
      return l10n.conflictChangedByYou;
    }
    final name = ref.watch(personNamesProvider.select((names) => names[id]));
    return name == null ? null : l10n.conflictChangedBy(name);
  }

  /// The rows as shown: lines next to each other that differ are one
  /// difference, long runs of equal lines are folded.
  List<_Item> _items() {
    final items = <_Item>[];
    var i = 0;
    while (i < _rows.length) {
      final same = _rows[i].kind == LineDiffKind.same;
      var end = i;
      while (end < _rows.length &&
          (_rows[end].kind == LineDiffKind.same) == same) {
        end++;
      }
      if (!same) {
        items.add(_Difference(_rows.sublist(i, end)));
      } else {
        final before = i == 0 ? 0 : _contextLines;
        final after = end == _rows.length ? 0 : _contextLines;
        final hidden = end - i - before - after;
        // Folding one or two lines would save nothing; without a
        // difference the whole text stays readable.
        final fold =
            hidden > 2 && end - i < _rows.length && !_unfolded.contains(i);
        for (var k = i; k < end; k++) {
          if (fold && k == i + before) {
            items.add(_Fold(i, hidden));
            k = end - after - 1;
          } else {
            items.add(_Same(_rows[k]));
          }
        }
      }
      i = end;
    }
    return items;
  }

  /// One row: both versions next to each other, or once for an equal line
  /// in the narrow layout.
  Widget _pair(LineDiff row, {required bool wide}) {
    if (!wide) return _Line(spans: row.left, kind: row.kind);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Line(spans: row.left, kind: row.kind, side: _Side.mine),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: _Line(spans: row.right, kind: row.kind, side: _Side.server),
          ),
        ],
      ),
    );
  }
}

/// What the list of the comparison shows.
sealed class _Item {
  const _Item();
}

class _Same extends _Item {
  const _Same(this.row);

  final LineDiff row;
}

class _Fold extends _Item {
  const _Fold(this.first, this.count);

  /// The first row of the run of equal lines, which names it.
  final int first;
  final int count;
}

class _Difference extends _Item {
  const _Difference(this.rows);

  final List<LineDiff> rows;
}

/// One of the two versions, with its name, icon and colours.
enum _Side {
  mine,
  server;

  String label(AppLocalizations l10n) => switch (this) {
    mine => l10n.conflictMyVersion,
    server => l10n.conflictServerVersion,
  };

  IconData get icon => switch (this) {
    mine => Icons.devices,
    server => Icons.cloud_outlined,
  };

  (Color, Color) colors(ColorScheme scheme) => switch (this) {
    mine => (scheme.primaryContainer, scheme.onPrimaryContainer),
    server => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
  };
}

/// The name of a version, and when or by whom it was changed.
class _VersionHeader extends StatelessWidget {
  const _VersionHeader({required this.side, this.detail});

  final _Side side;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = this.detail;
    final (background, foreground) = side.colors(theme.colorScheme);
    return Container(
      key: ValueKey('conflict-version-${side.name}'),
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(side.icon, color: foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    side.label(AppLocalizations.of(context)),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
                if (detail != null)
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: foreground,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The song, how many differences there are and what the signs mean.
class _Summary extends StatelessWidget {
  const _Summary({required this.title, required this.differences});

  final String title;
  final int differences;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget sign(IconData icon, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: _signSize, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(child: Text(label, style: theme.textTheme.bodySmall)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            differences == 0
                ? l10n.conflictSameText
                : l10n.conflictDifferences(differences),
          ),
          if (differences > 0) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                sign(_changedSign, l10n.conflictLineChanged),
                sign(_onlySign, l10n.conflictLineOnly),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

const _signSize = 16.0;
const _changedSign = Icons.edit_outlined;
const _onlySign = Icons.add;

/// A difference in the narrow layout: the lines of one version above those
/// of the other, each under its name.
class _StackedDifference extends StatelessWidget {
  const _StackedDifference({required this.rows});

  final List<LineDiff> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    Widget version(_Side side) {
      final (background, foreground) = side.colors(theme.colorScheme);
      final lines = [
        for (final row in rows)
          if ((side == _Side.mine ? row.left : row.right) case final spans?)
            _Line(spans: spans, kind: row.kind, side: side),
      ];
      return ColoredBox(
        color: background,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Row(
                children: [
                  Icon(side.icon, size: _signSize, color: foreground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      side.label(l10n),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (lines.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(40, 2, 16, 2),
                child: Text(
                  l10n.conflictLineMissing,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: foreground,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ...lines,
            const SizedBox(height: 4),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          version(_Side.mine),
          const SizedBox(height: 2),
          version(_Side.server),
        ],
      ),
    );
  }
}

/// A line of a version; null [spans] leave the place of a missing line
/// empty. A changed line has a pencil and its other words underlined and
/// bold, a line the other version lacks has a plus, so nothing depends on
/// the colour alone.
class _Line extends StatelessWidget {
  const _Line({required this.spans, required this.kind, this.side});

  final List<DiffSpan>? spans;
  final LineDiffKind kind;
  final _Side? side;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final spans = this.spans;
    if (spans == null) return ColoredBox(color: scheme.surfaceContainerHighest);
    final differs = kind != LineDiffKind.same;
    final changed = kind == LineDiffKind.changed;
    final (background, foreground) = differs && side != null
        ? side!.colors(scheme)
        : (null, scheme.onSurface);
    final line = Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: differs
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Icon(
                      changed ? _changedSign : _onlySign,
                      size: _signSize,
                      color: foreground,
                      semanticLabel: changed
                          ? l10n.conflictLineChanged
                          : l10n.conflictLineOnly,
                    ),
                  )
                : null,
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  for (final span in spans)
                    TextSpan(
                      text: span.text,
                      style: changed && span.differs
                          ? TextStyle(
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                              decorationThickness: 2,
                              backgroundColor: foreground.withValues(
                                alpha: 0.15,
                              ),
                            )
                          : null,
                    ),
                ],
              ),
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 14,
                height: 1.4,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
    return background == null
        ? line
        : ColoredBox(color: background, child: line);
  }
}
