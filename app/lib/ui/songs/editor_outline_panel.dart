import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../widgets/side_panel.dart';
import 'copy_chords_dialog.dart' show sourcePartTitle;

/// The sections of the song in the editor (#1867): a tap goes to one, the
/// handle moves it, the button duplicates it. The text behind the panel
/// changes at once.
class EditorOutlinePanel extends StatelessWidget {
  const EditorOutlinePanel({
    super.key,
    required this.controller,
    required this.onJump,
    required this.onEdit,
  });

  final TextEditingController controller;

  /// Goes to the offset in the text.
  final ValueChanged<int> onJump;
  final ValueChanged<SourceEdit> onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void edit(SourceEdit? edit) {
      if (edit != null) onEdit(edit);
    }

    return SidePanel(
      icon: Icons.toc,
      title: l10n.editorOutline,
      children: [
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final text = controller.text;
            final items = sourceOutline(text);
            if (items.isEmpty) return Text(l10n.editorOutlineEmpty);
            return ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: items.length,
              onReorderItem: (from, to) =>
                  edit(moveOutlineItem(text, from, to)),
              itemBuilder: (context, i) {
                final item = items[i];
                final part = item.part;
                return ListTile(
                  key: ValueKey('outline-$i'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    part == null
                        ? l10n.insertChorusRecall
                        : sourcePartTitle(l10n, part),
                  ),
                  subtitle: switch (part?.firstLine ?? item.label) {
                    null || '' => null,
                    final line => Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  },
                  onTap: () => onJump(item.jump),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: ValueKey('outline-duplicate-$i'),
                        tooltip: l10n.editorOutlineDuplicate,
                        icon: const Icon(Icons.content_copy, size: 20),
                        onPressed: () => edit(duplicateOutlineItem(text, i)),
                      ),
                      ReorderableDragStartListener(
                        index: i,
                        child: Tooltip(
                          message: l10n.editorOutlineMove,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(Icons.drag_handle),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
