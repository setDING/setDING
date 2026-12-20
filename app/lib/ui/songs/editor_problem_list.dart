import 'dart:async';

import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../widgets/side_panel.dart';
import 'chordpro_editing_controller.dart';
import 'chordpro_problems_badge.dart';
import 'editor_problems.dart';

/// The warning triangle of the editor with the number of problems in the
/// text (#1879); nothing without problems.
class EditorProblemsButton extends StatefulWidget {
  const EditorProblemsButton({
    super.key,
    required this.controller,
    required this.onPressed,
  });

  final ChordProEditingController controller;
  final VoidCallback onPressed;

  @override
  State<EditorProblemsButton> createState() => _EditorProblemsButtonState();
}

class _EditorProblemsButtonState extends State<EditorProblemsButton> {
  Timer? _timer;
  late int _count = widget.controller.problems.length;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onController);
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onController);
    super.dispose();
  }

  /// Follows the text after a pause, so the triangle does not flicker while
  /// a chord is typed.
  void _onController() {
    _timer?.cancel();
    _timer = null;
    if (widget.controller.problems.length == _count) return;
    _timer = Timer(
      EditorProblemLine.delay,
      () => setState(() => _count = widget.controller.problems.length),
    );
  }

  @override
  Widget build(BuildContext context) => _count == 0
      ? const SizedBox.shrink()
      : BadgedIconButton(
          icon: Icons.warning_amber_rounded,
          color: chordProProblemColor(context),
          tooltip: AppLocalizations.of(context).chordProProblemsShow(_count),
          count: _count,
          onPressed: widget.onPressed,
        );
}

/// The problems of the text in the editor with their explanation (#1879): a
/// tap goes to the place in the text.
class EditorProblemsPanel extends StatelessWidget {
  const EditorProblemsPanel({
    super.key,
    required this.controller,
    required this.describe,
    required this.onSelect,
    required this.onFix,
  });

  final ChordProEditingController controller;
  final DescribeProblem describe;
  final ValueChanged<ChordProProblem> onSelect;

  /// Corrects the problems with a clear correction.
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final problems = controller.problems;
        return SidePanel(
          icon: Icons.warning_amber_rounded,
          title: l10n.editorProblems,
          children: [
            Text(
              problems.isEmpty
                  ? l10n.editorProblemsNone
                  : l10n.editorProblemsHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            for (final (i, problem) in problems.indexed) ...[
              if (i > 0) const Divider(height: 1),
              ListTile(
                key: ValueKey('editor-problem-$i'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  describe(problem),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onSelect(problem),
              ),
            ],
            if (problems.any(canFixChordProProblem)) ...[
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                key: const ValueKey('editor-problems-fix'),
                icon: const Icon(Icons.auto_fix_high),
                label: Text(l10n.fixProblems),
                onPressed: onFix,
              ),
            ],
          ],
        );
      },
    );
  }
}
