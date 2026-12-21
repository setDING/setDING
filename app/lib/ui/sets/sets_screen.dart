import '../../data/set_dates.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../data/band_providers.dart';
import '../../data/database.dart';
import '../../data/set_providers.dart';
import '../../data/set_repository.dart';
import '../../data/trash_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/sets/sets_tab_providers.dart';
import 'lineup_view.dart';
import '../account/sync_refresh.dart';
import '../bands/band_switcher.dart';
import '../bands/no_band_hint.dart';
import '../songs/chordpro_problems_badge.dart';
import '../songs/song_attention.dart' show songToReviewIcon;
import '../songs/song_list.dart' show songListTwoColumnWidth;
import '../theme.dart';
import '../widgets/breakpoint_builder.dart';
import '../widgets/dialogs.dart';
import 'set_archive_dialogs.dart';
import 'set_screen.dart';
import '../widgets/section_header.dart';
import 'sync_stale_banner.dart';
import '../routes.dart';

/// Minimum width for showing the list of sets and the selected set side by
/// side (#266); the same as for the song list's two columns.
const setsMasterDetailWidth = songListTwoColumnWidth;

/// Width of the list of sets next to the selected set.
const _listPaneWidth = 400.0;

/// List of sets (setlists), grouped by gig date (#265).
///
/// From [setsMasterDetailWidth] on, the selected set ([selectedSetProvider],
/// by default the next gig) is shown next to the list, and the list keeps
/// its width also without sets; narrower screens open a set as its own page.
///
/// The past sets start collapsed ([pastSetsCollapsedProvider], #282).
/// Collapsing only hides their cards: a selected past set stays shown next
/// to the list, and selecting one (e.g. a new set with a past date) does not
/// expand the section, so the stored choice always wins.
class SetsScreen extends ConsumerWidget {
  const SetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(setsProvider).value ?? const <SetSummary>[];
    final selected = ref.watch(selectedSetProvider);
    return BreakpointBuilder(
      select: (constraints) => constraints.maxWidth >= setsMasterDetailWidth,
      builder: (context, wide) {
        if (!wide) return const _SetsPane(wide: false);
        // The split stays without sets (and while they load), so the app
        // bar actions do not jump to the right edge (#1939).
        final shown = shownSetId(list, selected, today: _today());
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _listPaneWidth,
              child: _SetsPane(wide: true, shown: shown),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: shown == null
                  ? const Scaffold(key: Key('sets-no-detail'))
                  : SetScreen(
                      key: ValueKey(shown),
                      setId: shown,
                      embedded: true,
                    ),
            ),
          ],
        );
      },
    );
  }
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// The set shown next to the list: [selected] while it is in [sets],
/// otherwise the next gig, or the first set in the order of the list; null
/// without sets.
String? shownSetId(
  List<SetSummary> sets,
  String? selected, {
  required DateTime today,
}) {
  if (selected != null && sets.any((s) => s.set.id == selected)) {
    return selected;
  }
  final groups = groupSets(sets, today);
  return [
    ...groups.upcoming,
    ...groups.undated,
    ...groups.past,
  ].firstOrNull?.set.id;
}

/// The list of sets with its app bar; on [wide] screens it stands next to
/// the set [shown] (null without sets); on narrow screens a set opens as a
/// page.
class _SetsPane extends ConsumerWidget {
  const _SetsPane({required this.wide, this.shown});

  final bool wide;
  final String? shown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sets = ref.watch(setsProvider);
    final band = ref.watch(currentBandProvider);
    // How many deleted sets the band's trash holds (ADR-0043, #888).
    final trashed = band.canManageSets
        ? ref.watch(trashedSetsProvider(band.id)).value?.length ?? 0
        : 0;

