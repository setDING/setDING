/// <reference path="../../pb_data/types.d.ts" />

// Limits on the number and the text of records outside the storage limit
// (ADR-0070, issue #1619): the storage limit counts files only, so without these one
// member could fill the server's disk with songs, sets, reports or
// annotations. The limits are far above what a band needs; the operator
// changes them with environment variables.

/// What is limited, with the environment variable and the default.
const LIMITS = {
  songs: { env: "SETDING_MAX_SONGS_PER_ORGANIZATION", max: 10000 },
  setlists: { env: "SETDING_MAX_SETS_PER_BAND", max: 2000 },
  song_reports: { env: "SETDING_MAX_OPEN_REPORTS_PER_MEMBER", max: 200 },
  annotations: { env: "SETDING_MAX_ANNOTATIONS_PER_MEMBER", max: 5000 },
  // Personal PDFs of one person for one song (ADR-0083).
  personal_attachments: { env: "SETDING_MAX_PERSONAL_PDFS_PER_SONG", max: 5 },
};

const PERSONAL = { env: "SETDING_MAX_PERSONAL_DATA_MB", max: 20 };

/// The most text in MB, as a record holds up to 1 MB: `fields` of all records
/// of the same `scope` together. The annotations and the personal adjustments
/// of a person in an organization share one limit.
const TEXT_LIMITS = {
  songs: { env: "SETDING_MAX_SONG_TEXT_MB", max: 100, scope: "organization", fields: ["chordpro"] },
  setlists: { env: "SETDING_MAX_SET_DATA_MB", max: 20, scope: "band", fields: ["items"] },
  annotations: { ...PERSONAL, fields: ["data"] },
  overlays: { ...PERSONAL, fields: ["data", "midi", "midi_programs"] },
};

/// The texts of the change history of an organization's songs (ADR-0092), in
/// MB; over it the oldest entries go (song_changes.js).
const HISTORY_LIMIT = { env: "SETDING_MAX_SONG_HISTORY_MB", max: 200 };

/// See [existing].
const REPORT_DAYS = 30;

/// The value of a limit: the default [max], the number from its environment
/// variable [env], or `null` (no limit) with `0` or `off`. Throws on any other
/// value that is not a whole number.
function limit({ env, max }) {
  const raw = ($os.getenv(env) || "").trim();
  if (raw === "") return max;
  if (raw === "0" || raw.toLowerCase() === "off") return null;
  if (!/^[1-9]\d*$/.test(raw)) {
    throw new Error(`${env} must be a whole number, or 0 or "off" for no limit, not "${raw}".`);
  }
  return Number(raw);
}

/// Throws when one of the environment variables is invalid (at the start).
function checkConfiguration() {
  for (const it of Object.values(LIMITS).concat(Object.values(TEXT_LIMITS), HISTORY_LIMIT)) limit(it);
}

function count(app, sql, params) {
  const result = new DynamicModel({ n: 0 });
  app.db().newQuery(sql).bind(params).one(result);
  return Number(result.n);
}

/// The records that count against the limit of the new record of [e]:
///
/// - songs of its organization and sets of its band, with those in the
///   trash (purged ones are empty tombstones and do not count);
/// - the reports of its author in its organization that are open, or that the
///   author closed themself (withdrew or resolved) within [REPORT_DAYS] days of
///   reporting: otherwise reporting and withdrawing in turn has no limit;
/// - the annotations of its user on songs of the song's organization;
/// - the personal PDFs of its user for its song that are not deleted
///   (ADR-0083): one in the trash does not take a place.
function existing(e, userId) {
  const record = e.record;
  // Not before the migration that adds the trash (tests of older schemas).
  const kept = record.collection().fields.getByName("purged") ? " AND purged = FALSE" : "";
  switch (record.collection().name) {
    case "songs":
      return count(
        e.app,
        "SELECT COUNT(*) AS n FROM songs WHERE organization = {:org}" + kept,
        { org: record.getString("organization") },
      );
    case "setlists":
      return count(
        e.app,
        "SELECT COUNT(*) AS n FROM setlists WHERE band = {:band}" + kept,
        { band: record.getString("band") },
      );
    case "song_reports":
      return count(
        e.app,
        "SELECT COUNT(*) AS n FROM song_reports WHERE organization = {:org} " +
          "AND author = {:user} AND (status = 'open' OR " +
          "((status = 'withdrawn' OR resolved_by = {:user}) AND created > {:since}))" + kept,
        {
          org: record.getString("organization"),
          user: userId,
          since: new DateTime().addDate(0, 0, -REPORT_DAYS).string(),
        },
      );
    case "annotations":
      return count(
        e.app,
        "SELECT COUNT(*) AS n FROM annotations a JOIN songs s ON s.id = a.song " +
          "WHERE a.user = {:user} AND s.organization = " +
          "(SELECT organization FROM songs WHERE id = {:song})",
        { user: userId, song: record.getString("song") },
      );
    case "personal_attachments":
      return count(
        e.app,
        "SELECT COUNT(*) AS n FROM personal_attachments " +
          "WHERE user = {:user} AND song = {:song} AND deleted = FALSE AND purged = FALSE",
        { user: userId, song: record.getString("song") },
      );
  }
  return 0;
}

