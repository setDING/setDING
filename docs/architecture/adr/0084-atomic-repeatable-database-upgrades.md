# ADR-0084: Atomic and repeatable upgrades of the local database

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

The local database (drift/SQLite, ADR-0002) is upgraded step by step in
`AppDatabase.migration`: one block per schema version, then a refresh of the
song metadata (`afterUpgrade`, `refreshAllMetadata`). Drift stores the new
schema version (`PRAGMA user_version`) only after `beforeOpen`, and the steps
ran outside a transaction.

When the first start after an update was interrupted (an error in a later step
or in the refresh, or the app was quit while it ran), the database kept the old
version but already had some of the new columns. Every following start ran the
steps again and failed on the first column that existed: the macOS app did not
start any more (`duplicate column name: crop_pdf`, #1735). A device in that
state cannot be repaired by the user.

## Decision

1. **Atomic:** the whole upgrade (every step, the metadata refresh and the new
   `user_version`) runs in **one transaction** inside `onUpgrade`. An upgrade
   that fails or is interrupted leaves the database exactly as it was; the next
   start runs it again from the start.
2. **Repeatable:** every step must be safe to run again on a database that has
   it already, so a database that an older build left half upgraded is
   repaired:
   - columns through `_addColumn`, indexes through `_createIndex` and table
     rebuilds through `_alterTable` (a "new" column the table has keeps its
     values); never `m.addColumn`, `m.createIndex` or `m.alterTable` directly;
   - `INSERT OR IGNORE` instead of `INSERT`; an `UPDATE` only touches rows that
     still have the old value; `DROP COLUMN` and rebuilds that read an old
     column only while that column exists.
3. **Tested:** `migration_test.dart` runs the upgrade from **every** older
   schema version again on a current database and expects the same schema and
   the same data; a new step that is not repeatable fails there without a test
   of its own. A rules test rejects the direct migrator calls and plain
   `INSERT` in the upgrade steps.
4. **From databases that existed:** `app/test/schemas/v<N>.sql` holds the schema of
   every released version, written by the code of its release, and of every version
   from 68 on (`make schema-snapshot`). `schema_snapshots_test.dart` upgrades a
   database of each with data and expects the schema of a new one. A snapshot that
   is on a device never changes: a changed schema needs a new version.
5. **Never backwards:** a database of a newer version is refused
   (`NewerDatabaseException`) and left as it is; the start screen says to install
   the newest version.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| Transaction only | Simple | Does not repair databases that older builds already left half upgraded |
| Repeatable steps only | Repairs | A failed refresh still runs every step again on each start; partial states stay possible |
| Mark the metadata refresh as pending instead of running it in the transaction | Shorter transaction | A second state to keep in sync; the refresh is fast enough for one transaction |
| drift's generated step-by-step migrations (`stepByStep`) | Schema snapshots | Large rewrite of 57 versions; does not make the steps atomic or repeatable by itself |

## Consequences

- No start can leave the database in a state between two schema versions.
- Migration code needs the helpers and guards; the rerun test enforces them.
- The metadata refresh after an upgrade holds the transaction while it runs.

## Decision log

- 2026-12-10: Proposed after #1735 (macOS app did not start after an interrupted upgrade).
- 2026-12-10: Accepted by the owner; implemented with #1739.
- 2026-12-30: A start that fails, e.g. because the upgrade fails again on every start, shows a screen with the error and the diagnostic log instead of staying on the splash screen, and errors nobody catches are written to that log (#2043). The database is opened first, so a failing upgrade is the error shown.
- 2026-12-30: Upgrades are tested from the schemas of all 22 released versions instead of only from the current schema turned back, and a database of a newer version is refused (#2047). Drift calls `onUpgrade` for such a database too, so an older build stored its own version in it. `make check` fails when the generated database code is stale.

## Open points

-
