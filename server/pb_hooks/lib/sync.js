// Shared helpers for the sync hooks (ADR-0004). PocketBase runs every hook
// handler in its own context, so handlers load this module with require().

/// Increments the server-wide revision counter and returns the new value.
/// Must run in the transaction that saves the record, so that revisions become
/// visible in increasing order (delta sync "all changes since revision X").
function nextRevision(app) {
  const row = new DynamicModel({ revision: 0 });
  app
    .db()
    .newQuery(
      "UPDATE setding_sync SET revision = revision + 1 WHERE id = 1 RETURNING revision",
    )
    .one(row);
  return row.revision;
}

/// ID of the signed-in user of a request, or "" for superusers and guests.
function requestUserId(e) {
  return e.auth && e.auth.collection().name === "users" ? e.auth.id : "";
}

/// Handles a create or update request of a synced record: records the author
/// and runs the save in a transaction (see nextRevision).
/// A change of only the language version group, the language or the review
/// status of a song keeps the last editor (ADR-0053, ADR-0060): linking or
/// approving a band leader's own song does not take it from them (ADR-0023).
function handleWriteRequest(e) {
  const linkOnly =
    e.record.collection().name === "songs" &&
    !e.record.isNew() &&
    require(`${__hooks}/lib/songs.js`).isLinkOnlyRequest(e);
  if (!linkOnly) e.record.set("updated_by", requestUserId(e));
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    e.next();
  });
}

/// Applies the change of an update request to the record as it is stored now.
/// PocketBase loads the record before the request's transaction starts, and
/// saves all of its fields: without this, a request would write back the old
/// values of the fields another one has just changed (#1958), and a hook that
/// merges into `e.record.original()` would merge into data another request
/// has replaced meanwhile (#2033). Must run in the transaction that saves the
/// record; afterwards `e.record.original()` is the stored record.
function rebaseOnStored(e) {
  const loaded = e.record.original();
  const stored = e.app.findRecordById(e.record.collection().name, e.record.id);
  const body = e.requestInfo().body || {};
  for (const name of e.record.collection().fields.fieldNames()) {
    // The sync hooks set the revisions; `revision` in the body is the base.
    if (name === "id" || name === "revision" || name === "content_revision") continue;
    const changed = String(e.record.get(name)) !== String(loaded.get(name));
    if (name in body || changed) stored.set(name, e.record.get(name));
  }
  e.record = stored;
}

module.exports = { nextRevision, requestUserId, handleWriteRequest, rebaseOnStored };
