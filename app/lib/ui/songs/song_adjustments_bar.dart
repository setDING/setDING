import 'package:chordpro/chordpro.dart' hide Key;
import 'package:chordpro/chordpro.dart' as cp show Key, Song;
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../render/song_header.dart';
import '../widgets/dialogs.dart';
import '../widgets/key_picker.dart';
import '../widgets/chord_view_picker.dart';
import '../widgets/click_pickers.dart';
import '../widgets/verse_chords_picker.dart';

/// Transposition, capo, font size, chord view and notes (layer 3, ADR-0006).
class SongAdjustmentsBar extends StatelessWidget {
  const SongAdjustmentsBar({
    super.key,
    required this.songKey,
    required this.formatter,
    required this.songCapo,
    required this.notation,
    required this.overlay,
    required this.deviceChordView,
    required this.hasKey,
    required this.song,
    this.beatEnabled = false,
    this.playClick = false,
    this.subdivisionSetting = Subdivision.off,
    required this.onChanged,
  });

  final cp.Key? songKey;

  /// Formatter of the song view; the capo menu previews the header with it.
  final ChordFormatter formatter;

  /// `{capo}` of the song (0 if none).
  final int songCapo;
  final ChordNotation notation;
  final SongOverlay overlay;
  final ChordView deviceChordView;
  final bool hasKey;

  /// The parsed song, for the choices of how verses show their chords.
  final cp.Song song;

  /// Whether the person uses the beat or the click (ADR-0026): the grouping
  /// and subdivisions of the click are offered then (#698).
  final bool beatEnabled;
  final bool playClick;
  final Subdivision subdivisionSetting;
  final Future<void> Function(SongOverlay Function(SongOverlay)) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // A capo menu entry followed by the header it leads to, e.g.
    // "No capo – Key: D" (only with a key).
    String withHeader(String label, int? capo) => hasKey
        ? '$label – ${keyAndCapoText(l10n, formatter.withCapo(capo))}'
        : label;

    return Wrap(
      spacing: 8,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        KeyPicker(
          baseKey: songKey,
          transpose: overlay.transpose,
          notation: notation,
          tooltip: l10n.keyPickerPersonal,
          onChanged: (value) => onChanged((o) => o.copyWith(transpose: value)),
        ),
        MenuAnchor(
          builder: (context, controller, _) => ActionChip(
            avatar: const Icon(Icons.straighten, size: 18),
            // The capo as in the header, e.g. "Capo: 2 (G)".
            label: Text(switch ((overlay.capoFret, capoText(l10n, formatter))) {
              (_, null) => l10n.noCapo,
              (null, final capo?) => l10n.capoAsInSongLabel(capo),
              (_, final capo?) => capo,
            }),
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
          ),
          menuChildren: [
            // null = as written in the song ({capo}), 0 = explicitly none.
            if (songCapo > 0)
              MenuItemButton(
                onPressed: () =>
                    onChanged((o) => o.copyWith(capoFret: const Value(null))),
                child: Text(withHeader(l10n.capoAsInSong(songCapo), null)),
              ),
            for (var fret = 0; fret <= 9; fret++)
              MenuItemButton(
                onPressed: () => onChanged(
                  (o) => o.copyWith(
                    capoFret: Value(fret == 0 && songCapo == 0 ? null : fret),
                  ),
                ),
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
        ),
        _Stepper(
          icon: Icons.format_size,
          label: '${(overlay.fontScale * 100).round()} %',
          downTooltip: l10n.fontSmaller,
          upTooltip: l10n.fontLarger,
          onDown: () => onChanged(
            (o) => o.copyWith(fontScale: (o.fontScale - 0.1).clamp(0.5, 2.5)),
          ),
          onUp: () => onChanged(
            (o) => o.copyWith(fontScale: (o.fontScale + 0.1).clamp(0.5, 2.5)),
          ),
        ),
        // Chord names, Nashville numbers or Roman numerals (ADR-0055).
        ChordViewPicker(
          view: overlay.chordView ?? deviceChordView,
          hasKey: hasKey,
          onChanged: (view) => onChanged(
            (o) => o.copyWith(
              chordView: Value(view == deviceChordView ? null : view),
            ),
          ),
        ),
        // Chords in the first verse only (#518), stacked verses (#521) and
        // stacked choruses (#953).
        VerseChordsPicker(
          song: song,
          mode: overlay.verseChords,
          stackedChoruses: overlay.stackedChoruses,
          onChanged: (mode) => onChanged((o) => o.copyWith(verseChords: mode)),
          onStackedChorusesChanged: (on) =>
              onChanged((o) => o.copyWith(stackedChoruses: on)),
        ),
        // Grouping and subdivisions of the click (#698): for people who use
        // the beat or the click, and always to reset a choice.
        if ((beatEnabled || overlay.clickGrouping != null) &&
            song.meter.groupingChoices().isNotEmpty)
          ClickGroupingPicker(
            songMeter: song.meter,
            grouping: overlay.clickGrouping,
            onChanged: (grouping) =>
                onChanged((o) => o.copyWith(clickGrouping: Value(grouping))),
          ),
        if (playClick || overlay.clickSubdivision != null)
          ClickSubdivisionPicker(
            meter: song.meter.withGrouping(overlay.clickGrouping),
            subdivision: overlay.clickSubdivision,
            setting: subdivisionSetting,
            onChanged: (subdivision) => onChanged(
              (o) => o.copyWith(clickSubdivision: Value(subdivision)),
            ),
          ),
        ActionChip(
          avatar: const Icon(Icons.sticky_note_2_outlined, size: 18),
          label: Text(l10n.notes),
          onPressed: () async {
            final text = await askText(
              context,
              title: l10n.notes,
              initial: overlay.notes ?? '',
              hint: l10n.notesHint,
              multiline: true,
              allowEmpty: true,
            );
            if (text != null) {
              await onChanged(
                (o) => o.copyWith(notes: Value(text.isEmpty ? null : text)),
              );
            }
          },
        ),
        if (overlay.hasAdjustments)
          TextButton.icon(
            icon: const Icon(Icons.restart_alt),
            label: Text(l10n.resetAdjustments),
            onPressed: () => onChanged(
              (o) => o.copyWith(
                transpose: 0,
                capoFret: const Value(null),
                fontScale: 1.0,
                chordView: const Value(null),
                verseChords: VerseChords.all,
                stackedChoruses: false,
                clickGrouping: const Value(null),
                clickSubdivision: const Value(null),
              ),
            ),
          ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.icon,
    required this.label,
    required this.downTooltip,
    required this.upTooltip,
    required this.onDown,
    required this.onUp,
  });

  final IconData icon;
  final String label;
  final String downTooltip;
  final String upTooltip;
  final VoidCallback onDown;
  final VoidCallback onUp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: downTooltip,
            icon: const Icon(Icons.remove),
            onPressed: onDown,
          ),
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(label, style: theme.textTheme.labelLarge),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: upTooltip,
            icon: const Icon(Icons.add),
            onPressed: onUp,
          ),
        ],
      ),
    );
  }
}

/// How the personal adjustments change the shown song.
extension SongOverlayAdjustments on SongOverlay {
  /// Whether the song is shown differently from how it is written (the
  /// notes and the live view are not counted: they add, not change).
  bool get hasAdjustments =>
      transpose != 0 ||
      capoFret != null ||
      fontScale != 1.0 ||
      chordView != null ||
      verseChords != VerseChords.all ||
      stackedChoruses ||
      clickGrouping != null ||
      clickSubdivision != null;
}
