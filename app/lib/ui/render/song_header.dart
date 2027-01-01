import 'package:chordpro/chordpro.dart' hide Key;
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// Title, artist and key/capo/tempo of a song.
class SongHeader extends StatelessWidget {
  const SongHeader({
    super.key,
    required this.title,
    this.artist,
    required this.song,
    required this.formatter,
    this.compact = false,
    this.setSequence,
    this.bandSequence,
    this.bandTempo,
    this.hiddenParts,
    this.showTitle = true,
    this.stage = false,
    this.stageTempo,
    this.stageBeat,
    this.stageKeyNote,
    this.titleOnly = false,
  });

  final String title;
  final String? artist;
  final Song song;
  final ChordFormatter formatter;
  final bool compact;

  /// Set-specific sequence (ADR-0006); replaces the band's and the song's.
  final String? setSequence;

  /// Sequence of the band arrangement (ADR-0025); replaces the song's own.
  final String? bandSequence;

  /// Tempo of the band arrangement (ADR-0025); replaces the song's own.
  final int? bandTempo;

  /// Parts not shown because they are not in the sequence (live view of a
  /// set); shown as a hint below the sequence.
  final Widget? hiddenParts;

  /// Shows [title]; off where the app bar already shows it (song screen).
  final bool showTitle;

  /// Live mode (ADR-0007): key, capo, tempo and time are what the band
  /// checks before counting in, so they are shown as large chips beside the
  /// title (below it on narrow screens) instead of the small info line.
  final bool stage;

  /// On stage: replaces the tempo chip (the tempo as played tonight, a tap
  /// starts the beat; ADR-0026).
  final Widget? stageTempo;

  /// On stage: shown after the time signature (the beat display).
  final Widget? stageBeat;

  /// On stage: said right after the key, where it is not the key of the
  /// set, e.g. "temporary (set: D)" (#1602).
  final String? stageKeyNote;

  /// Leaves out everything but the title and [hiddenParts]: above the song
  /// map of the drummer mode (ADR-0026), where the room belongs to the parts.
  /// The title is bold then, to be read from the kit.
  final bool titleOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final layered = setSequence ?? bandSequence;
    final sequence = layered == null ? song.sequence : parseSequence(layered);
    final tempo = bandTempo ?? song.tempo;
    // On stage the values are chips; elsewhere a small line at the end.
    final infoChips = <Widget>[];
    final info = <String>[];
    if (titleOnly) {
      // No values.
    } else if (stage) {
      final key = keyText(l10n, formatter);
      final capo = capoText(l10n, formatter);
      infoChips.addAll([
        if (key != null) StageChip(key, key: const Key('stage-key')),
        if (stageKeyNote case final note?)
          StageChip(note, key: const Key('stage-key-note')),
        if (capo != null) StageChip(capo, key: const Key('stage-capo')),
        if (stageTempo != null)
          KeyedSubtree(key: const Key('stage-tempo'), child: stageTempo!)
        else if (tempo != null)
          StageChip(
            tempoText(l10n, tempo, song.meter),
            key: const Key('stage-tempo'),
          ),
        if (song.time case final time?)
          StageChip(time, key: const Key('stage-time')),
        ?stageBeat,
      ]);
    } else {
      final keyAndCapo = keyAndCapoText(l10n, formatter);
      info.addAll([
        if (keyAndCapo.isNotEmpty) keyAndCapo,
        if (tempo != null) tempoText(l10n, tempo, song.meter),
        ?song.time,
      ]);
    }
    final subtitle = song.subtitle?.trim() ?? '';
    // The subtitle has a line of its own, as it is hardly seen behind the
    // authors (#2205). On stage it shares the line, which leaves the room to
    // the chords, but comes first: the end is cut off.
    final ownLine = !titleOnly && !stage && subtitle.isNotEmpty;
    final artistLine = [
      if (!ownLine && subtitle.isNotEmpty) subtitle,
      if (artist != null && artist!.isNotEmpty) artist!,
    ].join(' · ');
    final titleText = Text(
      title,
      style:
          (compact ? theme.textTheme.titleLarge : theme.textTheme.headlineSmall)
              ?.copyWith(fontWeight: titleOnly ? FontWeight.w700 : null),
      maxLines: compact ? 1 : null,
      overflow: compact ? TextOverflow.ellipsis : null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle && infoChips.isNotEmpty)
          _StageTitleRow(title: titleText, chips: infoChips)
        else if (showTitle)
          titleText
        else if (infoChips.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 6, children: infoChips),
        if (ownLine)
          Text(
            subtitle,
            key: const Key('song-subtitle'),
            style: theme.textTheme.bodyLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        if (!titleOnly && artistLine.isNotEmpty)
          Text(
            artistLine,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        if (!titleOnly && sequence.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: SongSequenceView(
              sequence,
              compact: compact,
              stage: stage,
              fromSet: setSequence != null,
              fromBand: setSequence == null && bandSequence != null,
            ),
          ),
        ?hiddenParts,
        if (info.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              info.join('   '),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
      ],
    );
  }
}

