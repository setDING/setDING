---
name: server-permission
description: Add or change a permission, role, collection, field, API rule, hook or custom route of the setDING PocketBase server, or a client permission check in band_view.dart. Keeps client check, server rules, API tests, the rules golden file and ADR-0023's matrix in one PR. Use for any change in server/pb_migrations or server/pb_hooks, and whenever a feature lets a role do something new.
---

# Server permission change

Binding source: [`server/AGENTS.md`](../../../server/AGENTS.md); roles and matrix:
ADR-0023. The server is the only place where permissions are enforced (#632):
anyone can call the API directly. **Deny by default.**

## Steps (all in the same PR)

1. **Decide the matrix row.** Which roles may do it, which are refused? Write it
   into the permission matrix of
   `docs/architecture/adr/0023-finer-grained-roles.md` (add a Decision log entry) - see the `adr`
   skill for README upkeep.
2. **Server rules.** Collection API rules in a new migration in
   `server/pb_migrations/`; hooks and custom routes in `server/pb_hooks/`.
   - Refuse fields the app never sends: `deleted`, `role`, tenant fields
     (`organization`, `band`, `user`), server-maintained fields (`revision`,
     `updated_by`, `created_by`).
   - Edit an existing rule only with `replaceInRule(rule, from, to)` (throws if
     `from` is missing), in the up **and** the down migration.
3. **Client check.** Adjust the `can…` getters (e.g. `canManageSets`) in
   `app/lib/data/band_view.dart`. It only hides UI, it never replaces the
   server check.
4. **API tests** in `server/test/`: call the API directly as **each role that
   must be refused** and one that is allowed, and verify on the server that
   nothing changed (not only the status code). Keep
   `server/test/permissions_test.dart` complete.
5. **Golden file.** `make rules-golden`, then read the diff of
   `server/test/golden/rules.txt` as the real change of the rules. Never edit it
   by hand; never update it just to make the test pass. After rebasing onto a
   `main` with other rule changes, run it again.
6. **Compatibility.** A server change must not break released clients of the
   current major version. If it does, raise `MIN_CLIENT_VERSION` in
   `server/pb_hooks/lib/compat.js` and see the `release` skill
   ("Releases that require an update").

## Gate

`make check` runs the server and app tests when `server/` changes. Mention in
the PR body: the matrix row, the refused roles tested, and the golden diff.
