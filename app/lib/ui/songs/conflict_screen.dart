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
import 'text_comparison.dart';

/// From this width on, the versions stand side by side; below, each
/// difference shows one version above the other.
const _sideBySideWidth = 700.0;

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
      side: ComparisonSide.mine,
      detail: l10n.conflictChangedAt(
        DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
            .add_Hm()
            .format(song.updatedAt),
      ),
    );
    final server = _VersionHeader(
      side: ComparisonSide.server,
      detail: changedBy,
    );
    final items = comparisonItems(_rows, _unfolded);
    final summary = _Summary(
      title: song.title.isEmpty ? l10n.untitled : song.title,
      differences: items.whereType<Difference>().length,
    );
    Widget item(ComparisonItem item) => switch (item) {
      SameLine(:final row) => _pair(row, wide: wide),
      FoldedLines(:final first, :final count) => Align(
        child: TextButton.icon(
          key: ValueKey('conflict-fold-$first'),
          onPressed: () => setState(() => _unfolded.add(first)),
          icon: const Icon(Icons.unfold_more),
          label: Text(l10n.conflictSameLines(count)),
        ),
      ),
      Difference(:final rows) when wide => Column(
        children: [for (final row in rows) _pair(row, wide: true)],
      ),
      Difference(:final rows) => StackedDifference(rows: rows),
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

  /// One row: both versions next to each other, or once for an equal line
  /// in the narrow layout.
  Widget _pair(LineDiff row, {required bool wide}) {
    if (!wide) return ComparisonLine(spans: row.left, kind: row.kind);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ComparisonLine(
              spans: row.left,
              kind: row.kind,
              side: ComparisonSide.mine,
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: ComparisonLine(
              spans: row.right,
              kind: row.kind,
              side: ComparisonSide.server,
            ),
          ),
        ],
      ),
    );
  }
}

/// The name of a version, and when or by whom it was changed.
class _VersionHeader extends StatelessWidget {
  const _VersionHeader({required this.side, this.detail});

  final ComparisonSide side;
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
        Icon(
          icon,
          size: comparisonSignSize,
          color: theme.colorScheme.onSurfaceVariant,
        ),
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
                sign(changedSign, l10n.conflictLineChanged),
                sign(onlySign, l10n.conflictLineOnly),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