/// A new record of a user (superusers are not limited) is refused with
/// `record_limit_reached` when the limit of its collection is reached. Runs
/// in the write transaction of the insert (limits.pb.js), so parallel
/// requests cannot both pass it.
function checkCreate(e) {
  if (!(e.auth && e.auth.collection().name === "users")) return;
  const max = limit(LIMITS[e.record.collection().name]);
  if (max === null) return;
  if (existing(e, e.auth.id) < max) return;
  throw new BadRequestError("The limit of records is reached.", {
    id: new ValidationError(
      "record_limit_reached",
      "The limit of records is reached. Delete what is no longer needed or ask the operator.",
    ),
  });
}

/// SQL for the bytes of the text [fields] of the table [alias].
function bytesOf(alias, fields) {
  return fields.map((f) => `COALESCE(octet_length(${alias}.${f}), 0)`).join(" + ");
}

/// The bytes that count together with [record], without its own.
function otherText(app, record, userId) {
  const { scope, fields } = TEXT_LIMITS[record.collection().name];
  if (scope) {
    const table = record.collection().name;
    return count(
      app,
      `SELECT COALESCE(SUM(${bytesOf("t", fields)}), 0) AS n FROM ${table} t ` +
        `WHERE t.${scope} = {:scope} AND t.id != {:id}`,
      { scope: record.getString(scope), id: record.id },
    );
  }
  let sum = 0;
  for (const table of Object.keys(TEXT_LIMITS).filter((name) => !TEXT_LIMITS[name].scope)) {
    sum += count(
      app,
      `SELECT COALESCE(SUM(${bytesOf("t", TEXT_LIMITS[table].fields)}), 0) AS n ` +
        `FROM ${table} t JOIN songs s ON s.id = t.song ` +
        "WHERE t.user = {:user} AND t.id != {:id} AND s.organization = " +
        "(SELECT organization FROM songs WHERE id = {:song})",
      { user: userId, id: record.id, song: record.getString("song") },
    );
  }
  return sum;
}

/// The bytes of the text of [record] as they will be stored.
function ownText(app, record) {
  let sum = 0;
  for (const field of TEXT_LIMITS[record.collection().name].fields) {
    sum += count(app, "SELECT octet_length({:text}) AS n", { text: record.getString(field) });
  }
  return sum;
}

/// The bytes of the text of [record] as it is stored now.
function storedText(app, record) {
  const table = record.collection().name;
  return count(
    app,
    `SELECT COALESCE(SUM(${bytesOf("t", TEXT_LIMITS[table].fields)}), 0) AS n ` +
      `FROM ${table} t WHERE t.id = {:id}`,
    { id: record.id },
  );
}

/// A record of a user whose text grows is refused with `text_limit_reached`
/// when the text of its scope goes over the limit ([TEXT_LIMITS]). What does
/// not grow is always saved, so a full scope can still be tidied up. Runs in
/// the write transaction, like [checkCreate].
function checkText(e) {
  if (!(e.auth && e.auth.collection().name === "users")) return;
  const max = limit(TEXT_LIMITS[e.record.collection().name]);
  if (max === null) return;
  const own = ownText(e.app, e.record);
  if (!e.record.isNew() && own <= storedText(e.app, e.record)) return;
  if (own + otherText(e.app, e.record, e.auth.id) <= max * 1024 * 1024) return;
  throw new BadRequestError("The limit of text is reached.", {
    id: new ValidationError(
      "text_limit_reached",
      "The limit of text is reached. Delete what is no longer needed or ask the operator.",
    ),
  });
}

module.exports = { LIMITS, TEXT_LIMITS, HISTORY_LIMIT, limit, checkConfiguration, checkCreate, checkText };
