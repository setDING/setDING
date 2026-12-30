# Architecture

This document is the map of setDING: what the parts are, where they live and the
rules that hold between them. It names files, modules and types instead of linking
them; find them with your editor's file and symbol search. It keeps to facts that
change rarely. How a module works belongs in its code and its ADR; why a decision
was taken belongs in the ADRs (`docs/architecture/adr/`, index and roadmap in
`docs/architecture/README.md`).

Keep it current (see AGENTS.md): a PR that adds, removes or renames a top-level
folder or a folder of `app/lib/`, or that changes an invariant below, updates this
file. `app/test/architecture_test.dart` fails when the codemap misses a folder or
names a path that does not exist.

## Bird's eye view

setDING shows a band the chords of its songs on tablets, phones and computers
during a performance. Songs are ChordPro text with optional PDF sheet music. An
organization (a band, a music school, a church) owns a song library; its bands put
songs together into sets, and every member plays them from their own device.

```
 Flutter app (Android, iOS, Windows, macOS, Linux, web)          PocketBase server
┌──────────────────────────────────────────────────────┐        ┌──────────────────────┐
│ ui ─► data (repositories, drift/SQLite) ◄─ sync ─────┼─HTTPS─►│ collections + rules  │
│  │         ▲                                         │        │ pb_hooks (JS)        │
│  └─► chordpro package (parse, transpose, format)     │        │ pb_migrations (JS)   │
└──────────────────────────────────────────────────────┘        └──────────────────────┘
```

Each device holds the whole working set in a local SQLite database and plays from
it without a network. When a network is there, the sync engine pulls the changes
of others since the last revision it saw and pushes its own outbox. The server is a
self-hosted PocketBase: data model and access rules as migrations, behaviour that
rules cannot express as JavaScript hooks. The same Flutter code builds the native
apps and the web client; the web client is served by PocketBase itself.

## Codemap

### `packages/chordpro/`

Pure Dart package, no Flutter: the ChordPro parser (`parser.dart`, giving a `Song`),
the chord model with its structured suffix (`chord.dart`, `chord_suffix.dart`),
transposition and notation (B/H, Nashville, Roman numerals: `notation.dart`,
`conversions.dart`), key guessing (`key_guess.dart`), validation, formatting and
the editing helpers of the song editor (completion, brackets, highlighting). Both
renderers of the app and the lyrics projection build on its model. Tests live next
to it in `packages/chordpro/test/`.

### `app/` – the Flutter client

`app/lib/main.dart` starts the app; `app.dart` builds it. State is held in
Riverpod providers (`*_providers.dart`), navigation is `go_router`
(`ui/routes.dart`, one path per screen and record id).

- `app/lib/data/` – the local database (`AppDatabase` in `database.dart`, drift;
  tables in `database_tables.dart`, generated code in `database.g.dart`), the
  repositories, the domain model, attachment storage, import/export and backup
  archives, the change log of the overview. `band_view.dart` (`BandView`) turns the
  signed-in user's roles into the permissions the UI shows.
- `app/lib/sync/` – everything that talks to the server. `SyncBackend` is the
  interface, `pocketbase_*.dart` implement it with the PocketBase SDK; sessions,
  sign-in and invitations live here too. `SyncEngine` (`sync_engine.dart`) runs one
  sync; the parts per kind of record are in `sync/engine/` (`song_sync.dart`,
  `set_sync.dart`, `attachment_sync.dart`, `overlay_sync.dart`, …, with
  `ChangeRecorder` filling the change log). `update_check.dart` asks the server for
  the newest client version.
- `app/lib/settings/` – personal settings (synced with the account) and device
  settings (never synced), their stores and the song display options.
- `app/lib/ui/` – screens and widgets, one folder per area:
  - `songs/` – song list, song view, ChordPro editor, personal adjustments. The
    song list and the set's song picker are one list (`song_list.dart`).
  - `sets/` – sets, set editor, lineup, repertoire.
  - `live/` – performance mode: page turns, set navigation, drummer mode.
  - `render/` – draws a parsed song on screen (blocks, chords over lyrics,
    diagrams, ABC); `pdf/` – the second renderer, songs and set lists as PDF.
  - `annotations/` – personal freehand marks on ChordPro and PDF pages.
  - `overview/` – the start screen; `tuner/` – the tuner; `bands/`, `account/` –
    organizations, bands, people, sign-in; `settings/` with `settings_screen.dart` – the settings;
    `backup/`, `trash/`, `introduction/` – what their names say.
  - `platform/` – file views per platform; `widgets/` – the shared widgets every
    screen uses (UI design rules, `docs/development/ui-design.md`).
