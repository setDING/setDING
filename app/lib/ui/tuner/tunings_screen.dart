import 'dart:async';

import 'package:chordpro/chordpro.dart' show ChordNotation;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../audio/tuner.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../widgets/dialogs.dart' show EmptyState, showUndo;
import '../widgets/menu_action.dart';
import '../widgets/page_width.dart';
import 'tuner_screen.dart' show tunerNoteName, tunerNoteStyle, tuningLabel;

const _uuid = Uuid();

/// The notes of [tuning] with their octaves, e.g. `G3 C4 E4 A4`.
String tuningNotesWithOctaves(Tuning tuning, ChordNotation notation) => [
  for (final n in tuning.strings) '${tunerNoteName(n, notation)}${n ~/ 12 - 1}',
].join(' ');

/// The user's own tunings of the tuner (ADR-0085, #1835): a personal
/// setting, synced across the user's devices.
class TuningsScreen extends ConsumerWidget {
  const TuningsScreen({super.key});

  Future<void> _save(WidgetRef ref, Tuning tuning) =>
      ref.read(settingsProvider.notifier).update((s) {
        final list = [...s.customTunings];
        final at = list.indexWhere((t) => t.id == tuning.id);
        if (at < 0) {
          list.add(tuning);
        } else {
          list[at] = tuning;
        }
        return s.copyWith(customTunings: List.unmodifiable(list));
      });

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Tuning? tuning,
  ) async {
    final result = await showDialog<Tuning>(
      context: context,
      builder: (_) => TuningDialog(tuning: tuning),
    );
    if (result != null) await _save(ref, result);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Tuning tuning,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(settingsProvider.notifier);
    final at = ref.read(settingsProvider).customTunings.indexOf(tuning);
    await notifier.update(
      (s) => s.copyWith(
        customTunings: List.unmodifiable(
          s.customTunings.where((t) => t.id != tuning.id),
        ),
      ),
    );
    showUndo(
      messenger,
      l10n.tunerTuningDeleted(tuning.name),
      undoLabel: l10n.undo,
      onUndo: () => notifier.update((s) {
        if (s.customTunings.any((t) => t.id == tuning.id)) return s;
        final list = [...s.customTunings]
          ..insert(at.clamp(0, s.customTunings.length), tuning);
        return s.copyWith(customTunings: List.unmodifiable(list));
      }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (tunings, notation) = ref.watch(
      settingsProvider.select((s) => (s.customTunings, s.notation)),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tunerTuningsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('tunings-new'),
        icon: const Icon(Icons.add),
        label: Text(l10n.tunerNewTuning),
        onPressed: () => _edit(context, ref, null),
      ),
      body: SafeArea(
        child: PageWidth(
          child: ListView(
            // Room for the button at the end of the list.
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  l10n.tunerTuningsHint,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (tunings.isEmpty)
                EmptyState(
                  key: const Key('tunings-empty'),
                  icon: Icons.tune_outlined,
                  message: l10n.tunerTuningsEmpty,
                ),
              for (final tuning in tunings)
                ListTile(
                  key: ValueKey('tuning-${tuning.id}'),
                  leading: const Icon(Icons.tune_outlined),
                  title: Text(tuning.name),
                  subtitle: Text(
                    tuningNotesWithOctaves(tuning, notation),
                    style: tunerNoteStyle,
                  ),
                  onTap: () => _edit(context, ref, tuning),
                  trailing: PopupMenuButton<void>(
                    key: ValueKey('tuning-menu-${tuning.id}'),
                    tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                    itemBuilder: (_) => [
                      MenuAction(
                        icon: Icons.edit_outlined,
                        label: l10n.edit,
                        onTap: () => _edit(context, ref, tuning),
                      ),
                      const PopupMenuDivider(),
                      MenuAction(
                        key: ValueKey('tuning-delete-${tuning.id}'),
                        icon: Icons.delete_outline,
                        label: l10n.delete,
                        destructive: true,
                        onTap: () => _delete(context, ref, tuning),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Creates a tuning ([tuning] null) or changes [tuning]; returns the tuning
/// to save, or null when cancelled.
class TuningDialog extends ConsumerStatefulWidget {
  const TuningDialog({super.key, this.tuning});

  final Tuning? tuning;

  @override
  ConsumerState<TuningDialog> createState() => _TuningDialogState();
}

class _TuningDialogState extends ConsumerState<TuningDialog> {
  late final _name = TextEditingController(text: widget.tuning?.name ?? '');
  late List<int> _strings = [...?widget.tuning?.strings];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid => _name.text.trim().isNotEmpty && _strings.isNotEmpty;

  void _add() => setState(
    () => _strings.add(
      _strings.isEmpty
          // E2, the low string of a guitar.
          ? 40
          // A fourth above the last string, as on a guitar or a bass.
          : (_strings.last + 5).clamp(Tuning.lowestNote, Tuning.highestNote),
    ),
  );

  void _save() {
    if (!_valid) return;
    final strings = List<int>.unmodifiable(_strings);
    final name = _name.text.trim();
    Navigator.pop(
      context,
      widget.tuning?.copyWith(name: name, strings: strings) ??
          Tuning(
            id: '${Tuning.customPrefix}${_uuid.v4()}',
            name: name,
            strings: strings,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notation = ref.watch(settingsProvider.select((s) => s.notation));
    return AlertDialog(
      title: Text(
        widget.tuning == null ? l10n.tunerNewTuning : l10n.tunerEditTuning,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('tuning-name'),
                controller: _name,
                autofocus: widget.tuning == null,
                maxLength: Tuning.maxNameLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.tunerTuningName),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _save(),
              ),
              if (widget.tuning == null) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: const Key('tuning-template'),
                  initialValue: '',
                  isExpanded: true,
                  menuMaxHeight: 640,
                  decoration: InputDecoration(
                    labelText: l10n.tunerTuningTemplate,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: '',
                      child: Text(l10n.tunerTuningEmpty),
                    ),
                    for (final t in Tuning.builtIn.skip(1))
                      DropdownMenuItem(
                        key: ValueKey('tuning-template-${t.id}'),
                        value: t.id,
                        child: Text(
                          tuningLabel(l10n, t),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(
                    () => _strings = [
                      ...?Tuning.find(id ?? '', const [])?.strings,
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              for (final (i, note) in _strings.indexed)
                _StringRow(
                  key: ValueKey('tuning-string-$i'),
                  index: i,
                  note: note,
                  notation: notation,
                  onChanged: (n) => setState(() => _strings[i] = n),
                  onRemove: () => setState(() => _strings.removeAt(i)),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('tuning-add'),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.tunerAddString),
                  onPressed: _strings.length >= Tuning.maxStrings ? null : _add,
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
          key: const Key('tuning-save'),
          onPressed: _valid ? _save : null,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// One string: its note and its octave.
class _StringRow extends StatelessWidget {
  const _StringRow({
    super.key,
    required this.index,
    required this.note,
    required this.notation,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final int note;
  final ChordNotation notation;
  final ValueChanged<int> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pitchClass = note % 12;
    final octave = note ~/ 12 - 1;
    return Row(
      children: [
        Expanded(child: Text(l10n.tunerString(index + 1))),
        DropdownButton<int>(
          key: ValueKey('tuning-note-$index'),
          value: pitchClass,
          hint: Text(l10n.tunerNote),
          items: [
            for (var p = 0; p < 12; p++)
              DropdownMenuItem(
                value: p,
                child: Text(tunerNoteName(p, notation), style: tunerNoteStyle),
              ),
          ],
          onChanged: (p) {
            if (p != null) onChanged((octave + 1) * 12 + p);
          },
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: l10n.tunerOctave,
          child: DropdownButton<int>(
            key: ValueKey('tuning-octave-$index'),
            value: octave,
            items: [
              for (var o = 0; o <= 8; o++)
                DropdownMenuItem(value: o, child: Text('$o')),
            ],
            onChanged: (o) {
              if (o != null) onChanged((o + 1) * 12 + pitchClass);
            },
          ),
        ),
        IconButton(
          key: ValueKey('tuning-remove-$index'),
          icon: const Icon(Icons.remove_circle_outline),
          tooltip: l10n.tunerRemoveString,
          onPressed: onRemove,
        ),
      ],
    );
  }
}
