import 'package:chordpro/chordpro.dart' as cp;
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../widgets/key_picker.dart';

/// Asks by how much to transpose the text of the editor for good (#1869):
/// the whole song or, when there is one, the [selection]. [semitones] is the
/// suggestion. [stored] says that the song may have keys in sets already.
Future<({int semitones, bool selection})?> askTranspose(
  BuildContext context, {
  required cp.Key? songKey,
  required cp.ChordNotation notation,
  required bool selection,
  required int semitones,
  required bool stored,
}) => showDialog(
  context: context,
  builder: (_) => _TransposeDialog(
    songKey: songKey,
    notation: notation,
    selection: selection,
    semitones: semitones,
    stored: stored,
  ),
);

class _TransposeDialog extends StatefulWidget {
  const _TransposeDialog({
    required this.songKey,
    required this.notation,
    required this.selection,
    required this.semitones,
    required this.stored,
  });

  final cp.Key? songKey;
  final cp.ChordNotation notation;
  final bool selection;
  final int semitones;
  final bool stored;

  @override
  State<_TransposeDialog> createState() => _TransposeDialogState();
}

class _TransposeDialogState extends State<_TransposeDialog> {
  late int _semitones = widget.semitones;
  late bool _selection = widget.selection;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget step(IconData icon, String tooltip, int by) => IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      onPressed: _semitones + by < -5 || _semitones + by > 6
          ? null
          : () => setState(() => _semitones += by),
    );
    return AlertDialog(
      title: Text(l10n.transposeText),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.selection) ...[
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: Text(l10n.transposeSelection),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text(l10n.transposeSong),
                    ),
                  ],
                  selected: {_selection},
                  onSelectionChanged: (value) =>
                      setState(() => _selection = value.first),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  step(Icons.remove, l10n.transposeDown, -1),
                  const SizedBox(width: 8),
                  KeyPicker(
                    key: const ValueKey('transpose-key'),
                    baseKey: widget.songKey,
                    transpose: _semitones,
                    notation: widget.notation,
                    tooltip: l10n.transposeKey,
                    onChanged: (value) => setState(() => _semitones = value),
                  ),
                  const SizedBox(width: 8),
                  step(Icons.add, l10n.transposeUp, 1),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                [
                  l10n.transposeHint,
                  if (widget.stored && !_selection) l10n.transposeHintSets,
                ].join(' '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('transpose-ok'),
          onPressed: _semitones == 0
              ? null
              : () => Navigator.pop(context, (
                  semitones: _semitones,
                  selection: _selection,
                )),
          child: Text(l10n.transposeAction),
        ),
      ],
    );
  }
}
