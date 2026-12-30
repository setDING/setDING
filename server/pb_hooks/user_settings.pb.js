/// <reference path="../pb_data/types.d.ts" />

// Personal settings (ADR-0027): an update merges the sent keys into the
// stored settings (last writer wins per key), so two devices that changed
// different settings offline keep both changes.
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
    const stored = parse(e.record.original());
    const sent = parse(e.record);
    e.record.set("data", Object.assign({}, stored, sent));
    e.next();
  });
}, "user_settings");
