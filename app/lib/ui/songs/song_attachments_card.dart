import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/attachment_lookup.dart';
import '../../data/attachment_storage.dart';
import '../../data/database.dart';
import '../../data/song_providers.dart';
import '../../data/song_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/dialogs.dart';
import '../widgets/scope_info.dart';
import 'my_pdfs_section.dart';
import 'refused_uploads.dart';
import 'storage_usage.dart';
import '../widgets/menu_action.dart';

/// The song's PDFs and images and the choice of the live view: in the
/// attachments panel ([inPanel]) or, for songs without ChordPro content, as
/// a card in the body.
class SongAttachmentsCard extends ConsumerWidget {
  const SongAttachmentsCard({
    super.key,
    required this.attachments,
    required this.overlay,
    required this.hasChordPro,
    required this.inPanel,
    required this.onAdd,
    required this.onLiveView,
    required this.onCropPdf,
    required this.onOpen,
    required this.onSave,
    required this.libraryId,
    this.canRename = true,
    this.canDelete = true,
    this.songId,
    this.personalUserId,
    this.onAddPersonal,
  });

  /// The song, for the deleted personal PDFs.
  final String? songId;

  /// The signed-in user when they may add personal PDFs (ADR-0083); null
  /// hides "My PDFs".
  final String? personalUserId;

  /// Picks a PDF that only the user sees (ADR-0083).
  final VoidCallback? onAddPersonal;

  final List<AttachmentEntry> attachments;

  /// The song's library, for the storage hint (ADR-0070).
  final String libraryId;
  final SongOverlay overlay;
  final bool hasChordPro;
  final bool inPanel;

  /// Null hides the "add" button (no permission, ADR-0005).
  final VoidCallback? onAdd;
  final bool canRename;
  final bool canDelete;
  final void Function(String? attachmentId) onLiveView;

  /// Whether live mode cuts off the white margin of the PDFs (#1578).
  final ValueChanged<bool> onCropPdf;

  /// Shows an attachment without changing the live view choice (#507).
  final void Function(AttachmentEntry attachment) onOpen;

  /// Saves an attachment as a file, for everyone who sees it (#1025).
  final void Function(AttachmentEntry attachment) onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(songRepositoryProvider);
    // The band's attachments and the user's own PDFs (ADR-0083): both
    // are choices of the live view.
    final band = [
      for (final a in attachments)
        if (a.ownerId == null) a,
    ];
    final mine = [
      for (final a in attachments)
        if (a.ownerId != null && isPdfFile(a.fileName)) a,
    ];
    final pdfs = [
      for (final a in attachments)
        if (isPdfFile(a.fileName)) a,
    ];
    final bandPdfs = [
      for (final a in band)
        if (isPdfFile(a.fileName)) a,
    ];
    final images = [
      for (final a in band)
        if (!isPdfFile(a.fileName)) a,
    ];
    final showMine =
        personalUserId != null && songId != null && onAddPersonal != null;
    final selected = livePdfFor(
      attachments,
      overlay.liveView,
      hasChordPro: hasChordPro,
    )?.id;

    final theme = Theme.of(context);
    final liveViewLabel = pdfs.length > 1 || (hasChordPro && pdfs.isNotEmpty)
        ? Row(
            children: [
              Flexible(child: Text(l10n.liveView)),
              const ScopeInfo(SettingScope.personal),
            ],
          )
        : null;
    final addButton = onAdd == null
        ? null
        : TextButton.icon(
            key: const Key('song-add-attachment'),
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(l10n.addAttachment),
          );
    // The maximum size and the free storage, before a file is picked
    // (ADR-0070).
    final limitHint = onAdd == null
        ? null
        : AttachmentLimitHint(libraryId: libraryId);
    Widget pdfTile(AttachmentEntry a) => RadioListTile<String?>(
      key: ValueKey('pdf-tile-${a.id}'),
      value: a.id,
      title: Text(a.name),
      subtitle: _subtitle(
        [
          if (a.pages != null) l10n.pagesCount(a.pages!),
          formatBytes(a.sizeBytes),
        ].join(' · '),
        a,
      ),
      secondary: _actions(context, repo, a),
    );
    final tiles = [
      if (hasChordPro && pdfs.isNotEmpty)
        RadioListTile<String?>(
          value: null,
          title: Text(l10n.liveViewChordPro),
          secondary: const Icon(Icons.text_snippet_outlined),
        ),
      for (final a in bandPdfs) pdfTile(a),
      for (final a in images)
        ListTile(
          leading: const Icon(Icons.image_outlined),
          title: Text(a.name),
          subtitle: Text(formatBytes(a.sizeBytes)),
          trailing: _actions(context, repo, a),
          onTap: () => onOpen(a),
        ),
      if (showMine)
        MyPdfsSection(
          songId: songId!,
          libraryId: libraryId,
          userId: personalUserId!,
          count: mine.length,
          tiles: [for (final a in mine) pdfTile(a)],
          onAdd: onAddPersonal!,
          inPanel: inPanel,
        ),
      // Live mode without the white margin of the PDFs (#1578).
      if (pdfs.isNotEmpty)
        SwitchListTile(
          key: const Key('pdf-crop-margin'),
          secondary: const Icon(Icons.crop),
          title: Row(
            children: [
              Flexible(child: Text(l10n.pdfCropMargin)),
              const ScopeInfo(SettingScope.personal),
            ],
          ),
          subtitle: Text(l10n.pdfCropMarginHint),
          value: overlay.cropPdf ?? true,
          onChanged: onCropPdf,
        ),
    ];

