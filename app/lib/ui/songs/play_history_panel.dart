import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/arrangement_providers.dart';
import '../../data/band_view.dart';
import '../../data/database.dart';
import '../../data/play_history.dart';
import '../../data/play_history_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../render/song_header.dart';
import '../sets/sets_screen.dart' show formatGigDate, formatSetDate;
import '../widgets/scope_info.dart';
import '../widgets/side_panel.dart';
import 'band_arrangement_panel.dart' show ArrangementBandChoice;

/// How often and how [band] played [song] (ADR-0046), in a side panel of the
/// song screen: the plays in total and in the last 12 months, the last play
/// and the latest plays with date, set, key, tempo and sequence. A key other
/// than the band's key today is highlighted. All bands of the organization
/// together can be chosen instead (#2196).
class PlayHistoryPanel extends ConsumerStatefulWidget {
  const PlayHistoryPanel({
    super.key,
    required this.band,
    required this.song,
    required this.parsed,
  });

  final BandView band;
  final SongEntry song;
  final cp.Song parsed;

  /// Plays shown before *Show all*.
  static const latest = 5;

  @override
  ConsumerState<PlayHistoryPanel> createState() => _PlayHistoryPanelState();
}

class _PlayHistoryPanelState extends ConsumerState<PlayHistoryPanel> {
  bool _all = false;

  /// The whole organization is shown instead of the band.
  bool _wholeOrg = false;

  @override
  Widget build(BuildContext context) {
    final band = widget.band, song = widget.song;
    // Worth choosing when more than this band can have played the song.
    final canChooseOrg =
        !band.isLocal &&
        (ref.watch(arrangementBandsProvider(song.libraryId)).length > 1 ||
            (ref
                    .watch(
                      otherBandPlaysProvider((
                        song: song.id,
                        exceptBand: band.id,
                      )),
                    )
                    .value
                    ?.isNotEmpty ??
                false));
    final choice = ArrangementBandChoice(
      band: band,
      song: song,
      wholeOrganization: _wholeOrg && canChooseOrg,
      onWholeOrganization: canChooseOrg
          ? (whole) => setState(() {
              _wholeOrg = whole;
              _all = false;
            })
          : null,
    );
    return _wholeOrg && canChooseOrg
        ? _organizationPanel(context, choice)
        : _bandPanel(context, choice);
  }

  /// The plays of all bands of the organization together, as of the last
  /// sync: dates and bands, never their sets (ADR-0046).
  Widget _organizationPanel(BuildContext context, Widget choice) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final song = widget.song;
    final name = widget.band.organizationName;
    final bands = ref.watch(
      otherBandPlaysProvider((song: song.id, exceptBand: null)),
    );
    final fetched = ref.watch(orgPlaysFetchedProvider(song.libraryId));
    final org = OrgSongPlays(
      bands.value ?? const <OrgPlay>[],
      today: DateTime.now(),
    );
    final plays = org.plays;
    final shown = _all ? plays : plays?.take(PlayHistoryPanel.latest).toList();
    return SidePanel(
      key: const Key('play-history'),
      icon: Icons.history,
      title: name.isEmpty ? l10n.playHistory : l10n.playHistoryOf(name),
      children: [
        choice,
        if (bands.isLoading || fetched.isLoading)
          const SizedBox.shrink()
        else if (org.total == 0)
          Text(
            fetched.value == null
                ? l10n.libraryUsageNotLoaded
                : l10n.playHistoryNone(
                    name.isEmpty ? l10n.repertoireAllBands : name,
                  ),
            key: const Key('play-history-none'),
            style: theme.textTheme.bodyMedium,
          )
        else ...[
          _Figures(total: org.total, lastYear: org.lastYear, last: org.last!),
          if (plays != null && shown != null) ...[
            const SizedBox(height: 12),
            for (final play in shown)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(
                        formatSetDate(context, play.date),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        play.band.bandName,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            if (shown.length < plays.length) _showAll(l10n, plays.length),
            const SizedBox(height: 8),
            Text(
              l10n.playHistoryFirst(formatSetDate(context, plays.last.date)),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          _BandPlays(song: song, title: l10n.orgBands),
        ],
      ],
    );
  }

  Widget _showAll(AppLocalizations l10n, int count) => TextButton(
    key: const Key('play-history-all'),
    style: TextButton.styleFrom(
      padding: EdgeInsets.zero,
      alignment: AlignmentDirectional.centerStart,
    ),
    onPressed: () => setState(() => _all = true),
    child: Text(l10n.playHistoryShowAll(count)),
  );

  Widget _bandPanel(BuildContext context, Widget choice) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notation = ref.watch(settingsProvider.select((s) => s.notation));
    final key = (band: widget.band.id, song: widget.song.id);
    final plays = ref.watch(songPlaysProvider(key)).value ?? SongPlays.empty;
    final arrangement = ref.watch(arrangementProvider(key)).value;
    final bandKey = widget.parsed.key?.transpose(arrangement?.transpose ?? 0);
    final shown = _all
        ? plays.plays
        : plays.plays.take(PlayHistoryPanel.latest).toList();
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    bool differs(SongPlay p) {
      final played = p.values.parsedKey;
      return played != null && bandKey != null && played != bandKey;
    }

    return SidePanel(
      key: const Key('play-history'),
      icon: Icons.history,
      title: widget.band.isLocal
          ? l10n.playHistory
          : l10n.playHistoryOf(widget.band.name),
      scope: SettingScope.band,
      children: [
        choice,
        if (plays.total == 0)
          Text(
            l10n.playHistoryNone(widget.band.name),
            key: const Key('play-history-none'),
            style: theme.textTheme.bodyMedium,
          )
        else ...[
          _Figures(
            total: plays.total,
            lastYear: plays.lastYear,
            last: plays.last!.date,
          ),
          const SizedBox(height: 12),
          for (final play in shown)
            _PlayTile(play: play, notation: notation, highlight: differs(play)),
          if (shown.length < plays.total) _showAll(l10n, plays.total),
          const SizedBox(height: 8),
          Text(
            l10n.playHistoryFirst(formatSetDate(context, plays.first!.date)),
            style: secondary,
          ),
          if (bandKey != null && shown.any(differs))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.playHistoryDiffers(bandKey.format(notation)),
                style: secondary,
              ),
            ),
          if (shown.any((p) => p.approximate))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l10n.playHistoryApproximate, style: secondary),
            ),
        ],
        // The other bands of the organization (ADR-0046), as the server
        // summed them up at the last sync.
        if (!widget.band.isLocal)
          _BandPlays(
            song: widget.song,
            exceptBand: widget.band.id,
            title: l10n.playHistoryOtherBands,
          ),
      ],
    );
  }
}

