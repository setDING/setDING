import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/song_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';
import 'song_attention.dart';

/// Opens the dialog that renames, merges and removes the tags of the
/// library (#1552): every tag with its number of songs. Renaming a tag to
/// one that exists merges the two. For those who may edit all songs of the
/// library; each song is changed like an edit in the editor (ADR-0003).
Future<void> manageTags(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _TagManagerDialog(),
);

class _TagManagerDialog extends ConsumerStatefulWidget {
  const _TagManagerDialog();

  @override
  ConsumerState<_TagManagerDialog> createState() => _TagManagerDialogState();
}

class _TagManagerDialogState extends ConsumerState<_TagManagerDialog> {
  /// What the last change did, shown below the list.
  String? _report;

  /// Replaces [tag] by [to] in every song that has it (removes it for
  /// null), except in songs with an open sync conflict: their text is
  /// being decided on.
  Future<void> _change(String tag, String? to) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(songRepositoryProvider);
    final conflicts = ref.read(conflictSongIdsProvider);
    final ids = await repo.songIdsWithTag(tag);
    final free = [
      for (final id in ids)
        if (!conflicts.contains(id)) id,
    ];
    final key = tag.toLowerCase();
    final changed = await repo.changeTags(
      free,
      (source) =>
          cp.mapSourceTags(source, (t) => t.toLowerCase() == key ? to : t),
    );
    if (!mounted) return;
    final skipped = ids.length - free.length;
    setState(
      () => _report = [
        l10n.tagsChanged(changed),
        if (skipped > 0) l10n.tagsSkipped(skipped),
      ].join(' · '),
    );
  }

  Future<void> _rename(String tag, int count, List<String> tags) async {
    final l10n = AppLocalizations.of(context);
    final typed = await askText(
      context,
      title: l10n.renameTag,
      initial: tag,
      label: l10n.metaTag,
    );
    // A brace or line break would end the directive.
    final to = typed?.replaceAll(RegExp(r'[{}\n]'), '').trim() ?? '';
    if (to.isEmpty || to == tag || !mounted) return;
    final other = tags
        .where((t) => t != tag && t.toLowerCase() == to.toLowerCase())
        .firstOrNull;
    final ok = other == null
        ? await confirm(
            context,
            title: l10n.renameTagTitle,
            message: l10n.renameTagMessage(tag, to, count),
            action: l10n.rename,
            destructive: false,
          )
        : await confirm(
            context,
            title: l10n.mergeTagsTitle,
            message: l10n.mergeTagsMessage(tag, other, count),
            action: l10n.mergeTags,
            destructive: false,
          );
    if (ok) await _change(tag, other ?? to);
  }

  Future<void> _remove(String tag, int count) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirm(
      context,
      title: l10n.removeTagTitle,
      message: l10n.removeTagMessage(tag, count),
      action: l10n.remove,
    );
    if (ok) await _change(tag, null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.manageTagsTitle),
      contentPadding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
      content: SizedBox(
        width: 420,
        child: AsyncBody(
          value: ref.watch(tagCountsProvider),
          data: (counts) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final MapEntry(key: tag, value: count)
                        in counts.entries)
                      ListTile(
                        key: ValueKey('manage-tag-$tag'),
                        leading: const Icon(Icons.sell_outlined),
                        title: Text(tag),
                        subtitle: Text(l10n.overviewSongCount(count)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              key: ValueKey('manage-tag-rename-$tag'),
                              tooltip: l10n.renameTag,
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () =>
                                  _rename(tag, count, counts.keys.toList()),
                            ),
                            IconButton(
                              key: ValueKey('manage-tag-remove-$tag'),
                              tooltip: l10n.removeTag,
                              icon: const Icon(Icons.delete_outline),
                              color: theme.colorScheme.error,
                              onPressed: () => _remove(tag, count),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (_report case final report?)
                Padding(
                  key: const ValueKey('manage-tags-report'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    report,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}
