import 'package:chordpro/chordpro.dart' hide Key;
import 'package:chordpro/chordpro.dart' as cp show Key, Song;
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../render/diagram_data.dart';
import '../widgets/dialogs.dart';
import '../widgets/capo_picker.dart';
import '../widgets/key_picker.dart';
import '../widgets/chord_view_picker.dart';
import '../widgets/click_pickers.dart';
import '../widgets/note_space_picker.dart';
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
    this.deviceVerseChords = VerseChords.all,
    this.deviceStackedChoruses = false,
    this.diagramsWritten = DiagramsPosition.off,
    this.diagramsOffered = false,
    required this.hasKey,
    required this.song,
    this.beatEnabled = false,
    this.playClick = false,
    this.usesClickSubdivision = false,
    this.subdivisionSetting = Subdivision.standard,
    this.accentSetting = true,
    this.noteSpaceSetting = NoteSpace.none,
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

  /// The settings of the device a song without an own choice follows
  /// (#1493).
  final VerseChords deviceVerseChords;
  final bool deviceStackedChoruses;

  /// Where the song and the device show the chord diagrams without a choice
  /// of the person, and whether the song has any to show (#1501).
  final DiagramsPosition diagramsWritten;
  final bool diagramsOffered;

  /// The personal setting a song without an own space for notes in live
  /// mode follows (ADR-0082).
  final NoteSpace noteSpaceSetting;
  final bool hasKey;

  /// The parsed song, for the choices of how verses show their chords.
  final cp.Song song;

  /// Whether the person uses the beat or the click (ADR-0026): the grouping
  /// and subdivisions of the click are offered then (#698).
  final bool beatEnabled;
  final bool playClick;

  /// The click's subdivision is heard or shown in the beat display
  /// (#1743); offers the song's own subdivision.
  final bool usesClickSubdivision;
  final Subdivision subdivisionSetting;

  /// The accent on the 1 of the settings, offered per song (#1666).
  final bool accentSetting;
  final Future<void> Function(SongOverlay Function(SongOverlay)) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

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
        CapoPicker(
          capoFret: overlay.capoFret,
          songCapo: songCapo,
          formatter: formatter,
          hasKey: hasKey,
          onChanged: (fret) =>
              onChanged((o) => o.copyWith(capoFret: Value(fret))),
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
          mode: overlay.verseChords ?? deviceVerseChords,
          stackedChoruses: overlay.stackedChoruses ?? deviceStackedChoruses,
          // The setting of the device is no choice of the song, as for the
          // chord view.
          onChanged: (mode) => onChanged(
            (o) => o.copyWith(
              verseChords: Value(mode == deviceVerseChords ? null : mode),
            ),
          ),
          onStackedChorusesChanged: (on) => onChanged(
            (o) => o.copyWith(
              stackedChoruses: Value(on == deviceStackedChoruses ? null : on),
            ),
          ),
        ),
        // Chord diagrams shown or hidden for this song (#1501); always
        // offered to take a choice back.
        if (diagramsOffered || overlay.diagrams != null)
          FilterChip(
            key: const Key('diagrams-chip'),
            label: Text(l10n.settingsDiagrams),
            selected:
                overlay.diagrams ?? diagramsWritten != DiagramsPosition.off,
            onSelected: (on) => onChanged(
              (o) => o.copyWith(
                diagrams: Value(
                  diagramsChoice(shown: on, written: diagramsWritten),
                ),
              ),
            ),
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
        if (playClick ||
            usesClickSubdivision ||
            overlay.clickSubdivision != null)
          ClickSubdivisionPicker(
            meter: song.meter.withGrouping(overlay.clickGrouping),
            subdivision: overlay.clickSubdivision,
            setting: subdivisionSetting,
            onChanged: (subdivision) => onChanged(
              (o) => o.copyWith(clickSubdivision: Value(subdivision)),
            ),
          ),
        if (playClick || overlay.clickAccent != null)
          ClickAccentPicker(
            accent: overlay.clickAccent,
            setting: accentSetting,
            onChanged: (accent) =>
                onChanged((o) => o.copyWith(clickAccent: Value(accent))),
          ),
        // Space for notes below the sequence in live mode (ADR-0082).
        NoteSpacePicker(
          space: overlay.noteSpace,
          setting: noteSpaceSetting,
          onChanged: (space) =>
              onChanged((o) => o.copyWith(noteSpace: Value(space))),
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
                verseChords: const Value(null),
                stackedChoruses: const Value(null),
                diagrams: const Value(null),
                clickGrouping: const Value(null),
                clickSubdivision: const Value(null),
                clickAccent: const Value(null),
                noteSpace: const Value(null),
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
      verseChords != null ||
      stackedChoruses != null ||
      diagrams != null ||
      clickGrouping != null ||
      clickSubdivision != null ||
      clickAccent != null ||
      noteSpace != null;
}
