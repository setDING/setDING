import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'chordpro_editing_controller.dart';

/// The conversions the editor offers above the text (#1863), in the order
/// in which *Apply all* runs them: bar lines before comment headings, as a
/// comment above bar lines becomes the label of their grid, and labels
/// last, as the conversions before write some.
enum EditorImprovement {
  /// The SongSelect directives `{ccli}` and `{ccli_license}`, which the
  /// ChordPro specification does not define (#777).
  songSelectDirectives(Icons.rule),

  /// The CCLI footer of SongSelect, which would be shown as lyrics (#785).
  ccliFooter(Icons.copyright),

  /// CCLI bar lines that can become grid sections (#481).
  ccliGrids(Icons.grid_on),

  /// Bar lines and beat marks in chord brackets such as `[|]` between lyrics,
  /// which the specification writes as annotations `[*|]` (#2213).
  barMarks(Icons.emergency_outlined),

  /// Sections marked with comment headings such as `{comment: Verse 1}`
  /// (SongSelect), which can become section environments (#963).
  commentHeadings(Icons.view_agenda_outlined),

  /// Grid rows of more than four bars, which can be split at bar lines
  /// into rows of about equal length (#1426), as the song PDF prints them.
  longGridRows(Icons.view_week_outlined),

  /// Section labels in the short form `{start_of_verse: Verse 1}` instead
  /// of the attribute form the specification recommends (#672).
  legacyLabels(Icons.label_outline),

  /// German section labels such as `Vers 1` (#1413), since section names
  /// are English (ADR-0008).
  germanLabels(Icons.translate),

  /// Tags the song writes differently than the library, e.g. `rock` for
  /// `Rock` (#1551), so the library keeps one spelling per tag.
  tagSpelling(Icons.sell_outlined);

  const EditorImprovement(this.icon);

  final IconData icon;

  /// The explanation while the song of [controller] can be improved, null
  /// when there is nothing to do. [tags] are the tags of the library.
  String? message(
    AppLocalizations l10n,
    ChordProEditingController controller,
    List<String> tags,
  ) {
    String? counted(int count, String Function(int count) text) =>
        count == 0 ? null : text(count);
    switch (this) {
      case songSelectDirectives:
        return counted(
          controller.songSelectDirectives,
          l10n.songSelectDirectivesHint,
        );
      case ccliFooter:
        return controller.ccliFooters.isEmpty ? null : l10n.ccliFooterHint;
      case ccliGrids:
        return counted(controller.ccliGrids.length, l10n.ccliGridsHint);
      case barMarks:
        return counted(controller.barMarks.length, l10n.barMarksHint);
      case commentHeadings:
        return counted(
          controller.commentHeadings.length,
          l10n.commentHeadingsHint,
        );
      case longGridRows:
        return counted(controller.longGridRows.length, l10n.longGridRowsHint);
      case legacyLabels:
        return counted(controller.legacyLabels.length, l10n.legacyLabelsHint);
      case germanLabels:
        return counted(controller.germanLabels.length, l10n.germanLabelsHint);
      case tagSpelling:
        final spellings = differingTagSpellings(controller.text, tags);
        if (spellings.isEmpty) return null;
        return l10n.tagSpellingHint(
          [for (final s in spellings) s.known].join(', '),
        );
    }
  }

  String action(AppLocalizations l10n) => switch (this) {
    ccliFooter => l10n.remove,
    longGridRows => l10n.split,
    germanLabels => l10n.translate,
    tagSpelling => l10n.tagSpellingAdopt,
    _ => l10n.convert,
  };

  /// [text] with the improvement and the cursor [offset] in it: at the first
  /// changed place, or on its line where the change is not a single place.
  (String, int) apply(String text, int offset, List<String> tags) {
    (String, int) edited(SourceEdit? edit) =>
        edit == null ? (text, offset) : (edit.text, edit.base);
    (String, int) onLine(String changed) {
      if (changed == text) return (text, offset);
      final start = offset <= 0 ? 0 : text.lastIndexOf('\n', offset - 1) + 1;
      return (changed, start.clamp(0, changed.length));
    }

    (String, int) inPlace(String changed) =>
        (changed, offset.clamp(0, changed.length));

    return switch (this) {
      songSelectDirectives => onLine(normalizeSongSelectDirectives(text)),
      // Song number and copyright are kept as metadata.
      ccliFooter => inPlace(removeCcliFooters(text)),
      ccliGrids => edited(convertCcliGridsIn(text, 0, 0)),
      barMarks => edited(convertBarMarksIn(text, 0, 0)),
      commentHeadings => edited(convertCommentHeadingsIn(text, 0, 0)),
      longGridRows => edited(splitLongGridRowsIn(text, 0, 0)),
      legacyLabels => onLine(convertLegacySectionLabels(text)),
      germanLabels => edited(translateSectionLabelsIn(text, 0, 0)),
      // The lines keep their length but for the case of letters.
      tagSpelling => inPlace(adoptTagSpellings(text, tags)),
    };
  }
}

