import 'dart:async';

import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/arrangement_providers.dart';
import '../../data/band_providers.dart';
import '../../data/band_view.dart';
import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../render/song_header.dart';
import '../widgets/dialogs.dart';
import '../widgets/docs_link.dart';
import '../widgets/key_picker.dart';
import '../widgets/scope_info.dart';
import '../widgets/side_panel.dart';
import '../widgets/sequence_dialog.dart';

/// The arrangement of [band] for [song] (ADR-0025): the band's key,
/// sequence and tempo, applied on top of the song, in a side panel of the
/// song screen. Band leaders, set planners and organization admins change it
/// here; everyone else sees it.
class BandArrangementPanel extends ConsumerWidget {
  const BandArrangementPanel({
    super.key,
    required this.band,
    required this.song,
    required this.parsed,
    required this.arrangement,
  });

  final BandView band;
  final SongEntry song;
  final cp.Song parsed;
  final BandArrangement? arrangement;

  Future<void> _save(
    WidgetRef ref, {
    int? transpose,
    String? Function()? sequence,
    int? Function()? tempo,
  }) => ref
      .read(arrangementRepositoryProvider)
      .save(
        band.id,
        song.id,
        transpose: transpose ?? arrangement?.transpose ?? 0,
        sequence: sequence != null ? sequence() : arrangement?.sequence,
        tempo: tempo != null ? tempo() : arrangement?.tempo,
      );

  Future<void> _editSequence(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final original = cp.findSequence(song.chordproSource);
    final choice = await editSequence(
      context,
      title: l10n.arrangementSequence,
      parts: cp.songParts(parsed),
      initial: arrangement?.sequence ?? original,
      original: original,
      showOriginal: true,
      canRestore: arrangement?.sequence != null,
    );
    if (choice == null) return;
    // The song's own sequence is no band-specific one.
    final value = choice.value?.trim();
    await _save(ref, sequence: () => value == original?.trim() ? null : value);
  }

  Future<void> _editTempo(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final text = await askText(
      context,
      title: l10n.arrangementTempo,
      label: l10n.arrangementTempoLabel,
      hint: parsed.tempo?.toString(),
      initial: arrangement?.tempo?.toString() ?? '',
      allowEmpty: true,
    );
    if (text == null) return;
    final value = int.tryParse(text.trim());
    await _save(
      ref,
      tempo: () => value == null || value <= 0 || value == parsed.tempo
          ? null
          : value.clamp(1, 400),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notation = ref.watch(settingsProvider.select((s) => s.notation));
    final canEdit = band.canManageSets;
    final a = arrangement;
    final songKey = parsed.key;
    final transpose = a?.transpose ?? 0;
    final keyDiffers = normalizeSemitones(transpose) != 0;
    final songSequence = cp.parseSequence(
      cp.findSequence(song.chordproSource) ?? '',
    );
    final sequence = switch (a?.sequence) {
      null => songSequence,
      final own => cp.parseSequence(own),
    };
    final sequenceDiffers = !listEquals(
      [for (final item in sequence) item.code],
      [for (final item in songSequence) item.code],
    );
    final songTempo = parsed.tempo;
    final tempo = a?.tempo ?? songTempo;
    final tempoDiffers = tempo != songTempo;

    return SidePanel(
      key: const Key('band-arrangement'),
      icon: Icons.groups_outlined,
      title: l10n.arrangementOf(band.name),
      scope: SettingScope.band,
      docs: DocsPage.keyAndSequence,
      children: [
        ArrangementBandChoice(band: band, song: song),
        _ArrangementRow(
          key: const Key('arrangement-row-key'),
          icon: Icons.swap_vert,
          label: l10n.metaKey,
          differs: keyDiffers,
          original: songKey?.format(notation),
          value: canEdit
              ? KeyPicker(
                  key: const Key('arrangement-key'),
                  baseKey: songKey,
                  transpose: transpose,
                  notation: notation,
                  tooltip: l10n.keyPickerBand,
                  onChanged: (value) => _save(ref, transpose: value),
                )
              : songKey != null
              ? Text(songKey.transpose(transpose).format(notation))
              : keyDiffers
              ? Text(formatSemitones(transpose))
              : null,
        ),
        _ArrangementRow(
          key: const Key('arrangement-sequence'),
          icon: Icons.format_list_numbered,
          label: l10n.arrangementSequence,
          differs: sequenceDiffers,
          original: songSequence.isEmpty
              ? null
              : songSequence.map((item) => item.code).join(', '),
          value: sequence.isEmpty
              ? null
              : SongSequenceView(sequence, compact: true),
          onEdit: canEdit ? () => _editSequence(context, ref) : null,
        ),
        _ArrangementRow(
          key: const Key('arrangement-tempo'),
          icon: Icons.speed,
          label: l10n.arrangementTempo,
          differs: tempoDiffers,
          original: songTempo == null ? null : l10n.bpm(songTempo),
          value: tempo == null ? null : Text(l10n.bpm(tempo)),
          onEdit: canEdit ? () => _editTempo(context, ref) : null,
        ),
        if (canEdit && a != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            key: const Key('arrangement-reset'),
            style: _flushLeft,
            icon: const Icon(Icons.restart_alt),
            label: Text(l10n.arrangementReset),
            onPressed: () =>
                ref.read(arrangementRepositoryProvider).reset(band.id, song.id),
          ),
        ],
      ],
    );
  }
}

