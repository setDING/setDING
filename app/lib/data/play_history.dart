import 'set_dates.dart';

import 'package:chordpro/chordpro.dart' as cp;
import 'package:drift/drift.dart';

import 'database.dart';
import 'outbox.dart';

/// How long after the gig day the values of a set are still frozen
/// (ADR-0046): long enough for the band leader to sync after a weekend of
/// gigs, short enough that a later change of the arrangement is unlikely.
/// Older sets without frozen values are derived from today's arrangement and
/// shown as approximate.
const freezeWindow = Duration(days: 14);

/// The key, tempo and sequence a song item sounds with (ADR-0025, ADR-0046):
/// the song, the band arrangement on top and the set item on top of that.
/// Personal transposition and capo are not part of it.
PlayedValues resolvePlayed({
  required SongEntry song,
  required BandArrangement? arrangement,
  required SetItemEntry item,
}) {
  final base = song.songKey == null ? null : cp.Key.tryParse(song.songKey!);
  return PlayedValues(
    key: base
        ?.transpose((arrangement?.transpose ?? 0) + item.transpose)
        .format(cp.ChordNotation.international),
    tempo: arrangement?.tempo ?? song.tempo,
    sequence: item.sequence ?? arrangement?.sequence ?? song.sequence,
  );
}

/// One play of a song: a date of a set of the band that has been played
/// (ADR-0046, [isPlayedAt]).
class SongPlay {
  const SongPlay({
    required this.setId,
    required this.setName,
    required this.date,
    required this.values,
    required this.approximate,
  });

  final String setId;
  final String setName;
  final DateTime date;
  final PlayedValues values;

  /// Derived from today's song and arrangement, because the set has no
  /// frozen values.
  final bool approximate;
}

/// The plays of one song by one band, newest first.
class SongPlays {
  SongPlays(this.plays, {required DateTime today})
    : _yearAgo = DateTime(today.year - 1, today.month, today.day);

  static final empty = SongPlays(const [], today: DateTime(2000));

  final List<SongPlay> plays;
  final DateTime _yearAgo;

  int get total => plays.length;

  /// Plays in the last 12 months.
  int get lastYear => plays.where((p) => !p.date.isBefore(_yearAgo)).length;

  SongPlay? get last => plays.isEmpty ? null : plays.first;
  SongPlay? get first => plays.isEmpty ? null : plays.last;

