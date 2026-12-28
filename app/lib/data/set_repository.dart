import 'package:chordpro/chordpro.dart' as cp;
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'set_dates.dart';

export 'set_dates.dart' show hasGigTime;

import 'attachment_storage.dart';
import 'arrangement_repository.dart';
import 'database.dart';
import 'substitute_bands.dart';
import 'deletions.dart';
import 'other_band_sets.dart';
import 'outbox.dart';
import 'play_history.dart';
import 'text.dart';

const _uuid = Uuid();

/// A set item together with its song (if any).
class SetItemView {
  const SetItemView(this.item, this.song);

  final SetItemEntry item;
  final SongEntry? song;
}

/// The next set a song is played in (see [SetRepository.watchUpcomingGigs]).
typedef UpcomingGig = ({String setName, DateTime date});

/// What [SetRepository.useItemKeyForBand] changed (#1932): the band whose
/// key changed and the transpositions before, of the band's arrangement
/// and of the set item, so [SetRepository.undoItemKeyForBand] can restore
/// them.
typedef BandKeyChange = ({String band, int bandTranspose, int itemTranspose});

/// Whether [userId] plays [set] (ADR-0061): with a lineup of its own, when
/// they are in it; otherwise the whole band plays it, so when they are a
/// [bandMember]. Without a signed-in user (the local library) every set.
bool plannedFor(
  SetlistEntry set, {
  required String? userId,
  bool bandMember = true,
}) {
  if (userId == null) return true;
  return set.lineupCustom ? set.lineup.contains(userId) : bandMember;
}

/// An upcoming set the user plays as a substitute (ADR-0061), with its
/// band.
typedef SubstituteGig = ({SetlistEntry set, String bandId, String bandName});

/// The set [id] on this device, in any band and deleted ones too: a link
/// opens it whichever band it is in (ADR-0065 §3).
Stream<SetlistEntry?> watchAnySet(AppDatabase db, String id) =>
    (db.select(db.setlists)..where((s) => s.id.equals(id))).watchSingleOrNull();

/// How many sets of [bandId] are not in the trash.
Future<int> countBandSets(AppDatabase db, String bandId) {
  final count = db.setlists.id.count();
  return (db.selectOnly(db.setlists)
        ..addColumns([count])
        ..where(
          db.setlists.bandId.equals(bandId) & db.setlists.deleted.equals(false),
        ))
      .map((r) => r.read(count) ?? 0)
      .getSingle();
}

/// Sets that may have a date from [start] on: the first one, or any
/// further one (ADR-0088); [SetDates.nextDate] decides.
Expression<bool> mayBeUpcoming($SetlistsTable l, DateTime start) =>
    l.gigDate.isBiggerOrEqualValue(start) | l.extraDates.equals('[]').not();

/// [gigs] with a date from [start] on, next one first, then by name.
List<SubstituteGig> byNextDate(List<SubstituteGig> gigs, DateTime start) {
  final upcoming = [
    for (final g in gigs)
      if (g.set.nextDate(start) != null) g,
  ];
  return upcoming..sort((a, b) {
    final c = a.set.nextDate(start)!.compareTo(b.set.nextDate(start)!);
    return c != 0 ? c : a.set.name.compareTo(b.set.name);
  });
}

/// The sets with a gig date from [today] on in the bands [userId] sees
/// only as a substitute (ADR-0061), next gig first: the sets of those
/// bands whose lineup has the user. Other sets of such a band can be on
/// the device for another account (ADR-0078, #1604).
Stream<List<SubstituteGig>> watchSubstituteGigs(
  AppDatabase db,
  String userId, {
  DateTime? today,
}) {
  final now = today ?? DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final l = db.setlists, b = db.bands, s = db.substituteBands;
  final q =
      db.select(l).join([
          innerJoin(b, b.id.equalsExp(l.bandId)),
          innerJoin(
            s,
            s.bandId.equalsExp(b.id) & substituteOf(s, userId),
            useColumns: false,
          ),
        ])
        ..where(
          b.deleted.equals(false) &
              l.deleted.equals(false) &
              l.lineupCustom.equals(true) &
              mayBeUpcoming(l, start),
        )
        ..groupBy([l.id]);
  return q.watch().map(
    (rows) => byNextDate([
      for (final row in rows)
        if (row.readTable(l).lineup.contains(userId))
          (
            set: row.readTable(l),
            bandId: row.readTable(b).id,
            bandName: row.readTable(b).name,
          ),
    ], start),
  );
}

