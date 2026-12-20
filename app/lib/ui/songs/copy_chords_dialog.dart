import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// The name of a section in lists of the editor: its label, else that of
/// its type.
String sourcePartTitle(AppLocalizations l10n, SourcePart part) =>
    part.label ??
    switch (part.section.type) {
      'verse' => l10n.sectionVerse,
      'chorus' => l10n.sectionChorus,
      'bridge' => l10n.sectionBridge,
      'tab' => l10n.insertTab,
      'grid' => l10n.insertGrid,
      final type => type,
    };

/// Asks from which section of [source] to take the chords over to which
/// others (#1866) and returns the changed source, or null when cancelled.
/// The section at [cursor] is suggested.
Future<SourceEdit?> askCopyChords(
  BuildContext context,
  String source, {
  required int cursor,
}) => showDialog<SourceEdit>(
  context: context,
  builder: (_) => _CopyChordsDialog(source: source, cursor: cursor),
);

/// Whether [source] has a section with chords and another one for them.
bool canCopyChords(String source) {
  final parts = sourceParts(source).where((p) => p.hasLyrics);
  return parts.length > 1 && parts.any((p) => p.hasChords);
}

class _CopyChordsDialog extends StatefulWidget {
  const _CopyChordsDialog({required this.source, required this.cursor});

  final String source;
  final int cursor;

  @override
  State<_CopyChordsDialog> createState() => _CopyChordsDialogState();
}

class _CopyChordsDialogState extends State<_CopyChordsDialog> {
  late final _parts = [
    for (final part in sourceParts(widget.source))
      if (part.hasLyrics) part,
  ];
  late SourcePart _from;
  final _to = <SourcePart>{};

  @override
  void initState() {
    super.initState();
    final current = _parts
        .where(
          (p) =>
              p.section.start <= widget.cursor &&
              widget.cursor <= p.section.end,
        )
        .firstOrNull;
    final withChords = _parts.where((p) => p.hasChords);
    bool isMissing(SourcePart part) =>
        _parts.any((p) => p.section.type == part.section.type && !p.hasChords);
    // The section of the cursor, or the first of its type when it has no
    // chords itself; unless only others have a section to fill.
    final near =
        withChords.where((p) => p == current).firstOrNull ??
        withChords
            .where((p) => p.section.type == current?.section.type)
            .firstOrNull;
    _from = near != null && isMissing(near)
        ? near
        : withChords.where(isMissing).firstOrNull ?? near ?? withChords.first;
    _suggest();
  }

  /// The sections of the same type that have no chords yet.
  void _suggest() => _to
    ..clear()
    ..addAll(
      _parts.where((p) => p.section.type == _from.section.type && !p.hasChords),
    );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final replaces = _to.any((p) => p.hasChords);
    return AlertDialog(
      title: Text(l10n.copyChords),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<SourcePart>(
                key: const ValueKey('copy-chords-from'),
                initialValue: _from,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.copyChordsFrom),
                items: [
                  for (final part in _parts)
                    if (part.hasChords)
                      DropdownMenuItem(
                        value: part,
                        child: Text(
                          '${sourcePartTitle(l10n, part)} – ${part.firstLine}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                ],
                onChanged: (part) => setState(() {
                  _from = part ?? _from;
                  _suggest();
                }),
              ),
              const SizedBox(height: 16),
              Text(l10n.copyChordsTo, style: theme.textTheme.titleSmall),
              for (final part in _parts)
                if (part != _from)
                  CheckboxListTile(
                    key: ValueKey('copy-chords-to-${part.section.start}'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _to.contains(part),
                    title: Text(sourcePartTitle(l10n, part)),
                    subtitle: Text(
                      part.firstLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    secondary: part.hasChords
                        ? Tooltip(
                            message: l10n.copyChordsHas,
                            child: const Icon(Icons.music_note),
                          )
                        : null,
                    onChanged: (on) => setState(
                      () => on ?? false ? _to.add(part) : _to.remove(part),
                    ),
                  ),
              const SizedBox(height: 8),
              Text(
                replaces ? l10n.copyChordsReplaces : l10n.copyChordsHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: replaces
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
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
        FilledButton(
          key: const ValueKey('copy-chords-ok'),
          onPressed: _to.isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  copyChords(widget.source, _from.section, [
                    for (final part in _to) part.section,
                  ]),
                ),
          child: Text(replaces ? l10n.replace : l10n.copyChordsAction),
        ),
      ],
    );
  }
}