/// Minimum width for the stage chips beside the title; narrower headers
/// show them in a row of their own below the title.
const _stageChipsBeside = 600.0;

/// Title with the stage chips beside it, or below it on narrow screens.
class _StageTitleRow extends StatelessWidget {
  const _StageTitleRow({required this.title, required this.chips});

  final Widget title;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = constraints.maxWidth < _stageChipsBeside;
      final row = Wrap(
        key: const Key('stage-info'),
        alignment: narrow ? WrapAlignment.start : WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: chips,
      );
      if (narrow) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [title, const SizedBox(height: 6), row],
        );
      }
      // The chips take the width they need (at most 70 %, then they wrap),
      // the title the rest.
      return Row(
        children: [
          Expanded(child: title),
          const SizedBox(width: 16),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.7),
            child: row,
          ),
        ],
      );
    },
  );
}

/// One large, high-contrast value of the stage header (key, tempo, …).
class StageChip extends StatelessWidget {
  const StageChip(this.text, {super.key, this.icon});

  final String text;

  /// A small icon after the text (e.g. start/stop of the beat).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            maxLines: 1,
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 4),
            Icon(icon, color: scheme.onPrimaryContainer),
          ],
        ],
      ),
    );
  }
}

/// Says in the stage header that parts of the song are hidden (#1981): how
/// many first, so the number stays where the names are cut off. A tap shows
/// them for now, and hides them again; then the chip is only outlined.
class HiddenPartsChip extends StatelessWidget {
  const HiddenPartsChip({
    super.key,
    required this.count,
    required this.names,
    required this.shown,
    required this.onTap,
  });

  final int count;
  final String names;