    if (!ref.watch(hasCurrentBandProvider)) {
      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.navSets),
          actions: const [BandSwitcher()],
        ),
        body: const NoBandHint(),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navSets),
        actions: [
          // The band's repertoire from its past sets (ADR-0046). An icon
          // button rather than a ⋮ menu: next to the open set's own ⋮ on
          // wide screens, a second one was mistaken for it (#882).
          // Not for a substitute, who sees only some sets (ADR-0061).
          if (!band.substitute)
            IconButton(
              key: const Key('sets-repertoire'),
              tooltip: l10n.repertoire,
              icon: const Icon(Icons.leaderboard_outlined),
              onPressed: () => context.push<void>(AppPaths.repertoire(band.id)),
            ),
          // The sets of the other bands of the organization, read-only, for
          // band leaders and set planners (ADR-0081).
          if (band.canSeeOtherBandSets)
            IconButton(
              key: const Key('sets-other-bands'),
              tooltip: l10n.otherBandSets,
              icon: const Icon(Icons.groups_outlined),
              onPressed: () =>
                  context.push<void>(AppPaths.otherBandSets(band.id)),
            ),
          const BandSwitcher(),
        ],
      ),
      floatingActionButton: !band.canManageSets
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: () async {
                // ADR-0043 §1b: whoever may create sets may import one.
                final id = await showSetDialog(
                  context,
                  ref,
                  onImport: () => pickSetArchive(context, bandId: band.id),
                );
                if (id != null && context.mounted) {
                  await openSet(context, ref, id, wide: wide);
                }
              },
              icon: const Icon(Icons.add),
              label: Text(l10n.newSet),
            ),
      body: AsyncBody(
        value: sets,
        data: (list) {
          // ADR-0043: whoever may delete sets may restore them. The trash
          // is a small link at the end of the list (#882), only while it
          // holds sets (#888); without sets, under the empty state, so
          // deleted sets can still be brought back.
          final trash = band.canManageSets ? trashed : null;
          if (list.isEmpty) {
            return SyncRefresh(
              scrollable: false,
              child: EmptyState(
                icon: Icons.queue_music,
                message: l10n.setsEmpty,
                action: trash == null || trash == 0
                    ? null
                    : _TrashLink(bandId: band.id, count: trash),
              ),
            );
          }
          final today = _today();
          final groups = groupSets(list, today);
          final pastCollapsed = ref.watch(pastSetsCollapsedProvider);
          Widget card(SetSummary s, {DateTime? nextGigFrom}) => _SetCard(
            summary: s,
            nextGigFrom: nextGigFrom,
            selected: s.set.id == shown,
            onTap: () => openSet(context, ref, s.set.id, wide: wide),
          );
          final rows = <Widget>[
            const SyncStaleBanner(),
            if (groups.upcoming.isNotEmpty) ...[
              _SectionHeader(l10n.setsUpcoming),
              for (final (i, s) in groups.upcoming.indexed)
                card(s, nextGigFrom: i == 0 ? today : null),
            ],
            if (groups.undated.isNotEmpty) ...[
              _SectionHeader(l10n.setsUndated),
              for (final s in groups.undated) card(s),
            ],
            if (groups.past.isNotEmpty) ...[
              _SectionHeader(
                l10n.setsPast(groups.past.length),
                collapsed: pastCollapsed,
                onToggle: () =>
                    ref.read(pastSetsCollapsedProvider.notifier).toggle(),
              ),
              if (!pastCollapsed)
                for (final s in groups.past) card(s),
            ],
            if (trash != null && trash > 0)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: _TrashLink(bandId: band.id, count: trash),
                ),
              ),
          ];
          return SyncRefresh(
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
              itemCount: rows.length,
              itemBuilder: (context, i) => rows[i],
            ),
          );
        },
      ),
    );
  }
}

/// The quiet link to the band's deleted sets (#888), with their [count].
class _TrashLink extends StatelessWidget {
  const _TrashLink({required this.bandId, required this.count});

  final String bandId;
  final int count;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('sets-trash'),
    icon: const Icon(Icons.delete_outline, size: 18),
    label: Text(AppLocalizations.of(context).trashWithCount(count)),
    onPressed: () => context.push<void>(AppPaths.setsTrash(bandId)),
  );
}

/// Selects the set [setId]; on narrow screens (not [wide]) it also opens as
/// its own page.
Future<void> openSet(
  BuildContext context,
  WidgetRef ref,
  String setId, {
  required bool wide,
}) async {
  ref.read(selectedSetProvider.notifier).select(setId);
  if (wide) return;
  await context.push<void>(AppPaths.set(setId));
}

