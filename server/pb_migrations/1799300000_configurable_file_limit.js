/// <reference path="../pb_data/types.d.ts" />

// The maximum size of an attachment is set by the operator with
// SETDING_MAX_ATTACHMENT_MB and checked in the create hook (ADR-0070, issue
// #2218, pb_hooks/lib/storage.js). The fields only keep the highest value the
// variable may have (MAX_ATTACHMENT_MB_CAP in pb_hooks/lib/operations.js).
const MB = 1024 * 1024;
const CAP = 20 * MB;
const MAX_BEFORE = 5 * MB;

function setMaxSize(app, maxSize) {
  for (const name of ["attachments", "personal_attachments"]) {
    const collection = app.findCollectionByNameOrId(name);
    collection.fields.getByName("file").maxSize = maxSize;
    app.save(collection);
  }
}

migrate(
  (app) => setMaxSize(app, CAP),
  (app) => setMaxSize(app, MAX_BEFORE),
);
