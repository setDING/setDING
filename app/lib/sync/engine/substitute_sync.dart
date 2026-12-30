import 'package:drift/drift.dart';

import '../../data/database.dart';
import '../../data/outbox.dart' show SyncCollection;
import '../../util/log.dart';
import '../sync_backend.dart';
import 'set_sync.dart';
import 'sync_store.dart';

const _log = Log('sync');

/// Sync of the sets the user plays as a substitute (ADR-0061): the lineup
/// route gives the complete state for the signed-in account, which replaces
/// what the device has for it.
///
/// Several people can use one device (ADR-0078, #1604): which bands an
/// account sees as a substitute is stored per account ([SubstituteBands]),
/// and a set stays as long as another account of the device plays it as a
/// substitute. A band no account sees as a member is stored with
/// [BandEntry.substitute]; the sets of a band somebody sees as a member
/// belong to that account's sync and are never deleted here. Nothing is
/// pushed: a substitute only reads these sets.
class SubstituteSync {
  SubstituteSync(this.db, this.backend, this.store, this.sets);

  final AppDatabase db;
  final SyncBackend backend;
  final SyncStore store;
  final SetSync sets;

  /// Fetches the substitute sets and replaces the local ones; returns the
  /// number of sets received. A server without the route (older than
  /// ADR-0061) or another error keeps what the device has.
  Future<int> pull() async {
    final RemoteLineup lineup;
    try {
      lineup = await backend.fetchLineup();
    } on BackendException catch (e) {
      if (e.kind == BackendErrorKind.network) rethrow;
      _log.info('Substitute sets not fetched: ${e.kind.name}');
      return 0;
    }
    store.checkStop();
    await apply(lineup, userId: backend.currentUser?.id ?? '');
    return lineup.sets.length;
  }