/// Header of a section of the sets list; the past sets can be collapsed
/// with a tap ([onToggle]).
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label, {this.collapsed = false, this.onToggle});

  final String label;
  final bool collapsed;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final text = Text(label, style: SectionHeader.style(context));
    final onToggle = this.onToggle;
    if (onToggle == null) {
      return SectionHeader(
        label,
        key: const ValueKey('set-section-header'),
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
      );
    }
    return Semantics(
      header: true,
      child: InkWell(
        key: const ValueKey('set-section-past'),
        borderRadius: BorderRadius.circular(8),
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 0, 0),
          child: Row(
            children: [
              Expanded(child: text),
              Tooltip(
                message: collapsed ? l10n.showPastSets : l10n.hidePastSets,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    collapsed ? Icons.expand_more : Icons.expand_less,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetCard extends ConsumerWidget {
  const _SetCard({
    required this.summary,
    required this.onTap,
    this.nextGigFrom,
    this.selected = false,
  });

  final SetSummary summary;
  final VoidCallback onTap;

  /// Set for the next gig, highlighted with the days from this day on.
  final DateTime? nextGigFrom;

  /// Shown next to the list (wide screens).
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final set = summary.set;
    final missing = ref.watch(offlineMissingProvider(set.id)).value ?? 0;
    // Songs with ChordPro problems, for who prepares the sets (#314).
    final problems = ref.watch(currentBandProvider).canManageSets
        ? (ref.watch(problemSongCountsProvider).value?[set.id] ?? 0)
        : 0;
    final details = [
      if (set.gigDate != null) formatSetDates(context, set.dates),
      if (set.venue != null) set.venue!,
      l10n.itemCount(summary.itemCount),
    ].join(' · ');
    // Songs of an upcoming gig not checked yet or reported (ADR-0060).
    final reviewSongs = set.nextDate(_today()) != null
        ? (ref.watch(reviewSongCountsProvider).value?[set.id] ?? 0)
        : 0;
    final next = nextGigFrom;
    final date = next == null ? set.gigDate : set.nextDate(next);
    // A lineup of its own and whether the user plays the set (ADR-0061).
    final lineup = ref.watch(setLineupProvider(set.id));

    return Card(
      key: next == null ? null : const ValueKey('next-gig'),
      color: next == null ? null : colors.primaryContainer,
      shape: !selected
          ? null
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colors.primary, width: 2),
            ),
      child: ListTile(
        key: ValueKey('set-${set.id}'),
        selected: selected,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        textColor: next == null ? null : colors.onPrimaryContainer,
        leading: CircleAvatar(
          backgroundColor: next == null ? null : colors.primary,
          foregroundColor: next == null ? null : colors.onPrimary,
          child: Icon(next == null ? Icons.queue_music : Icons.event),
        ),
        title: next == null || date == null
            ? Text(set.name)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l10n.nextGig} · ${l10n.gigInDays(daysBetween(next, date))}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(set.name),
                ],
              ),
        subtitle: lineup == null || (!lineup.custom && lineup.plannedForMe)
            ? Text(details)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(details),
                  if (lineup.custom)
                    Text(
                      '${l10n.lineup}: ${lineupNames(l10n, lineup)}',
                      key: const ValueKey('set-card-lineup'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (!lineup.plannedForMe)
                    const NotPlannedLabel(
                      key: ValueKey('set-card-not-planned'),
                    ),
                ],
              ),
        trailing: missing == 0 && problems == 0 && reviewSongs == 0
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (reviewSongs > 0)
                    Tooltip(
                      key: const ValueKey('set-review'),
                      message: l10n.setReviewHint(reviewSongs),
                      child: Icon(
                        songToReviewIcon,
                        semanticLabel: l10n.setReviewHint(reviewSongs),
                      ),
                    ),
                  if (problems > 0)
                    ChordProProblemsBadge(
                      key: const ValueKey('set-problems'),
                      message: l10n.setChordProProblemsTooltip(problems),
                    ),
                  if (missing > 0) OfflineMissingBadge(missing: missing),
                ],
              ),
        onTap: onTap,
      ),
    );
  }
}

