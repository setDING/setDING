/// <reference path="../pb_data/types.d.ts" />

// Rate limits for the sync of signed-in people (#2027, owner decision).
//
// The app sends one request per record, so PocketBase's default limit for
// creating records (`*:create`, 20 per 5 s) made an import of 500 songs wait
// for minutes. Signed-in people may create more records of the collections
// the app syncs; visitors and everything else (accounts, bands, memberships)
// keep the default. The limit on all requests (`/api/`, 300 per 10 s) stays
// above these, and the number of records stays limited (ADR-0070).
const COLLECTIONS = [
  "songs",
  "attachments",
  "personal_attachments",
  "setlists",
  "overlays",
  "arrangements",
  "annotations",
  "song_reports",
  "contacts",
  "user_settings",
];
const labels = COLLECTIONS.map((name) => `${name}:create`);

migrate(
  (app) => {
    const settings = app.settings();
    const others = (settings.rateLimits.rules || []).filter((r) => labels.indexOf(r.label) < 0);
    settings.rateLimits.rules = labels
      .map((label) => ({ label, audience: "@auth", duration: 10, maxRequests: 250 }))
      .concat(others);
    app.save(settings);
  },
  (app) => {
    const settings = app.settings();
    settings.rateLimits.rules = (settings.rateLimits.rules || []).filter(
      (r) => labels.indexOf(r.label) < 0,
    );
    app.save(settings);
  },
);