  /// Whether the parts are shown for now.
  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = shown ? scheme.onSurfaceVariant : scheme.onTertiaryContainer;
    return Semantics(
      button: true,
      onTapHint: shown ? l10n.hiddenPartsHide : l10n.hiddenPartsShow,
      child: GestureDetector(
        key: const Key('hidden-parts'),
        // The space around the chip belongs to it: a near miss would turn
        // the page.
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: shown ? null : scheme.tertiaryContainer,
              border: Border.all(
                color: shown ? scheme.outline : scheme.tertiaryContainer,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  shown
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: color,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    shown
                        ? l10n.hiddenPartsShown(count, names)
                        : l10n.hiddenParts(count, names),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: shown ? null : FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The tempo with the note it counts where that is not obvious (#1961):
/// "♩. = 52" in compound meters (6/8, 9/8, 12/8), whose beat is the dotted
/// quarter (ADR-0026), "♪. = 52" in 6/16; "120 BPM" in all others.
String tempoText(AppLocalizations l10n, int tempo, Meter meter) =>
    switch ((meter.kind, meter.denominator)) {
      (MeterKind.compound, 8) => '\u2669. = $tempo',
      (MeterKind.compound, 16) => '\u266A. = $tempo',
      _ => l10n.bpm(tempo),
    };

/// The key part of [keyAndCapoText], e.g. "Key: A"; null without a key.
String? keyText(AppLocalizations l10n, ChordFormatter formatter) {
  final asWritten = formatter.effectiveCapo == formatter.songCapo;
  final key = asWritten ? formatter.formatShapeKey() : formatter.formatKey();
  return key == null ? null : l10n.keyLabel(key);
}

/// Key and capo of [formatter], e.g. "Key: A, Capo: 3 (C)". With the song's
/// own capo the key is the one written (the shapes) and the sounding key
/// follows the capo; with a personal capo the key is the sounding one and
/// the shapes follow the capo ("Key: A, Capo: 2 (G)"). Empty without key
/// and capo.
String keyAndCapoText(AppLocalizations l10n, ChordFormatter formatter) =>
    [?keyText(l10n, formatter), ?capoText(l10n, formatter)].join(', ');

/// The capo part of [keyAndCapoText], e.g. "Capo: 2 (G)"; null without a
/// capo.
String? capoText(AppLocalizations l10n, ChordFormatter formatter) {
  final capo = formatter.effectiveCapo;
  if (capo <= 0) return null;
  final other = capo == formatter.songCapo
      ? formatter.formatKey()
      : formatter.formatShapeKey();
  return other == null
      ? l10n.capoLabel(capo)
      : l10n.capoLabelWithKey(capo, other);
}

/// The song sequence from `{x_sequence: …}` as a row of small chips.
class SongSequenceView extends StatelessWidget {
  const SongSequenceView(
    this.sequence, {
    super.key,
    this.compact = false,
    this.stage = false,
    this.fromSet = false,
    this.fromBand = false,
  });

  final List<SequenceItem> sequence;
  final bool compact;

  /// Live mode (ADR-0007): the band reads the sequence from a distance, so
  /// the chips are a bit larger than the title (issue #1401).
  final bool stage;

  /// Marks a set-specific sequence (layer 2, ADR-0006).
  final bool fromSet;

  /// Marks the sequence of the band arrangement (ADR-0025).
  final bool fromBand;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = stage
        ? theme.textTheme.headlineSmall
        : theme.textTheme.labelMedium;
    final iconSize = stage ? 28.0 : (compact ? 18.0 : 20.0);
    final padding = stage
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 2)
        : EdgeInsets.symmetric(
            horizontal: compact ? 5 : 7,
            vertical: compact ? 1 : 2,
          );
    return Semantics(
      label: l10n.sequenceLabel,
      child: Wrap(
        spacing: stage ? 6 : 4,
        runSpacing: stage ? 6 : 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (fromSet)
            Tooltip(
              message: l10n.sequenceFromSet,
              child: Icon(
                Icons.playlist_play,
                key: const ValueKey('sequence-from-set'),
                size: iconSize,
                color: scheme.primary,
              ),
            )
          else if (fromBand)
            Tooltip(
              message: l10n.sequenceFromBand,
              child: Icon(
                Icons.groups_outlined,
                key: const ValueKey('sequence-from-band'),
                size: iconSize,
                color: scheme.primary,
              ),
            ),
          for (final item in sequence)
            Tooltip(
              message: partName(l10n, item),
              child: Container(
                key: const ValueKey('sequence-chip'),
                padding: padding,
                decoration: BoxDecoration(
                  color: background(scheme, item.part),
                  borderRadius: BorderRadius.circular(stage ? 8 : 6),
                ),
                child: Text(
                  item.code,
                  style: style?.copyWith(
                    color: foreground(scheme, item.part),
                    fontWeight: stage ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Background of the chip of [part] (docs/development/branding.md,
  /// "Sequence chips").
  ///
  /// With the red seed (accent red) the light `primaryContainer`,
  /// `secondaryContainer` and `surfaceContainerHighest` are all the same
  /// blush (issue #288), so the parts use clearly different roles: the
  /// chorus is filled with the primary colour, pre- and post-chorus use a
  /// softer tone of it (tone 80 on light, tone 30 on dark), the bridge is
  /// filled with the tertiary colour and all other parts use a neutral
  /// surface. The pastel `tertiaryContainer` would be too close to the
  /// neutral surface with some accent colours (issue #300).
  static Color background(ColorScheme scheme, SequencePart part) =>
      switch (part) {
        SequencePart.chorus => scheme.primary,
        SequencePart.preChorus || SequencePart.postChorus =>
          scheme.brightness == Brightness.light
              ? scheme.primaryFixedDim
              : scheme.primaryContainer,
        SequencePart.bridge => scheme.tertiary,
        _ => scheme.surfaceContainerHighest,
      };

  /// Text (and icon) colour on [background].
  static Color foreground(ColorScheme scheme, SequencePart part) =>
      switch (part) {
        SequencePart.chorus => scheme.onPrimary,
        SequencePart.preChorus || SequencePart.postChorus =>
          scheme.brightness == Brightness.light
              ? scheme.onPrimaryFixed
              : scheme.onPrimaryContainer,
        SequencePart.bridge => scheme.onTertiary,
        _ => scheme.onSurfaceVariant,
      };

  static String partName(AppLocalizations l10n, SequenceItem item) {
    final name = switch (item.part) {
      SequencePart.intro => l10n.sectionIntro,
      SequencePart.verse => l10n.sectionVerse,
      SequencePart.preChorus => l10n.sectionPreChorus,
      SequencePart.chorus => l10n.sectionChorus,
      SequencePart.postChorus => l10n.sectionPostChorus,
      SequencePart.bridge => l10n.sectionBridge,
      SequencePart.interlude => l10n.sectionInterlude,
      SequencePart.instrumental => l10n.sectionInstrumental,
      SequencePart.solo => l10n.sectionSolo,
      SequencePart.tag => l10n.sectionTag,
      SequencePart.turnaround => l10n.sectionTurnaround,
      SequencePart.breakdown => l10n.sectionBreakdown,
      SequencePart.outro => l10n.sectionOutro,
      SequencePart.other => item.code,
    };
    return [
      name,
      if (item.part != SequencePart.other && item.number != null)
        '${item.number}',
      if (item.repeat != null) '×${item.repeat}',
    ].join(' ');
  }
}
