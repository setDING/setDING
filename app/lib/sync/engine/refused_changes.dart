import '../../data/database.dart';
import 'sync_store.dart';

/// The kind of record whose change the server refused.
///
/// [keptSong] is a new song the server refused for good: it is not undone
/// but moved into the local library "On this device", so its text is never
/// lost (#1263). The other `kept…` kinds are what the person wrote and the
/// server never took (#1264): a new mistake report, freehand annotations,
/// personal settings; they stay on this device as they are.
enum RefusedRecord {
  song,
  set,

  /// A change of a set that someone else had changed meanwhile, undone in
  /// favour of the newer version (#2029).
  outdatedSet,
  attachment,
  adjustment,
  keptSong,

  /// A change of a mistake report on the server, undone (#1264).
  report,

  /// A change of a person without an account, undone (#1264).
  contact,

  /// A change of a band arrangement, undone (#1264).
  arrangement,

  /// A new mistake report, kept on this device (#1264).
  keptReport,

  /// Freehand annotations, kept on this device (#1264).
  keptAnnotations,

  /// Personal settings, kept on this device (#1264).
  keptSettings;

  /// Whether the refused change stays on this device instead of being
  /// undone.
  bool get kept => switch (this) {
    keptSong || keptReport || keptAnnotations || keptSettings => true,
    _ => false,
  };
}

/// A change the server refused for good in a sync run (ADR-0004): an
/// attachment change on the server (#1229), a change of a song, set or
/// personal adjustment (#1260), or of a mistake report, contact, band
/// arrangement, annotations or personal settings (#1264). It is undone on this device, which gets the
/// server's version back, or loses the record when the server does not show
/// it to the person (#1248).
///
/// [id] is the record's ID (for an adjustment, its song's ID; for an
/// arrangement or annotations, the outbox record ID; for settings, the
/// user's ID); [name] is what the person knows it by (the song title of a
/// song, adjustment, report, arrangement or annotations; the name of a
/// contact; empty for settings); [songTitle] is the song of an attachment,
/// adjustment, report, arrangement or annotations.
typedef RefusedChange = ({
  RefusedRecord kind,
  String id,
  String name,
  String? songTitle,
});

/// Undoes the changes the server refused for good in a sync run (ADR-0004,
/// #1229, #1260), shared by the parts of the sync: the copy on this device
/// counts as one revision older than the server's, the pull cursor goes
/// below it and the outbox entry is removed, so the record is never sent
/// again and pulling its scope again brings the server's version back
/// ([pullAgain]); a record the server does not send back is removed.
class RefusedChanges {
  RefusedChanges(this.store);

  final SyncStore store;

  var _changes = <RefusedChange>[];

  /// Changes the person discarded (#2060): undone like the others, but there
  /// is nothing to tell.
  final _discarded = <(RefusedRecord, String)>{};

  /// Scopes (organization, band, user) to pull again, by cursor collection.
  final _scopes = <String, Set<String>>{};

  /// Undoes the refused [entry] of [change]: [revision] is the record's
  /// revision on this device (0 for a record the server never had), which
  /// [setRevision] lowers; [collection] and [scope] name the pull cursor,
  /// unless [cursor] names another cursor of the same pull (personal PDFs,
  /// ADR-0083, are pulled with the attachments). Without [tell] the change is
  /// not reported: the app made it by itself.
  Future<void> undo(
    OutboxEntry entry,
    RefusedChange change, {
    required String collection,
    required String scope,
    required int revision,
    required Future<void> Function(int before) setRevision,
    String? cursor,
    bool tell = true,
  }) async {
    final cursorName = cursor ?? collection;
    await store.db.transaction(() async {
      if (revision > 0) {
        final before = revision - 1;
        await setRevision(before);
        if (await store.cursor(scope, cursorName) > before) {
          await store.setCursor(scope, cursorName, before);
        }
      }
      await store.done(entry);
    });
    _scopes.putIfAbsent(collection, () => {}).add(scope);
    if (entry.discard) _discarded.add((change.kind, change.id));
    if (tell &&
        !_changes.any((c) => c.kind == change.kind && c.id == change.id)) {
      _changes.add(change);
    }
  }

  /// Pulls [scope] of [collection] again in this run ([pullAgain]) without
  /// an undone record of its own: the record of another collection that
  /// was undone brings records of this one back, e.g. a song whose
  /// deletion was refused brings back its attachments (#1781).
  void pullAlso(String collection, String scope) =>
      _scopes.putIfAbsent(collection, () => {}).add(scope);

  /// Removes the refused [entry] of [change] from the outbox without
  /// undoing it: what the person wrote stays on this device as it is
  /// (#1264).
  Future<void> keepLocal(OutboxEntry entry, RefusedChange change) async {
    await store.done(entry);
    if (!_changes.any((c) => c.kind == change.kind && c.id == change.id)) {
      _changes.add(change);
    }
  }

  /// Marks the undone song [id] as kept in the local library (#1263).
  void keep(String id) {
    _changes = [
      for (final c in _changes)
        if (c.kind == RefusedRecord.song && c.id == id)
          (
            kind: RefusedRecord.keptSong,
            id: c.id,
            name: c.name,
            songTitle: c.songTitle,
          )
        else
          c,
    ];
  }

  /// IDs of the records of [kind] undone since the last [take].
  Set<String> ids(RefusedRecord kind) => {
    for (final c in _changes)
      if (c.kind == kind) c.id,
  };

  /// Pulls the scopes of [collection] with undone records again ([pull]
  /// returns the IDs the server sent, recording none of them as changes of
  /// others), then hands the undone records of [kind] the server did not
  /// send back to [remove]. Returns the number of records pulled.
  Future<int> pullAgain(
    String collection,
    RefusedRecord kind, {
    required Future<Set<String>> Function(String scope, Set<String> quiet) pull,
    required Future<void> Function(Set<String> ids) remove,
  }) async {
    final scopes = _scopes.remove(collection);
    if (scopes == null) return 0;
    final undone = ids(kind);
    final pulled = <String>{};
    for (final scope in scopes) {
      pulled.addAll(await pull(scope, undone));
    }
    final gone = undone.difference(pulled);
    if (gone.isNotEmpty) await remove(gone);
    return pulled.length;
  }

  /// The changes undone since the last call, for the report of a sync run,
  /// without those the person discarded.
  List<RefusedChange> take() {
    final changes = [
      for (final c in _changes)
        if (!_discarded.contains((c.kind, c.id))) c,
    ];
    _changes = [];
    _discarded.clear();
    _scopes.clear();
    return changes;
  }
}
