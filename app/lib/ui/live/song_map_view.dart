import 'package:chordpro/chordpro.dart' hide Key;
import 'package:material_ui/material_ui.dart';

import '../../data/part_notes.dart';
import '../../l10n/generated/app_localizations.dart';
import '../render/song_header.dart' show SongSequenceView;
import '../render/song_style.dart' show StageColors;
import 'part_note_dialog.dart' show partAnchorName;

/// The song map of the drummer mode (ADR-0026): instead of the chord
/// sheet, the parts as played, each with a cue from the lyrics and the
/// drum notes of its section, and the person's own notes (ADR-0091).
class SongMapView extends StatelessWidget {
  const SongMapView({
    super.key,
    required this.entries,
    this.scale = 1.0,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.notes,
    this.onNote,
  });

  final List<SongMapEntry> entries;

  /// Personal font scale (ADR-0006).
  final double scale;
  final ScrollController? controller;
  final EdgeInsets padding;

  /// The person's notes on the parts; those whose part is not in [entries]
  /// show at the end.
  final PartNotes? notes;

  /// Opens the note on `anchor`, or a new one there; `here` is the block it
  /// was opened from, null for a note without its part that is for every one.
  final void Function(PartAnchor anchor, PartAnchor? here)? onNote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notes = this.notes ?? const PartNotes();
    final lost = notes.without(entries);
    return SingleChildScrollView(
      key: const Key('song-map'),
      controller: controller,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (entries.isEmpty)
            Text(
              l10n.songMapEmpty,
              key: const Key('song-map-empty'),
              style: theme.textTheme.titleMedium,
            ),
          for (final (i, entry) in entries.indexed)
            _SongMapBlock(
              key: Key('song-map-$i'),
              entry: entry,
              scale: scale,
              personal: notes,
              onNote: onNote,
            ),
          if (lost.isNotEmpty) ...[
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                l10n.partNotesLost,
                key: const Key('song-map-lost'),
                style: _scaled(
                  theme.textTheme.titleMedium,
                  scale,
                )?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            for (final (anchor, text) in lost)
              _PersonalNote(
                anchor: anchor,
                text: text,
                place: partAnchorName(l10n, anchor),
                scale: scale,
                onTap: onNote == null
                    ? null
                    : () => onNote!(anchor, anchor.isEvery ? null : anchor),
              ),
          ],
        ],
      ),
    );
  }
}

TextStyle? _scaled(TextStyle? style, double scale) => style?.copyWith(
  fontSize: style.fontSize == null ? null : style.fontSize! * scale,
);

/// A note the person wrote on a part (ADR-0091): in a box of its own, to
/// tell it from the drum notes of the song. A tap opens it.
class _PersonalNote extends StatelessWidget {
  const _PersonalNote({
    required this.anchor,
    required this.text,
    required this.scale,
    this.place,
    this.onTap,
  });

  final PartAnchor anchor;
  final String text;
  final double scale;

  /// Names the part the note was written for, when it is not beside it.
  final String? place;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final color = theme.colorScheme.onSecondaryContainer;
    final place = this.place;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('part-note-${anchor.key}'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Icon(
                    anchor.isEvery
                        ? Icons.library_books_outlined
                        : Icons.sticky_note_2_outlined,
                    color: color,
                    size: 24 * scale,
                    semanticLabel: anchor.isEvery
                        ? l10n.partNoteEvery
                        : l10n.notes,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (place != null)
                          Text(
                            place,
                            style: _scaled(
                              theme.textTheme.titleSmall,
                              scale,
                            )?.copyWith(color: color),
                          ),
                        Text(
                          text,
                          style: _scaled(theme.textTheme.titleLarge, scale)
                              ?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SongMapBlock extends StatelessWidget {
  const _SongMapBlock({
    super.key,
    required this.entry,
    required this.scale,
    required this.personal,
    required this.onNote,
  });

  final SongMapEntry entry;
  final double scale;
  final PartNotes personal;
  final void Function(PartAnchor anchor, PartAnchor? here)? onNote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final notes = theme.extension<StageColors>()?.chord ?? scheme.tertiary;
    TextStyle? scaled(TextStyle? style) => _scaled(style, scale);
    final here = entry.anchor;
    final onNote = this.onNote;
    // A block takes one note for this place and one for every such part.
    final free = [here, here.every].where((a) => personal[a] == null);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: SongSequenceView.background(scheme, entry.part.part),
            width: 8,
          ),
        ),
      ),
      padding: const EdgeInsets.only(left: 12),
      // Wide enough: the part name in a column of its own, cue and notes
      // beside it, so a block takes one or two lines (#1719).
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 12, 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final name = Text(
                    SongSequenceView.partName(l10n, entry.part),
                    style: scaled(text.headlineSmall)
                        ?.copyWith(fontWeight: FontWeight.w700),
                  );
                  final details = [
                    if (entry.cue case final cue?)
                      Text(
                        '„$cue“',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: scaled(text.titleMedium)
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    for (final note in entry.notes)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          note,
                          style: scaled(text.titleLarge)?.copyWith(
                            color: notes,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    for (final anchor in [here.every, here])
                      if (personal[anchor] case final text?)
                        _PersonalNote(
                          anchor: anchor,
                          text: text,
                          scale: scale,
                          onTap: onNote == null
                              ? null
                              : () => onNote(anchor, here),
                        ),
                  ];
                  if (constraints.maxWidth < _nameBeside) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [name, ...details],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: constraints.maxWidth * 0.3, child: name),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: details,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          if (onNote != null && free.isNotEmpty && !personal.isFull)
            IconButton(
              key: ValueKey('part-note-add-${here.key}'),
              tooltip: l10n.partNoteAdd,
              icon: const Icon(Icons.note_add_outlined),
              color: scheme.onSurfaceVariant,
              onPressed: () => onNote(free.first, here),
            ),
        ],
      ),
    );
  }
}

/// Minimum width of a song map block, without its note button, for the part
/// name beside its cue and notes.
const _nameBeside = 352.0;
