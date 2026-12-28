import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/band_providers.dart';
import '../../data/band_view.dart';
import '../../data/play_history.dart';
import '../../data/play_history_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../bands/bands_screen.dart' show runBandAction;
import '../songs/language_versions.dart' show versionName;
import '../widgets/dialogs.dart';
import '../widgets/menu_padding.dart';
import '../widgets/section_header.dart';
import 'sets_screen.dart' show formatGigDate;
import '../widgets/page_width.dart';
import '../routes.dart';

/// The thresholds offered for "not played for a while", in months.
const staleAfterChoices = [1, 2, 3, 4, 6, 9, 12, 18, 24, 36];

/// How many songs the played songs show before "Show all".
const _shortList = 10;

/// The repertoire of [band] (ADR-0046): the songs it played most or least in
/// a period, the songs it has not played for a while and the songs of its
/// library it never played, from the past sets. Another band of the
/// organization, or all of them together, can be chosen instead (#1802).
/// The versions of a song are summed up and listed below it (#1974).
/// Opened from the sets tab.
class RepertoireScreen extends ConsumerStatefulWidget {
  const RepertoireScreen({super.key, required this.band});

  final BandView band;

  @override
  ConsumerState<RepertoireScreen> createState() => _RepertoireScreenState();
}

class _RepertoireScreenState extends ConsumerState<RepertoireScreen> {
  /// The band shown; null for the whole organization.
  late String? _bandId = widget.band.id;
  PlayPeriod _period = PlayPeriod.lastYear(DateTime.now());
  bool _ascending = false;
  bool _showAll = false;

