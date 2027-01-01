/// The line by line comparison of two texts of a song: of a sync conflict
/// (ADR-0004, #1895) and of an entry of the change history (ADR-0092).
library;

import 'package:material_ui/material_ui.dart';

import '../../data/text_diff.dart';
import '../../l10n/generated/app_localizations.dart';

/// Equal lines shown around a difference; longer runs are folded.
const _contextLines = 3;

/// The rows as shown: lines next to each other that differ are one
/// difference, long runs of equal lines are folded,
/// except those in [unfolded] (by their first row).
List<ComparisonItem> comparisonItems(List<LineDiff> rows, Set<int> unfolded) {
  final items = <ComparisonItem>[];
  var i = 0;
  while (i < rows.length) {
    final same = rows[i].kind == LineDiffKind.same;
    var end = i;
    while (end < rows.length && (rows[end].kind == LineDiffKind.same) == same) {
      end++;
    }
    if (!same) {
      items.add(Difference(rows.sublist(i, end)));
    } else {
      final before = i == 0 ? 0 : _contextLines;
      final after = end == rows.length ? 0 : _contextLines;
      final hidden = end - i - before - after;
      // Folding one or two lines would save nothing; without a
      // difference the whole text stays readable.
      final fold = hidden > 2 && end - i < rows.length && !unfolded.contains(i);
      for (var k = i; k < end; k++) {
        if (fold && k == i + before) {
          items.add(FoldedLines(i, hidden));
          k = end - after - 1;
        } else {
          items.add(SameLine(rows[k]));
        }
      }
    }
    i = end;
  }
  return items;
}

/// What the list of the comparison shows.
sealed class ComparisonItem {
  const ComparisonItem();
}

class SameLine extends ComparisonItem {
  const SameLine(this.row);

  final LineDiff row;
}

class FoldedLines extends ComparisonItem {
  const FoldedLines(this.first, this.count);

  /// The first row of the run of equal lines, which names it.
  final int first;
  final int count;
}

class Difference extends ComparisonItem {
  const Difference(this.rows);

  final List<LineDiff> rows;
}

/// One of the two versions, with its name, icon and colours.
enum ComparisonSide {
  // A sync conflict (ADR-0004).
  mine,
  server,
  // An entry of the change history (ADR-0092).
  before,
  after;

  /// Whether it is the left text of a [LineDiff].
  bool get isLeft => this == mine || this == before;

  String label(AppLocalizations l10n) => switch (this) {
    mine => l10n.conflictMyVersion,
    server => l10n.conflictServerVersion,
    before => l10n.songChangeBefore,
    after => l10n.songChangeAfter,
  };

  IconData get icon => switch (this) {
    mine => Icons.devices,
    server => Icons.cloud_outlined,
    before => Icons.history,
    after => Icons.edit_note,
  };

  (Color, Color) colors(ColorScheme scheme) => switch (this) {
    mine || before => (scheme.primaryContainer, scheme.onPrimaryContainer),
    server || after => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
  };
}

const comparisonSignSize = 16.0;
const changedSign = Icons.edit_outlined;
const onlySign = Icons.add;

/// A difference in the narrow layout: the lines of one version above those
/// of the other, each under its name.
class StackedDifference extends StatelessWidget {
  const StackedDifference({
    super.key,
    required this.rows,
    this.left = ComparisonSide.mine,
    this.right = ComparisonSide.server,
  });

  final List<LineDiff> rows;
  final ComparisonSide left;
  final ComparisonSide right;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    Widget version(ComparisonSide side) {
      final (background, foreground) = side.colors(theme.colorScheme);
      final lines = [
        for (final row in rows)
          if ((side.isLeft ? row.left : row.right) case final spans?)
            ComparisonLine(spans: spans, kind: row.kind, side: side),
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
                  Icon(side.icon, size: comparisonSignSize, color: foreground),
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
        children: [version(left), const SizedBox(height: 2), version(right)],
      ),
    );
  }
}

/// A line of a version; null [spans] leave the place of a missing line
/// empty. A changed line has a pencil and its other words underlined and
/// bold, a line the other version lacks has a plus, so nothing depends on
/// the colour alone.
class ComparisonLine extends StatelessWidget {
  const ComparisonLine({
    super.key,
    required this.spans,
    required this.kind,
    this.side,
  });

  final List<DiffSpan>? spans;
  final LineDiffKind kind;
  final ComparisonSide? side;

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
                      changed ? changedSign : onlySign,
                      size: comparisonSignSize,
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
