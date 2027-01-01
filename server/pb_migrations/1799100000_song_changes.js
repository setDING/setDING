/// <reference path="../pb_data/types.d.ts" />

// Change history of songs (ADR-0092, #2212): one entry per change of a song's
// text and per attachment added or removed, written by the hooks only
// (pb_hooks/song_changes.pb.js). No API rules: members of the organization
// read it through GET /api/setding/song-changes/{organization}
// (pb_hooks/lib/song_changes.js), nobody writes it.
//
// Every song starts with a `baseline`: its text at the time of this
// migration with its last editor, so that the first recorded change can be
// compared with what was there before. `seq` comes from the server-wide
// revision counter and orders the entries; a baseline takes the revision of
// its song.
migrate(
  (app) => {
    const collection = new Collection({
      type: "base",
      name: "song_changes",
      fields: [
        {
          name: "song",
          type: "relation",
          collectionId: app.findCollectionByNameOrId("songs").id,
          required: true,
          maxSelect: 1,
          cascadeDelete: true,
        },
        {
          name: "organization",
          type: "relation",
          collectionId: app.findCollectionByNameOrId("organizations").id,
          required: true,
          maxSelect: 1,
          cascadeDelete: true,
        },
        // Empty for a change by the operator, and once the person deleted
        // their account (ADR-0052).
        {
          name: "user",
          type: "relation",
          collectionId: app.findCollectionByNameOrId("users").id,
          maxSelect: 1,
          cascadeDelete: false,
        },
        {
          name: "kind",
          type: "select",
          required: true,
          maxSelect: 1,
          values: ["baseline", "created", "text", "attachment_added", "attachment_removed"],
        },
        // The song after the change; empty for an attachment.
        { name: "title", type: "text", max: 1000 },
        { name: "chordpro", type: "text", max: 2000000 },
        // The name of the attachment.
        { name: "attachment", type: "text", max: 1000 },
        { name: "seq", type: "number", onlyInt: true, min: 0 },
        { name: "at", type: "date", required: true },
      ],
      indexes: [
        "CREATE INDEX idx_song_changes_org ON song_changes (organization, seq)",
        "CREATE INDEX idx_song_changes_song ON song_changes (song, seq)",
      ],
    });
    app.save(collection);
    app
      .db()
      .newQuery(
        "INSERT INTO song_changes " +
          "(id, song, organization, user, kind, title, chordpro, attachment, seq, at) " +
          "SELECT substr(lower(hex(randomblob(8))), 1, 15), id, organization, updated_by, " +
          "'baseline', title, chordpro, '', revision, updated FROM songs WHERE purged = FALSE",
      )
      .execute();
  },
  (app) => app.delete(app.findCollectionByNameOrId("song_changes")),
);