- `app/lib/platform/` – platform code behind one interface each, with
  `*_io.dart` (native) and `*_web.dart` variants picked by conditional imports:
  HTTP client, files, backup folder, self-update, wake lock, input devices.
- `app/lib/bootstrap/` – wires the platform services at start-up, native or web.
- `app/lib/audio/` – the pitch detection and the microphone of the tuner, the click
  of the drummer mode (one bar looped on the audio engine's clock).
- `app/lib/midi/` – program changes to a keyboard in live mode, device profiles.
- `app/lib/propresenter/` – the client of ProPresenter's network API and the export
  of a set as a playlist, with a test page in the developer mode.
- `app/lib/projection/` – the lyrics projection: a local web server in the native
  app that serves the lyrics as slides (stub on web).
- `app/lib/update/` – self-update of the Windows, Linux AppImage and macOS builds,
  the "What's new" notes.
- `app/lib/support/` – the support link; `app/lib/util/` – logging, version,
  semver.
- `app/lib/l10n/` – the ARB files of the UI texts (German is the reference) and
  the generated accessors in `l10n/generated/`.

Next to `lib/`: `test/` (unit and widget tests, including the rule tests
`architecture_test.dart` and `ui_rules_test.dart`), `integration_test/` (the real
app on Android, the web and end-to-end against a local PocketBase),
`test_screenshots/` (the screenshots of the website and the stores), `test_driver/`,
`tool/` (app-side helper scripts), `assets/`, `branding/` and the platform runners
`android/`, `ios/`, `macos/`, `windows/`, `linux/`, `web/`.

### `server/` – the PocketBase backend

- `server/pb_migrations/` – the data model and the access rules of every
  collection, one JavaScript migration per change; they run in order on start.
- `server/pb_hooks/` – server behaviour per area (`songs.pb.js`, `sync.pb.js`,
  `trash.pb.js`, `org_sets.pb.js`, …) with shared code in `pb_hooks/lib/`: the
  revision counter, soft deletes with cascades, storage limits, invitations,
  custom routes under `/api/setding/` and the pages mails and links open
  (`/invite`, `/reset-password`, `/confirm-email`, `/organization-request`).
- `server/test/` – Dart tests that start a real PocketBase with the migrations
  and hooks (`lib/pocketbase_harness.dart`) and check every rule through the API.
- `server/bin/` – backends for the app's integration and end-to-end tests.

`server/AGENTS.md` holds the rules for changes here.

### `website/`

The website and user documentation at setding.app: Astro Starlight, German at the
root and English under `/en/` (`website/src/content/docs/`). Its tests check the
app's help links, the release data and the examples. It is built and deployed
separately from the server.

### `tool/`

Scripts behind the `Makefile`: the test gate (`check.sh`, `check_select.py`, which
picks the jobs a change affects), dependency age and upgrade guard, releases and
changelog (`release/`), SBOM generator (`sbom/`, a Dart tool), server bundle and
deployment (`server/`, `server-dist/`), website server (`site/`), screenshots,
coverage and the web, Android and end-to-end test runners. Python tools have their
tests next to them (`test_*.py`).

### `docs/`

`architecture/` (overview, ADRs), `development/` (workflow and how-to per area),
`operations/` (running the server), `formats/` (archive formats), `examples/`
(ChordPro examples, including `feature-showcase.cho`, a regression test of the
package and the app), `screenshots/` (rendered screenshots), `store/` (store
listings).

### Repository root

`Makefile` (all commands, `make help`), `AGENTS.md` (rules for agents), `README.md`,
`CHANGELOG.md` (one section per release, also the GitHub Release text),
`SECURITY.md`, `LICENSE`, `renovate.json` (dependency updates), `.github/`
(workflows: release builds, App Store, Apple builds, the nightly check and the
manual CI of PRs) and `.claude/` (agent skills for the recurring workflows in
`.claude/skills/`; they point to the documents in `docs/development/`, which stay
binding).

## Invariants

- **The device works without the server.** Everything needed on stage is in the
  local database and the local files; no screen of live mode waits for the
  network (ADR-0001).
- **ChordPro text is the only source of a song.** Nothing derived from it (chords,
  key, sections, slides) is stored as a second truth; the client parses it when
  needed (ADR-0003). setDING's own directives start with `x_`.
- **Personal adjustments never change the shared song.** Transposition, capo,
  notes, annotations and display choices are overlays per person (ADR-0006).
- **Songs belong to the organization, sets to a band.** Nothing is shared across
  organizations (ADR-0017).
- **Only the server enforces permissions.** Anyone can call the PocketBase API
  directly, so every rule is deny by default and tested through the API in
  `server/test/`; the client's checks (`BandView`) only hide what would be refused
  (ADR-0023).
- **Sync is revision-based and never loses an edit silently.** The server stamps
  every change with a server-wide revision; clients pull since their last revision.
  A song changed on both sides becomes a conflict for the user; of a set the newer
  version stays and the person is told; most other records use last writer wins. A synced record is deleted by setting its
  `deleted` flag, so the deletion reaches every device (ADR-0004, ADR-0015).
- **The local library ("On this device") is never synced.**
- **Data, sync and settings do not depend on the UI.** No file in
  `app/lib/data/`, `app/lib/sync/` or `app/lib/settings/` imports from
  `app/lib/ui/`.
- **`dart:io` only in native-only files.** The web build shares all code with the
  apps; `dart:io` appears only in `*_io.dart` files, reached through conditional
  imports (ADR-0018).
- **The `chordpro` package knows nothing of Flutter, the database or the server.**
  It has no runtime dependencies at all.
- **An upgrade of the local database is atomic and repeatable.** All steps, the
  metadata refresh and the new schema version are one transaction, and every
  step can run again on a database that has it already (ADR-0084).
- **Old clients keep working until the server says otherwise.** Clients send their
  version; the server refuses versions below its minimum with HTTP 426 (ADR-0029).
  A schema change stays readable for the clients still allowed.

`app/test/architecture_test.dart` enforces the layering rules, the `dart:io` rule,
the package boundaries below and the codemap.

## Boundaries

- **App and server** meet only at the PocketBase HTTP API (records, realtime and the
  routes under `/api/setding/`), behind `SyncBackend` in the app. Nothing outside
  `app/lib/sync/` uses the PocketBase SDK.
- **The `chordpro` package and the app**: the package's public API is
  `package:chordpro/chordpro.dart`; the app does not reach into `src/`.
- **Native and web**: platform differences stay in `app/lib/platform/`,
  `app/lib/bootstrap/` and the `*_io.dart` / `*_web.dart` pairs; the rest of the
  app is the same code everywhere.
- **The website** reads nothing from the running server; it is a static site.

## Cross-cutting concerns

- **Permissions:** roles are ordered per organization (admin > librarian > member)
  and per band (leader > set planner > member); the matrix is in ADR-0023, the
  server rules in `server/pb_migrations/`, the client view in `BandView`.
- **Localization:** every UI text is in the ARB files in six languages (ADR-0008);
  song content is never translated.
- **UI design:** management screens use the shared widgets of `app/lib/ui/widgets/`
  and colours from the scheme (ADR-0051); live mode has its own stage theme
  (ADR-0007).
- **Errors and logging:** named loggers in `app/lib/util/log.dart` keep the last
  messages for support; logs contain no song content or credentials.
- **Testing:** the `chordpro` package and the server rules have their own suites;
  the app has unit and widget tests, integration tests on Android and the
  web, and end-to-end tests of two clients against one PocketBase. A contract suite keeps
  the fake server of the app's tests equal to the real one. `make check` runs
  the jobs a change affects (`docs/development/git-workflow.md`).
- **Releases and versions:** one Semantic Version for apps, web client and server
  (ADR-0028); the flow is in `docs/development/releases.md`.
- **Dependencies:** always the newest version, taken over within 10 days (ADR-0071).
