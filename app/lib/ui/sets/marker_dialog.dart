import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/marker_icons.dart';
import '../../l10n/generated/app_localizations.dart';
import 'set_item_label.dart';

/// A marker as chosen in [showMarkerDialog]: the catalogue [icon], the
/// [note] to store (empty when the marker shows its icon's name) and the
/// longer notes ([details], ADR-0087; empty when it has none).
typedef MarkerChoice = ({String icon, String note, String details});

/// The groups of the icon grid, in the order of the catalogue (ADR-0047).
List<(String, List<String>)> _groups(AppLocalizations l10n) => [
  (l10n.markerGroupBreak, const [MarkerIcons.breakIcon, MarkerIcons.drinks]),
  (
    l10n.markerGroupAnnouncement,
    const [MarkerIcons.announcement, MarkerIcons.microphone, MarkerIcons.guest],
  ),
  (
    l10n.markerGroupFlow,
    const [
      MarkerIcons.encore,
      MarkerIcons.transition,
      MarkerIcons.solo,
      MarkerIcons.applause,
    ],
  ),
  (
    l10n.markerGroupStage,
    const [MarkerIcons.instrument, MarkerIcons.tuning, MarkerIcons.click],
  ),
  (
    l10n.markerGroupShow,
    const [MarkerIcons.light, MarkerIcons.effects, MarkerIcons.celebration],
  ),
  (l10n.markerGroupGeneral, const [MarkerIcons.info, MarkerIcons.warning]),
];

/// Asks for a set marker (ADR-0047): an icon from the catalogue and a text,
/// prefilled with the icon's name. Without [icon] a new marker is added
/// (default: break); with it, the marker with [icon], [note] and [details]
/// is edited. A tap beside the dialog does not close it: long notes would be
/// lost (ADR-0087).
Future<MarkerChoice?> showMarkerDialog(
  BuildContext context, {
  String? icon,
  String? note,
  String? details,
}) => showDialog<MarkerChoice>(
  context: context,
  barrierDismissible: false,
  builder: (context) => MarkerDialog(
    icon: icon,
    note: note,
    details: details,
    editing: icon != null,
  ),
);

/// The dialog of [showMarkerDialog].
class MarkerDialog extends StatefulWidget {
  const MarkerDialog({
    super.key,
    this.icon,
    this.note,
    this.details,
    this.editing = false,
  });

  final String? icon;
  final String? note;
  final String? details;
  final bool editing;

  @override
  State<MarkerDialog> createState() => _MarkerDialogState();
}

class _MarkerDialogState extends State<MarkerDialog> {
  late String _icon = widget.icon ?? MarkerIcons.defaultIcon;
  final _controller = TextEditingController();
  late final _details = TextEditingController(text: widget.details);
  bool _started = false;

  /// Whether the last change of the notes was cut at the limit.
  bool _cut = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // A marker without a text of its own shows its icon's name in the
    // field, in this person's language.
    _controller.text =
        markerNote(_icon, widget.note) ??
        markerIconName(AppLocalizations.of(context), _icon);
  }

  @override
  void dispose() {
    _controller.dispose();
    _details.dispose();
    super.dispose();
  }

  void _choose(String icon) {
    final l10n = AppLocalizations.of(context);
    setState(() {
      // The name of the previous icon follows the new one; a text of its
      // own stays.
      if (markerNote(_icon, _controller.text) == null) {
        _controller.text = markerIconName(l10n, icon);
      }
      _icon = icon;
    });
  }

  void _submit() => Navigator.pop<MarkerChoice>(context, (
    icon: _icon,
    note: markerNote(_icon, _controller.text) ?? '',
    details: _details.text.trim(),
  ));

  /// Limits the notes and remembers whether something was cut, so that the
  /// field says so.
  TextEditingValue _limitDetails(TextEditingValue old, TextEditingValue next) {
    final limited = LengthLimitingTextInputFormatter(
      MarkerIcons.maxDetailsLength,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
    ).formatEditUpdate(old, next);
    final cut = limited.text != next.text;
    if (cut != _cut) setState(() => _cut = cut);
    return limited;
  }

  Widget _detailsField(AppLocalizations l10n) => ValueListenableBuilder(
    valueListenable: _details,
    builder: (context, value, _) {
      const max = MarkerIcons.maxDetailsLength;
      final length = value.text.characters.length;
      return TextField(
        key: const ValueKey('marker-details'),
        controller: _details,
        minLines: 3,
        maxLines: 8,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [TextInputFormatter.withFunction(_limitDetails)],
        decoration: InputDecoration(
          labelText: l10n.markerDetails,
          alignLabelWithHint: true,
          helperText: l10n.markerDetailsHint,
          helperMaxLines: 3,
          errorText: _cut ? l10n.markerDetailsCut(max) : null,
          errorMaxLines: 3,
          // Only near the limit (ADR-0087).
          counterText: length >= max * 9 ~/ 10 ? '$length/$max' : null,
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AlertDialog(
      title: Text(widget.editing ? l10n.editMarker : l10n.addMarker),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The groups side by side, so the dialog fits a tablet.
              Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  for (final (title, keys) in _groups(l10n))
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.labelMedium),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final key in keys)
                              IconButton(
                                key: ValueKey('marker-icon-$key'),
                                tooltip: markerIconName(l10n, key),
                                isSelected: key == _icon,
                                style: IconButton.styleFrom(
                                  backgroundColor: key == _icon
                                      ? scheme.secondaryContainer
                                      : null,
                                  foregroundColor: key == _icon
                                      ? scheme.onSecondaryContainer
                                      : null,
                                ),
                                icon: Icon(markerIconData(key)),
                                onPressed: () => _choose(key),
                              ),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('marker-text'),
                controller: _controller,
                maxLength: MarkerIcons.maxTextLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: l10n.markerText,
                  hintText: markerIconName(l10n, _icon),
                ),
              ),
              const SizedBox(height: 8),
              _detailsField(l10n),
              const SizedBox(height: 16),
              Text(l10n.markerPreview, style: theme.textTheme.labelMedium),
              const SizedBox(height: 4),
              ListenableBuilder(
                listenable: Listenable.merge([_controller, _details]),
                builder: (context, _) => MarkerPreview(
                  icon: _icon,
                  note: _controller.text,
                  details: _details.text.trim(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}

/// A small version of a marker's page in live mode: its icon and title, and
/// the beginning of its notes (ADR-0087).
class MarkerPreview extends StatelessWidget {
  const MarkerPreview({
    super.key,
    required this.icon,
    required this.note,
    this.details = '',
  });

  final String icon;
  final String note;
  final String details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = markerTitle(AppLocalizations.of(context), icon, note);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: details.isEmpty
          ? Column(
              children: [
                Icon(
                  markerIconData(icon),
                  size: 36,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      markerIconData(icon),
                      size: 16,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  details,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
    );
  }
}
