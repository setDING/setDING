import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/band_providers.dart';
import '../../data/band_view.dart';
import '../../data/other_band_sets.dart';
import '../../data/other_band_sets_providers.dart';
import '../../data/set_repository.dart';
import '../../data/storage_providers.dart';
import '../../data/song_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../../sync/auth_providers.dart';
import '../render/song_header.dart' show SongSequenceView;
import '../routes.dart';
import '../widgets/dialogs.dart';
import '../widgets/page_width.dart';
import '../widgets/section_header.dart';
import 'set_item_label.dart';
import 'sets_screen.dart' show formatGigDate, formatSetDates;

/// The sets of the other bands of [band]'s organization, read-only
/// (ADR-0081): upcoming first, then the past ones, newest first, with a
/// choice of the band. Opened from the sets tab by band leaders and set
/// planners.
class OtherBandSetsScreen extends ConsumerStatefulWidget {
  const OtherBandSetsScreen({super.key, required this.band});

  final BandView band;

  @override
  ConsumerState<OtherBandSetsScreen> createState() =>
      _OtherBandSetsScreenState();
}

class _OtherBandSetsScreenState extends ConsumerState<OtherBandSetsScreen> {
  /// The band chosen in the filter; null for all.
  String? _bandId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final org = widget.band.organizationId ?? '';
    final value = ref.watch(otherBandSetsProvider(org));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.otherBandSets)),
      body: AsyncBody(
        value: value,
        data: (data) {
          if (data.sets.isEmpty) {
            return EmptyState(
              icon: Icons.groups_outlined,
              message: l10n.otherBandSetsEmpty,
            );
          }
          final bandId = data.band(_bandId ?? '') == null ? null : _bandId;
          final today = DateUtils.dateOnly(DateTime.now());
          final shown = [
            for (final s in data.sets)
              if (bandId == null || s.bandId == bandId) s,
          ];
          // Upcoming while one of its dates is (ADR-0088).
          final upcoming =
              shown.where((s) => s.nextDate(today) != null).toList()..sort(
                (a, b) => a.nextDate(today)!.compareTo(b.nextDate(today)!),
              );
          final past = shown.where((s) => s.nextDate(today) == null).toList()
            ..sort((a, b) => b.dates.last.compareTo(a.dates.last));
          final bands = [...data.bands]
            ..sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
          return PageWidth(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                if (bands.length > 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        ChoiceChip(
                          key: const Key('other-sets-all'),
                          label: Text(l10n.otherBandSetsAllBands),
                          selected: bandId == null,
                          onSelected: (_) => setState(() => _bandId = null),
                        ),
                        for (final b in bands)
                          ChoiceChip(
                            key: ValueKey('other-sets-band-${b.id}'),
                            label: Text(b.name),
                            selected: bandId == b.id,
                            onSelected: (_) => setState(() => _bandId = b.id),
                          ),
                      ],
                    ),
                  ),
                if (data.fetchedAt case final fetched?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      l10n.playHistoryFetched(formatGigDate(context, fetched)),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (upcoming.isNotEmpty) ...[
                  SectionHeader(l10n.setsUpcoming),
                  for (final s in upcoming) _OtherSetTile(set: s, data: data),
                ],
                if (past.isNotEmpty) ...[
                  SectionHeader(l10n.setsPast(past.length)),
                  for (final s in past) _OtherSetTile(set: s, data: data),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OtherSetTile extends StatelessWidget {
  const _OtherSetTile({required this.set, required this.data});

  final OtherBandSet set;
  final OtherBandSets data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final band = data.band(set.bandId)?.name ?? '';
    final route = GoRouterState.of(context).uri.path;
    return ListTile(
      key: ValueKey('other-set-${set.id}'),
      leading: const Icon(Icons.queue_music),
      title: Text(set.name, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          band,
          formatSetDates(context, set.dates),
          ?set.venue,
          l10n.itemCount(set.items.length),
        ].join(' · '),
      ),
      onTap: () => context.push<void>('$route/${Uri.encodeComponent(set.id)}'),
    );
  }
}

/// A set of another band of the organization, read-only (ADR-0081 §5):
/// its markers and songs with the key, tempo and sequence they sound with.
/// No live mode: it is not the viewer's gig.
class OtherBandSetScreen extends ConsumerWidget {
  const OtherBandSetScreen({
    super.key,
    required this.band,
    required this.setId,
  });

  final BandView band;
  final String setId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(otherBandSetsProvider(band.organizationId ?? ''));
    final set = value.value?.set(setId);
    return Scaffold(
      appBar: AppBar(
        title: Text(set?.name ?? l10n.otherBandSets),
        actions: [
          if (set != null)
            IconButton(
              key: const Key('other-set-copy'),
              tooltip: l10n.otherBandSetCopy,
              icon: const Icon(Icons.copy_all_outlined),
              onPressed: () => copyOtherBandSet(context, ref, band, set),
            ),
        ],
      ),
      body: AsyncBody(
        value: value,
        data: (data) {
          if (set == null) {
            return EmptyState(
              icon: Icons.queue_music,
              message: l10n.otherBandSetGone,
            );
          }
          final theme = Theme.of(context);
          final bandName = data.band(set.bandId)?.name ?? '';
          return PageWidth(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    [
                      bandName,
                      formatSetDates(context, set.dates),
                      ?set.venue,
                    ].join(' · '),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.otherBandSetReadOnly(bandName),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final (i, item) in set.items.indexed)
                  item.isSong
                      ? _SongRow(
                          // Songs are numbered on their own, as in the set.
                          index: set.items
                              .take(i)
                              .where((x) => x.isSong)
                              .length,
                          set: set,
                          item: item,
                          data: data,
                        )
                      : ListTile(
                          key: ValueKey('other-item-${item.id}'),
                          leading: Icon(markerIconData(item.icon)),
                          title: Text(
                            markerTitle(l10n, item.icon, item.note),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A song of a set of another band: title, key, tempo and sequence. The
/// key is marked "≈" when it is derived from today's song and arrangement.
class _SongRow extends ConsumerWidget {
  const _SongRow({
    required this.index,
    required this.set,
    required this.item,
    required this.data,
  });

  final int index;
  final OtherBandSet set;
  final OtherBandSetItem item;
  final OtherBandSets data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notation = ref.watch(settingsProvider.select((s) => s.notation));
    final song = item.songId == null
        ? null
        : ref.watch(songProvider(item.songId!)).value;
    final resolved = data.valuesOf(set, item, song);
    final values = resolved?.values;
    final key = values?.parsedKey?.format(notation) ?? values?.key;
    final sequence = values?.sequence;
    final details = [
      if (key != null) (resolved!.approximate ? '≈ $key' : key),
      if (values?.tempo case final tempo?) l10n.bpm(tempo),
    ];
    return ListTile(
      key: ValueKey('other-item-${item.id}'),
      leading: CircleAvatar(
        radius: 14,
        backgroundColor: scheme.surfaceContainerHighest,
        child: Text('${index + 1}', style: theme.textTheme.labelMedium),
      ),
      title: Text(
        song?.title ?? l10n.songMissing,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: details.isEmpty && sequence == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (details.isNotEmpty) Text(details.join(' · ')),
                if (sequence != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: SongSequenceView(
                      cp.parseSequence(sequence),
                      compact: true,
                    ),
                  ),
              ],
            ),
      onTap: song == null
          ? null
          : () => context.push<void>(AppPaths.song(song.id)),
    );
  }
}

/// The bands of [band]'s organization the person may plan sets in, where a
/// copy of a set of another band can go (ADR-0081 §6); [band] first.
List<BandView> copyTargets(List<BandView> bands, BandView band) => [
  band,
  for (final b in bands)
    if (b.id != band.id &&
        !b.isLocal &&
        !b.substitute &&
        b.organizationId == band.organizationId &&
        b.canManageSets)
      b,
];

/// Copies [set] of another band as a new set (ADR-0081 §6) into [band] or,
/// when the person plans sets in several bands of the organization, into
/// the band they choose; then opens the copy in that band.
Future<void> copyOtherBandSet(
  BuildContext context,
  WidgetRef ref,
  BandView band,
  OtherBandSet set,
) async {
  final l10n = AppLocalizations.of(context);
  final targets = copyTargets(
    ref.read(bandsProvider).value ?? const <BandView>[],
    band,
  );
  final target = targets.length == 1
      ? targets.single
      : await showDialog<BandView>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(l10n.otherBandSetCopyTo),
            children: [
              for (final b in targets)
                SimpleDialogOption(
                  key: ValueKey('copy-to-${b.id}'),
                  onPressed: () => Navigator.pop(context, b),
                  child: Text(b.name),
                ),
            ],
          ),
        );
  if (target == null || !context.mounted) return;
  final id = await SetRepository(
    ref.read(databaseProvider),
    ref.read(attachmentStorageProvider),
    bandId: target.id,
    userId: ref.read(authProvider)?.id,
  ).copyFromOtherBand(set);
  if (target.id != ref.read(currentBandIdProvider)) {
    await ref.read(selectedBandIdProvider.notifier).select(target.id);
  }
  if (!context.mounted) return;
  showMessage(context, l10n.otherBandSetCopied(target.name));
  context.go(AppPaths.set(id));
}
