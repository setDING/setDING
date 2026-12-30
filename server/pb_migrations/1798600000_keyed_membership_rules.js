/// <reference path="../pb_data/types.d.ts" />

// The rules find the memberships of the caller through back-relations
// (issue #2026, ADR-0023).
//
// Every `@collection.memberships:x` in a rule becomes a `LEFT JOIN` without a
// condition: each record is combined with every membership on the server, and
// with several of them with every pair and triple. A pull got slower with the
// number of users on the server and timed out at a few hundred. A
// back-relation (`band.memberships_via_band`) is joined by its key, so each
// record costs the memberships of its band or organization only.
//
// Who may do what does not change. The conditions on one back-relation of a
// rule bind the same row, as those on one alias did. Where a rule had several
// aliases, they become the same row; that is the same, because every one of
// them asks for the caller's own membership, and a person is at most once in
// a band and in an organization (unique indexes).

// [collection, rules, alias, kind, path to the organization or band, roles]:
// - `org`: the caller is in the organization;
// - `band`: the caller is in the band;
// - `leads`: the caller has a role in a band of the organization that is not
//   deleted.
// Roles after a "(" are in parentheses in the rule. Listed in the order in
// which they are in the rule, so the down migration finds them again.
const CHECKS = [
  ["annotations", "list view create update", "annotationorg", "org", "song.organization", ""],
  ["arrangements", "list view", "a4", "band", "band", ""],
  ["arrangements", "list view", "a5", "org", "band.organization", "admin"],
  ["arrangements", "list view", "closed3", "org", "band.organization", "admin"],
  ["arrangements", "create update", "a1", "band", "band", "admin"],
  ["arrangements", "create update", "a2", "band", "band", "planner"],
  ["arrangements", "create update", "a3", "org", "band.organization", "admin"],
  ["attachments", "list view", "o30", "org", "organization", ""],
  ["attachments", "list view", "closed6", "org", "organization", "admin"],
  ["attachments", "create", "r7", "org", "organization", "admin"],
  ["attachments", "create", "r8", "org", "organization", "librarian"],
  ["attachments", "create", "r9", "leads", "organization", "admin"],
  ["attachments", "update", "r10", "org", "organization", "admin"],
  ["attachments", "update", "r11", "org", "organization", "librarian"],
  ["attachments", "update", "r12", "leads", "organization", "admin"],
  ["bands", "list view", "b5", "band", "id", ""],
  ["bands", "list view", "o6", "org", "organization", "admin"],
  ["bands", "list view", "closed1", "org", "organization", "admin"],
  ["bands", "create", "o7", "org", "organization", "admin"],
  ["bands", "update", "b8", "band", "id", "admin"],
  ["bands", "update", "o9", "org", "organization", "admin"],
  ["bands", "update delete", "bandadmin", "org", "organization", "admin"],
  ["bands", "update", "stale", "band", "id", "planner"],
  ["contacts", "list view", "ct1", "org", "organization", "(admin|librarian|member"],
  ["contacts", "list view", "ct2", "org", "organization", "(admin"],
  ["contacts", "create", "ct3", "org", "organization", "(admin"],
  ["contacts", "create", "ct4", "org", "organization", "(admin|librarian|member"],
  ["contacts", "create", "ct5", "leads", "organization", "(admin|planner"],
  ["contacts", "update", "ct6", "org", "organization", "(admin"],
  ["contacts", "update", "ct7", "org", "organization", "(admin|librarian|member"],
  ["contacts", "update", "ct8", "leads", "organization", "(admin|planner"],
  ["contacts", "update", "ct9", "org", "organization", "(admin"],
  ["invites", "list view update", "r19", "org", "organization", "admin"],
  ["invites", "list view update", "r20", "band", "band", "admin"],
  ["invites", "list view", "closed7", "org", "organization", "admin"],
  ["memberships", "list view", "b10", "band", "band", ""],
  ["memberships", "list view", "o11", "org", "band.organization", "admin"],
  ["memberships", "list view", "closed4", "org", "band.organization", "admin"],
  ["memberships", "create", "b12", "band", "band", "admin"],
  ["memberships", "create", "o13", "org", "band.organization", "admin"],
  ["memberships", "update", "b14", "band", "band", "admin"],
  ["memberships", "update", "o15", "org", "band.organization", "admin"],
  ["org_memberships", "list view", "o3", "org", "organization", ""],
  ["org_memberships", "list view", "closed8", "org", "organization", "admin"],
  ["org_memberships", "update", "o4", "org", "organization", "admin"],
  ["organizations", "list view", "o1", "org", "id", ""],
  ["organizations", "update", "o2", "org", "id", "admin"],
  ["organizations", "delete", "closed1", "org", "id", "admin"],
  ["overlays", "list view create update", "overlayorg", "org", "song.organization", ""],
  ["personal_attachments", "list view create update", "personalorg", "org", "organization", ""],
  ["setlists", "list view", "b16", "band", "band", ""],
  ["setlists", "list view", "o17", "org", "band.organization", "admin"],
  ["setlists", "list view", "closed2", "org", "band.organization", "admin"],
  ["setlists", "create", "r13", "band", "band", "admin"],
  ["setlists", "create", "r14", "band", "band", "planner"],
  ["setlists", "create", "r15", "org", "band.organization", "admin"],
  ["setlists", "update", "r16", "band", "band", "admin"],
  ["setlists", "update", "r17", "band", "band", "planner"],
  ["setlists", "update", "r18", "org", "band.organization", "admin"],
  ["song_reports", "list view", "sr1", "org", "organization", "(admin|librarian|member"],
  ["song_reports", "list view", "sr2", "org", "organization", "(admin"],
  ["song_reports", "list view", "sr3", "org", "organization", "(admin|librarian"],
  ["song_reports", "list view", "sr4", "leads", "organization", "(admin|planner"],
  ["song_reports", "create", "sr5", "org", "organization", "(admin|librarian|member"],
  ["song_reports", "update", "sr6", "org", "organization", "(admin|librarian|member"],
  ["song_reports", "update", "sr7", "org", "organization", "(admin|librarian"],
  ["song_reports", "update", "sr8", "leads", "organization", "(admin"],
  ["song_reports", "update", "sr9", "org", "organization", "(admin|librarian"],
  ["song_reports", "update", "sr10", "leads", "organization", "(admin"],
  ["song_reports", "update", "sr11", "org", "organization", "(admin|librarian"],
  ["song_reports", "update", "sr12", "leads", "organization", "(admin"],
  ["songs", "list view", "o22", "org", "organization", ""],
  ["songs", "list view", "closed5", "org", "organization", "admin"],
  ["songs", "create", "r1", "org", "organization", "admin"],
  ["songs", "create", "r2", "org", "organization", "librarian"],
  ["songs", "create", "r3", "leads", "organization", "admin"],
  ["songs", "update", "r4", "org", "organization", "admin"],
  ["songs", "update", "r5", "org", "organization", "librarian"],
  ["songs", "update", "r6", "leads", "organization", "admin"],
];

