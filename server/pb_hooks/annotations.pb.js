/// <reference path="../pb_data/types.d.ts" />

// Personal freehand annotations (ADR-0032): an update merges the sent strokes
// into the stored ones by stroke ID (last writer wins per stroke), so two
// devices that annotated the same song offline keep all strokes. Tombstones
// of erased strokes (`{"deleted": true, "t": <ms>}`) stay for good (#2061): a
// device that was offline for months, or whose clock is wrong, would bring
// the stroke back. Only when the record would outgrow the field are the
// oldest ones dropped, so the drawing itself can still be saved.
// The merge and the save run in one write transaction on the record as it is
// stored then, so of two simultaneous updates the second merges into what the
// first saved (#2033); sync.pb.js runs the save in this transaction too.

onRecordUpdateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    require(`${__hooks}/lib/sync.js`).rebaseOnStored(e);
    const parse = (record) => {
      try {
        const value = JSON.parse(record.getString("data") || "{}");
        return value && typeof value === "object" && !Array.isArray(value)
          ? value
          : {};
      } catch (_) {
        return {};
      }
    };
    const merged = Object.assign({}, parse(e.record.original()), parse(e.record));
    require(`${__hooks}/lib/annotations.js`).fit(merged, parse(e.record), e.record.collection());
    e.record.set("data", merged);
    require(`${__hooks}/lib/limits.js`).checkText(e);
    e.next();
  });
}, "annotations");

// Deleting an attachment removes the annotations of all users on it; a
// restore (undo, #267) brings back the ones its deletion removed, as for
// songs (songs.pb.js).
onRecordUpdateExecute((e) => {
  const wasDeleted = e.record.original().getBool("deleted");
  const deleting = e.record.getBool("deleted") && !wasDeleted;
  const restoring = !e.record.getBool("deleted") && wasDeleted;
  const deletedAt = e.record.original().getInt("revision");
  e.next();
  if (!deleting && !restoring) return;
  const records = e.app.findRecordsByFilter(
    "annotations",
    deleting
      ? "attachment = {:attachment} && deleted = false"
      : "attachment = {:attachment} && deleted = true && revision > {:since}",
    "",
    0,
    0,
    { attachment: e.record.id, since: deletedAt },
  );
  for (const record of records) {
    record.set("deleted", deleting);
    e.app.save(record);
  }
}, "attachments");
