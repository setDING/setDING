/// <reference path="../pb_data/types.d.ts" />

// `setlists.content_revision` is the revision of the last change of a set by
// more than the frozen plays (`played` of its items, ADR-0046). The conflict
// check of a set compares the base revision of a change with it (#2136), so
// what an app froze by itself never undoes a change made by hand. Maintained
// by the server only (pb_hooks/sync.pb.js); no client needs it.
migrate(
  (app) => {
    const sets = app.findCollectionByNameOrId("setlists");
    sets.fields.add(new NumberField({ name: "content_revision", onlyInt: true, min: 0, hidden: true }));
    app.save(sets);
    app.db().newQuery("UPDATE setlists SET content_revision = revision").execute();
  },
  (app) => {
    const sets = app.findCollectionByNameOrId("setlists");
    sets.fields.removeByName("content_revision");
    app.save(sets);
  },
);
