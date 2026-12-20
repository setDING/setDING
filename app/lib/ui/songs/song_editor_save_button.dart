import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// The save button in the app bar (#748): with a label on wide screens, a
/// round icon button on narrow ones. Tonal while nothing changed, filled in
/// the primary colour as soon as there are unsaved changes. Listens to
/// [unsaved] itself, so a keystroke does not rebuild the whole editor.
class SongEditorSaveButton extends StatelessWidget {
  const SongEditorSaveButton({
    super.key,
    required this.unsaved,
    required this.saved,
    required this.wide,
    required this.onPressed,
  });

  final ValueNotifier<bool> unsaved;

  /// The song was saved since the editor opened: without further changes
  /// the button says so (#1860).
  final ValueNotifier<bool> saved;
  final bool wide;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([unsaved, saved]),
      builder: (context, _) {
        final dirty = unsaved.value;
        final done = saved.value && !dirty;
        const icon = Icon(Icons.check);
        if (!wide) {
          return dirty
              ? IconButton.filled(
                  key: const ValueKey('editor-save'),
                  tooltip: l10n.save,
                  icon: icon,
                  onPressed: onPressed,
                )
              : IconButton.filledTonal(
                  key: const ValueKey('editor-save'),
                  tooltip: l10n.save,
                  icon: icon,
                  onPressed: onPressed,
                );
        }
        final label = Text(done ? l10n.editorSaved : l10n.save);
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Tooltip(
            message: l10n.save,
            child: dirty
                ? FilledButton.icon(
                    key: const ValueKey('editor-save'),
                    onPressed: onPressed,
                    icon: icon,
                    label: label,
                  )
                : FilledButton.tonalIcon(
                    key: const ValueKey('editor-save'),
                    onPressed: onPressed,
                    icon: icon,
                    label: label,
                  ),
          ),
        );
      },
    );
  }
}