const USERS = {
  from:
    "(@collection.org_memberships:mine.user ?= @request.auth.id && " +
    "@collection.org_memberships:mine.deleted ?= false && " +
    "@collection.org_memberships:theirs.user ?= id && " +
    "@collection.org_memberships:theirs.deleted ?= false && " +
    "@collection.org_memberships:theirs.organization ?= @collection.org_memberships:mine.organization)",
  to:
    "(org_memberships_via_user.deleted ?= false && " +
    "org_memberships_via_user.organization.org_memberships_via_organization.user ?= @request.auth.id && " +
    "org_memberships_via_user.organization.org_memberships_via_organization.deleted ?= false)",
};

/// The roles of a check for the membership [m], as they are in the rules.
function rolesOf(m, roles) {
  if (roles === "") return "";
  const any = roles
    .replace("(", "")
    .split("|")
    .map((role) => `${m}.role ?= "${role}"`)
    .join(" || ");
  return roles.startsWith("(") ? ` && (${any})` : ` && ${any}`;
}

/// The check with the alias, as before this migration.
function aliased(alias, kind, path, roles) {
  const m = `@collection.${kind === "org" ? "org_memberships" : "memberships"}:${alias}`;
  const mine = `${m}.user ?= @request.auth.id && ${m}.deleted ?= false${rolesOf(m, roles)}`;
  if (kind === "leads") {
    return `(${mine} && ${m}.band.organization ?= ${path} && ${m}.band.deleted ?= false)`;
  }
  return `(${m}.${kind === "org" ? "organization" : "band"} ?= ${path} && ${mine})`;
}

/// The check with a back-relation of the organization or band at [path].
function keyed(kind, path, roles) {
  const from = path === "id" ? "" : `${path}.`;
  if (kind === "leads") {
    const band = `${from}bands_via_organization`;
    const m = `${band}.memberships_via_band`;
    return `(${m}.user ?= @request.auth.id && ${m}.deleted ?= false${rolesOf(m, roles)} && ${band}.deleted ?= false)`;
  }
  const m = `${from}${kind === "org" ? "org_memberships_via_organization" : "memberships_via_band"}`;
  return `(${m}.user ?= @request.auth.id && ${m}.deleted ?= false${rolesOf(m, roles)})`;
}

function replaceInRule(rule, from, to) {
  if (!rule || !rule.includes(from)) throw new Error(`rule does not contain ${from}: ${rule}`);
  return rule.replace(from, () => to);
}

function change(app, replacementOf) {
  const collections = {};
  const edit = (name, rules, [from, to]) => {
    const collection = (collections[name] = collections[name] || app.findCollectionByNameOrId(name));
    for (const rule of rules.split(" ")) {
      const field = `${rule}Rule`;
      collection[field] = replaceInRule(collection[field], from, to);
    }
  };
  for (const [name, rules, alias, kind, path, roles] of CHECKS) {
    edit(name, rules, replacementOf(aliased(alias, kind, path, roles), keyed(kind, path, roles)));
  }
  edit("users", "list view", replacementOf(USERS.from, USERS.to));
  for (const name of Object.keys(collections)) app.save(collections[name]);
}

migrate(
  (app) => change(app, (from, to) => [from, to]),
  (app) => change(app, (from, to) => [to, from]),
);
