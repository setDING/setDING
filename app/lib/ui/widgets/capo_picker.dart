import 'package:chordpro/chordpro.dart' show ChordFormatter;
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../render/song_header.dart';
import 'menu_padding.dart';

/// Menu to choose the personal capo of a song (layer 3, ADR-0006, ADR-0012):
/// as written in the song, no capo or a fret. Used in the personal panel of
/// the song screen and in the live control bar (#1399).
class CapoPicker extends StatelessWidget {
  const CapoPicker({
    super.key,
    required this.capoFret,
    required this.songCapo,
    required this.formatter,
    required this.hasKey,
    required this.onChanged,
    this.compact = false,
    this.controller,
  });

  /// The personal capo: null = as written in the song (`{capo}`), 0 =
  /// explicitly none.
  final int? capoFret;

  /// `{capo}` of the song (0 if none).
  final int songCapo;

  /// Formatter of the song as shown; the menu previews the header with it.
  final ChordFormatter formatter;
  final bool hasKey;

  /// Receives the new personal capo (see [capoFret]).
  final ValueChanged<int?> onChanged;

  /// An icon button with the fret as a badge, for the live control bar.
  final bool compact;

  /// Opens the menu from elsewhere (#2097).
  final MenuController? controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // A menu entry followed by the header it leads to, e.g.
    // "No capo – Key: D" (only with a key).
    String withHeader(String label, int? capo) => hasKey
        ? '$label – ${keyAndCapoText(l10n, formatter.withCapo(capo))}'
        : label;
    // The capo as in the header, e.g. "Capo: 2 (G)".
    final label = switch ((capoFret, capoText(l10n, formatter))) {
      (_, null) => l10n.noCapo,
      (null, final capo?) => l10n.capoAsInSongLabel(capo),
      (_, final capo?) => capo,
    };
    final fret = formatter.effectiveCapo;
    return MenuAnchor(
      controller: controller,
      reservedPadding: menuReservedPadding(context),
      builder: (context, controller, _) {
        void toggle() =>
            controller.isOpen ? controller.close() : controller.open();
        if (compact) {
          return IconButton(
            key: const Key('live-capo'),
            tooltip: label,
            isSelected: fret > 0,
            // In the primary colour: a capo is a choice, not a warning.
            icon: Badge(
              isLabelVisible: fret > 0,
              backgroundColor: Theme.of(context).colorScheme.primary,
              textColor: Theme.of(context).colorScheme.onPrimary,
              label: Text('$fret'),
              child: const Icon(Icons.straighten),
            ),
            onPressed: toggle,
          );
        }
        return ActionChip(
          avatar: const Icon(Icons.straighten, size: 18),
          label: Text(label),
          onPressed: toggle,
        );
      },
      menuChildren: [
        // null = as written in the song ({capo}), 0 = explicitly none.
        if (songCapo > 0)
          MenuItemButton(
            onPressed: () => onChanged(null),
            child: Text(withHeader(l10n.capoAsInSong(songCapo), null)),
          ),
        for (var fret = 0; fret <= 9; fret++)
          MenuItemButton(
            key: Key('capo-fret-$fret'),
            onPressed: () =>
                onChanged(fret == 0 && songCapo == 0 ? null : fret),
            child: Text(
              fret == 0
                  ? withHeader(l10n.noCapo, 0)
                  : hasKey
                  // What the header shows with this capo.
                  ? keyAndCapoText(l10n, formatter.withCapo(fret))
                  : l10n.capoValue(fret),
            ),
          ),
      ],
    );
  }
}
