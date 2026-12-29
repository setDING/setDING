/// <reference path="../pb_data/types.d.ts" />

// Conflict detection for songs (ADR-0004): a client sends the revision its
// change is based on in `revision`. If the content of the song changed on the
// server since then (`content_revision`, ADR-0053), the update is refused with
// 409 and the client shows both versions; songs are never silently
// overwritten. A change of the version group, the language, the version
// label or the review status alone needs no base revision: those fields are
// last writer wins (ADR-0053, ADR-0077, ADR-0060).
// Sets use last writer wins and are not checked.
// The check and the save run in one write transaction (PocketBase writes
// through a single connection) on the song as it is stored then, so of two
// simultaneous updates the second sees the first (#1958); sync.pb.js runs the
// save in this transaction too.
onRecordUpdateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    const songs = require(`${__hooks}/lib/songs.js`);
    songs.rebaseOnStored(e);
    songs.checkBaseRevision(e);
    songs.checkWorkId(e);
    songs.trimVersionLabel(e);
    songs.handleReview(e);
    e.next();
  });
}, "songs");

onRecordCreateRequest((e) => {
  const songs = require(`${__hooks}/lib/songs.js`);
  songs.checkWorkId(e);
  songs.trimVersionLabel(e);
  songs.handleReview(e);
  e.next();
}, "songs");

// Deleting a song removes the personal adjustments of all users
// (ADR-0020), the arrangements of all bands (ADR-0025), the freehand
// annotations of all users (ADR-0032) and the mistake reports (ADR-0060)
// for it: soft
// deletes, so the delta pull carries them to the devices. Restoring the song
// (undo, #267) restores the ones its deletion removed: those deleted since
// the song's deletion, i.e. with a higher revision. Ones deleted before stay
// deleted.
onRecordUpdateExecute((e) => {
  const wasDeleted = e.record.original().getBool("deleted");
  const deleting = e.record.getBool("deleted") && !wasDeleted;
  const restoring = !e.record.getBool("deleted") && wasDeleted;
  const deletedAt = e.record.original().getInt("revision");
  e.next();
  if (!deleting && !restoring) return;
  for (const collection of ["overlays", "arrangements", "annotations", "song_reports"]) {
    const records = e.app.findRecordsByFilter(
      collection,
      deleting ? "song = {:song} && deleted = false" : "song = {:song} && deleted = true && revision > {:since}",
      "",
      0,
      0,
      { song: e.record.id, since: deletedAt },
    );
    for (const record of records) {
      record.set("deleted", deleting);
      e.app.save(record);
    }
  }
}, "songs");

// The creator of a song (ADR-0023): band leaders may edit the songs they
// created as long as nobody else has changed them.
onRecordCreateRequest((e) => {
  const userId = require(`${__hooks}/lib/sync.js`).requestUserId(e);
  if (userId) e.record.set("created_by", userId);
  e.next();
}, "songs");
