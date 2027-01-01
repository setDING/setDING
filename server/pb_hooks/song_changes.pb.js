/// <reference path="../pb_data/types.d.ts" />

// Change history of songs (ADR-0092, #2212); the logic is in
// lib/song_changes.js.

onRecordCreateExecute((e) => {
  e.next();
  require(`${__hooks}/lib/song_changes.js`).recordText(e.app, e.record, "created");
}, "songs");

// Not a change of the language, the version group or the review status, and
// not the purge, which removes the history (trash.pb.js).
onRecordUpdateExecute((e) => {
  const original = e.record.original();
  const changed = ["title", "chordpro"].some((f) => e.record.getString(f) !== original.getString(f));
  e.next();
  if (changed && !e.record.getBool("purged")) {
    require(`${__hooks}/lib/song_changes.js`).recordText(e.app, e.record, "text");
  }
}, "songs");

// Attachments are recorded for requests only: closing and restoring an
// organization (ADR-0044) is no change of its songs. The entry and the save
// share one transaction, so a refused request leaves no entry.
onRecordCreateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    require(`${__hooks}/lib/song_changes.js`).recordAttachment(e);
    e.next();
  });
}, "attachments");

onRecordUpdateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    require(`${__hooks}/lib/song_changes.js`).recordAttachment(e);
    e.next();
  });
}, "attachments");

routerAdd("GET", "/api/setding/song-changes/{organization}", (e) =>
  require(`${__hooks}/lib/song_changes.js`).list(e), $apis.requireAuth("users"));