  /// The key the band played most often, with how often; on a tie the more
  /// recent one. Null when no play has a key.
  ({cp.Key key, int count})? get mostPlayedKey {
    final counts = <cp.Key, int>{};
    for (final p in plays) {
      final key = p.values.parsedKey;
      if (key != null) counts[key] = (counts[key] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    // Map order is the order of the first play, newest first: a tie keeps
    // the more recent key.
    final best = counts.entries.reduce((a, b) => b.value > a.value ? b : a);
    return (key: best.key, count: best.value);
  }
}

/// The plays of one song by all bands of the organization together, as the
/// server summed them up at the last sync (ADR-0046, #2196): never their sets.
class OrgSongPlays {
  OrgSongPlays(this.bands, {required DateTime today})
    : _yearAgo = DateTime(today.year - 1, today.month, today.day);

  /// The bands that played the song, the most recent first.
  final List<OrgPlay> bands;
  final DateTime _yearAgo;

  /// Plays in total.
  int get total => bands.fold(0, (sum, b) => sum + b.playCount);

  /// Every play with its band, newest first; null when the last sync was
  /// with a server that does not send the dates.
  late final List<({DateTime date, OrgPlay band})>? plays =
      bands.any((b) => b.playDates == null)
      ? null
      : ([
          for (final b in bands)
            for (final date in b.playDates!) (date: date, band: b),
        ]..sort((a, b) {
          final c = b.date.compareTo(a.date);
          return c != 0
              ? c
              : a.band.bandName.toLowerCase().compareTo(
                  b.band.bandName.toLowerCase(),
                );
        }));

  /// Plays in the last 12 months; null when the dates are unknown.
  int? get lastYear => plays?.where((p) => !p.date.isBefore(_yearAgo)).length;

  /// The date of the last play; null when no band played the song.
  DateTime? get last => bands.firstOrNull?.lastPlayed;
}

/// The time the play statistics count the plays of (ADR-0046, #1802):
/// whole days, [from] and [to] included; null is open.
class PlayPeriod {
  const PlayPeriod._(this.kind, this.from, this.to);

  /// Every play.
  static const all = PlayPeriod._(PlayPeriodKind.all, null, null);

  /// The 12 months before [today].
  PlayPeriod.lastYear(DateTime today)
    : this._(
        PlayPeriodKind.lastYear,
        DateTime(today.year - 1, today.month, today.day),
        null,
      );

  /// The calendar year [year].
  PlayPeriod.year(int year)
    : this._(PlayPeriodKind.year, DateTime(year), DateTime(year, 12, 31));

  /// From the day of [from] to the day of [to].
  PlayPeriod.range(DateTime from, DateTime to)
    : this._(
        PlayPeriodKind.range,
        DateTime(from.year, from.month, from.day),
        DateTime(to.year, to.month, to.day),
      );

  final PlayPeriodKind kind;
  final DateTime? from;
  final DateTime? to;

  bool contains(DateTime date) {
    final from = this.from, to = this.to;
    return (from == null || !date.isBefore(from)) &&
        (to == null || date.isBefore(DateTime(to.year, to.month, to.day + 1)));
  }

  @override
  bool operator ==(Object other) =>
      other is PlayPeriod &&
      other.kind == kind &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(kind, from, to);
}

enum PlayPeriodKind { lastYear, all, year, range }

/// How often a band, or all bands of an organization, played one song of
/// the library (ADR-0046).
class SongPlayStats {
  SongPlayStats({required this.song, required this.dates})
    : last = dates.fold(null, (a, b) => a == null || b.isAfter(a) ? b : a);

  final SongEntry song;
  String get songId => song.id;
  String get title => song.title;
  String? get artist => song.artist;

  /// The gig date of every play, one per set, in no particular order.
  final List<DateTime> dates;

  /// The last play; null when the song was never played.
  final DateTime? last;

  /// Plays in total.
  int get total => dates.length;

  /// Plays in [period].
  int playsIn(PlayPeriod period) => dates.where(period.contains).length;
}

/// A song with its plays in the chosen period.
typedef SongPlayCount = ({SongPlayStats song, int count});

/// The plays of a work in a period: all versions of a song (ADR-0053,
/// ADR-0077) summed up, or the one song without other versions. A set with
/// two versions is two plays (#1974).
class WorkPlayStats {
  WorkPlayStats(
    Iterable<SongPlayStats> songs, {
    PlayPeriod period = PlayPeriod.all,
  }) : versions = [for (final s in songs) (song: s, count: s.playsIn(period))]
         ..sort(_mostPlayedFirst);

  /// The versions with their plays in the period, the most played first; on
  /// a tie the one played last, then by title. Never empty.
  final List<SongPlayCount> versions;

  /// The song that names the work: its most played version. No version is
  /// the original (ADR-0053).
  SongPlayStats get song => versions.first.song;

  /// Whether the song has other versions.
  bool get hasVersions => versions.length > 1;

  /// Plays in the period.
  late final int count = versions.fold(0, (sum, v) => sum + v.count);

  /// The last play of any version, also outside the period; null when none
  /// was ever played.
  late final DateTime? last = versions
      .map((v) => v.song.last)
      .nonNulls
      .fold(null, (a, b) => a == null || b.isAfter(a) ? b : a);

  static int _mostPlayedFirst(SongPlayCount a, SongPlayCount b) {
    var c = b.count.compareTo(a.count);
    if (c != 0) return c;
    final x = a.song.last, y = b.song.last;
    c = x == null || y == null
        ? (x == null ? 1 : 0) - (y == null ? 1 : 0)
        : y.compareTo(x);
    return c != 0 ? c : _byTitle(a.song, b.song);
  }

  static int _byTitle(SongPlayStats a, SongPlayStats b) =>
      a.title.toLowerCase().compareTo(b.title.toLowerCase());
}

/// The day [months] months before [today]: a song last played before it
/// counts as not played for a while (ADR-0046).
DateTime staleBefore(DateTime today, int months) =>
    DateTime(today.year, today.month - months, today.day);

/// A repertoire (ADR-0046): the songs of a library with how often and when a
/// band, or all bands of the organization, played them.
class Repertoire {
  Repertoire(this.songs, {required this.today, this.complete = true});

  final List<SongPlayStats> songs;
  final DateTime today;

  /// False when the summary of the last sync has no dates of the plays (a
  /// server before #1802, or no sync since the update of the app).
  final bool complete;

  /// The songs by work: the versions of a song together (#1974).
  late final List<List<SongPlayStats>> _works = () {
    final works = <String, List<SongPlayStats>>{};
    for (final s in songs) {
      works.putIfAbsent(s.song.workId ?? s.songId, () => []).add(s);
    }
    return works.values.toList();
  }();

  /// The works played in [period], the most played first, or with
  /// [ascending] the least played; on a tie the one played more recently
  /// first, then by title.
  List<WorkPlayStats> played(PlayPeriod period, {bool ascending = false}) =>
      [
        for (final w in _works)
          if (WorkPlayStats(w, period: period) case final work
              when work.count > 0)
            work,
      ]..sort((a, b) {
        var c = ascending
            ? a.count.compareTo(b.count)
            : b.count.compareTo(a.count);
        if (c == 0) c = b.last!.compareTo(a.last!);
        return c != 0 ? c : _byTitle(a, b);
      });

  /// The years with a play, the latest first.
  List<int> get years => {
    for (final s in songs)
      for (final d in s.dates) d.year,
  }.toList()..sort((a, b) => b.compareTo(a));

  /// The works the band played, but no version of them for more than
  /// [months] months; the longest ago first.
  List<WorkPlayStats> notPlayedFor(int months) {
    final before = staleBefore(today, months);
    return [
      for (final w in _works)
        if (WorkPlayStats(w) case final work
            when work.last?.isBefore(before) ?? false)
          work,
    ]..sort((a, b) {
      final c = a.last!.compareTo(b.last!);
      return c != 0 ? c : _byTitle(a, b);
    });
  }

  /// The works of the library the band never played in any version, by title.
  List<WorkPlayStats> get neverPlayed => [
    for (final w in _works)
      if (w.every((s) => s.last == null)) WorkPlayStats(w),
  ]..sort(_byTitle);

  static int _byTitle(WorkPlayStats a, WorkPlayStats b) =>
      WorkPlayStats._byTitle(a.song, b.song);
}

/// The song play history of a band (ADR-0046): a song counts as played when
/// it is in a non-deleted set of the band with a date that has been played:
/// two hours after its start time, or the next day for a date without a
/// time ([isPlayedAt], #1902).
/// Computed from the local database, so it works offline.
class PlayHistoryRepository {
  PlayHistoryRepository(this.db);

  final AppDatabase db;

  static DateTime _startOf(DateTime day) =>
      DateTime(day.year, day.month, day.day);

  /// Song items of [bandId] with their set, song and the band's arrangement.
  JoinedSelectStatement<HasResultSet, dynamic> _items(String bandId) {
    final i = db.setItems, l = db.setlists, s = db.songs;
    final a = db.bandArrangements;
    return db.select(i).join([
      innerJoin(l, l.id.equalsExp(i.setId)),
      innerJoin(s, s.id.equalsExp(i.songId)),
      leftOuterJoin(
        a,
        a.bandId.equalsExp(l.bandId) &
            a.songId.equalsExp(i.songId) &
            a.deleted.equals(false),
      ),
    ])..where(
      l.bandId.equals(bandId) &
          l.deleted.equals(false) &
          i.type.equalsValue(SetItemType.song),
    );
  }

  /// The plays of [songId] by [bandId], newest first; a set counts once
  /// per played date (ADR-0088), with its first item of the song.
  Stream<SongPlays> watchSongPlays(
    String bandId,
    String songId, {
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final i = db.setItems, l = db.setlists;
    final q = _items(bandId)
      ..where(i.songId.equals(songId) & l.gigDate.isSmallerThanValue(now))
      ..orderBy([
        OrderingTerm.desc(l.gigDate),
        OrderingTerm.asc(l.name),
        OrderingTerm.asc(i.position),
      ]);
    return q.watch().map((rows) {
      final plays = <SongPlay>[];
      final seen = <String>{};
      for (final row in rows) {
        final set = row.readTable(l);
        if (!seen.add(set.id)) continue;
        final item = row.readTable(i);
        final frozen = item.played;
        final values =
            frozen ??
            resolvePlayed(
              song: row.readTable(db.songs),
              arrangement: row.readTableOrNull(db.bandArrangements),
              item: item,
            );
        for (final date in set.playedDates(now)) {
          plays.add(
            SongPlay(
              setId: set.id,
              setName: set.name,
              date: date,
              values: values,
              approximate: frozen == null,
            ),
          );
        }
      }
      // Newest first, also across the dates of one set (stable for ties).
      final ordered = plays.indexed.toList()
        ..sort((a, b) {
          final c = b.$2.date.compareTo(a.$2.date);
          return c != 0 ? c : a.$1.compareTo(b.$1);
        });
      return SongPlays([for (final (_, p) in ordered) p], today: now);
    });
  }

  /// For each song [bandId] has played: the date of the last play.
  Stream<Map<String, DateTime>> watchLastPlayed(
    String bandId, {
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final i = db.setItems, l = db.setlists;
    final q = db.selectOnly(i).join([innerJoin(l, l.id.equalsExp(i.setId))])
      ..addColumns([i.songId, l.gigDate, l.extraDates])
      ..where(
        l.bandId.equals(bandId) &
            l.deleted.equals(false) &
            i.type.equalsValue(SetItemType.song) &
            i.songId.isNotNull() &
            l.gigDate.isSmallerThanValue(now),
      );
    // The last played date of each song's sets (ADR-0088).
    return q.watch().map((rows) {
      final last = <String, DateTime>{};
      for (final r in rows) {
        final dates = _playedDates(
          r.read(l.gigDate),
          r.readWithConverter(l.extraDates),
          now,
        );
        if (dates.isEmpty) continue;
        final song = r.read(i.songId)!;
        final before = last[song];
        if (before == null || dates.last.isAfter(before)) {
          last[song] = dates.last;
        }
      }
      return last;
    });
  }

  /// The repertoire of [bandId]: every song of [libraryId] with how often
  /// and when the band played it; a set counts once per song.
  Stream<Repertoire> watchRepertoire(
    String bandId,
    String libraryId, {
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final s = db.songs, i = db.setItems, l = db.setlists;
    final q =
        db.select(s).join([
            leftOuterJoin(
              i,
              i.songId.equalsExp(s.id) & i.type.equalsValue(SetItemType.song),
              useColumns: false,
            ),
            leftOuterJoin(
              l,
              l.id.equalsExp(i.setId) &
                  l.bandId.equals(bandId) &
                  l.deleted.equals(false) &
                  l.gigDate.isSmallerThanValue(now),
              useColumns: false,
            ),
          ])
          ..addColumns([l.id, l.gigDate, l.extraDates])
          ..where(s.libraryId.equals(libraryId) & s.deleted.equals(false));
    return q.watch().map((rows) {
      final songs = <String, SongEntry>{};
      // Per song and set, its played dates: each one a play (ADR-0088).
      final plays = <String, Map<String, List<DateTime>>>{};
      for (final row in rows) {
        final song = row.readTable(s);
        songs[song.id] = song;
        final setId = row.read(l.id);
        final sets = plays.putIfAbsent(song.id, () => {});
        if (setId == null) continue;
        final dates = _playedDates(
          row.read(l.gigDate),
          row.readWithConverter(l.extraDates) ?? const [],
          now,
        );
        if (dates.isNotEmpty) sets[setId] = dates;
      }
      return Repertoire([
        for (final song in songs.values)
          SongPlayStats(
            song: song,
            dates: [for (final d in plays[song.id]!.values) ...d],
          ),
      ], today: now);
    });
  }

  /// The repertoire of the organization whose library is [organizationId]:
  /// every song with the plays of all its bands together, or of [bandId]
  /// only, as the server summed them up at the last sync (#1802). Two bands
  /// that play a song on the same day are two plays.
  Stream<Repertoire> watchOrgRepertoire(
    String organizationId, {
    String? bandId,
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final s = db.songs, p = db.orgPlays;
    final q = db.select(s).join([
      leftOuterJoin(
        p,
        p.songId.equalsExp(s.id) &
            p.organizationId.equals(organizationId) &
            (bandId == null ? const Constant(true) : p.bandId.equals(bandId)),
      ),
    ])..where(s.libraryId.equals(organizationId) & s.deleted.equals(false));
    return q.watch().map((rows) {
      final songs = <String, SongEntry>{};
      final dates = <String, List<DateTime>>{};
      var complete = true;
      for (final row in rows) {
        final song = row.readTable(s);
        songs[song.id] = song;
        final of = dates.putIfAbsent(song.id, () => []);
        final play = row.readTableOrNull(p);
        if (play == null) continue;
        if (play.playDates case final played?) {
          of.addAll(played.where((d) => isPlayedAt(d, now)));
        } else {
          complete = false;
        }
      }
      return Repertoire(
        [
          for (final song in songs.values)
            SongPlayStats(song: song, dates: dates[song.id]!),
        ],
        today: now,
        complete: complete,
      );
    });
  }

  /// The bands of [organizationId] that played a song, as of the last sync,
  /// by name.
  Stream<List<({String id, String name})>> watchOrgPlayBands(
    String organizationId,
  ) {
    final p = db.orgPlays;
    final q = db.selectOnly(p, distinct: true)
      ..addColumns([p.bandId, p.bandName])
      ..where(p.organizationId.equals(organizationId))
      ..orderBy([OrderingTerm.asc(p.bandName.lower())]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          (id: r.read(p.bandId)!, name: r.read(p.bandName)!),
      ],
    );
  }

  /// How the bands of the organization other than [exceptBandId] played
  /// [songId], as the server summed it up at the last sync (ADR-0046); the
  /// most recent first; only the dates played by [today] ([isPlayedAt]).
  Stream<List<OrgPlay>> watchOtherBands(
    String songId, {
    String? exceptBandId,
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final q = db.select(db.orgPlays)
      ..where(
        (p) =>
            p.songId.equals(songId) &
            (exceptBandId == null
                ? const Constant(true)
                : p.bandId.equals(exceptBandId).not()),
      )
      ..orderBy([(p) => OrderingTerm.desc(p.lastPlayed)]);
    return q.watch().map(
      (plays) =>
          [for (final p in plays) ?_played(p, now)]
            ..sort((a, b) => b.lastPlayed.compareTo(a.lastPlayed)),
    );
  }

  /// When the plays across the bands of [organizationId] were fetched last;
  /// null before the first sync that fetched them.
  Stream<DateTime?> watchOrgPlaysFetched(String organizationId) =>
      (db.select(db.syncCursors)..where(
            (c) =>
                c.scope.equals(organizationId) &
                c.collection.equals(SyncCollection.orgPlays),
          ))
          .watchSingleOrNull()
          .map(
            (c) => c == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(c.revision * 1000),
          );

  /// The songs of [libraryId] no band of the organization played, by title,
  /// and the number of songs in the library (ADR-0046).
  Stream<({List<SongEntry> unplayed, int total})> watchLibraryUsage(
    String libraryId, {
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final s = db.songs, p = db.orgPlays;
    final q =
        db.select(s).join([
            leftOuterJoin(p, p.songId.equalsExp(s.id), useColumns: false),
          ])
          ..addColumns([p.bandId, p.playDates])
          ..where(s.libraryId.equals(libraryId) & s.deleted.equals(false));
    return q.watch().map((rows) {
      final songs = <String, SongEntry>{};
      final played = <String>{};
      for (final row in rows) {
        final song = row.readTable(s);
        songs[song.id] = song;
        if (row.read(p.bandId) == null) continue;
        final dates = row.readWithConverter(p.playDates);
        if (dates == null || dates.any((d) => isPlayedAt(d, now))) {
          played.add(song.id);
        }
      }
      final unplayed = [
        for (final song in songs.values)
          if (!played.contains(song.id)) song,
      ]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      return (unplayed: unplayed, total: songs.length);
    });
  }

  /// Freezes the values of the songs in the sets of [bandId] whose gig day
  /// has come, within [freezeWindow] (ADR-0046). Runs on the devices of
  /// people who may edit the band's sets, after the sync pulled the band's
  /// sets and arrangements; the changed sets are pushed like any change.
  /// Returns the number of changed sets.
  Future<int> freeze(String bandId, {DateTime? today}) =>
      db.transaction(() async {
        final start = _startOf(today ?? DateTime.now());
        final i = db.setItems, l = db.setlists;
        final rows =
            await (_items(bandId)..where(
                  i.played.isNull() &
                      l.gigDate.isSmallerThanValue(
                        start.add(const Duration(days: 1)),
                      ) &
                      l.gigDate.isBiggerOrEqualValue(
                        start.subtract(freezeWindow),
                      ),
                ))
                .get();
        final sets = <String>{};
        for (final row in rows) {
          final item = row.readTable(i);
          await _write(
            item.id,
            resolvePlayed(
              song: row.readTable(db.songs),
              arrangement: row.readTableOrNull(db.bandArrangements),
              item: item,
            ),
          );
          sets.add(item.setId);
        }
        for (final setId in sets) {
          await (db.update(l)..where((s) => s.id.equals(setId))).write(
            SetlistsCompanion(updatedAt: Value(DateTime.now())),
          );
          await markDirty(
            db,
            SyncCollection.setlists,
            setId,
            scope: bandId,
            automatic: true,
          );
        }
        return sets.length;
      });

  /// Writes the values of the song items [itemIds] again whose set's gig
  /// day has come, after someone changed them by hand (ADR-0046): fixing the
  /// key of a past set afterwards fixes its history. Items of upcoming or
  /// undated sets are left alone. Runs in the caller's transaction; the
  /// caller records the change for the sync.
  Future<void> refreshItems(Iterable<String> itemIds, {DateTime? today}) async {
    final ids = itemIds.toList();
    if (ids.isEmpty) return;
    final start = _startOf(today ?? DateTime.now());
    final i = db.setItems, l = db.setlists;
    final s = db.songs, a = db.bandArrangements;
    final rows =
        await (db.select(i).join([
              innerJoin(l, l.id.equalsExp(i.setId)),
              innerJoin(s, s.id.equalsExp(i.songId)),
              leftOuterJoin(
                a,
                a.bandId.equalsExp(l.bandId) &
                    a.songId.equalsExp(i.songId) &
                    a.deleted.equals(false),
              ),
            ])..where(
              i.id.isIn(ids) &
                  i.type.equalsValue(SetItemType.song) &
                  l.gigDate.isSmallerThanValue(
                    start.add(const Duration(days: 1)),
                  ),
            ))
            .get();
    for (final row in rows) {
      final item = row.readTable(i);
      await _write(
        item.id,
        resolvePlayed(
          song: row.readTable(s),
          arrangement: row.readTableOrNull(a),
          item: item,
        ),
      );
    }
  }

  Future<void> _write(String itemId, PlayedValues values) =>
      (db.update(db.setItems)..where((i) => i.id.equals(itemId))).write(
        SetItemsCompanion(played: Value(values)),
      );
}

/// The dates of a set with the first date [gigDate] and the further ones
/// [extraDates] played by [now], sorted (ADR-0088, [isPlayedAt]).
List<DateTime> _playedDates(
  DateTime? gigDate,
  List<DateTime>? extraDates,
  DateTime now,
) {
  if (gigDate == null) return const [];
  return [
    for (final d in sortedGigDates([gigDate, ...?extraDates]))
      if (isPlayedAt(d, now)) d,
  ];
}

/// [play] with only its dates played by [now] (#1902): the server sends
/// every date that has started, as only the device knows the local time
/// of a date without a time of day. Null when none is played yet; [play]
/// as it is from a server that sends no dates.
OrgPlay? _played(OrgPlay play, DateTime now) {
  final dates = play.playDates;
  if (dates == null) return play;
  final played = [
    for (final d in dates)
      if (isPlayedAt(d, now)) d,
  ];
  if (played.isEmpty) return null;
  if (played.length == dates.length) return play;
  return play.copyWith(
    playCount: played.length,
    lastPlayed: played.reduce((a, b) => b.isAfter(a) ? b : a),
    playDates: Value(played),
  );
}