    final list = RadioGroup<String?>(
      groupValue: selected,
      onChanged: onLiveView,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: inPanel
            ? [
                ?addButton,
                if (limitHint != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 12),
                    child: limitHint,
                  ),
                if (band.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l10n.noAttachments,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                if (liveViewLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DefaultTextStyle.merge(
                      style: theme.textTheme.titleSmall,
                      child: liveViewLabel,
                    ),
                  ),
                ...tiles,
              ]
            : [
                ListTile(
                  title: Text(
                    l10n.attachments,
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: liveViewLabel,
                  trailing: addButton,
                ),
                if (limitHint != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: limitHint,
                    ),
                  ),
                ...tiles,
              ],
      ),
    );
    return inPanel ? list : Card.outlined(child: list);
  }

  /// The size of an attachment and, when the server refused it (#1225),
  /// that it is only on this device.
  Widget _subtitle(String info, AttachmentEntry a) => switch (a.uploadRefused) {
    null => Text(info),
    final reason => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [Text(info), RefusedUploadMarker(reason)],
    ),
  };

  /// The open button and the menu of an attachment.
  Widget _actions(
    BuildContext context,
    SongRepository repo,
    AttachmentEntry a,
  ) {
    final menu = _menu(context, repo, a);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: ValueKey('open-attachment-${a.id}'),
          tooltip: AppLocalizations.of(context).openAttachment,
          icon: const Icon(Icons.visibility_outlined),
          onPressed: () => onOpen(a),
        ),
        menu,
      ],
    );
  }

  Widget _menu(BuildContext context, SongRepository repo, AttachmentEntry a) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<String>(
      key: ValueKey('attachment-menu-${a.id}'),
      onSelected: (value) async {
        if (value == 'save') {
          onSave(a);
        } else if (value == 'retry') {
          await repo.retryUpload(a.id);
        } else if (value == 'rename') {
          final name = await askText(
            context,
            title: l10n.rename,
            initial: a.name,
            label: l10n.attachmentName,
          );
          if (name != null) await repo.renameAttachment(a.id, name);
        } else if (value == 'delete') {
          // No confirmation: the deletion can be undone (#267).
          final messenger = ScaffoldMessenger.of(context);
          final deleted = await repo.deleteAttachment(a);
          showUndo(
            messenger,
            l10n.attachmentDeleted(a.name),
            undoLabel: l10n.undo,
            onUndo: () => repo.restoreAttachment(deleted),
            onGone: () => repo.purgeFiles([a]),
          );
        }
      },
      itemBuilder: (_) => [
        // Refused by the server (#1225): sent again on request.
        if (a.uploadRefused != null)
          MenuAction(
            value: 'retry',
            icon: Icons.cloud_upload_outlined,
            label: l10n.retryUpload,
          ),
        if (canRename || a.ownerId != null)
          MenuAction(
            value: 'rename',
            icon: Icons.edit_outlined,
            label: l10n.rename,
          ),
        MenuAction(
          value: 'save',
          icon: Icons.download_outlined,
          label: l10n.save,
        ),
        // A refused attachment is only here: whoever added it may remove
        // it (#1225).
        if (canDelete || a.uploadRefused != null || a.ownerId != null) ...[
          const PopupMenuDivider(),
          MenuAction(
            value: 'delete',
            icon: Icons.delete_outline,
            label: l10n.delete,
            destructive: true,
          ),
        ],
      ],
    );
  }
}