/// The one bar above the text with the [EditorImprovement]s of the song
/// (#1863). A single one is shown with its explanation; several are counted,
/// applied together, or unfolded to a list to pick from.
class EditorImprovementBar extends StatefulWidget {
  const EditorImprovementBar({
    super.key,
    required this.controller,
    required this.tags,
    required this.onApply,
  });

  final ChordProEditingController controller;

  /// The tags of the library.
  final List<String> tags;

  /// Applies the improvements, as one step to undo.
  final ValueChanged<List<EditorImprovement>> onApply;

  @override
  State<EditorImprovementBar> createState() => _EditorImprovementBarState();
}

class _EditorImprovementBarState extends State<EditorImprovementBar> {
  /// Hidden by the author until the editor is closed.
  final _hidden = <EditorImprovement>{};
  bool _expanded = false;

  /// Room for about three entries of the list; more scroll.
  static const _listHeight = 200.0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final scheme = Theme.of(context).colorScheme;
      final messages = {
        for (final improvement in EditorImprovement.values)
          if (!_hidden.contains(improvement))
            improvement: ?improvement.message(
              l10n,
              widget.controller,
              widget.tags,
            ),
      };
      if (messages.isEmpty) return const SizedBox.shrink();
      Widget row(EditorImprovement improvement) => _HintRow(
        key: ValueKey('improvement-${improvement.name}'),
        icon: improvement.icon,
        message: messages[improvement]!,
        action: improvement.action(l10n),
        onAction: () => widget.onApply([improvement]),
        onHide: () => setState(() => _hidden.add(improvement)),
      );
      return Material(
        color: scheme.tertiaryContainer,
        child: messages.length == 1
            ? row(messages.keys.single)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HintRow(
                    key: const ValueKey('improvements'),
                    icon: Icons.auto_fix_high,
                    message: l10n.editorImprovements(messages.length),
                    action: l10n.editorImprovementsApplyAll,
                    // Not those the author has hidden. A conversion can make
                    // way for another one, so all others run.
                    onAction: () => widget.onApply([
                      for (final improvement in EditorImprovement.values)
                        if (!_hidden.contains(improvement)) improvement,
                    ]),
                    onHide: () => setState(() => _hidden.addAll(messages.keys)),
                    expanded: _expanded,
                    onExpand: () => setState(() => _expanded = !_expanded),
                  ),
                  if (_expanded)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: _listHeight),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Texts of several lines would run into each
                            // other without the line.
                            for (final improvement in messages.keys) ...[
                              Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: scheme.onTertiaryContainer.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                              row(improvement),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      );
    },
  );
}

/// A hint with an action and a button to hide it.
class _HintRow extends StatelessWidget {
  const _HintRow({
    super.key,
    required this.icon,
    required this.message,
    required this.action,
    required this.onAction,
    required this.onHide,
    this.expanded = false,
    this.onExpand,
  });

  final IconData icon;
  final String message;
  final String action;
  final VoidCallback onAction;
  final VoidCallback onHide;

  /// Whether the list below is open; its button shows with [onExpand].
  final bool expanded;
  final VoidCallback? onExpand;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = Theme.of(context).colorScheme.onTertiaryContainer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(color: color)),
          ),
          TextButton(onPressed: onAction, child: Text(action)),
          if (onExpand != null)
            IconButton(
              tooltip: expanded
                  ? l10n.editorImprovementsHideList
                  : l10n.editorImprovementsShowList,
              icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
              color: color,
              onPressed: onExpand,
            ),
          IconButton(
            tooltip: l10n.hideHint,
            icon: const Icon(Icons.close),
            color: color,
            onPressed: onHide,
          ),
        ],
      ),
    );
  }
}