/// How the bands of the organization, all or the others than [exceptBand],
/// played the song: band, last date, key and how often; never their sets.
class _BandPlays extends ConsumerWidget {
  const _BandPlays({required this.song, required this.title, this.exceptBand});

  final SongEntry song;
  final String title;
  final String? exceptBand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notation = ref.watch(settingsProvider.select((s) => s.notation));
    final others =
        ref
            .watch(
              otherBandPlaysProvider((song: song.id, exceptBand: exceptBand)),
            )
            .value ??
        const <OrgPlay>[];
    if (others.isEmpty) return const SizedBox.shrink();
    final fetched = ref.watch(orgPlaysFetchedProvider(song.libraryId)).value;
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      key: const Key('play-history-other-bands'),
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          for (final p in others)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(p.bandName, overflow: TextOverflow.ellipsis),
                  ),
                  Text(
                    formatSetDate(context, p.lastPlayed),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (p.playedKey case final key?)
                    Container(
                      margin: const EdgeInsetsDirectional.only(start: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        cp.Key.tryParse(key)?.format(notation) ?? key,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  SizedBox(
                    width: 56,
                    child: Text(
                      l10n.repertoirePlays(p.playCount),
                      textAlign: TextAlign.end,
                      style: secondary,
                    ),
                  ),
                ],
              ),
            ),
          if (fetched != null)
            Text(
              l10n.playHistoryFetched(formatGigDate(context, fetched)),
              style: secondary,
            ),
        ],
      ),
    );
  }
}

/// How often the song was played, in total and in the last 12 months (when
/// known), and when last.
class _Figures extends StatelessWidget {
  const _Figures({
    required this.total,
    required this.lastYear,
    required this.last,
  });

  final int total;
  final int? lastYear;
  final DateTime last;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 24,
      runSpacing: 8,
      children: [
        _Figure('$total', l10n.playHistoryTotal),
        if (lastYear case final count?)
          _Figure('$count', l10n.playHistoryLastYear),
        _Figure(formatSetDate(context, last), l10n.playHistoryLast),
      ],
    );
  }
}

/// A number with its label, e.g. "14" over "in total".
class _Figure extends StatelessWidget {
  const _Figure(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: theme.textTheme.titleLarge),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// One play: date, set, key and tempo, the sequence below.
class _PlayTile extends StatelessWidget {
  const _PlayTile({
    required this.play,
    required this.notation,
    required this.highlight,
  });

  final SongPlay play;
  final cp.ChordNotation notation;

  /// The key differs from the band's key today.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final values = play.values;
    final key = values.parsedKey?.format(notation) ?? values.key;
    final sequence = values.sequence;
    return Padding(
      key: ValueKey('play-${play.setId}'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 96,
                child: Text(
                  formatSetDate(context, play.date),
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: Text(
                  play.setName,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (key != null)
                Container(
                  key: highlight ? const Key('play-key-differs') : null,
                  margin: const EdgeInsetsDirectional.only(start: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: highlight
                        ? scheme.tertiaryContainer
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    play.approximate ? '≈ $key' : key,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: highlight
                          ? scheme.onTertiaryContainer
                          : scheme.onSurface,
                    ),
                  ),
                ),
              if (values.tempo case final tempo?)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: Text(
                    '$tempo',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
          if (sequence != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 96, top: 4),
              child: SongSequenceView(
                cp.parseSequence(sequence),
                compact: true,
              ),
            ),
        ],
      ),
    );
  }
}

/// The hint of a set's key picker (ADR-0046): "Last D on 12 Oct 2026 ·
/// mostly D (12 of 14)"; null when the band never played the song in a key.
///
/// The play of the set [exceptSet], whose key is being chosen, is left out
/// (#1937): its own key and date say nothing about how the band played
/// the song before.
String? keyHistoryHint(
  AppLocalizations l10n,
  SongPlays? songPlays, {
  required cp.ChordNotation notation,
  required String Function(DateTime date) formatDate,
  String? exceptSet,
}) {
  if (songPlays == null) return null;
  final plays = exceptSet == null
      ? songPlays
      : SongPlays([
          for (final p in songPlays.plays)
            if (p.setId != exceptSet) p,
        ], today: DateTime.now());
  final last = plays.plays.where((p) => p.values.parsedKey != null).firstOrNull;
  if (last == null) return null;
  final text = l10n.keyHistoryLast(
    last.values.parsedKey!.format(notation),
    formatDate(last.date),
  );
  final most = plays.mostPlayedKey;
  if (most == null || plays.total < 2) return text;
  final mostly = l10n.keyHistoryMostly(
    most.key.format(notation),
    most.count,
    plays.total,
  );
  return '$text · $mostly';
}
