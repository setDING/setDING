/// <reference path="../pb_data/types.d.ts" />

// Where a request of a person without an account came from, as a keyed hash of
// the network (pb_hooks/lib/org_requests.js): one network has a few open
// requests only. Cleared when the request is decided or expires.
migrate(
  (app) => {
    const requests = app.findCollectionByNameOrId("org_requests");
    requests.fields.add(new TextField({ name: "network", max: 64, hidden: true }));
    app.save(requests);
  },
  (app) => {
    const requests = app.findCollectionByNameOrId("org_requests");
    requests.fields.removeByName("network");
    app.save(requests);
  },
);
