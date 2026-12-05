import 'package:material_ui/material_ui.dart';

/// The action of a section in its header (docs/development/ui-design.md,
/// "Section headers"): a compact button with icon and label at the end of a
/// `SectionHeader`, e.g. *New band* above the bands. It keeps the action
/// apart from the entries of the list, which a row at the end of the list
/// does not (#1568).
class SectionAction extends StatelessWidget {
  const SectionAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tooltip,
    this.iconOnlyWhenNarrow = false,
  });

  /// Below this screen width a header with several actions shows icons only.
  static const narrowWidth = 600.0;

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// What the action does, when the label alone does not say it.
  final String? tooltip;

  /// Shows only the icon on a narrow screen, with [label] in the tooltip:
  /// for a header that holds more than one action.
  final bool iconOnlyWhenNarrow;

  @override
  Widget build(BuildContext context) {
    final tooltip = this.tooltip;
    final narrow =
        iconOnlyWhenNarrow && MediaQuery.sizeOf(context).width < narrowWidth;
    if (narrow) {
      return IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: tooltip == null ? label : '$label\n$tooltip',
        icon: Icon(icon),
        onPressed: onPressed,
      );
    }
    final button = TextButton.icon(
      style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
      icon: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onPressed,
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}