/// One value of the arrangement: what the band plays and, below it, how it
/// relates to the song (#2195). A value that differs from the song has a dot
/// on its icon, stands out in the primary colour and names the song's own
/// one ([original], null when the song gives none).
class _ArrangementRow extends StatelessWidget {
  const _ArrangementRow({
    super.key,
    required this.icon,
    required this.label,
    required this.differs,
    required this.original,
    required this.value,
    this.onEdit,
  });

  final IconData icon;
  final String label;
  final bool differs;
  final String? original;

  /// Null when neither the band nor the song gives one.
  final Widget? value;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Badge(
        isLabelVisible: differs,
        backgroundColor: scheme.primary,
        child: Icon(
          icon,
          color: differs ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
      title: Text(label, style: theme.textTheme.bodyMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (value case final value?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: DefaultTextStyle.merge(
                style: theme.textTheme.titleMedium?.copyWith(
                  color: differs ? scheme.primary : scheme.onSurface,
                  fontWeight: differs ? FontWeight.w600 : null,
                ),
                child: value,
              ),
            ),
          Text(
            switch ((differs, original)) {
              (true, final original?) => l10n.arrangementInSong(original),
              (true, null) => l10n.arrangementNotInSong,
              (false, _) when value == null => l10n.arrangementNotInSong,
              (false, _) => l10n.arrangementAsWritten,
            },
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      trailing: onEdit == null ? null : const Icon(Icons.edit_outlined),
      onTap: onEdit,
    );
  }
}

/// The band whose arrangement or play history a panel shows, for users in
/// several bands of the song's library; it is the band of the sets tab, so
/// everything follows it (#556). Nothing for a single band, unless the whole
/// organization can be chosen as well (#2196).
class ArrangementBandChoice extends ConsumerWidget {
  const ArrangementBandChoice({
    super.key,
    required this.band,
    required this.song,
    this.wholeOrganization = false,
    this.onWholeOrganization,
  });

  final BandView band;
  final SongEntry song;

  /// Whether the whole organization is chosen instead of [band].
  final bool wholeOrganization;

  /// Called when the whole organization is chosen (true) or a band again
  /// (false); null offers the bands only.
  final ValueChanged<bool>? onWholeOrganization;

  /// The value of the whole organization; no band has an empty ID.
  static const _organization = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bands = ref.watch(arrangementBandsProvider(song.libraryId));
    final onWholeOrganization = this.onWholeOrganization;
    if (bands.length <= 1 && onWholeOrganization == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DropdownButton<String>(
        key: const Key('arrangement-band'),
        value: wholeOrganization ? _organization : band.id,
        isExpanded: true,
        hint: Text(l10n.arrangementBand),
        items: [
          if (onWholeOrganization != null)
            DropdownMenuItem(
              value: _organization,
              child: Text(l10n.repertoireAllBands),
            ),
          for (final b in bands)
            DropdownMenuItem(value: b.id, child: Text(b.name)),
        ],
        onChanged: (id) {
          if (id == null) return;
          onWholeOrganization?.call(id == _organization);
          if (id == _organization || id == band.id) return;
          unawaited(ref.read(selectedBandIdProvider.notifier).select(id));
        },
      ),
    );
  }
}

/// Text buttons with their icon at the panel's left edge, in line with the
/// rows above them.
final _flushLeft = TextButton.styleFrom(
  padding: const EdgeInsetsDirectional.only(end: 12),
  alignment: AlignmentDirectional.centerStart,
);
