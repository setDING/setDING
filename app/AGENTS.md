# AGENTS.md – app

Rules for working on the Flutter client in `app/`. The repository-wide rules in the
root [`AGENTS.md`](../AGENTS.md) apply as well.

## Settings screen

A new or changed setting follows the layout of
[ADR-0050](../docs/architecture/adr/0050-settings-screen-layout.md): it sits in a
titled `SettingsSection` and has a leading icon (`SettingsSwitch`,
`SettingsChoice` or a `ListTile` with `leading`, from
`lib/ui/settings/settings_layout.dart`). `test/settings_layout_test.dart` fails
otherwise. Every option is also listed in `settingsSearchEntries`
(`lib/ui/settings/settings_search.dart`), so the search finds it;
`test/settings_search_test.dart` fails otherwise (#1462).

## Database upgrades

A new schema version follows [ADR-0084](../docs/architecture/adr/0084-atomic-repeatable-database-upgrades.md):
its step in `AppDatabase._upgrade` (`lib/data/database.dart`) must be safe to
run again on a database that has it already. Use `_addColumn`, `_createIndex`
and `_alterTable` (never `m.addColumn`, `m.createIndex` or `m.alterTable`),
`INSERT OR IGNORE`, an `UPDATE` only of rows that still have the old value, and
read or drop an old column only while it exists. Raise
`AppDatabase.currentSchemaVersion` and add an upgrade test; the rerun test in
`test/migration_test.dart` then checks the new step on a current database.
Then run `make codegen` and `make schema-snapshot` and commit `database.g.dart` and the
new file in `test/schemas/`; `make check` fails when one is missing or stale.

## The fake server

Most tests use `test/fake_backend.dart` instead of a server. A behaviour of the
server that the sync depends on is asserted once in
`test/backend_contract_test.dart`, which runs against the fake and against a real
PocketBase (#2046). Teach the fake something new only together with its test there.
