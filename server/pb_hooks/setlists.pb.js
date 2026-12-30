/// <reference path="../pb_data/types.d.ts" />

// Fields of a set item that older apps do not know and drop when they save
// a set; the server keeps the stored value of an item with the same ID that
// is sent without the field, so older apps do not erase it and need no
// forced update. Newer apps always send the fields they know.
//
// - `played` (ADR-0046): how a song was played, frozen on the gig day;
//   known from 0.17.0 on.
// - `icon` (ADR-0047): the icon of a set marker; apps from 0.17.0 keep it
//   as an unknown field, older ones drop it.
// - `details` (ADR-0087): the notes of a set marker, like `icon`. Newer
//   apps send an empty string when a marker has none, which clears them.

//
// A set is saved as a whole, so a change based on an older version than the
// stored one would undo what someone else changed meanwhile (#2029): a client
// sends the revision its change is based on in `revision`, and an outdated
// one is refused with 409, as for songs. Outdated means older than
// `content_revision`: the plays an app froze by itself (`played`) raise only
// `revision`, so they never undo a change made by hand (#2136). Apps before 0.32.0 send none; their
// change still wins. The check, the merge and the save run in one write
// transaction on the set as it is stored then (see `rebaseOnStored`).

onRecordUpdateRequest((e) => {
  e.app.runInTransaction((txApp) => {
    e.app = txApp;
    const sync = require(`${__hooks}/lib/sync.js`);
    sync.rebaseOnStored(e);
    const base = (e.requestInfo().body || {})["revision"];
    if (base !== undefined && base !== null && base !== "" &&
      !(Number(base) >= e.record.original().getInt("content_revision"))) {
      throw new ApiError(409, "The set was changed on the server.", {
        revision: new ValidationError("conflict", "The set was changed on the server."),
      });
    }
    e.next();
  });
}, "setlists");

onRecordUpdateRequest((e) => {
  const kept = ["played", "icon", "details"];
  const parse = (record) => {
    try {
      const value = JSON.parse(record.getString("items") || "[]");
      return Array.isArray(value) ? value : null;
    } catch (_) {
      return null;
    }
  };
  const stored = parse(e.record.original());
  const sent = parse(e.record);
  if (stored && sent) {
    const byId = {};
    for (const item of stored) {
      if (item && typeof item === "object" && item.id) byId[item.id] = item;
    }
    let changed = false;
    for (const item of sent) {
      if (!item || typeof item !== "object" || !item.id) continue;
      const before = byId[item.id];
      if (!before) continue;
      for (const field of kept) {
        if (!(field in item) && before[field]) {
          item[field] = before[field];
          changed = true;
        }
      }
    }
    if (changed) e.record.set("items", sent);
  }
  e.next();
}, "setlists");

// The items are free JSON that every device of the band reads: `items` must
// be a list of objects whose known fields have the right type.
onRecordCreateRequest((e) => {
  require(`${__hooks}/lib/set_items.js`).validate(e);
  e.next();
}, "setlists");

onRecordUpdateRequest((e) => {
  // Not for a change of other fields: a set stored before this check can
  // still be renamed or deleted.
  if ("items" in (e.requestInfo().body || {})) {
    require(`${__hooks}/lib/set_items.js`).validate(e);
  }
  e.next();
}, "setlists");

// Several dates for one set (ADR-0088, #1840): checks `extra_dates`.
onRecordCreateRequest((e) => {
  require(`${__hooks}/lib/set_dates.js`).validate(e);
}, "setlists");

onRecordUpdateRequest((e) => {
  require(`${__hooks}/lib/set_dates.js`).validate(e);
}, "setlists");
