// Helpers for the song hooks: language versions (ADR-0053), other versions
// (ADR-0077) and the review status (ADR-0060).

/// Fields of a song that are last writer wins per field and never part of
/// the conflict check: the version group, the language, the version label
/// and the review status.
const LINK_FIELDS = ["work_id", "language", "version_label", "review_state", "review_reason"];

/// Fields of the review status a client writes; `reviewed_by` and
/// `reviewed_at` follow them and are set by the server.
const REVIEW_FIELDS = ["review_state", "review_reason"];

/// Fields whose change is a change of the song's content (ADR-0004): the
/// conflict check and `content_revision` follow them.
const CONTENT_FIELDS = ["organization", "title", "chordpro", "deleted", "deleted_at", "purged"];

/// True if an update request changes only link or review fields (besides an
/// optional base revision).
function isLinkOnlyRequest(e) {
  const keys = Object.keys(e.requestInfo().body || {}).filter((k) => k !== "revision");
  return keys.length > 0 && keys.every((k) => LINK_FIELDS.includes(k));
}

/// True if an update changes the content of the song.
function contentChanged(record) {
  const original = record.original();
  return CONTENT_FIELDS.some((f) => String(record.get(f)) !== String(original.get(f)));
}

/// Applies the change of an update request to the song as it is stored now.
/// PocketBase loads the record before the request's transaction starts, and
/// saves all of its fields: without this, a request would write back the old
/// values of the fields another one has just changed (#1958). Must run in the
/// transaction that saves the record.
function rebaseOnStored(e) {
  const loaded = e.record.original();
  const stored = e.app.findRecordById("songs", e.record.id);
  const body = e.requestInfo().body || {};
  for (const name of e.record.collection().fields.fieldNames()) {
    // The sync hooks set the revisions; `revision` in the body is the base.
    if (name === "id" || name === "revision" || name === "content_revision") continue;
    const changed = String(e.record.get(name)) !== String(loaded.get(name));
    if (name in body || changed) stored.set(name, e.record.get(name));
  }
  e.record = stored;
}

/// Refuses an update of the song's content that is based on an older content
/// than the stored one (ADR-0004); see [rebaseOnStored].
function checkBaseRevision(e) {
  if (isLinkOnlyRequest(e)) return;
  const base = (e.requestInfo().body || {})["revision"];
  if (base === undefined || base === null || base === "") {
    // Superusers may edit without a base revision (admin UI).
    if (!(e.auth && e.auth.collection().name === "users")) return;
    throw new BadRequestError("Missing base revision.", {
      revision: new ValidationError("missing_base_revision", "Send the revision the change is based on."),
    });
  }
  if (Number(base) < e.record.original().getInt("content_revision")) {
    throw new ApiError(409, "The song was changed on the server.", {
      revision: new ValidationError("conflict", "The song was changed on the server."),
    });
  }
}

/// Refuses a group ID that a song of another organization already uses:
/// language versions stay within one library (ADR-0017, ADR-0053).
function checkWorkId(e) {
  const workId = e.record.getString("work_id");
  if (workId === "") return;
  const others = e.app.findRecordsByFilter(
    "songs",
    "work_id = {:work} && organization != {:org}",
    "",
    1,
    0,
    { work: workId, org: e.record.getString("organization") },
  );
  if (others.length > 0) {
    throw new BadRequestError("The group belongs to another organization.", {
      work_id: new ValidationError("other_organization", "The group belongs to another organization."),
    });
  }
}

/// Trims the version label of a song (ADR-0077), so a label of blanks is no
/// label and the length limit counts what is shown.
function trimVersionLabel(e) {
  e.record.set("version_label", e.record.getString("version_label").trim());
}

/// Keeps the review fields of a song consistent for a write request: an
/// approved song has no reason, and `reviewed_by` / `reviewed_at` name who
/// set the current state and when. Clients cannot set them.
function handleReview(e) {
  const record = e.record;
  if (record.getString("review_state") === "") record.set("review_reason", "");
  const original = record.isNew() ? null : record.original();
  const changed = original
    ? REVIEW_FIELDS.some((f) => record.getString(f) !== original.getString(f))
    : record.getString("review_state") !== "";
  if (changed) {
    record.set("reviewed_by", require(`${__hooks}/lib/sync.js`).requestUserId(e));
    record.set("reviewed_at", new DateTime());
  } else if (original) {
    record.set("reviewed_by", original.getString("reviewed_by"));
    record.set("reviewed_at", original.getString("reviewed_at"));
  } else {
    record.set("reviewed_by", "");
    record.set("reviewed_at", "");
  }
}

module.exports = {
  LINK_FIELDS,
  isLinkOnlyRequest,
  contentChanged,
  rebaseOnStored,
  checkBaseRevision,
  checkWorkId,
  trimVersionLabel,
  handleReview,
};
