/// <reference path="../pb_data/types.d.ts" />

// An attachment file holds at most 5 MB (was 1 MB), of a band and personal
// (ADR-0070, ADR-0083, issue #2216): scanned sheet music is often larger than
// 1 MB. Images share the field of `attachments` and so its limit. The storage
// limits per organization and person are unchanged.
const MB = 1024 * 1024;
const MAX = 5 * MB;
const MAX_BEFORE = 1 * MB;

function setMaxSize(app, maxSize) {
  for (const name of ["attachments", "personal_attachments"]) {
    const collection = app.findCollectionByNameOrId(name);
    collection.fields.getByName("file").maxSize = maxSize;
    app.save(collection);
  }
}

migrate(
  (app) => setMaxSize(app, MAX),
  (app) => setMaxSize(app, MAX_BEFORE),
);
