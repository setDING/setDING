// The collections by what the hooks do with them (issue #2036). Every list
// of collections is here and nowhere else: the hooks take their
// registrations from it, too (`...require(…).SYNCED`).
//
// A new collection is added to each list it belongs to;
// `server/test/collections_test.dart` walks the schema and fails when one
// with a relation to an organization, band or song is missing.

/// Every saved record gets the next server revision (ADR-0004).
const SYNCED = [
  "organizations",
  "org_memberships",
  "bands",
  "memberships",
  "songs",
  "attachments",
  "setlists",
  "overlays",
  "arrangements",
  "user_settings",
  "annotations",
  "song_reports",
  "contacts",
  "personal_attachments",
];

/// Synced collections whose DELETE request is a soft delete with a cascade
/// (ADR-0044, `bands.pb.js`, `organizations.pb.js`); it is refused for the
/// other ones.
const SOFT_DELETE = ["bands", "organizations"];
const NEVER_DELETED = SYNCED.filter((name) => !SOFT_DELETE.includes(name));

/// In the trash (ADR-0043): `deleted_at`, `purged`, restored for 30 days and
/// purged after them, or at once when a user sets `purged` (#866). A single
/// attachment can be purged too, so that its file stops counting against the
/// storage limit (ADR-0070 §3). A song comes last, as it takes its files along.
const TRASH = ["attachments", "personal_attachments", "setlists", "songs"];

/// With a file that counts against the storage limit (ADR-0070, ADR-0083);
/// purged with their song.
const FILES = ["attachments", "personal_attachments"];

/// Deleted and restored with their song (ADR-0044).
const WITH_SONG = ["overlays", "arrangements", "annotations", "song_reports"];

/// Deleted and restored with their band, besides its sets, which go to the
/// trash with it.
const WITH_BAND = ["arrangements", "memberships"];

/// Deleted and restored with their organization (ADR-0044); what belongs to
/// them goes with them.
const WITH_ORGANIZATION = ["bands", "songs", "attachments"];

/// What the purge of a closed organization deletes for good, in this order,
/// with the filter that finds the organization's records.
const PURGED_WITH_ORGANIZATION = [
  ["overlays", "song.organization = {:org}"],
  ["annotations", "song.organization = {:org}"],
  ["song_reports", "organization = {:org}"],
  ["song_changes", "organization = {:org}"],
  ["arrangements", "band.organization = {:org} || song.organization = {:org}"],
  ["attachments", "organization = {:org}"],
  ["personal_attachments", "organization = {:org}"],
  ["setlists", "band.organization = {:org}"],
  ["memberships", "band.organization = {:org}"],
  ["invites", "organization = {:org}"],
  ["contacts", "organization = {:org}"],
  ["bands", "organization = {:org}"],
  ["songs", "organization = {:org}"],
  ["org_memberships", "organization = {:org}"],
];

/// The synced collections with a `content_revision`, and the module whose
/// `contentChanged` tells a change of the content (sync.pb.js).
const CONTENT_MODULES = { songs: "songs", setlists: "set_items" };

module.exports = {
  CONTENT_MODULES,
  SYNCED,
  SOFT_DELETE,
  NEVER_DELETED,
  TRASH,
  FILES,
  WITH_SONG,
  WITH_BAND,
  WITH_ORGANIZATION,
  PURGED_WITH_ORGANIZATION,
};
