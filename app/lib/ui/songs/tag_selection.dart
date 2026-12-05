import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/band_providers.dart';
import '../../data/song_list_entry.dart';
import '../../data/song_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';
import '../widgets/section_header.dart';
import '../widgets/tags_field.dart';
import 'song_attention.dart';

/// Asks which tags to add to and remove from the selected [songs] of the
/// song list and changes them (#1553). Only songs the person may edit are
/// changed, and none with an open sync conflict; the message says how many
/// changed and how many were left out. Returns whether anything was
/// confirmed.
Future<bool> tagSelectedSongs(
  BuildContext context,
  WidgetRef ref,
  List<SongListEntry> songs,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final library = ref.read(currentLibraryProvider);
  final conflicts = ref.read(conflictSongIdsProvider);
  final editable = [
    for (final s in songs)
      if (library.canEditSongBy(createdBy: s.createdBy, updatedBy: s.updatedBy))
        s,
  ];
  final free = [
    for (final s in editable)
      if (!conflicts.contains(s.id)) s.id,
  ];
  // One spelling per tag, as the library lists them.
  final used = <String, String>{};
  for (final s in editable) {
    for (final t in s.tagList) {
      used.putIfAbsent(t.toLowerCase(), () => t);
    }
  }
  final choice = await showDialog<({List<String> add, Set<String> remove})>(
    context: context,
    builder: (_) => _TagSelectionDialog(
      known: ref.read(tagsProvider).value ?? const [],
      used: used.values.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())),
    ),
  );
  if (choice == null) return false;
  final remove = {for (final t in choice.remove) t.toLowerCase()};
  final changed = await ref.read(songRepositoryProvider).changeTags(free, (
    source,
  ) {
    final kept = cp.mapSourceTags(
      source,
      (t) => remove.contains(t.toLowerCase()) ? null : t,
    );
    return cp.setSourceTags(kept, [...cp.sourceTags(kept), ...choice.add]);
  });
  final locked = songs.length - editable.length;
  final inConflict = editable.length - free.length;
  showMessageOn(
    messenger,
    [
      l10n.tagsChanged(changed),
      if (locked > 0) l10n.tagsNotEditable(locked),
      if (inConflict > 0) l10n.tagsSkipped(inConflict),
    ].join(' · '),
  );
  return true;
}

class _TagSelectionDialog extends StatefulWidget {
  const _TagSelectionDialog({required this.known, required this.used});

  /// The tags used in the library.
  final List<String> known;

  /// The tags of the selected songs.
  final List<String> used;

  @override
  State<_TagSelectionDialog> createState() => _TagSelectionDialogState();
}

class _TagSelectionDialogState extends State<_TagSelectionDialog> {
  final _input = TextEditingController();
  List<String> _add = const [];
  Set<String> _remove = const {};

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _apply() {
    // A tag typed but not added yet counts too.
    final add = addTag(_add, _input.text, widget.known);
    Navigator.pop(context, (add: add, remove: _remove));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.tagSelected),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                l10n.tagSelectedAdd,
                padding: SectionHeader.insetPadding,
              ),
              TagsField(
                key: const ValueKey('tag-selection-add'),
                tags: _add,
                known: widget.known,
                controller: _input,
                onChanged: (tags) => setState(() => _add = tags),
              ),
              if (widget.used.isNotEmpty) ...[
                SectionHeader(
                  l10n.tagSelectedRemove,
                  padding: SectionHeader.insetPadding,
                ),
                Text(
                  l10n.tagSelectedRemoveHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final t in widget.used)
                      FilterChip(
                        key: ValueKey('tag-selection-remove-$t'),
                        label: Text(t),
                        selected: _remove.contains(t),
                        onSelected: (on) => setState(
                          () => _remove = {
                            for (final r in _remove)
                              if (r != t) r,
                            if (on) t,
                          },
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _apply, child: Text(l10n.save)),
      ],
    );
  }
}