/// Shown on a set whose songs are not all available offline (ADR-0001):
/// an icon and a short text, so it is understood without a tooltip. Offline
/// ready sets show nothing: a mark that is almost always there is not
/// noticed (#744).
class OfflineMissingBadge extends StatelessWidget {
  const OfflineMissingBadge({super.key, required this.missing});

  /// Song items of the set that are not available offline.
  final int missing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // A warning, not an error (ui-design.md §2), like ChordPro problems.
    final color = StatusColors.of(context).warning;
    return Tooltip(
      key: const ValueKey('offline-missing'),
      message: l10n.offlineMissingTooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(Icons.cloud_off_outlined, color: color, size: 20),
          Text(
            l10n.offlineMissing(missing),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// Calendar days from [from] to [to] (0 for the same day), independent of
/// the time of day and daylight saving time.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String formatGigDate(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
        .format(date);

/// The date of a set with its time of day, when it has one (#1838), e.g.
/// "20 Dec 2026, 09:30".
String formatSetDate(BuildContext context, DateTime date) {
  final day = formatGigDate(context, date);
  if (!hasGigTime(date)) return day;
  return '$day, ${formatGigTime(context, date)}';
}

/// Every date of a set (ADR-0088): each day once, its times listed, e.g.
/// "20 Dec 2026, 9:30 AM and 11:00 AM"; days apart with "; ".
String formatSetDates(BuildContext context, List<DateTime> dates) {
  if (dates.length <= 1) {
    return dates.isEmpty ? '' : formatSetDate(context, dates.single);
  }
  final l10n = AppLocalizations.of(context);
  String and(List<String> parts) => parts.length == 1
      ? parts.single
      : l10n.listAnd(parts.sublist(0, parts.length - 1).join(', '), parts.last);
  final days = <DateTime, List<DateTime>>{};
  for (final d in dates) {
    days.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(d);
  }
  return [
    for (final MapEntry(key: day, value: times) in days.entries)
      times.length == 1
          ? formatSetDate(context, times.single)
          : '${formatGigDate(context, day)}, '
                '${and([for (final t in times) formatGigTime(context, t)])}',
  ].join('; ');
}

/// The time of day of [date] as the device writes it.
String formatGigTime(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// Creates or edits a set. Returns the set ID, or null if cancelled.
///
/// A new set offers [onImport] as a secondary action ("Import from file"):
/// the dialog closes and [onImport] runs instead.
Future<String?> showSetDialog(
  BuildContext context,
  WidgetRef ref, {
  SetlistEntry? existing,
  VoidCallback? onImport,
}) => showDialog<String>(
  context: context,
  builder: (_) => _SetDialog(existing: existing, onImport: onImport),
);

class _SetDialog extends ConsumerStatefulWidget {
  const _SetDialog({this.existing, this.onImport});

  final SetlistEntry? existing;
  final VoidCallback? onImport;

  @override
  ConsumerState<_SetDialog> createState() => _SetDialogState();
}

/// One date of a set in the dialog: the day and the optional time of day.
class _GigDate {
  _GigDate(this.day, [this.time]);

  factory _GigDate.of(DateTime date) =>
      _GigDate(date, hasGigTime(date) ? TimeOfDay.fromDateTime(date) : null);

  DateTime day;
  TimeOfDay? time;

  DateTime get value =>
      gigDateAt(day, hour: time?.hour ?? 0, minute: time?.minute ?? 0);
}

/// At most this many dates per set; the server takes 20 further ones
/// (ADR-0088).
const _maxSetDates = 21;

class _SetDialogState extends ConsumerState<_SetDialog> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _venue = TextEditingController(text: widget.existing?.venue ?? '');

  /// Set when Save is pressed without a name, so the dialog says why it
  /// stays open (#1926).
  bool _nameMissing = false;

  /// The dates of the set (ADR-0088), the first one first; empty for none.
  /// Each has an optional time of day (#1838).
  late final _dates = [
    for (final d in widget.existing?.dates ?? const <DateTime>[])
      _GigDate.of(d),
  ];

  @override
  void dispose() {
    _name.dispose();
    _venue.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameMissing = true);
      return;
    }
    final repo = ref.read(setRepositoryProvider);
    final existing = widget.existing;
    final dates = [for (final d in _dates) d.value];
    final gigDate = dates.firstOrNull;
    final extraDates = dates.skip(1).toList();
    if (existing == null) {
      final id = await repo.createSet(
        name: name,
        gigDate: gigDate,
        extraDates: extraDates,
        venue: _venue.text,
      );
      if (mounted) Navigator.pop(context, id);
    } else {
      await repo.updateSet(
        existing.id,
        name: name,
        gigDate: gigDate,
        extraDates: extraDates,
        venue: _venue.text,
      );
      if (mounted) Navigator.pop(context, existing.id);
    }
  }

  Future<DateTime?> _pickDay(DateTime? initial) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 10),
      helpText: AppLocalizations.of(context).pickDate,
    );
  }

  /// The tiles of the date at [index]: its day and its time of day.
  List<Widget> _dateTiles(BuildContext context, int index) {
    final l10n = AppLocalizations.of(context);
    final date = _dates[index];
    final first = index == 0;
    return [
      ListTile(
        key: first ? null : ValueKey('set-dialog-date-$index'),
        contentPadding: EdgeInsets.zero,
        leading: Icon(first ? Icons.event : Icons.event_repeat),
        title: Text(formatGigDate(context, date.day)),
        trailing: IconButton(
          tooltip: first && _dates.length == 1
              ? l10n.clearDate
              : l10n.removeSetDate,
          icon: const Icon(Icons.clear),
          // Removing the first date moves the next one up (ADR-0088).
          onPressed: () => setState(() => _dates.removeAt(index)),
        ),
        onTap: () async {
          final picked = await _pickDay(date.day);
          if (picked != null) setState(() => date.day = picked);
        },
      ),
      // The time of day, e.g. for several services on one day (#1838).
      ListTile(
        key: first
            ? const Key('set-dialog-time')
            : ValueKey('set-dialog-time-$index'),
        contentPadding: const EdgeInsetsDirectional.only(start: 40),
        leading: const Icon(Icons.schedule),
        title: Text(
          date.time == null ? l10n.noTime : formatGigTime(context, date.value),
        ),
        trailing: date.time == null
            ? null
            : IconButton(
                tooltip: l10n.clearTime,
                icon: const Icon(Icons.clear),
                onPressed: () => setState(() => date.time = null),
              ),
        onTap: () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: date.time ?? const TimeOfDay(hour: 10, minute: 0),
            helpText: l10n.pickTime,
          );
          if (picked != null) setState(() => date.time = picked);
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.existing == null ? l10n.newSet : l10n.editSet),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('set-dialog-name'),
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.setName,
                  errorText: _nameMissing ? l10n.accountFieldRequired : null,
                ),
                textInputAction: TextInputAction.next,
                onChanged: _nameMissing
                    ? (_) => setState(() => _nameMissing = false)
                    : null,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _venue,
                decoration: InputDecoration(labelText: l10n.venue),
              ),
              const SizedBox(height: 8),
              if (_dates.isEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(l10n.noDate),
                  onTap: () async {
                    final picked = await _pickDay(null);
                    if (picked != null) {
                      setState(() => _dates.add(_GigDate(picked)));
                    }
                  },
                ),
              for (var i = 0; i < _dates.length; i++) ..._dateTiles(context, i),
              // Further dates, e.g. a second service (ADR-0088, #1840).
              if (_dates.isNotEmpty && _dates.length < _maxSetDates)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: const Key('set-dialog-add-date'),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.addSetDate),
                    onPressed: () =>
                        setState(() => _dates.add(_GigDate(_dates.last.day))),
                  ),
                ),
              if (widget.existing == null && widget.onImport != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: const Key('set-dialog-import'),
                    icon: const Icon(Icons.file_open_outlined),
                    label: Text(l10n.setImportFromFile),
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onImport!();
                    },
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
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
