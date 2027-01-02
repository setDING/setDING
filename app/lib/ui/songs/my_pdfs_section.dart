import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../sync/auth_providers.dart' show maxFileBytesProvider;
import '../../data/attachment_storage.dart';
import '../../data/database.dart';
import '../../data/org_storage_providers.dart';
import '../../data/trash_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';
import '../widgets/menu_action.dart';
import '../widgets/section_header.dart';
import '../theme.dart';
import 'storage_usage.dart';

/// The person's own PDFs of a song that only they see (ADR-0083), below
/// the band's attachments: a lock, the hint, the limits before a file is
/// picked, *Add my PDF*, the PDFs ([tiles], built by the attachments card
/// so they join the choice of the live view) and the deleted ones, which
/// their owner restores or deletes permanently here.
class MyPdfsSection extends ConsumerWidget {
  const MyPdfsSection({
    super.key,
    required this.songId,
    required this.libraryId,
    required this.userId,
    required this.count,
    required this.tiles,
    required this.onAdd,
    required this.inPanel,
  });

  final String songId;

  /// The song's organization, for the person's own storage.
  final String libraryId;
  final String userId;

  /// The person's PDFs of the song that are not deleted.
  final int count;
  final List<Widget> tiles;
  final VoidCallback onAdd;
  final bool inPanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final full = count >= maxPersonalPdfsPerSong;
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final deleted =
        ref
            .watch(trashedPersonalPdfsProvider((song: songId, user: userId)))
            .value ??
        const <AttachmentEntry>[];
    final padding = inPanel
        ? const EdgeInsetsDirectional.only(start: 12, end: 12)
        : const EdgeInsetsDirectional.symmetric(horizontal: 16);
    return Column(
      key: const Key('my-pdfs'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          l10n.myPdfs,
          icon: Icons.lock_outline,
          count: count == 0 ? null : count,
          padding: inPanel
              ? SectionHeader.insetPadding
              : SectionHeader.listPadding,
        ),
        Padding(
          padding: padding,
          child: Text(l10n.myPdfsHint, style: hintStyle),
        ),
        Padding(
          padding: padding,
          child: _MyLimitHint(libraryId: libraryId, full: full),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('song-add-my-pdf'),
            onPressed: full ? null : onAdd,
            icon: const Icon(Icons.add),
            label: Text(l10n.addMyPdf),
          ),
        ),
        ...tiles,
        for (final a in deleted) _DeletedTile(attachment: a),
      ],
    );
  }
}

/// The limits of the person's own PDFs: the size of one, the number per
/// song and, online, their own storage still free (ADR-0083).
class _MyLimitHint extends ConsumerWidget {
  const _MyLimitHint({required this.libraryId, required this.full});

  final String libraryId;
  final bool full;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final storage = ref.watch(personalStorageProvider(libraryId)).value;
    final parts = [
      l10n.myPdfLimit(
        formatLimit(ref.watch(maxFileBytesProvider)),
        maxPersonalPdfsPerSong,
      ),
      if (storage?.limitBytes case final limit?)
        l10n.myStorageFree(
          formatBytes(storage!.freeBytes!),
          formatLimit(limit),
        ),
    ];
    final warn = full || (storage?.nearlyFull ?? false);
    return Text(
      [
        parts.join(' · '),
        if (full) l10n.myPdfsFull(maxPersonalPdfsPerSong),
      ].join('\n'),
      key: const Key('my-pdf-limit-hint'),
      style: theme.textTheme.bodySmall?.copyWith(
        color: warn
            ? StatusColors.of(context).warning
            : theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// A deleted own PDF: restored, or deleted permanently so that it no
/// longer counts toward the storage (ADR-0070, ADR-0083).
class _DeletedTile extends ConsumerWidget {
  const _DeletedTile({required this.attachment});

  final AttachmentEntry attachment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final a = attachment;
    final muted = theme.colorScheme.onSurfaceVariant;
    return ListTile(
      key: ValueKey('my-pdf-deleted-${a.id}'),
      leading: Icon(Icons.delete_outline, color: muted),
      title: Text(a.name, style: TextStyle(color: muted)),
      subtitle: Text([formatBytes(a.sizeBytes), l10n.myPdfDeleted].join(' · ')),
      trailing: PopupMenuButton<String>(
        key: ValueKey('my-pdf-deleted-menu-${a.id}'),
        onSelected: (value) async {
          final repo = ref.read(trashRepositoryProvider);
          final messenger = ScaffoldMessenger.of(context);
          if (value == 'restore') {
            await repo.restoreAttachments([a.id]);
            showMessageOn(messenger, l10n.trashRestored(a.name));
            return;
          }
          final ok = await confirm(
            context,
            title: l10n.trashPurgeTitle,
            message: l10n.trashPurgeOne(a.name),
            action: l10n.trashPurge,
          );
          if (!ok) return;
          await repo.purgeAttachments([a.id]);
          showMessageOn(messenger, l10n.trashPurged(a.name));
        },
        itemBuilder: (_) => [
          MenuAction(
            value: 'restore',
            icon: Icons.restore,
            label: l10n.trashRestore,
          ),
          const PopupMenuDivider(),
          MenuAction(
            value: 'purge',
            icon: Icons.delete_forever_outlined,
            label: l10n.trashPurge,
            destructive: true,
          ),
        ],
      ),
    );
  }
}
