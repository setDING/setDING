import 'package:material_ui/material_ui.dart';

import '../../data/database.dart' show NoteSpace;
import '../../l10n/generated/app_localizations.dart';
import 'menu_padding.dart';

/// The name of [space] in the UI (ADR-0082).
String noteSpaceLabel(AppLocalizations l10n, NoteSpace space) =>
    switch (space) {
      NoteSpace.none => l10n.noteSpaceNone,
      NoteSpace.small => l10n.noteSpaceSmall,
      NoteSpace.large => l10n.noteSpaceLarge,
    };

/// Icon of the space for notes below the sequence in live mode.
const noteSpaceIcon = Icons.vertical_align_top;

/// Chooses the space for notes of a song in its personal adjustments
/// (ADR-0082): as in the settings, or one of the sizes.
class NoteSpacePicker extends StatelessWidget {
  const NoteSpacePicker({
    super.key,
    required this.space,
    required this.setting,
    required this.onChanged,
  });

  /// The choice of the song; null follows [setting].
  final NoteSpace? space;
  final NoteSpace setting;
  final ValueChanged<NoteSpace?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = noteSpaceLabel(l10n, space ?? setting);
    return MenuAnchor(
      reservedPadding: menuReservedPadding(context),
      builder: (context, controller, _) => ActionChip(
        key: const Key('note-space-button'),
        avatar: const Icon(noteSpaceIcon, size: 18),
        label: Text('${l10n.noteSpace}: $current'),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: [
        _item(
          'note-space-settings',
          l10n.noteSpaceAsInSettings(noteSpaceLabel(l10n, setting)),
          space == null,
          () => onChanged(null),
        ),
        for (final size in NoteSpace.values)
          _item(
            'note-space-${size.name}',
            noteSpaceLabel(l10n, size),
            space == size,
            () => onChanged(size),
          ),
      ],
    );
  }
}

/// The sizes of the space for notes as items of a menu, the [selected] one
/// checked; used in the Font menu of live mode.
List<Widget> noteSpaceMenuItems(
  AppLocalizations l10n,
  NoteSpace selected,
  ValueChanged<NoteSpace> onSelected,
) => [
  for (final size in NoteSpace.values)
    _item(
      'live-note-space-${size.name}',
      noteSpaceLabel(l10n, size),
      selected == size,
      () => onSelected(size),
    ),
];

Widget _item(String key, String label, bool selected, VoidCallback onPressed) =>
    MenuItemButton(
      key: Key(key),
      trailingIcon: selected ? const Icon(Icons.check) : null,
      onPressed: onPressed,
      child: Text(label),
    );