  Future<void> _choosePeriod(Repertoire repertoire) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstYear = [
      now.year - 10,
      ...repertoire.years,
      // Chosen for another band, which played longer ago.
      ?_period.from?.year,
    ].reduce((a, b) => a < b ? a : b);
    final from = _period.from, to = _period.to;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(firstYear),
      lastDate: today,
      initialDateRange: from == null
          ? null
          : DateTimeRange(
              start: from,
              end: to == null || to.isAfter(today) ? today : to,
            ),
      helpText: AppLocalizations.of(context).repertoirePeriod,
    );
    if (picked == null || !mounted) return;
    setState(() => _period = PlayPeriod.range(picked.start, picked.end));
  }

  Future<void> _chooseThreshold(BandView band) async {
    final l10n = AppLocalizations.of(context);
    final months = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.repertoireThreshold),
        children: [
          for (final value in [0, ...staleAfterChoices])
            SimpleDialogOption(
              key: ValueKey('stale-after-$value'),
              onPressed: () => Navigator.pop(context, value),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: value == band.staleAfterSetting
                        ? const Icon(Icons.check, size: 20)
                        : null,
                  ),
                  Text(
                    value == 0
                        ? l10n.repertoireDefault(
                            BandView.defaultStaleAfterMonths,
                          )
                        : l10n.repertoireMonths(value),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (months == null || months == band.staleAfterSetting || !mounted) return;
    await runBandAction(
      context,
      () => ref.read(bandServiceProvider).setStaleAfterMonths(band.id, months),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final home = widget.band;
    final organizationId = home.organizationId;
    // The user's bands of the organization have their sets on the device; a
    // substitute has only some of them (ADR-0061).
    final own = [
      for (final b in ref.watch(bandsProvider).value ?? const <BandView>[])
        if (b.libraryId == home.libraryId && !b.substitute) b,
    ];
    final bands = organizationId == null
        ? const <({String id, String name})>[]
        : ([
            for (final b in own) (id: b.id, name: b.name),
            for (final b
                in ref.watch(orgPlayBandsProvider(organizationId)).value ??
                    const <({String id, String name})>[])
              if (!own.any((o) => o.id == b.id)) b,
          ]..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          ));
    // The band as it is now, e.g. after its threshold changed; null for the
    // organization and for bands the user does not belong to.
    final band =
        own.where((b) => b.id == _bandId).firstOrNull ??
        (_bandId == home.id ? home : null);
    final wholeOrg = _bandId == null;
    // What the server summed up at the last sync, not the own sets.
    final fromServer = band == null;
    final repertoire = ref.watch(
      fromServer
          ? orgRepertoireProvider((organization: home.libraryId, band: _bandId))
          : repertoireProvider((band: band.id, library: band.libraryId)),
    );
    final fetched = fromServer
        ? ref.watch(orgPlaysFetchedProvider(home.libraryId))
        : null;
    final months = band?.staleAfterMonths ?? BandView.defaultStaleAfterMonths;
    final name = wholeOrg
        ? home.organizationName
        : band?.name ??
              bands.where((b) => b.id == _bandId).firstOrNull?.name ??
              '';

    return Scaffold(
      appBar: AppBar(
        title: Text(name.isEmpty ? l10n.repertoire : l10n.repertoireOf(name)),
        actions: [
          if (band != null && band.canSetStaleAfter)
            IconButton(
              key: const Key('repertoire-threshold'),
              tooltip: l10n.repertoireThreshold,
              icon: const Icon(Icons.timer_outlined),
              onPressed: () => _chooseThreshold(band),
            ),
        ],
      ),
      body: AsyncBody(
        value: repertoire,
        data: (r) {
          final songs = r.played(_period, ascending: _ascending);
          final shown = _showAll ? songs : songs.take(_shortList);
          final max = songs.fold(0, (m, s) => s.count > m ? s.count : m);
          final stale = r.notPlayedFor(months);
          final never = r.neverPlayed;
          final played = r.songs.any((s) => s.total > 0);
          final loaded =
              !fromServer ||
              (r.complete && (fetched!.isLoading || fetched.value != null));
          return PageWidth(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (bands.length > 1)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _ChoiceChip<String?>(
                      key: const Key('repertoire-scope'),
                      tooltip: l10n.repertoireScope,
                      icon: wholeOrg
                          ? Icons.corporate_fare
                          : Icons.groups_outlined,
                      label: wholeOrg ? l10n.repertoireAllBands : name,
                      selected: _bandId,
                      choices: [
                        (null, l10n.repertoireAllBands),
                        for (final b in bands) (b.id, b.name),
                      ],
                      dividerAfter: const {0},
                      onSelected: (id) => setState(() {
                        _bandId = id;
                        _showAll = false;
                      }),
                    ),
                  ),
                if (!loaded)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      l10n.libraryUsageNotLoaded,
                      key: const Key('repertoire-not-loaded'),
                      style: theme.textTheme.bodyLarge,
                    ),
                  )
                else ...[
                  if (fetched?.value case final date?)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        l10n.playHistoryFetched(formatGigDate(context, date)),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (!played)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        wholeOrg
                            ? l10n.repertoireEmptyOrg
                            : l10n.repertoireEmpty,
                        key: const Key('repertoire-empty'),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  _Section(
                    key: const Key('repertoire-most-played'),
                    title: _ascending
                        ? l10n.repertoireLeastPlayed
                        : l10n.repertoireMostPlayed,
                    trailing: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PeriodChip(
                          period: _period,
                          years: r.years,
                          onSelected: (period) => setState(() {
                            _period = period;
                            _showAll = false;
                          }),
                          onChooseRange: () => _choosePeriod(r),
                        ),
                        _ChoiceChip<bool>(
                          key: const Key('repertoire-sort'),
                          tooltip: l10n.sortSongs,
                          icon: Icons.sort,
                          label: _ascending
                              ? l10n.repertoireLeastPlayed
                              : l10n.repertoireMostPlayed,
                          selected: _ascending,
                          choices: [
                            (false, l10n.repertoireMostPlayed),
                            (true, l10n.repertoireLeastPlayed),
                          ],
                          onSelected: (v) => setState(() => _ascending = v),
                        ),
                      ],
                    ),
                    children: [
                      if (songs.isEmpty) _None(l10n.repertoireNone),
                      for (final work in shown) ...[
                        _MostPlayedTile(
                          key: ValueKey('most-played-${work.song.songId}'),
                          songId: work.song.songId,
                          title: work.song.title,
                          count: work.count,
                          max: max,
                        ),
                        for (final (v, name) in _versions(l10n, work))
                          _MostPlayedTile(
                            key: ValueKey('played-version-${v.song.songId}'),
                            songId: v.song.songId,
                            title: name,
                            count: v.count,
                            max: max,
                            version: true,
                          ),
                      ],
                      if (songs.length > shown.length)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            key: const Key('repertoire-show-all'),
                            onPressed: () => setState(() => _showAll = true),
                            child: Text(l10n.playHistoryShowAll(songs.length)),
                          ),
                        ),
                    ],
                  ),
                  _Section(
                    key: const Key('repertoire-stale'),
                    title: l10n.repertoireStale,
                    subtitle: l10n.repertoireStaleHint(months),
                    children: [
                      if (stale.isEmpty) _None(l10n.repertoireNone),
                      for (final work in stale) ...[
                        _SongTile(
                          song: work.song,
                          detail: l10n.songLastPlayed(
                            formatGigDate(context, work.last!),
                          ),
                        ),
                        for (final (v, name) in _versions(l10n, work))
                          _VersionTile(
                            song: v.song,
                            name: name,
                            detail: switch (v.song.last) {
                              null => l10n.repertoireNeverPlayed,
                              final last => l10n.songLastPlayed(
                                formatGigDate(context, last),
                              ),
                            },
                          ),
                      ],
                    ],
                  ),
                  _Section(
                    key: const Key('repertoire-never'),
                    title: '${l10n.repertoireNeverPlayed} (${never.length})',
                    subtitle: wholeOrg
                        ? l10n.repertoireNeverPlayedOrgHint
                        : l10n.repertoireNeverPlayedHint,
                    children: [
                      if (never.isEmpty) _None(l10n.repertoireNone),
                      for (final work in never) ...[
                        _SongTile(song: work.song),
                        for (final (v, name) in _versions(l10n, work))
                          _VersionTile(song: v.song, name: name),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A chip that shows the chosen value and opens a menu to choose another.
class _ChoiceChip<T> extends StatelessWidget {
  const _ChoiceChip({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.selected,
    required this.choices,
    this.dividerAfter = const {},
    required this.onSelected,
  });

  final String tooltip;
  final IconData icon;
  final String label;
  final T selected;
  final List<(T, String)> choices;

  /// The indexes of the choices with a divider below.
  final Set<int> dividerAfter;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    reservedPadding: menuReservedPadding(context),
    menuChildren: [
      for (final (i, (value, text)) in choices.indexed) ...[
        MenuItemButton(
          onPressed: () => onSelected(value),
          leadingIcon: value == selected
              ? const Icon(Icons.check, size: 18)
              : const SizedBox.square(dimension: 18),
          child: Text(text),
        ),
        if (dividerAfter.contains(i)) const Divider(height: 1),
      ],
    ],
    builder: (context, menu, _) => Tooltip(
      message: tooltip,
      child: ActionChip(
        avatar: Icon(icon, size: 18),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    ),
  );
}

/// The period of the played songs: the last 12 months, all time, a year
/// with plays or a range of days.
class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.period,
    required this.years,
    required this.onSelected,
    required this.onChooseRange,
  });

  final PlayPeriod period;
  final List<int> years;
  final ValueChanged<PlayPeriod> onSelected;
  final VoidCallback onChooseRange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // A year chosen for another band stays offered.
    final offered = {
      ...years,
      if (period.kind == PlayPeriodKind.year) period.from!.year,
    }.toList()..sort((a, b) => b.compareTo(a));
    // The range itself is no choice: the last entry picks a new one.
    const range = PlayPeriodKind.range;
    final lastYear = PlayPeriod.lastYear(DateTime.now());
    return _ChoiceChip<PlayPeriod?>(
      key: const Key('repertoire-period'),
      tooltip: l10n.repertoirePeriod,
      icon: Icons.date_range,
      label: switch (period.kind) {
        PlayPeriodKind.lastYear => l10n.repertoireLastYear,
        PlayPeriodKind.all => l10n.repertoireAllTime,
        PlayPeriodKind.year => '${period.from!.year}',
        range =>
          '${formatGigDate(context, period.from!)} – '
              '${formatGigDate(context, period.to!)}',
      },
      selected: switch (period.kind) {
        range => null,
        PlayPeriodKind.lastYear => lastYear,
        _ => period,
      },
      choices: [
        (lastYear, l10n.repertoireLastYear),
        (PlayPeriod.all, l10n.repertoireAllTime),
        for (final year in offered) (PlayPeriod.year(year), '$year'),
        (null, l10n.repertoirePeriodChoose),
      ],
      dividerAfter: {1, if (offered.isNotEmpty) offered.length + 1},
      onSelected: (p) => p == null ? onChooseRange() : onSelected(p),
    );
  }
}

