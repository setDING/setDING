import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/band_providers.dart';
import '../../data/change_log.dart';
import '../../data/database.dart';
import '../../data/person_name.dart';
import '../../data/storage_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart'
    show nameFormatProvider, sharedPreferencesProvider;
import '../sets/sets_screen.dart' show formatGigTime, openSet;
import '../songs/song_changes_screen.dart' show songChangesIcon;
import '../widgets/day_grouped.dart';
import '../widgets/dialogs.dart';
import '../widgets/page_width.dart';
import '../routes.dart';

/// When this device last showed the overview (ADR-0045): a device
/// setting, never synced. Null on a new installation. The overview marks
/// it when it is left ([markShown]), so the recent changes stay visible
/// while the person looks at them.
class OverviewLastShownNotifier extends Notifier<DateTime?> {
  static const key = 'overviewLastShown';

  @override
  DateTime? build() {
    final ms = ref.watch(sharedPreferencesProvider).getInt(key);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// The overview was shown until [now].
  Future<void> markShown([DateTime? now]) async {
    final at = now ?? DateTime.now();
    state = at;
    await ref
        .read(sharedPreferencesProvider)
        .setInt(key, at.millisecondsSinceEpoch);
  }
}

final overviewLastShownProvider =
    NotifierProvider<OverviewLastShownNotifier, DateTime?>(
      OverviewLastShownNotifier.new,
    );

final changeLogProvider = Provider<ChangeLogRepository>(
  (ref) => ChangeLogRepository(ref.watch(databaseProvider)),
);

/// The changes by other people in the current band and its organization
/// (ADR-0045), one per song or set, newest first: since the overview was
/// last shown, or all of them ([all], the last 30 days).
final recentChangesProvider = StreamProvider.autoDispose
    .family<List<RecentChange>, bool>((ref, all) {
      final band = ref.watch(currentBandProvider);
      if (band.isLocal) return Stream.value(const <RecentChange>[]);
      return ref.watch(changeLogProvider).watch([
        band.id,
        ?band.organizationId,
      ], since: all ? null : ref.watch(overviewLastShownProvider));
    });

/// The name a person is shown by: without a name their e-mail address.
String _shownName(NameFormat format, PersonName person, String? email) {
  final shown = person.format(format);
  return shown.isNotEmpty ? shown : (email ?? '');
}

/// Names of the people of an organization by user ID, from the members
/// stored on this device.
final orgPersonNamesProvider = Provider.autoDispose
    .family<Map<String, String>, String>((ref, organizationId) {
      final format = ref.watch(nameFormatProvider);
      return {
        for (final m
            in ref.watch(orgMembersProvider(organizationId)).value ??
                const <OrgMembershipEntry>[])
          m.userId: _shownName(format, m.person, m.userEmail),
      }..removeWhere((_, n) => n.isEmpty);
    });

/// Names of the people of the current band and its organization by user
/// ID, from the members stored on this device; a person without a name is
/// shown by their e-mail address.
final personNamesProvider = Provider.autoDispose<Map<String, String>>((ref) {
  final band = ref.watch(currentBandProvider);
  final format = ref.watch(nameFormatProvider);
  final org = band.organizationId;
  return {
    if (org != null) ...ref.watch(orgPersonNamesProvider(org)),
    for (final m
        in ref.watch(bandMembersProvider(band.id)).value ??
            const <MembershipEntry>[])
      m.userId: _shownName(format, m.person, m.userEmail),
  }..removeWhere((_, n) => n.isEmpty);
});

/// Entries the overview card shows at most; *Show all* lists all of them.
const recentChangesOnCard = 10;

/// What changed, e.g. "2 songs added, 1 removed, sequence of "Song"
/// changed".
String describeChange(AppLocalizations l10n, RecentChange change) {
  final d = change.details;
  final text = switch (change.kind) {
    ChangeKind.songAdded => l10n.changeSongAdded,
    ChangeKind.songChanged =>
      d.text && d.pdf
          ? l10n.changeSongTextAndAttachment
          : d.pdf
          ? l10n.changeSongAttachment
          : l10n.changeSongText,
    ChangeKind.setAdded => l10n.changeNewSet,
    ChangeKind.setChanged => [
      if (d.added > 0) l10n.changeSetAdded(d.added),
      if (d.removed > 0)
        d.added > 0
            ? l10n.changeSetAlsoRemoved(d.removed)
            : l10n.changeSetRemoved(d.removed),
      if (d.sequences.isNotEmpty)
        l10n.changeSetSequence(
          d.sequences.map((t) => l10n.changeQuoted(t)).join(', '),
        ),
    ].join(', '),
  };
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}

/// One change: the song or set, what changed and who changed it. Opens
/// the song or set.
class RecentChangeTile extends ConsumerWidget {
  const RecentChangeTile(this.change, {super.key, this.showTime = false});

  final RecentChange change;

  /// With the time of the change and, for a song, a button that opens its
  /// change history (ADR-0092): the full list, which names the days.
  final bool showTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = ref.watch(
      personNamesProvider.select((names) => names[change.userId]),
    );
    final subtitle = [
      describeChange(l10n, change),
      if (name != null) l10n.changeBy(name),
      if (showTime) formatGigTime(context, change.at),
    ].join(' · ');
    final isSet = change.kind.isSet;
    return ListTile(
      key: ValueKey('recent-change-${change.recordId}'),
      leading: Icon(switch (change.kind) {
        ChangeKind.songAdded => Icons.library_add_outlined,
        ChangeKind.songChanged => Icons.edit_note,
        ChangeKind.setChanged => Icons.queue_music,
        ChangeKind.setAdded => Icons.playlist_add,
      }),
      title: Text(change.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle),
      trailing: showTime && !isSet
          ? IconButton(
              key: ValueKey('recent-change-history-${change.recordId}'),
              tooltip: l10n.songChanges,
              icon: const Icon(songChangesIcon),
              onPressed: () =>
                  context.push<void>(AppPaths.songChanges(change.recordId)),
            )
          : null,
      onTap: () => isSet
          ? openSet(context, ref, change.recordId, wide: false)
          : context.push<void>(AppPaths.song(change.recordId)),
    );
  }
}

/// All changes by other people of the last 30 days (*Show all*).
class RecentChangesScreen extends ConsumerWidget {
  const RecentChangesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final changes = ref.watch(recentChangesProvider(true)).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.overviewRecentChanges)),
      body: changes == null
          ? const SizedBox.shrink()
          : changes.isEmpty
          ? EmptyState(icon: Icons.history, message: l10n.recentChangesEmpty)
          : PageWidth(
              child: ListView.builder(
                key: const Key('recent-changes-list'),
                itemCount: changes.length,
                itemBuilder: (context, i) => DayGrouped(
                  day: changes[i].at,
                  previous: i == 0 ? null : changes[i - 1].at,
                  child: RecentChangeTile(changes[i], showTime: true),
                ),
              ),
            ),
    );
  }
}
