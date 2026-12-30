/// <reference path="../pb_data/types.d.ts" />

// Sync fields of ADR-0004 for the synced collections (`SYNCED` in
// lib/collections.js): every saved record gets the next server revision,
// write requests record `updated_by`. Clients cannot set either field.

onRecordCreateRequest(
  (e) => require(`${__hooks}/lib/sync.js`).handleWriteRequest(e),
  ...require(`${__hooks}/lib/collections.js`).SYNCED,
);

onRecordUpdateRequest(
  (e) => require(`${__hooks}/lib/sync.js`).handleWriteRequest(e),
  ...require(`${__hooks}/lib/collections.js`).SYNCED,
);

// Songs and sets also keep the revision of their last content change
// (ADR-0053, #2136), which the conflict checks compare with.
onRecordCreateExecute((e) => {
  const revision = require(`${__hooks}/lib/sync.js`).nextRevision(e.app);
  e.record.set("revision", revision);
  if (require(`${__hooks}/lib/collections.js`).CONTENT_MODULES[e.record.collection().name]) {
    e.record.set("content_revision", revision);
  }
  e.next();
}, ...require(`${__hooks}/lib/collections.js`).SYNCED);

onRecordUpdateExecute((e) => {
  const revision = require(`${__hooks}/lib/sync.js`).nextRevision(e.app);
  e.record.set("revision", revision);
  const content = require(`${__hooks}/lib/collections.js`).CONTENT_MODULES[e.record.collection().name];
  if (content) {
    const { contentChanged } = require(`${__hooks}/lib/${content}.js`);
    e.record.set(
      "content_revision",
      contentChanged(e.record) ? revision : e.record.original().getInt("content_revision"),
    );
  }
  e.next();
}, ...require(`${__hooks}/lib/collections.js`).SYNCED);

// Records of synced collections are never hard-deleted through the API
// (deleteRule = null); a superuser deleting one in the admin UI would leave
// other devices with a stale copy, so it is refused here as well. Bands and
// organizations are deleted with DELETE, which `bands.pb.js` and
// `organizations.pb.js` turn into a soft delete (ADR-0044).
onRecordDeleteRequest((e) => {
  throw new BadRequestError("Set 'deleted' instead of deleting synced records.");
}, ...require(`${__hooks}/lib/collections.js`).NEVER_DELETED);
