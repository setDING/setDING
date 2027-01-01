// Change history of songs (ADR-0092, #2212).

/// Entries of one page, and the text after which a page ends early: a song
/// holds up to 1 MB.
const PAGE_SIZE = 30;
const PAGE_TEXT = 1000000;

/// The kinds of entries that hold the text of the song.
const WITH_TEXT = "(kind = 'baseline' || kind = 'created' || kind = 'text')";

function add(app, values) {
  const record = new Record(app.findCollectionByNameOrId("song_changes"));
  for (const name in values) record.set(name, values[name]);
  record.set("seq", require(`${__hooks}/lib/sync.js`).nextRevision(app));
  record.set("at", new DateTime());
  app.save(record);
}

/// Whether the history exists: not before its migration (tests of older
/// schemas).
function exists(app) {
  return app.hasTable("song_changes");
}

/// Records the text of [song] after a change by its `updated_by`.
function recordText(app, song, kind) {
  if (!exists(app)) return;
  add(app, {
    song: song.id,
    organization: song.getString("organization"),
    user: song.getString("updated_by"),
    kind: kind,
    title: song.getString("title"),
    chordpro: song.getString("chordpro"),
  });
  prune(app, song.getString("organization"));
}

/// Records an attachment that the request [e] adds to its song, brings back
/// or removes. A new name is no change, as in the overview (ADR-0045).
function recordAttachment(e) {
  if (!exists(e.app)) return;
  const record = e.record;
  const isThere = !record.getBool("deleted");
  const wasThere = !record.isNew() && !record.original().getBool("deleted");
  if (isThere === wasThere) return;
  add(e.app, {
    song: record.getString("song"),
    organization: record.getString("organization"),
    user: require(`${__hooks}/lib/sync.js`).requestUserId(e),
    kind: isThere ? "attachment_added" : "attachment_removed",
    attachment: record.getString("name"),
  });
}

/// Removes the oldest entries of an organization while its texts are over
/// the limit (ADR-0070): an emergency brake against filling the disk, far
/// above what a library needs.
function prune(app, organization) {
  const { HISTORY_LIMIT, limit } = require(`${__hooks}/lib/limits.js`);
  const max = limit(HISTORY_LIMIT);
  if (max === null) return;
  app
    .db()
    .newQuery(
      "DELETE FROM song_changes WHERE organization = {:org} AND seq <= (" +
        "SELECT MAX(seq) FROM (SELECT seq, SUM(octet_length(chordpro)) OVER (ORDER BY seq DESC) AS kept " +
        "FROM song_changes WHERE organization = {:org}) WHERE kept > {:max})",
    )
    .bind({ org: organization, max: max * 1024 * 1024 })
    .execute();
}

/// Removes the history of a purged [song] with its texts (ADR-0043).
function purgeOf(app, song) {
  if (!exists(app)) return;
  app
    .db()
    .newQuery("DELETE FROM song_changes WHERE song = {:song}")
    .bind({ song: song.id })
    .execute();
}

/// GET /api/setding/song-changes/{organization}: the changes of its songs,
/// newest first, for active members of the organization, who see all of its
/// songs; everyone else gets 404, as if it did not exist. Songs in the trash
/// are left out. `song` limits them to one song and adds its `baseline`;
/// `before` is the `next` of the page before. An entry with a text also has
/// the text it replaced (`previous`), null when that is not known.
function list(e) {
  const orgId = e.request.pathValue("organization");
  const query = e.request.url.query();
  const song = query.get("song");
  const before = query.get("before");
  const found = e.app.findRecordsByFilter(
    "organizations",
    "id = {:org} && deleted = false",
    "",
    1,
    0,
    { org: orgId },
  );
  const member =
    found.length > 0 &&
    e.app.countRecords(
      "org_memberships",
      $dbx.hashExp({ organization: orgId, user: e.auth.id, deleted: false }),
    ) > 0;
  if (!member) throw new NotFoundError("The requested resource wasn't found.");
  if (before !== "" && !/^\d{1,15}$/.test(before)) throw new BadRequestError("Invalid page.");

  const filter =
    "organization = {:org} && song.deleted = false" +
    (song === "" ? " && kind != 'baseline'" : " && song = {:song}") +
    (before === "" ? "" : " && seq < {:before}");
  const records = e.app.findRecordsByFilter("song_changes", filter, "-seq", PAGE_SIZE + 1, 0, {
    org: orgId,
    song: song,
    before: Number(before || 0),
  });
  const changes = [];
  let text = 0;
  for (const record of records) {
    if (changes.length === PAGE_SIZE || text > PAGE_TEXT) break;
    const change = {
      id: record.id,
      song: record.getString("song"),
      user: record.getString("user"),
      kind: record.getString("kind"),
      at: record.getString("at"),
    };
    if (change.kind.startsWith("attachment")) {
      change.attachment = record.getString("attachment");
    } else {
      change.title = record.getString("title");
      change.chordpro = record.getString("chordpro");
      const previous =
        change.kind === "text"
          ? e.app.findRecordsByFilter(
              "song_changes",
              `song = {:song} && seq < {:seq} && ${WITH_TEXT}`,
              "-seq",
              1,
              0,
              { song: change.song, seq: record.getInt("seq") },
            )[0]
          : null;
      change.previous = previous
        ? { title: previous.getString("title"), chordpro: previous.getString("chordpro") }
        : null;
      text += change.chordpro.length + (previous ? change.previous.chordpro.length : 0);
    }
    changes.push(change);
  }
  const more = changes.length < records.length;
  return e.json(200, {
    changes: changes,
    next: more ? records[changes.length - 1].getInt("seq") : null,
  });
}

module.exports = { recordText, recordAttachment, purgeOf, list };