/// The sets with a gig date from [today] on and a lineup of their own that
/// has [userId] (ADR-0061), in every band of this device, next gig first:
/// the gigs the user was planned for by name.
Stream<List<SubstituteGig>> watchPlannedGigs(
  AppDatabase db,
  String userId, {
  DateTime? today,
}) {
  final now = today ?? DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final l = db.setlists, b = db.bands;
  final q = db.select(l).join([innerJoin(b, b.id.equalsExp(l.bandId))])
    ..where(
      b.deleted.equals(false) &
          l.deleted.equals(false) &
          l.lineupCustom.equals(true) &
          mayBeUpcoming(l, start),
    );
  return q.watch().map(
    (rows) => byNextDate([
      for (final row in rows)
        if (row.readTable(l).lineup.contains(userId))
          (
            set: row.readTable(l),
            bandId: row.readTable(b).id,
            bandName: row.readTable(b).name,
          ),
    ], start),
  );
}

/// Summary of a set for list views.
class SetSummary {
  const SetSummary(this.set, this.itemCount);

  final SetlistEntry set;
  final int itemCount;
}

/// The day of [date] at [hour]:[minute] local time; at local midnight
/// for a set without a time of day.
DateTime gigDateAt(DateTime date, {int hour = 0, int minute = 0}) =>
    DateTime(date.year, date.month, date.day, hour, minute);

/// The sets of the sets tab by gig date (#265): [upcoming] from [today] on,
/// next gig first; [undated] by name; [past] most recent first.
typedef SetGroups = ({
  List<SetSummary> upcoming,
  List<SetSummary> undated,
  List<SetSummary> past,
});

/// Groups [sets] into upcoming, undated and past sets. A gig on [today]
/// counts as upcoming, as for the song list's upcoming-gig icon
/// ([SetRepository.watchUpcomingGigs]).
SetGroups groupSets(List<SetSummary> sets, DateTime today) {
  final start = DateTime(today.year, today.month, today.day);
  int byName(SetSummary a, SetSummary b) =>
      a.set.name.toLowerCase().compareTo(b.set.name.toLowerCase());
  final upcoming = <SetSummary>[], undated = <SetSummary>[];
  final past = <SetSummary>[];
  // A set with several dates (ADR-0088) is upcoming while one of them
  // is, sorted by that next date; a past one by its last date.
  for (final s in sets) {
    (s.set.gigDate == null
            ? undated
            : s.set.nextDate(start) == null
            ? past
            : upcoming)
        .add(s);
  }
  upcoming.sort((a, b) {
    final c = a.set.nextDate(start)!.compareTo(b.set.nextDate(start)!);
    return c != 0 ? c : byName(a, b);
  });
  past.sort((a, b) {
    final c = b.set.lastDate!.compareTo(a.set.lastDate!);
    return c != 0 ? c : byName(a, b);
  });
  undated.sort(byName);
  return (upcoming: upcoming, undated: undated, past: past);
}

/// Access to sets (setlists) and their items of one band (the current
/// band, or the local library by default).
class SetRepository {
  SetRepository(
    this.db,
    this.storage, {
    this.bandId = localBandId,
    this.userId,
    this.bandMember = true,
    this.substitute = false,
  });

  final AppDatabase db;
  final AttachmentStorage storage;

  /// Band whose sets are listed and to which new sets belong.
  final String bandId;

  /// The signed-in user, or null.
  final String? userId;

  /// The signed-in user is a member of the band; false for an organization
  /// admin outside it and for a substitute (ADR-0061).
  final bool bandMember;

  /// The signed-in user sees the band only as a substitute (ADR-0061):
  /// of its sets only those whose lineup has them, also when the others
  /// are on the device for another account (ADR-0078, #1604).
  final bool substitute;

  /// Whether the signed-in user plays [set] (ADR-0061, [plannedFor]).
  bool isPlanned(SetlistEntry set) =>
      plannedFor(set, userId: userId, bandMember: bandMember);

  /// Last editor of a change of a set of [band] (ADR-0045): the signed-in
  /// user for a band's sets, as the server will record it; nobody for the
  /// local band.
  String? _editorIn(String band) => band == localBandId ? null : userId;

  /// For each song in a set of the band with a gig date on [today] or
  /// later that the user plays ([isPlanned], ADR-0061): the first of these
  /// sets (by date).
  Stream<Map<String, UpcomingGig>> watchUpcomingGigs({DateTime? today}) {
    final now = today ?? DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final l = db.setlists, i = db.setItems;
    final q = db.select(i).join([innerJoin(l, l.id.equalsExp(i.setId))])
      ..where(
        l.bandId.equals(bandId) &
            l.deleted.equals(false) &
            // A further date may be upcoming (ADR-0088).
            mayBeUpcoming(l, start) &
            i.songId.isNotNull(),
      );
    return q.watch().map((rows) {
      final found =
          [
            for (final row in rows)
              if (row.readTable(l) case final set
                  when isPlanned(set) && set.nextDate(start) != null)
                (set: set, song: row.readTable(i).songId!),
          ]..sort((a, b) {
            final c = a.set.nextDate(start)!.compareTo(b.set.nextDate(start)!);
            return c != 0 ? c : a.set.name.compareTo(b.set.name);
          });
      final gigs = <String, UpcomingGig>{};
      for (final f in found) {
        gigs.putIfAbsent(
          f.song,
          () => (setName: f.set.name, date: f.set.nextDate(start)!),
        );
      }
      return gigs;
    });
  }