  /// Stores [lineup] as the complete state of the substitute sets of
  /// [userId].
  Future<void> apply(
    RemoteLineup lineup, {
    required String userId,
  }) => db.transaction(() async {
    final orgs = {
      for (final o in await db.select(db.organizations).get())
        if (!o.deleted) o.id,
    };
    final existing = {for (final b in await db.select(db.bands).get()) b.id: b};
    // What the user sees as a member or organization admin comes from the
    // organizations and is no substitute band of theirs.
    final ownBands = {
      for (final m in await (db.select(
        db.memberships,
      )..where((m) => m.userId.equals(userId))).get())
        m.bandId,
    };
    final adminOrgs = {
      for (final m in await (db.select(
        db.orgMemberships,
      )..where((m) => m.userId.equals(userId))).get())
        if (m.role == OrgRole.admin) m.organizationId,
    };
    // The substitute bands of the user, and those among them no account of
    // this device sees as a member: stored as substitute bands.
    final mine = <String>{};
    for (final b in lineup.bands) {
      if (ownBands.contains(b.id) || adminOrgs.contains(b.organizationId)) {
        continue;
      }
      if (!orgs.contains(b.organizationId)) continue;
      mine.add(b.id);
      final band = existing[b.id];
      if (band != null && !band.substitute && !band.deleted) continue;
      final row = BandEntry(
        id: b.id,
        name: b.name,
        organizationId: b.organizationId,
        revision: band?.revision ?? 0,
        deleted: false,
        staleAfterMonths: band?.staleAfterMonths ?? 0,
        substitute: true,
      );
      if (row != band) {
        await db.into(db.bands).insertOnConflictUpdate(row);
        existing[b.id] = row;
      }
    }

    // The entries of the user are replaced; those without an account (from
    // before schema 53) end with the first sync of the device.
    final stored = await db.select(db.substituteBands).get();
    final before = {
      for (final s in stored)
        if (s.userId == userId) s.bandId,
    };
    if (stored.any((s) => s.userId.isEmpty) ||
        before.difference(mine).isNotEmpty) {
      await (db.delete(db.substituteBands)..where(
            (s) =>
                s.userId.equals('') |
                (s.userId.equals(userId) & s.bandId.isNotIn(mine)),
          ))
          .go();
    }
    for (final id in mine.difference(before)) {
      await db
          .into(db.substituteBands)
          .insert(SubstituteBandsCompanion.insert(userId: userId, bandId: id));
    }
    // Who else of this device plays in which band as a substitute.
    final others = <String, Set<String>>{};
    for (final s in await (db.select(
      db.substituteBands,
    )..where((s) => s.userId.equals(userId).not())).get()) {
      others.putIfAbsent(s.bandId, () => {}).add(s.userId);
    }

    // The bands this device has through lineups only: their sets are what
    // the lineups of its accounts say.
    final substituteOnly = {
      for (final b in existing.values)
        if (b.substitute) b.id,
    };
    final mySets = {
      for (final s in lineup.sets)
        if (mine.contains(s.bandId)) s.id,
    };
    // Songs of the sets that stay for the other accounts, per band: their
    // arrangements stay too.
    final otherSongs = <(String, String)>{};
    for (final set in await (db.select(
      db.setlists,
    )..where((s) => s.bandId.isIn(substituteOnly))).get()) {
      if (mySets.contains(set.id)) continue;
      final players = others[set.bandId] ?? const <String>{};
      final kept = set.lineupCustom && set.lineup.any(players.contains);
      if (kept) {
        for (final i in await (db.select(
          db.setItems,
        )..where((i) => i.setId.equals(set.id))).get()) {
          if (i.songId case final song?) otherSongs.add((set.bandId, song));
        }
        continue;
      }
      await (db.delete(db.setItems)..where((i) => i.setId.equals(set.id))).go();
      await (db.delete(db.setlists)..where((s) => s.id.equals(set.id))).go();
    }

    final locals = {
      for (final s in await (db.select(
        db.setlists,
      )..where((s) => s.id.isIn(mySets))).get())
        s.id: s,
    };
    // In a band another account sees as a member, a set with a change of
    // that account waiting is left to its sync.
    final pending = {
      for (final o
          in await (db.select(db.syncOutbox)..where(
                (o) =>
                    o.collection.equals(SyncCollection.setlists) &
                    o.recordId.isIn(mySets),
              ))
              .get())
        o.recordId,
    };
    final songs = await store.existingSongs([
      for (final s in lineup.sets)
        for (final item in s.items) ?item.songId,
    ]);
    for (final set in lineup.sets) {
      if (!mySets.contains(set.id)) continue;
      if (!substituteOnly.contains(set.bandId) && pending.contains(set.id)) {
        continue;
      }
      await sets.apply(set, local: locals[set.id], songExists: songs.contains);
    }

    // Arrangements of the songs in those sets, nothing else of the band.
    final keepArrangements = {
      for (final a in lineup.arrangements)
        if (mine.contains(a.bandId) && !a.deleted) (a.bandId, a.songId),
    };
    final localArrangements = {
      for (final a in await (db.select(
        db.bandArrangements,
      )..where((a) => a.bandId.isIn({...substituteOnly, ...mine}))).get())
        (a.bandId, a.songId): a,
    };
    for (final a in localArrangements.values) {
      if (!substituteOnly.contains(a.bandId)) continue;
      final key = (a.bandId, a.songId);
      if (keepArrangements.contains(key) || otherSongs.contains(key)) continue;
      await (db.delete(db.bandArrangements)..where(
            (x) => x.bandId.equals(a.bandId) & x.songId.equals(a.songId),
          ))
          .go();
    }
    final arrangementSongs = await store.existingSongs([
      for (final a in lineup.arrangements) a.songId,
    ]);
    for (final a in lineup.arrangements) {
      if (!keepArrangements.contains((a.bandId, a.songId))) continue;
      if (!arrangementSongs.contains(a.songId)) continue;
      // The arrangements of a band another account sees as a member belong
      // to its sync; only a newer or missing one is taken over.
      final local = localArrangements[(a.bandId, a.songId)];
      if (!substituteOnly.contains(a.bandId) &&
          local != null &&
          local.revision >= a.revision) {
        continue;
      }
      await db
          .into(db.bandArrangements)
          .insertOnConflictUpdate(
            BandArrangementsCompanion.insert(
              bandId: a.bandId,
              songId: a.songId,
              transpose: Value(a.transpose),
              sequence: Value(a.sequence),
              tempo: Value(a.tempo),
              revision: Value(a.revision),
              deleted: const Value(false),
              updatedBy: Value(a.updatedBy),
            ),
          );
    }

    // A substitute band no account plays in any more is gone from this
    // device.
    final gone = {
      for (final id in substituteOnly)
        if (!mine.contains(id) && !others.containsKey(id)) id,
    };
    if (gone.isNotEmpty) {
      await (db.update(db.bands)
            ..where((b) => b.id.isIn(gone) & b.deleted.equals(false)))
          .write(const BandsCompanion(deleted: Value(true)));
    }
  });
}
