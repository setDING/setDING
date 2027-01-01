import 'package:chordpro/chordpro.dart' hide Key;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../data/song_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../render/song_header.dart' show SongSequenceView;
import '../widgets/dialogs.dart';

/// Names the place of a note: "Chorus", "Chorus, pass 2", "Chorus (all)".
String partAnchorName(AppLocalizations l10n, PartAnchor anchor) {
  final name = SongSequenceView.partName(l10n, anchor.item);
  return switch (anchor.time) {
    null => l10n.partNoteAll(name),
    1 => name,
    final time => l10n.partNotePass(name, time),
  };
}

/// Writes, changes or deletes a personal note on a part of the song
/// [songId] (ADR-0091). [anchor] is the note's place, [here] the block it
/// was opened from: the place for "only here", null when the note is for
/// every part and no longer has one.
Future<void> editPartNote(
  BuildContext context,
  WidgetRef ref, {
  required String songId,
  required PartNotes? notes,
  required PartAnchor anchor,
  required PartAnchor? here,
}) async {
  final l10n = AppLocalizations.of(context);
  // Both stay usable when live mode is left meanwhile.
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(songRepositoryProvider);
  final before = notes?[anchor];
  final result = await showDialog<({PartAnchor anchor, String text})>(
    context: context,
    builder: (context) => _PartNoteDialog(
      notes: notes ?? const PartNotes(),
      anchor: anchor,
      here: here,
    ),
  );
  if (result == null || (before == null && result.text.isEmpty)) return;
  Future<void> save(PartNotes? Function(PartNotes notes) change) =>
      repo.updateOverlay(
        songId,
        (o) => o.copyWith(
          partNotes: Value(change(o.partNotes ?? const PartNotes())),
        ),
      );
  await save((n) => n.move(from: anchor, to: result.anchor, text: result.text));
  if (before == null || result.text.isNotEmpty) return;
  showUndo(
    messenger,
    l10n.partNoteDeleted,
    undoLabel: l10n.undo,
    onUndo: () => save((n) => n.put(anchor, before)),
  );
}

class _PartNoteDialog extends StatefulWidget {
  const _PartNoteDialog({
    required this.notes,
    required this.anchor,
    required this.here,
  });

  final PartNotes notes;
  final PartAnchor anchor;
  final PartAnchor? here;

  @override
  State<_PartNoteDialog> createState() => _PartNoteDialogState();
}

class _PartNoteDialogState extends State<_PartNoteDialog> {
  late final _before = widget.notes[widget.anchor];
  late final _text = TextEditingController(text: _before);
  late bool _every = widget.anchor.isEvery;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _close(String text) {
    final here = widget.here;
    final to = _every || here == null ? widget.anchor.every : here;
    final joined = widget.notes.joined(from: widget.anchor, to: to, text: text);
    if (joined.length > PartNotes.maxLength &&
        joined.length > text.trim().length) {
      setState(
        () =>
            _error = AppLocalizations.of(context)
                .partNoteTooLong(PartNotes.maxLength),
      );
      return;
    }
    Navigator.pop(context, (anchor: to, text: text.trim()));
  }

  /// Puts [word] where the cursor is, apart from the words around it.
  void _insert(String word) {
    final value = _text.value;
    final at = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    final before = at.textBefore(value.text);
    final after = at.textAfter(value.text);
    final space = RegExp(r'\s');
    String gap(String text, int at) =>
        text.isEmpty || space.hasMatch(text[at]) ? '' : ' ';
    final start = '$before${gap(before, before.length - 1)}$word';
    final text = '$start${gap(after, 0)}$after';
    if (text.length > PartNotes.maxLength) return;
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final place = widget.here ?? widget.anchor;
    final kind = SongSequenceView.partName(l10n, place.every.item);
    return AlertDialog(
      key: const Key('part-note-dialog'),
      scrollable: true,
      title: Text(
        l10n.partNoteTitle(
          widget.here == null ? kind : partAnchorName(l10n, place),
        ),
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('part-note-text'),
              controller: _text,
              autofocus: true,
              minLines: 2,
              maxLines: 5,
              maxLength: PartNotes.maxLength,
              onChanged: _error == null
                  ? null
                  : (_) => setState(() => _error = null),
              decoration: InputDecoration(
                hintText: l10n.partNoteHint,
                helperText: l10n.notesHint,
                errorText: _error,
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final word in [
                  l10n.partNoteBreak,
                  l10n.partNoteFill,
                  l10n.partNoteStop,
                  l10n.partNoteAccent,
                  l10n.partNoteSofter,
                  l10n.partNoteLouder,
                ])
                  ActionChip(
                    key: ValueKey('part-note-word-$word'),
                    label: Text(word),
                    onPressed: () => _insert(word),
                  ),
              ],
            ),
            if (widget.here != null)
              SwitchListTile(
                key: const Key('part-note-every'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.partNoteEvery),
                subtitle: Text(
                  _every ? l10n.partNoteEveryOn(kind) : l10n.partNoteEveryOff,
                ),
                value: _every,
                onChanged: (every) => setState(() {
                  _every = every;
                  _error = null;
                }),
              ),
          ],
        ),
      ),
      actions: [
        if (_before != null)
          TextButton(
            key: const Key('part-note-delete'),
            style: TextButton.styleFrom(foregroundColor: scheme.error),
            onPressed: () =>
                Navigator.pop(context, (anchor: widget.anchor, text: '')),
            child: Text(l10n.delete),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('part-note-save'),
          onPressed: () => _close(_text.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
