// The song tile of the song list with its search highlighting, details line
// and band arrangement hint.
// Part of the shared song list (song_list.dart, #884, #886).

import 'package:chordpro/chordpro.dart' as cp;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/other_band_sets.dart' show OtherBandGig;
import '../../data/other_band_sets_providers.dart';
import '../../data/song_repository.dart';
import '../../data/set_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../render/song_header.dart';
import '../sets/sets_screen.dart' show formatSetDate;
import '../widgets/dialogs.dart';
import 'chordpro_problems_badge.dart';
import 'song_attention.dart';
import 'song_language.dart';

/// [marked] (see [SearchHit]) as text spans, the hits in [hitStyle].
List<TextSpan> highlightedSpans(String marked, TextStyle hitStyle) {
  final spans = <TextSpan>[];
  var rest = marked;
  while (rest.isNotEmpty) {
    final start = rest.indexOf(hitStart);
    if (start < 0) {
      spans.add(TextSpan(text: rest));
      break;
    }
    if (start > 0) spans.add(TextSpan(text: rest.substring(0, start)));
    final end = rest.indexOf(hitEnd, start);
    final stop = end < 0 ? rest.length : end;
    spans.add(TextSpan(text: rest.substring(start + 1, stop), style: hitStyle));
    rest = end < 0 ? '' : rest.substring(end + 1);
  }
  return spans;
}

/// What the band's arrangement changes against the song (ADR-0025): its
/// key, tempo and sequence, marked with a band icon. Only a hint; the song
/// entry itself stays as written (#227, #245).
class BandArrangementHint extends StatelessWidget {
  const BandArrangementHint({
    super.key,
    required this.arrangement,
    required this.songKey,
    required this.notation,
    required this.bandName,
  });

  final BandArrangement arrangement;
  final cp.Key? songKey;
  final cp.ChordNotation notation;
  final String bandName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final transpose = arrangement.transpose;
    final details = [
      if (transpose != 0)
        l10n.arrangementKey(
          songKey?.transpose(transpose).format(notation) ??
              formatSemitones(transpose),
        ),
      if (arrangement.tempo case final tempo?) l10n.bpm(tempo),
    ].join(' · ');
    final sequence = arrangement.sequence == null
        ? const <cp.SequenceItem>[]
        : cp.parseSequence(arrangement.sequence!);
    final label = l10n.arrangementOf(bandName);
    return Wrap(
      key: const ValueKey('band-arrangement-hint'),
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Tooltip(
          message: label,
          child: Icon(
            Icons.groups_outlined,
            size: 18,
            color: scheme.primary,
            semanticLabel: label,
          ),
        ),
        if (details.isNotEmpty)
          Text(
            details,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        if (sequence.isNotEmpty) SongSequenceView(sequence, compact: true),
      ],
    );
  }
}

/// The lines below the title of a [SongTile]: the subtitle (#2202) and the
/// artist as text (with the search hits marked), and on a line of its own
/// (#1919) the key behind a note icon (#1968), the tempo behind a tempo icon and the tags behind a
/// tag icon, each tag as a small outlined chip like the language of the
/// song (#1915).
class SongTileDetails extends StatelessWidget {
  const SongTileDetails({
    super.key,
    this.subtitle,
    this.artist,
    this.keyName,
    this.tempo,
    this.tags = const [],
    required this.hitStyle,
  });

  /// The subtitle, with search hits marked (see [SearchHit]).
  final String? subtitle;

  /// The artist, with search hits marked.
  final String? artist;

