/// <reference path="../pb_data/types.d.ts" />

// Limits on the number of songs, sets, open reports and annotations
// (ADR-0070, issue #1619) and of personal PDFs per song (ADR-0083); the
// logic is in lib/limits.js.

// The check and the insert run in one write transaction (PocketBase writes
// through a single connection), so parallel requests cannot both pass it;
// sync.pb.js runs the save in this transaction too.
onRecordCreateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    require(`${__hooks}/lib/limits.js`).checkCreate(e);
    e.next();
  });
}, ...Object.keys(require(`${__hooks}/lib/limits.js`).LIMITS));

// The text of the records together (ADR-0070). An update of annotations is
// checked in annotations.pb.js once its strokes are merged: PocketBase runs
// the hooks of different files in no fixed order.
onRecordCreateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    require(`${__hooks}/lib/limits.js`).checkText(e);
    e.next();
  });
}, ...Object.keys(require(`${__hooks}/lib/limits.js`).TEXT_LIMITS));

onRecordUpdateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    require(`${__hooks}/lib/limits.js`).checkText(e);
    e.next();
  });
}, ...Object.keys(require(`${__hooks}/lib/limits.js`).TEXT_LIMITS).filter((name) => name !== "annotations"));
