/// <reference path="../pb_data/types.d.ts" />

// Personal adjustments (ADR-0020): an update merges the sent keys of `data`
// into the stored ones, so two devices of a person that changed different
// things of a song offline keep both changes, and an app keeps the keys only
// a newer one knows (#2028).
//
// Apps always send all the keys they know; `data_keys` names those that
// changed on the device, and only they are taken over. Apps before 0.32.0 send
// no `data_keys`: all of their keys count. A record that comes back after its
// song was deleted is replaced as a whole.
//
// The merge and the save run in one write transaction on the record as it is
// stored then (#2033); sync.pb.js runs the save in this transaction too.

onRecordUpdateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    require(`${__hooks}/lib/sync.js`).rebaseOnStored(e);
    const body = e.requestInfo().body || {};
    const original = e.record.original();
    if ("data" in body && !original.getBool("deleted")) {
      const parse = (record) => {
        try {
          const value = JSON.parse(record.getString("data") || "{}");
          return value && typeof value === "object" && !Array.isArray(value) ? value : {};
        } catch (_) {
          return {};
        }
      };
      const sent = parse(e.record);
      const keys = Array.isArray(body["data_keys"]) ? body["data_keys"].map(String) : Object.keys(sent);
      const merged = parse(original);
      for (const key of keys) {
        if (Object.prototype.hasOwnProperty.call(sent, key)) merged[key] = sent[key];
        else delete merged[key];
      }
      e.record.set("data", merged);
    }
    e.next();
  });
}, "overlays");