  /// Key of the song as written, in the chosen notation.
  final String? keyName;
  final int? tempo;
  final List<String> tags;
  final TextStyle hitStyle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = scheme.onSurfaceVariant;
    final iconSize =
        (theme.listTileTheme.subtitleTextStyle?.fontSize ??
            theme.textTheme.bodyMedium?.fontSize ??
            14) +
        2;
    final hasPlaying = keyName != null || tempo != null || tags.isNotEmpty;
    return Column(
      key: const ValueKey('song-tile-details'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Two lines: the recording it names is often at the end.
        if (subtitle case final subtitle?)
          Text.rich(
            key: const ValueKey('song-tile-subtitle'),
            TextSpan(children: highlightedSpans(subtitle, hitStyle)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        if (artist case final artist?)
          Text.rich(TextSpan(children: highlightedSpans(artist, hitStyle))),
        if (hasPlaying)
          Padding(
            padding: EdgeInsets.only(
              top: artist == null && subtitle == null ? 0 : 2,
            ),
            child: Wrap(
              key: const ValueKey('song-tile-playing'),
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (keyName case final name?)
                  Tooltip(
                    message: l10n.keyLabel(name),
                    child: Semantics(
                      label: l10n.keyLabel(name),
                      excludeSemantics: true,
                      child: Row(
                        key: const ValueKey('song-tile-key'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.music_note, size: iconSize, color: color),
                          const SizedBox(width: 4),
                          // Stronger than the tempo: the key is what
                          // musicians look for first.
                          Text(
                            name,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (tempo case final tempo?)
                  Tooltip(
                    message: l10n.bpm(tempo),
                    child: Semantics(
                      label: l10n.bpm(tempo),
                      excludeSemantics: true,
                      child: Row(
                        key: const ValueKey('song-tile-tempo'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.speed, size: iconSize, color: color),
                          const SizedBox(width: 4),
                          Text('$tempo'),
                        ],
                      ),
                    ),
                  ),
                if (tags.isNotEmpty)
                  Semantics(
                    label: '${l10n.songTags}: ${tags.join(', ')}',
                    excludeSemantics: true,
                    child: Wrap(
                      key: const ValueKey('song-tile-tags'),
                      spacing: 4,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(Icons.sell_outlined, size: iconSize, color: color),
                        for (final tag in tags)
                          Container(
                            key: ValueKey('song-tile-tag-$tag'),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              border: Border.all(color: scheme.outline),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tag,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: color,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// List entry for a song: subtitle, artist, key, tempo and tags below the
/// title ([SongTileDetails]), and the song sequence as compact chips.
class SongTile extends ConsumerWidget {
  const SongTile({
    super.key,
    required this.song,
    this.hasAttachments = false,
    this.onTap,
    this.onLongPress,
    this.trailing,
    this.leading,
    this.arrangement,
    this.bandName = '',
    this.hasConflict = false,
    this.reported = false,
    this.showLanguage = false,
    this.otherVersions = 0,
    this.otherLanguages = false,
    this.showProblems = false,
    this.onConvert,
    this.nextGig,
    this.hit,
    this.playedNote,
  });

  final SongListEntry song;
  final bool hasAttachments;

  /// The song waits for a decision on a sync conflict (ADR-0004).
  final bool hasConflict;

  /// The song has open mistake reports (ADR-0060); shown to everyone, like
  /// a song that waits for a check.
  final bool reported;

  /// Show the song's language after the title (ADR-0053): in a library
  /// with songs in more than one language.
  final bool showLanguage;

  /// How many other versions the song has (ADR-0053, ADR-0077), shown as an
  /// icon: the translate icon when [otherLanguages], a neutral one
  /// otherwise.
  final int otherVersions;

  /// The versions of the song are in more than one language.
  final bool otherLanguages;

  /// Show a warning if the ChordPro source has problems (#314): only to
  /// people who may edit the song.
  final bool showProblems;

  /// Converts the song (#800); its magic wand becomes a button, shown
  /// with [showProblems] when the song has possible conversions.
  final VoidCallback? onConvert;

  /// The next set of the band the song is played in.
  final UpcomingGig? nextGig;

  /// Where the current search matched the song, shown highlighted.
  final SearchHit? hit;

  /// When the band last played the song, e.g. in the song picker of a set
  /// (ADR-0046).
  final String? playedNote;

  /// Arrangement of the band chosen on the sets tab (ADR-0025), shown as a
  /// hint below the song, which itself stays as written.
  final BandArrangement? arrangement;

  /// Name of the band of [arrangement].
  final String bandName;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notation = ref.watch(settingsProvider.select((s) => s.notation));
    final theme = Theme.of(context);
    final hitStyle = TextStyle(
      fontWeight: FontWeight.w700,
      backgroundColor: theme.colorScheme.tertiaryContainer,
      color: theme.colorScheme.onTertiaryContainer,
    );
    final artist = switch (hit?.artist ?? song.artist) {
      final a? when a.isNotEmpty => a,
      _ => null,
    };
    final subtitle = switch (hit?.subtitle ?? song.subtitle) {
      final s? when s.isNotEmpty => s,
      _ => null,
    };
    final tempo = song.tempo;
    final tags = song.tagList;
    final lyrics = hit?.lyrics;
    final sequence = song.sequence == null
        ? const <cp.SequenceItem>[]
        : cp.parseSequence(song.sequence!);
    final parsedKey = song.songKey == null
        ? null
        : cp.Key.tryParse(song.songKey!);
    final key = parsedKey?.format(notation) ?? song.songKey;
    final hasDetails =
        subtitle != null ||
        artist != null ||
        key != null ||
        tempo != null ||
        tags.isNotEmpty;
    final band = arrangement;
    // Sets of other bands with the song within four weeks, for who plans
    // sets (ADR-0081 §7); read here, so the song list and the song picker
    // show it alike.
    final otherGigs =
        ref.watch(otherBandGigsProvider)[song.id] ?? const <OtherBandGig>[];
    return ListTile(
      leading: leading,
      title: Text.rich(
        TextSpan(
          children: [
            if (song.title.isEmpty)
              TextSpan(text: l10n.untitled)
            else
              ...highlightedSpans(hit?.title ?? song.title, hitStyle),
            if (showLanguage && song.language != null) ...[
              const TextSpan(text: ' '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: SongLanguageTag(
                  language: song.language!,
                  byHand: song.languageByHand,
                ),
              ),
            ],
            // The label of a version (ADR-0077), in every library.
            if (song.versionLabel case final label?) ...[
              const TextSpan(text: ' '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: SongVersionLabelTag(label: label),
              ),
            ],
          ],
        ),
      ),
      subtitle:
          !hasDetails &&
              sequence.isEmpty &&
              band == null &&
              lyrics == null &&
              playedNote == null &&
              nextGig == null &&
              otherGigs.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasDetails)
                  SongTileDetails(
                    subtitle: subtitle,
                    artist: artist,
                    keyName: key,
                    tempo: tempo,
                    tags: tags,
                    hitStyle: hitStyle,
                  ),
                if (lyrics != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      key: const ValueKey('song-lyrics-hit'),
                      children: [
                        Icon(
                          Icons.lyrics_outlined,
                          size: 16,
                          semanticLabel: l10n.foundInLyrics,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: highlightedSpans(lyrics, hitStyle),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ),
                  ),
                // The next gig as text, not only as an icon whose tooltip
                // a touch screen hardly shows (#1467).
                if (nextGig case final gig?)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Tooltip(
                      message: l10n.upcomingGigTooltip(
                        gig.setName,
                        formatSetDate(context, gig.date),
                      ),
                      child: Row(
                        key: const ValueKey('song-next-gig'),
                        children: [
                          Icon(
                            Icons.event_outlined,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${gig.setName} · '
                              '${formatSetDate(context, gig.date)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (otherGigs.firstOrNull case final gig?)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Tooltip(
                      message: [
                        for (final g in otherGigs)
                          l10n.otherBandGigTooltip(
                            g.bandName,
                            g.setName,
                            formatSetDate(context, g.date),
                          ),
                      ].join('\n'),
                      child: Row(
                        key: const ValueKey('song-other-band-gig'),
                        children: [
                          Icon(
                            Icons.groups_outlined,
                            size: 16,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              [
                                gig.bandName,
                                formatSetDate(context, gig.date),
                                if (otherGigs.length > 1)
                                  '+${otherGigs.length - 1}',
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (sequence.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: SongSequenceView(sequence, compact: true),
                  ),
                if (band != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: BandArrangementHint(
                      arrangement: band,
                      songKey: parsedKey,
                      notation: notation,
                      bandName: bandName,
                    ),
                  ),
                if (playedNote case final note?)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      key: const ValueKey('song-played-note'),
                      children: [
                        Icon(
                          Icons.history,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(note)),
                      ],
                    ),
                  ),
              ],
            ),
      trailing: trailing ?? _status(context, l10n),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }

  /// Status icons: conflict, sheet music only or attachments.
  Widget? _status(BuildContext context, AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    Widget icon(Key key, String message, IconData data, [Color? color]) =>
        Tooltip(
          key: key,
          message: message,
          child: Icon(data, color: color, semanticLabel: message),
        );
    final icons = [
      if (hasConflict)
        icon(
          const ValueKey('song-status-conflict'),
          l10n.songConflictTooltip,
          Icons.sync_problem,
          scheme.error,
        ),
      // Shown to everyone (ADR-0060): not checked yet, or maybe wrong.
      if (reported)
        icon(
          const ValueKey('song-status-reported'),
          l10n.songReportedTooltip,
          songReportedIcon,
          scheme.error,
        )
      else if (song.toReview)
        icon(
          const ValueKey('song-status-to-review'),
          l10n.songToReviewTooltip,
          songToReviewIcon,
          scheme.onSurfaceVariant,
        ),
      if (showProblems && song.problems > 0)
        ChordProProblemsBadge(
          key: const ValueKey('song-status-problems'),
          message: l10n.chordProProblemsTooltip(song.problems),
        ),
      if (showProblems && song.conversions > 0)
        if (onConvert case final convert?)
          IconButton(
            key: const ValueKey('song-status-conversions'),
            tooltip: l10n.chordProConversionsTooltip(song.conversions),
            icon: const Icon(chordProConversionsIcon),
            onPressed: convert,
          )
        else
          icon(
            const ValueKey('song-status-conversions'),
            l10n.chordProConversionsTooltip(song.conversions),
            chordProConversionsIcon,
          ),
      if (otherVersions > 0)
        icon(
          const ValueKey('song-status-versions'),
          l10n.otherLanguageVersionsTooltip(otherVersions),
          versionsIcon(languages: otherLanguages),
        ),
      if (!song.hasChords)
        icon(
          const ValueKey('song-status-pdf-only'),
          l10n.pdfOnlyTooltip,
          Icons.picture_as_pdf,
        )
      else if (hasAttachments)
        icon(
          const ValueKey('song-status-attachments'),
          l10n.attachmentsTooltip,
          Icons.picture_as_pdf_outlined,
        ),
    ];
    if (icons.isEmpty) return null;
    return Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: icons);
  }
}