/// A titled part of the repertoire.
class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: SectionHeader.style(context)),
              ),
              ?trailing,
            ],
          ),
          if (subtitle case final text?)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
  }
}

class _None extends StatelessWidget {
  const _None(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

void _open(BuildContext context, String songId) =>
    context.push<void>(AppPaths.song(songId));

/// The versions of [work] with their names (ADR-0077); none for a song
/// without other versions.
List<(SongPlayCount, String)> _versions(
  AppLocalizations l10n,
  WorkPlayStats work,
) {
  if (!work.hasVersions) return const [];
  final songs = [for (final v in work.versions) v.song.song];
  return [
    for (final v in work.versions) (v, versionName(l10n, v.song.song, songs)),
  ];
}

/// How far a version is indented below its song.
const _versionIndent = 24.0;

/// A song with a bar for how often it was played, or one [version] of the
/// song above.
class _MostPlayedTile extends StatelessWidget {
  const _MostPlayedTile({
    super.key,
    required this.songId,
    required this.title,
    required this.count,
    required this.max,
    this.version = false,
  });

  final String songId;
  final String title;
  final int count;
  final int max;
  final bool version;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = version
        ? theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)
        : null;
    return InkWell(
      onTap: () => _open(context, songId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: version ? _versionIndent : 0,
                ),
                child: Text(
                  title,
                  style: style,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: max == 0 ? 0 : count / max,
                  minHeight: version ? 4 : 6,
                  color: version ? scheme.secondary : scheme.primary,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 64,
              child: Text(
                l10n.repertoirePlays(count),
                style: style,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A song with an optional detail line, e.g. when it was played last.
class _SongTile extends StatelessWidget {
  const _SongTile({required this.song, this.detail});

  final SongPlayStats song;
  final String? detail;

  @override
  Widget build(BuildContext context) => ListTile(
    key: ValueKey('repertoire-song-${song.songId}'),
    contentPadding: EdgeInsets.zero,
    dense: true,
    title: Text(song.title),
    subtitle: switch ((song.artist, detail)) {
      (null, null) => null,
      (final artist, final detail) => Text([?artist, ?detail].join(' · ')),
    },
    onTap: () => _open(context, song.songId),
  );
}

/// One version of the song above (#1974), with an optional detail line.
class _VersionTile extends StatelessWidget {
  const _VersionTile({required this.song, required this.name, this.detail});

  final SongPlayStats song;
  final String name;
  final String? detail;

  @override
  Widget build(BuildContext context) => ListTile(
    key: ValueKey('repertoire-version-${song.songId}'),
    contentPadding: const EdgeInsetsDirectional.only(start: _versionIndent),
    dense: true,
    visualDensity: VisualDensity.compact,
    title: Text(name),
    subtitle: detail == null ? null : Text(detail!),
    onTap: () => _open(context, song.songId),
  );
}