  Stream<List<SetSummary>> watchSets() {
    final count = db.setItems.id.count();
    final q =
        db.select(db.setlists).join([
            leftOuterJoin(
              db.setItems,
              db.setItems.setId.equalsExp(db.setlists.id),
              useColumns: false,
            ),
          ])
          ..addColumns([count])
          ..where(
            db.setlists.deleted.equals(false) &
                db.setlists.bandId.equals(bandId),
          )
          ..groupBy([db.setlists.id])
          ..orderBy([
            OrderingTerm(
              expression: db.setlists.gigDate,
              mode: OrderingMode.desc,
              nulls: NullsOrder.last,
            ),
            OrderingTerm.asc(db.setlists.name.collate(Collate.noCase)),
          ]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          if (!substitute || isPlanned(r.readTable(db.setlists)))
            SetSummary(r.readTable(db.setlists), r.read(count) ?? 0),
      ],
    );
  }

  Future<SetlistEntry?> getSet(String id) =>
      (db.select(db.setlists)..where((s) => s.id.equals(id))).getSingleOrNull();

  Stream<SetlistEntry?> watchSet(String id) =>
      (db.select(db.setlists)
            ..where((s) => s.id.equals(id) & s.deleted.equals(false)))
          .watchSingleOrNull();

  /// Creates a set; [origin] is the set an imported one was made from
  /// (ADR-0043 §1b). [id]: kept when the local library is restored
  /// (ADR-0054); default a new one.
  Future<String> createSet({
    required String name,
    DateTime? gigDate,
    List<DateTime> extraDates = const [],
    String? venue,
    String? origin,
    String? id,
  }) async {
    final newId = id ?? _uuid.v4();
    final dates = _split(gigDate, extraDates);
    await db.transaction(() async {
      await db
          .into(db.setlists)
          .insert(
            SetlistsCompanion.insert(
              id: newId,
              bandId: bandId,
              name: name.trim(),
              gigDate: Value(dates.gigDate),
              extraDates: Value(dates.extraDates),
              venue: Value(blankToNull(venue)),
              origin: Value(origin),
              updatedAt: DateTime.now(),
              updatedBy: Value(_editorIn(bandId)),
            ),
          );
      await markDirty(db, SyncCollection.setlists, newId, scope: bandId);
    });
    return newId;
  }

  /// Copies [source], a set of another band of the organization, as a new
  /// set of this band (ADR-0081 §6): the name, the songs and markers in
  /// order and the set-specific sequences. The gig date stays empty and the
  /// lineup is the whole band; the transposition is dropped, since it is
  /// relative to the other band's key, and so are the frozen values.
  /// [SetlistEntry.origin] keeps the copied set. Returns the new set's ID.
  Future<String> copyFromOtherBand(OtherBandSet source) async {
    final newId = _uuid.v4();
    await db.transaction(() async {
      await db
          .into(db.setlists)
          .insert(
            SetlistsCompanion.insert(
              id: newId,
              bandId: bandId,
              name: source.name.trim(),
              origin: Value(source.id),
              updatedAt: DateTime.now(),
              updatedBy: Value(_editorIn(bandId)),
            ),
          );
      final songIds = {for (final i in source.items) ?i.songId};
      final here = {
        for (final s in await (db.select(
          db.songs,
        )..where((s) => s.id.isIn(songIds))).get())
          s.id,
      };
      for (final (position, item) in source.items.indexed) {
        final song = item.songId;
        await db
            .into(db.setItems)
            .insert(
              SetItemsCompanion.insert(
                id: _uuid.v4(),
                setId: newId,
                position: position,
                type: item.type,
                // A song not on this device (yet) keeps its ID (#1267).
                songId: Value(
                  song != null && here.contains(song) ? song : null,
                ),
                missingSongId: Value(
                  song != null && !here.contains(song) ? song : null,
                ),
                sequence: Value(item.isSong ? item.sequence : null),
                icon: Value(item.isSong ? null : item.icon),
                note: Value(item.isSong ? null : item.note),
              ),
            );
      }
      await markDirty(db, SyncCollection.setlists, newId, scope: bandId);
    });
    return newId;
  }

  /// Copies the set [id] as a new set of the same band named [name] (#1839),
  /// e.g. to play it in a second service: date, venue, lineup and every
  /// item with its key, sequence, notes and markers. Not copied: the
  /// values frozen once the gig date is reached (ADR-0046), which belong to
  /// the gig that was played, and the origin of an imported or copied set.
  /// Returns the new set's ID.
  Future<String> duplicateSet(String id, {required String name}) async {
    final newId = _uuid.v4();
    await db.transaction(() async {
      final set = await (db.select(
        db.setlists,
      )..where((s) => s.id.equals(id))).getSingle();
      await db
          .into(db.setlists)
          .insert(
            SetlistsCompanion.insert(
              id: newId,
              bandId: set.bandId,
              name: name.trim(),
              gigDate: Value(set.gigDate),
              extraDates: Value(set.extraDates),
              venue: Value(set.venue),
              lineup: Value(set.lineup),
              lineupContacts: Value(set.lineupContacts),
              lineupCustom: Value(set.lineupCustom),
              updatedAt: DateTime.now(),
              updatedBy: Value(_editorIn(set.bandId)),
            ),
          );
      final items =
          await (db.select(db.setItems)
                ..where((i) => i.setId.equals(id))
                ..orderBy([(i) => OrderingTerm.asc(i.position)]))
              .get();
      for (final item in items) {
        await db
            .into(db.setItems)
            .insert(
              item.copyWith(
                id: _uuid.v4(),
                setId: newId,
                played: const Value(null),
              ),
            );
      }
      await markDirty(db, SyncCollection.setlists, newId, scope: set.bandId);
    });
    return newId;
  }

  /// The dates of a set as stored (ADR-0088 §2): the earliest of
  /// [gigDate] and [extraDates] first, none without [gigDate].
  static ({DateTime? gigDate, List<DateTime> extraDates}) _split(
    DateTime? gigDate,
    List<DateTime> extraDates,
  ) => gigDate == null
      ? (gigDate: null, extraDates: const [])
      : splitGigDates([gigDate, ...extraDates]);

  Future<void> updateSet(
    String id, {
    required String name,
    DateTime? gigDate,
    List<DateTime> extraDates = const [],
    String? venue,
  }) => db.transaction(() async {
    final dates = _split(gigDate, extraDates);
    await (db.update(db.setlists)..where((s) => s.id.equals(id))).write(
      SetlistsCompanion(
        name: Value(name.trim()),
        gigDate: Value(dates.gigDate),
        extraDates: Value(dates.extraDates),
        venue: Value(blankToNull(venue)),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _touch(id);
  });

  /// Sets the people who play the set (ADR-0061): user IDs of the band and
  /// its organization and the IDs of [contacts], people without an account
  /// (ADR-0064), or null for the whole band. Synced like an edit; the
  /// server refuses people and contacts outside the organization.
  Future<void> setLineup(
    String id,
    List<String>? people, {
    List<String> contacts = const [],
  }) => db.transaction(() async {
    await (db.update(db.setlists)..where((s) => s.id.equals(id))).write(
      SetlistsCompanion(
        lineup: Value(people == null ? const [] : people.toSet().toList()),
        lineupContacts: Value(
          people == null ? const [] : contacts.toSet().toList(),
        ),
        lineupCustom: Value(people != null),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _touch(id);
  });

  /// Soft-deletes a set; [restoreSet] undoes it. The set keeps its items,
  /// so it is complete when it is restored from the trash (ADR-0043).
  Future<DeletedSet> deleteSet(String id) => db.transaction(() async {
    final items = await itemsToRemove(db, [id], (_) => true);
    final now = DateTime.now();
    await (db.update(db.setlists)..where((s) => s.id.equals(id))).write(
      SetlistsCompanion(
        deleted: const Value(true),
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await _touch(id);
    return DeletedSet(id, items: items);
  });

  /// Undoes [deleteSet] with its items, as a new change that is synced like
  /// an edit (#267).
  Future<void> restoreSet(DeletedSet deleted) => db.transaction(() async {
    await (db.update(
      db.setlists,
    )..where((s) => s.id.equals(deleted.setId))).write(
      const SetlistsCompanion(deleted: Value(false), deletedAt: Value(null)),
    );
    await restoreSetItems(db, deleted.items);
    await _touch(deleted.setId);
  });

  Stream<List<SetItemView>> watchItems(String setId) =>
      _itemsQuery(setId).watch().map((rows) => rows.map(_toView).toList());

  Future<List<SetItemView>> getItems(String setId) async =>
      (await _itemsQuery(setId).get()).map(_toView).toList();

  JoinedSelectStatement<HasResultSet, dynamic> _itemsQuery(String setId) =>
      db.select(db.setItems).join([
          leftOuterJoin(db.songs, db.songs.id.equalsExp(db.setItems.songId)),
        ])
        ..where(db.setItems.setId.equals(setId))
        ..orderBy([OrderingTerm.asc(db.setItems.position)]);

  SetItemView _toView(TypedResult r) {
    final song = r.readTableOrNull(db.songs);
    return SetItemView(
      r.readTable(db.setItems),
      song == null || song.deleted ? null : song,
    );
  }

  Future<int> _nextPosition(String setId) async {
    final max = db.setItems.position.max();
    final row =
        await (db.selectOnly(db.setItems)
              ..addColumns([max])
              ..where(db.setItems.setId.equals(setId)))
            .getSingle();
    return (row.read(max) ?? -1) + 1;
  }

  Future<void> addSongs(String setId, List<String> songIds) =>
      db.transaction(() async {
        var position = await _nextPosition(setId);
        final ids = <String>[];
        for (final songId in songIds) {
          final id = _uuid.v4();
          ids.add(id);
          await db
              .into(db.setItems)
              .insert(
                SetItemsCompanion.insert(
                  id: id,
                  setId: setId,
                  songId: Value(songId),
                  position: position++,
                  type: SetItemType.song,
                ),
              );
        }
        // A song added to a set whose gig day has come was played as it
        // is now (ADR-0046).
        await PlayHistoryRepository(db).refreshItems(ids);
        await _touch(setId);
      });

  /// Adds a marker (break, announcement, encore, …, ADR-0047) with the
  /// catalogue [icon], [label] (empty: the icon's name shows) and longer
  /// notes ([details], ADR-0087).
  Future<void> addMarker(
    String setId,
    String icon,
    String label, {
    String? details,
  }) => db.transaction(() async {
    await db
        .into(db.setItems)
        .insert(
          SetItemsCompanion.insert(
            id: _uuid.v4(),
            setId: setId,
            position: await _nextPosition(setId),
            type: SetItemType.marker,
            icon: Value(icon),
            note: Value(label.trim()),
            details: Value(_markerDetails(details)),
          ),
        );
    await _touch(setId);
  });

  /// Notes of a marker as stored: null when they are blank.
  static String? _markerDetails(String? details) =>
      details == null || details.trim().isEmpty ? null : details.trim();

  /// Changes the text of a marker and, if given, its [icon] and notes
  /// ([details], ADR-0087; blank removes them).
  Future<void> updateMarker(
    String itemId,
    String label, {
    String? icon,
    String? details,
  }) => db.transaction(() async {
    await (db.update(db.setItems)..where((i) => i.id.equals(itemId))).write(
      SetItemsCompanion(
        note: Value(label.trim()),
        icon: icon == null ? const Value.absent() : Value(icon),
        details: details == null
            ? const Value.absent()
            : Value(_markerDetails(details)),
      ),
    );
    await _touchItem(itemId);
  });

  /// Removes an item from a set and returns it for [restoreItem].
  Future<SetItemEntry?> removeItem(String setId, String itemId) =>
      db.transaction(() async {
        final removed = (await itemsToRemove(db, [
          setId,
        ], (i) => i.id == itemId)).firstOrNull;
        await (db.delete(db.setItems)..where((i) => i.id.equals(itemId))).go();
        final items = await getItems(setId);
        await _writePositions([for (final v in items) v.item.id]);
        await _touch(setId);
        return removed;
      });

  /// Puts a [removed] item back at its position (#267).
  Future<void> restoreItem(SetItemEntry removed) => db.transaction(() async {
    if ((await restoreSetItems(db, [removed])).isNotEmpty) {
      await _touch(removed.setId);
    }
  });

  /// Stores the order of [itemIds] as positions 0..n-1.
  Future<void> reorder(String setId, List<String> itemIds) =>
      db.transaction(() async {
        await _writePositions(itemIds);
        await _touch(setId);
      });

  /// Stores the order of [itemIds], items of one set, as moved in live
  /// mode (#1732). Items of the set that live mode leaves out (a song
  /// deleted meanwhile) keep their places; the moved ones fill the others
  /// in the order given.
  Future<void> reorderSome(List<String> itemIds) => db.transaction(() async {
    if (itemIds.isEmpty) return;
    final first = await (db.select(
      db.setItems,
    )..where((i) => i.id.equals(itemIds.first))).getSingleOrNull();
    if (first == null) return;
    final moved = itemIds.toSet();
    final rest = itemIds.iterator;
    final order = [
      for (final v in await getItems(first.setId))
        if (!moved.contains(v.item.id))
          v.item.id
        else if (rest.moveNext())
          rest.current,
    ];
    await _writePositions(order);
    await _touch(first.setId);
  });

  Future<void> _writePositions(List<String> itemIds) async {
    for (var i = 0; i < itemIds.length; i++) {
      await (db.update(db.setItems)..where((it) => it.id.equals(itemIds[i])))
          .write(SetItemsCompanion(position: Value(i)));
    }
  }

  Future<void> setItemTranspose(String itemId, int transpose) =>
      db.transaction(() async {
        await (db.update(db.setItems)..where((i) => i.id.equals(itemId))).write(
          SetItemsCompanion(transpose: Value(transpose)),
        );
        await PlayHistoryRepository(db).refreshItems([itemId]);
        await _touchItem(itemId);
      });

  /// The other sets of the band with the song of the set item [itemId]
  /// whose gig day has not passed (or that have no date): they follow the
  /// band's key, so [useItemKeyForBand] changes how they sound.
  ///
  /// With [includePlayed], sets whose gig day has passed count as well:
  /// any other set of the band with the song (#1944).
  Future<int> otherSetsFollowingBandKey(
    String itemId, {
    DateTime? today,
    bool includePlayed = false,
  }) async {
    final item = await (db.select(
      db.setItems,
    )..where((i) => i.id.equals(itemId))).getSingleOrNull();
    final songId = item?.songId;
    final set = item == null ? null : await getSet(item.setId);
    if (songId == null || set == null) return 0;
    final now = today ?? DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final i = db.setItems, l = db.setlists;
    final rows =
        await (db.selectOnly(i, distinct: true)
              ..addColumns([l.id])
              ..join([innerJoin(l, l.id.equalsExp(i.setId))])
              ..where(
                i.songId.equals(songId) &
                    i.type.equalsValue(SetItemType.song) &
                    l.bandId.equals(set.bandId) &
                    l.id.equals(set.id).not() &
                    l.deleted.equals(false) &
                    (includePlayed
                        ? const Constant(true)
                        : l.gigDate.isNull() |
                              l.gigDate.isBiggerOrEqualValue(start)),
              ))
            .get();
    return rows.length;
  }

  /// Makes the key the set item [itemId] is played in the band's key
  /// (ADR-0025, #1592): the band arrangement of its song gets the set's
  /// transposition on top (sequence and tempo stay) and the item's own
  /// transposition becomes 0, so this set sounds as before. The band's
  /// other sets keep their transposition and follow the new key.
  ///
  /// Returns what changed, or null when the item has no transposition of
  /// its own (or no song).
  Future<BandKeyChange?> useItemKeyForBand(String itemId) =>
      db.transaction(() async {
        final item = await (db.select(
          db.setItems,
        )..where((i) => i.id.equals(itemId))).getSingleOrNull();
        final songId = item?.songId;
        if (item == null || songId == null || item.transpose % 12 == 0) {
          return null;
        }
        final set = await getSet(item.setId);
        if (set == null) return null;
        final arrangements = ArrangementRepository(db, userId: userId);
        final current = await arrangements.get(set.bandId, songId);
        // The shortest way, as the key choice stores it: −5 … +6.
        final sum = ((current?.transpose ?? 0) + item.transpose) % 12;
        await arrangements.save(
          set.bandId,
          songId,
          transpose: sum > 6 ? sum - 12 : sum,
          sequence: current?.sequence,
          tempo: current?.tempo,
        );
        await setItemTranspose(itemId, 0);
        return (
          band: set.bandId,
          bandTranspose: current?.transpose ?? 0,
          itemTranspose: item.transpose,
        );
      });

  /// Chooses the key of the set item [itemId] on the set screen (#1937):
  /// [transpose] relative to the band's key, as [setItemTranspose] stores
  /// it. When the song is in no other set of the band (played ones
  /// included, #1944: their key would change with the band's) and only
  /// once in this set, the key becomes the band's key at once, as
  /// [useItemKeyForBand] makes it.
  ///
  /// Returns what changed for the band, with the item's transposition
  /// from before the choice, so [undoItemKeyForBand] brings both back; null
  /// when the key is for this set only.
  Future<BandKeyChange?> chooseItemKey(
    String itemId,
    int transpose, {
    DateTime? today,
  }) => db.transaction(() async {
    final item = await (db.select(
      db.setItems,
    )..where((i) => i.id.equals(itemId))).getSingleOrNull();
    final songId = item?.songId;
    if (item == null || songId == null || transpose % 12 == 0) {
      await setItemTranspose(itemId, transpose);
      return null;
    }
    final twins =
        await (db.select(db.setItems)..where(
              (i) =>
                  i.setId.equals(item.setId) &
                  i.songId.equals(songId) &
                  i.id.equals(itemId).not(),
            ))
            .get();
    final alone =
        twins.isEmpty &&
        await otherSetsFollowingBandKey(
              itemId,
              today: today,
              includePlayed: true,
            ) ==
            0;
    await setItemTranspose(itemId, transpose);
    if (!alone) return null;
    final change = await useItemKeyForBand(itemId);
    return change == null
        ? null
        : (
            band: change.band,
            bandTranspose: change.bandTranspose,
            itemTranspose: item.transpose,
          );
  });

  /// Undoes [useItemKeyForBand] for the set item [itemId] (#1932): the
  /// band's arrangement gets its transposition from before back (sequence
  /// and tempo as they are now), the set item its own.
  Future<void> undoItemKeyForBand(String itemId, BandKeyChange change) =>
      db.transaction(() async {
        final item = await (db.select(
          db.setItems,
        )..where((i) => i.id.equals(itemId))).getSingleOrNull();
        final songId = item?.songId;
        if (item == null || songId == null) return;
        final arrangements = ArrangementRepository(db, userId: userId);
        final current = await arrangements.get(change.band, songId);
        await arrangements.save(
          change.band,
          songId,
          transpose: change.bandTranspose,
          sequence: current?.sequence,
          tempo: current?.tempo,
        );
        await setItemTranspose(itemId, change.itemTranspose);
      });

  /// Puts another language version [songId] of its song into the set item
  /// [itemId] (ADR-0053): the transposition stays (relative to the band's
  /// key of the new version, ADR-0025), the set item's own sequence stays
  /// only with [keepSequence] (see [sequenceFits]).
  Future<void> switchItemSong(
    String itemId,
    String songId, {
    required bool keepSequence,
  }) => db.transaction(() async {
    await (db.update(db.setItems)..where((i) => i.id.equals(itemId))).write(
      SetItemsCompanion(
        songId: Value(songId),
        sequence: keepSequence ? const Value.absent() : const Value(null),
      ),
    );
    await PlayHistoryRepository(db).refreshItems([itemId]);
    await _touchItem(itemId);
  });

  /// Set-specific song sequence; null or empty restores the song's own.
  Future<void> setItemSequence(String itemId, String? sequence) =>
      db.transaction(() async {
        final value = sequence?.trim();
        await (db.update(db.setItems)..where((i) => i.id.equals(itemId))).write(
          SetItemsCompanion(
            sequence: Value(value == null || value.isEmpty ? null : value),
          ),
        );
        await PlayHistoryRepository(db).refreshItems([itemId]);
        await _touchItem(itemId);
      });

  /// A set is "offline ready" when all its songs and their attachment files
  /// are available locally (ADR-0001): the number of its song items that are
  /// not (song missing, or one of its files missing); 0 = offline ready.
  Future<int> offlineMissing(String setId) async =>
      (await _missing(await _offlineQuery(setId: setId).get()))[setId] ?? 0;

  /// Per set of the band, the number of song items that are not available
  /// offline (see [offlineMissing]), from one query for all sets; offline
  /// ready sets are missing. Updated when sets, items, songs or attachments
  /// change.
  Stream<Map<String, int>> watchOfflineMissing() =>
      _offlineQuery().watch().asyncMap(_missing);

  /// Number of songs with ChordPro problems per set of the band (#314);
  /// sets without such songs are missing.
  Stream<Map<String, int>> watchProblemSongCounts() => db
      .customSelect(
        'SELECT i.set_id AS set_id, COUNT(DISTINCT s.id) AS songs '
        'FROM set_items i '
        'JOIN setlists l ON l.id = i.set_id '
        'JOIN songs s ON s.id = i.song_id '
        "WHERE i.type = 'song' AND l.band_id = ? AND l.deleted = 0 "
        'AND s.deleted = 0 AND s.chordpro_problems > 0 GROUP BY i.set_id',
        variables: [Variable.withString(bandId)],
        readsFrom: {db.setItems, db.setlists, db.songs},
      )
      .watch()
      .map(
        (rows) => {
          for (final r in rows) r.read<String>('set_id'): r.read<int>('songs'),
        },
      );

  /// Number of songs per set of the band that wait for a check or have
  /// open mistake reports (ADR-0060); sets without such songs are missing.
  Stream<Map<String, int>> watchReviewSongCounts() => db
      .customSelect(
        'SELECT i.set_id AS set_id, COUNT(DISTINCT s.id) AS songs '
        'FROM set_items i '
        'JOIN setlists l ON l.id = i.set_id '
        'JOIN songs s ON s.id = i.song_id '
        "WHERE i.type = 'song' AND l.band_id = ? AND l.deleted = 0 "
        'AND s.deleted = 0 AND (s.review_state IS NOT NULL OR EXISTS ('
        'SELECT 1 FROM song_reports r WHERE r.song_id = s.id '
        "AND r.deleted = 0 AND r.status = 'open')) GROUP BY i.set_id",
        variables: [Variable.withString(bandId)],
        readsFrom: {db.setItems, db.setlists, db.songs, db.songReports},
      )
      .watch()
      .map(
        (rows) => {
          for (final r in rows) r.read<String>('set_id'): r.read<int>('songs'),
        },
      );

  /// One row per song item and attachment: the item's set, its song (null
  /// if missing) and an attachment file (null if none). Of the user's
  /// personal PDFs (ADR-0083), only the one chosen as the live view of the
  /// song counts; the others do not keep a set from being ready, and those
  /// of other accounts on the device are not theirs.
  Selectable<QueryRow> _offlineQuery({String? setId}) => db.customSelect(
    'SELECT i.set_id AS set_id, i.id AS item, s.id AS song, '
    's.deleted AS song_deleted, '
    'a.file_name AS file FROM set_items i '
    'JOIN setlists l ON l.id = i.set_id '
    'LEFT JOIN songs s ON s.id = i.song_id '
    'LEFT JOIN attachments a ON a.song_id = s.id AND a.deleted = 0 '
    'AND (a.owner_id IS NULL OR (a.owner_id = ? AND EXISTS ('
    'SELECT 1 FROM personal_overlays o WHERE o.song_id = s.id '
    'AND o.owner_id = a.owner_id AND o.live_view = a.id))) '
    "WHERE i.type = 'song' AND "
    '${setId == null ? 'l.deleted = 0 AND l.band_id' : 'l.id'} = ?',
    variables: [
      // No account: no personal PDFs (an ID no account has).
      Variable.withString(userId ?? ''),
      Variable.withString(setId ?? bandId),
    ],
    readsFrom: {
      db.setItems,
      db.setlists,
      db.songs,
      db.attachments,
      db.personalOverlays,
    },
  );

  /// Song items per set with a missing song or file; each file is checked
  /// once.
  Future<Map<String, int>> _missing(List<QueryRow> rows) async {
    final missing = <String, Set<String>>{};
    final itemsByFile = <String, Set<(String, String)>>{};
    for (final row in rows) {
      final set = row.read<String>('set_id');
      final item = row.read<String>('item');
      if (row.readNullable<String>('song') == null ||
          row.read<bool>('song_deleted')) {
        (missing[set] ??= {}).add(item);
        continue;
      }
      final file = row.readNullable<String>('file');
      if (file != null) (itemsByFile[file] ??= {}).add((set, item));
    }
    final files = itemsByFile.keys.toList();
    final exists = await Future.wait(files.map(storage.exists));
    for (var i = 0; i < files.length; i++) {
      if (exists[i]) continue;
      for (final (set, item) in itemsByFile[files[i]]!) {
        (missing[set] ??= {}).add(item);
      }
    }
    return {for (final e in missing.entries) e.key: e.value.length};
  }

  /// Records a change of the set (or one of its items) for the sync. Runs in
  /// the transaction of the change.
  Future<void> _touch(String setId) async {
    final current = await (db.select(
      db.setlists,
    )..where((s) => s.id.equals(setId))).getSingleOrNull();
    if (current == null) return;
    await (db.update(db.setlists)..where((s) => s.id.equals(setId))).write(
      SetlistsCompanion(
        updatedAt: Value(DateTime.now()),
        updatedBy: Value(_editorIn(current.bandId)),
      ),
    );
    await markDirty(db, SyncCollection.setlists, setId, scope: current.bandId);
  }

  Future<void> _touchItem(String itemId) async {
    final item = await (db.select(
      db.setItems,
    )..where((i) => i.id.equals(itemId))).getSingleOrNull();
    if (item != null) await _touch(item.setId);
  }
}

/// Whether a set item's own [sequence] fits [song], another language version
/// of its song (ADR-0053): every part it names (`V1`, `C`, `Bridge`, …)
/// exists in [song]. A free adaptation with other parts does not fit.
bool sequenceFits(String sequence, cp.Song song) {
  final parts = cp.songParts(song);
  bool has(cp.SequenceItem item) => parts.any(
    (p) => item.part == cp.SequencePart.other
        ? p.code.trim().toLowerCase() == item.code.trim().toLowerCase()
        : p.part == item.part &&
              (item.number == null || p.number == item.number),
  );
  return cp
      .parseSequence(sequence)
      .every((item) => has(item) || cp.hasWrittenOutPart(song, item));
}
