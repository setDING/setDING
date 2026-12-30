/// <reference path="../pb_data/types.d.ts" />

// Rules that allowed more than ADR-0023 grants:
//
// - `invites`: `revoked` can only be set. A band leader could make a link
//   valid again that an admin had revoked.
// - `users`: only signed-in people list and view accounts, as in the rules of
//   the other collections. The memberships of deleted accounts have no user,
//   like a visitor's empty ID.
// - `org_memberships`, `memberships`: those memberships stay deleted. An admin
//   could restore one, which then counted as a member without an account.
const REVOKE_ONLY = " && (@request.body.revoked:isset = false || @request.body.revoked = true)";
const SIGNED_IN = '@request.auth.collectionName = "users" && @request.auth.id != "" && (';

const WITH_ACCOUNT = ' && user != ""';
const MEMBERSHIPS = ["org_memberships", "memberships"];

/// Removes [prefix] and [suffix] from [rule]; throws when they are missing.
function unwrap(rule, prefix, suffix) {
  if (!rule.startsWith(prefix) || !rule.endsWith(suffix)) {
    throw new Error(`Unexpected rule: ${rule}`);
  }
  return rule.slice(prefix.length, rule.length - suffix.length);
}

migrate(
  (app) => {
    const invites = app.findCollectionByNameOrId("invites");
    invites.updateRule += REVOKE_ONLY;
    app.save(invites);
    const users = app.findCollectionByNameOrId("users");
    users.listRule = `${SIGNED_IN}${users.listRule})`;
    users.viewRule = `${SIGNED_IN}${users.viewRule})`;
    app.save(users);
    for (const name of MEMBERSHIPS) {
      const collection = app.findCollectionByNameOrId(name);
      collection.updateRule = `(${collection.updateRule})${WITH_ACCOUNT}`;
      app.save(collection);
    }
  },
  (app) => {
    for (const name of MEMBERSHIPS) {
      const collection = app.findCollectionByNameOrId(name);
      collection.updateRule = unwrap(collection.updateRule, "(", `)${WITH_ACCOUNT}`);
      app.save(collection);
    }
    const invites = app.findCollectionByNameOrId("invites");
    invites.updateRule = unwrap(invites.updateRule, "", REVOKE_ONLY);
    app.save(invites);
    const users = app.findCollectionByNameOrId("users");
    users.listRule = unwrap(users.listRule, SIGNED_IN, ")");
    users.viewRule = unwrap(users.viewRule, SIGNED_IN, ")");
    app.save(users);
  },
);
