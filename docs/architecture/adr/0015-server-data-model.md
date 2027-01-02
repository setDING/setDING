# ADR-0015: Server data model and access rules

- **Status:** Accepted
- **Date:** 2026-11-15

## Context

Phase 1 needs the PocketBase data model behind login, bands, invitations and sync.
ADR-0004 fixes the sync strategy (client UUIDs, server revisions, soft delete,
conflict handling for songs, last writer wins for sets) and ADR-0005 the
permissions. The details are not covered by those ADRs: how revisions are
assigned so that delta sync never misses a change, how set items are stored, how
permissions are enforced, and which (small) server logic is needed besides the
invitation hook.

## Decision

The schema is defined as versioned migrations in
[`server/pb_migrations`](../../../server/pb_migrations), the server logic in
[`server/pb_hooks`](../../../server/pb_hooks); both are deployed with
`make server-install` and tested against a real PocketBase in
[`server/test`](../../../server/test) as part of `make check`.

### Collections

The effective fields and rules are in the generated
[`rules.txt`](../../../server/test/golden/rules.txt); this table gives the purpose
and the main fields.

| Collection | Main fields (besides sync fields) | Synced |
|---|---|---|
| `users` | PocketBase auth collection (`email`, `first_name`, `last_name`, `nickname`, server-maintained display `name`; `emailVisibility` always false) | – |
| `organizations` | `name` (ADR-0017) | ✓ |
| `org_memberships` | `user`, `organization`, `role` (`admin`/`librarian`/`member`), `invite`; unique per user and organization (tombstones without a person excepted, ADR-0052) | ✓ |
| `bands` | `organization`, `name`, `stale_after_months` | ✓ |
| `memberships` | `user`, `band`, `role` (`admin`/`planner`/`member`); unique per user and band (same exception) | ✓ |
| `songs` | `organization`, `chordpro`, `title` (redundant copy for the admin UI and conflict dialogs), `created_by`, fields of language versions (ADR-0053, ADR-0077) and review (ADR-0060) | ✓ |
| `attachments` | `organization`, `song`, `name`, `file` (PDF or image, max. `SETDING_MAX_ATTACHMENT_MB`, default 5 MB, protected; ADR-0070), `pages`, `size_bytes` | ✓ |
| `personal_attachments` | the same with `user`: a person's own PDFs (ADR-0083) | ✓ |
| `arrangements` | `band`, `song`, `transpose`, `sequence`, `tempo` (ADR-0025) | ✓ |
| `setlists` | `band`, `name`, `gig_date`, `extra_dates`, `venue`, `origin` (set an imported set was made from, ADR-0043), lineup (ADR-0061), `items` (JSON array) | ✓ |
| `overlays`, `annotations`, `user_settings` | personal data of a `user`: adjustments (ADR-0020), drawings (ADR-0032), settings (ADR-0027) | ✓ |
| `song_reports` | `song`, `author`, `category`, `comment`, `screenshot`, `status` (ADR-0060) | ✓ |
| `contacts` | people of an `organization` without an account | ✓ |
| `invites` | `organization`, `band`, `token_hash` (hidden), `token_enc` (hidden, encrypted token, ADR-0005), `expires`, `revoked`, `created_by` | – |
| `org_requests` | requests for a new organization | – |

Other song metadata (artist, key, tempo, tags, sort fields) is derived from the
ChordPro text in the client (ADR-0003) and not stored on the server.

### Sync fields

Every synced record has a client-generated **UUID `id`** (the server generates a
UUID v4 only if none is sent), **`revision`**, **`updated_by`**, **`deleted`** and
the autodate fields `created`/`updated`.

- **One server-wide revision counter** (table `setding_sync`). A hook increments
  it in the **same transaction** that saves the record; SQLite serializes writes, so
  revisions become visible in increasing order and "all changes since revision X"
  never misses a change. Because the counter is shared, a client can keep a single
  cursor per organization, band or person.
- `revision` and `updated_by` are always set by the server; values sent by clients
  are ignored.
- Synced records are **never hard-deleted** through the API, not even by superusers;
  clients set `deleted`. Removing a member is `memberships.deleted = true`, so the
  affected device learns about it through sync.
- `attachments.organization` is redundant to `song.organization` so that delta sync
  filters it like the songs.

### Set items as JSON

The ordered items of a set (song reference, set-specific transposition and
sequence, pauses and text entries, each with its own UUID) are stored as **one JSON
array** in `setlists.items`, not as separate records. A set is always saved and
synced as a whole, which makes *last writer wins* (ADR-0004) consistent: concurrent
edits can never produce a mixed or duplicated ordering.

### Conflict detection for songs

When updating a song, the client sends the revision its change is based on in
`revision`. If the song's content changed on the server since then (its
`content_revision` is newer than the base, ADR-0053), the server refuses the update
with **HTTP 409** and the client resolves the conflict (ADR-0004). A change of only
the language version group or the language needs no base revision (last writer wins
per field, ADR-0053). A missing base
revision is refused with 400 for users (superusers in the admin UI are exempt).
The check runs in the transaction that saves the song and applies the sent fields
to the song as stored at that moment, so simultaneous updates are neither both
accepted nor undo each other's fields.
A set is checked as a whole when the client sends a base revision (#2029), against
its `content_revision`: the last change of more than the frozen plays (`played`,
ADR-0046; #2136). Other collections use last writer wins.

### Access rules (ADR-0005)

Enforced with PocketBase API rules and hooks; the client only mirrors them in the UI.
Who may do what is decided in the permission matrix of **ADR-0023**; the main lines:

| Collection | Read | Create | Update |
|---|---|---|---|
| `organizations` | members | signed-in users, as far as the registration mode allows it (ADR-0024) | admins |
| `org_memberships` | people of the organization | hooks only (founding, invitations) | admins (role, remove); a person may only leave |
| `bands` | members, organization admins | organization admins | band leaders, organization admins; set planners only `stale_after_months` |
| `memberships` | people of the band, organization admins | band leaders, organization admins | the same (role, remove); a member may only leave |
| `songs`, `attachments` | people of the organization | organization admins, librarians, band leaders | organization admins, librarians; a band leader their own song while nobody else changed it. `deleted` never by a leader |
| `setlists`, `arrangements` | people of the band, organization admins | band leaders, set planners, organization admins | the same |
| personal data | the person | the person | the person |
| `invites` | organization admins; band leaders those of their band | – (routes of the server) | the same, only `revoked` |
| `users` | self and people of the same organizations | as the registration mode allows it | self (deleting: with the password, ADR-0052) |

- Records cannot be moved to another organization or band (`organization`, `band`,
  `song`, `user` are fixed after creation); an attachment's song must belong to its
  organization.
- Attachment **files are immutable**; a new file is a new attachment record.
- A band and an organization must always keep **at least one admin**: demoting or
  removing the last active one is refused (hook, applies to superusers too).
- PDF files are **protected**: downloading needs a short-lived file token and read
  access to the attachment.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **Server-wide revision counter in the save transaction** (chosen) | Gap-free, ordered delta sync; one cursor per band | One extra write per save; requires wrapping write requests in a transaction |
| Revision per collection or per record (`revision + 1`) | Simple | A per-record counter cannot answer "changes since X"; per-collection needs several cursors |
| `updated` timestamp as sync cursor | No hook needed | Clock resolution and transaction order can skip changes |
| **Set items as JSON in the set** (chosen) | Atomic, consistent last writer wins, one record per set | Items cannot be queried individually on the server (not needed) |
| Set items as separate records | Mirrors the local table | Concurrent reordering can mix two orderings; many records per change |
| Hard delete plus a tombstone table | Smaller tables | Extra mechanism; soft delete is already decided in ADR-0004 |

## Consequences

- Deviations from the local `drift` schema are handled in the sync layer: set items
  are (de)serialized to `setlists.items`; song metadata is re-derived from ChordPro.
- Every schema change is a new migration file and goes through PRs and tests like code.
- The server tests download the pinned PocketBase (`PB_VERSION`) once per machine
  (`tool/server/fetch-pocketbase.sh`); CI needs access to GitHub releases.
- `make backend` starts a local PocketBase with the same schema and hooks for app
  development.
- Hard-deleting records in the admin UI is not possible; the trash purge removes the
  content of old soft-deleted records and keeps them as tombstones (ADR-0043).

## Decision log

- 2026-11-15: Proposed with the implementation of issue #13.
- 2026-11-15: Accepted by the owner.
- 2026-11-15: Extended by **ADR-0017** (accepted): `organizations` and `org_memberships`, `bands.organization`; `songs`, `attachments` and `invites` reference the organization instead of a band; users see the people of their organizations. Migration `1794900000_organizations.js`.
- 2026-11-15: Invitations (issue #16): `org_memberships.invite` (link a person joined with); organization admins may revoke links (`invites.revoked` only); links are created and redeemed through routes in `pb_hooks/invites.pb.js`. Migration `1795000000_invitations.js`.
- 2026-11-15: Personal adjustments (**ADR-0020**, issue #82): collection `overlays` (`user`, `song`, `data` JSON with the fields of layer 3, sync fields; unique per user and song; record ID derived from user and song, so all devices of a person use the same record). Private: only the user may list, create and change their overlays, and only for songs of their organizations; `user` and `song` cannot be changed. Deleting a song soft-deletes its overlays (`pb_hooks/songs.pb.js`). Migration `1795100000_overlays.js`.
- 2026-11-17: Registration mode (**ADR-0024**, issue #213): `invites.founder_name` and `invites.used_by` for founder invitations (no organization), rate limits enabled. Migration `1795200000_registration.js`.
- 2026-11-17: Finer-grained roles (**ADR-0023**, issue #215): `org_memberships.role` gains `librarian`, `memberships.role` gains `planner`; `songs.created_by` (set by `pb_hooks/songs.pb.js`); `invites.band`; `bands.members_can_edit_songs` removed after its members became librarians. Rules: sets for band leaders, set planners and organization admins; songs and attachments created by librarians, organization admins and band leaders, edited by librarians and organization admins or by the leader who created the song while they are its last editor, deleted by librarians and organization admins; invitations listed and revoked by organization admins and the leaders of their band. Migration `1795300000_roles.js`.
- 2026-11-17: Band arrangements (**ADR-0025**, issue #221): collection `arrangements` (`band`, `song`, `transpose`, `sequence`, `tempo`, sync fields; unique per band and song; the song must belong to the band's organization). Band members and organization admins read them; band leaders, set planners and organization admins create and change them; `band` and `song` cannot be changed. Deleting a song soft-deletes its arrangements (`pb_hooks/songs.pb.js`). Migration `1795400000_arrangements.js`.
- 2026-11-17: Restoring a soft-deleted song (`deleted` back to false, undo in the app, issue #267, ADR-0004) restores the personal adjustments and arrangements that deleting it soft-deleted: those of the song deleted with a revision above the song's deletion revision (`pb_hooks/songs.pb.js`). Ones deleted before the song stay deleted.
- 2026-11-17: Personal settings (**ADR-0027**, issue #338): collection `user_settings` (`user` unique, `data` JSON, sync fields; record ID a UUID v5 of the user). Private: only the user may list, view, create and update it; `user` cannot be changed; never hard-deleted. An update merges the sent keys of `data` into the stored ones (`pb_hooks/user_settings.pb.js`), so devices send only the keys they changed. Migration `1795500000_user_settings.js`.
- 2026-11-20: Bands and organizations cannot be deleted through the API (issue #627): their update rules refuse changes of `deleted`. The app never offered it and ADR-0023's permission matrix does not grant it, but band leaders could soft-delete their band and organization admins their organization with a direct API call (found in a permission review). Deleting a band and closing an organization will be features of their own with their rules decided then. Migration `1796100000_lock_band_org_deletion.js`.
- 2026-11-20: Deleting bands (**ADR-0044**, issue #628): `bands.deleted_at` and `bands.purged` (server only); `deleteRule` = active organization admin, and `DELETE` is turned into a soft delete by `pb_hooks/bands.pb.js` (also for superusers); `onRecordUpdateExecute` soft-deletes the band's sets (with its `deleted_at`), arrangements and memberships and revokes its invitations, and restores them on `PATCH {"deleted": false}` (organization admins, not purged; arrangements and memberships by revision, people who left the organization stay out). A deleted band takes no other update; sets, arrangements and memberships require `band.deleted = false` for create and update. Migration `1796200000_delete_bands.js`.
- 2026-11-20: Closing organizations (**ADR-0044**, issue #629): `organizations.deleted_at` and `organizations.purged` (server only); `deleteRule` = active organization admin, and `DELETE` is turned into a soft delete by `pb_hooks/organizations.pb.js` (also for superusers); its `onRecordUpdateExecute` soft-deletes the bands (with their own cascade), songs (with theirs) and attachments with the organization's `deleted_at` and revokes its invitations, and restores them on `PATCH {"deleted": false}` (its admins, not purged); organization memberships stay. While it is closed, the list and view rules of bands, sets, arrangements, band memberships, songs, attachments, invitations and other people's organization memberships admit only its admins, and songs, attachments, bands, organization memberships, personal adjustments, annotations and invitations take no writes. Migration `1796300000_close_organizations.js`.
- 2026-11-20: Song play history (**ADR-0046**, issue #660): set items may carry `played` (key, tempo, sequence frozen on the gig day). An update keeps the stored `played` of an item sent again with the same ID but without the field (`pb_hooks/setlists.pb.js`), so apps before 0.17.0 do not erase it. No schema change.
- 2026-11-20: Band repertoire (**ADR-0046**, issue #661): `bands.stale_after_months` (number, 0–36, 0 = 6 months). The update rule also lets set planners in; `pb_hooks/bands.pb.js` refuses any other field in their request. Migration `1796400000_band_stale_after.js`.
- 2026-11-20: Plays across the bands (**ADR-0046**, issue #662): custom route `GET /api/setding/plays/{organization}` (`pb_hooks/plays.pb.js`, `lib/plays.js`) sums up, per song and band, the past non-deleted sets of the organization's non-deleted bands (count, last date, last frozen key); only for active members of the organization, never set names or contents. No schema change.
- 2026-11-21: Set markers (**ADR-0047**, issue #722): marker items carry `icon` (a catalogue key); `type` stays `pause` or `text` for older apps. The hook `pb_hooks/setlists.pb.js` keeps the stored `icon` of an item sent again with the same ID but without the field, as for `played`. No schema change.
- 2026-11-21: Set archive (**ADR-0043** §1b, issue #707): `setlists.origin` (text, optional) holds the ID of the set an imported set was made from, so importing it again can offer to replace it. Written like the other fields; an update without it keeps it.
- 2026-11-21: Users can no longer delete their own account through the API (issue #778): PocketBase's default `deleteRule` let them, which hard-deleted their memberships and could leave an organization without an admin. `users.deleteRule = null`; superusers still can. Migration `1796600000_users_no_self_delete.js`.
- 2026-11-21: Deleting the own account (**ADR-0052**, issue #780): `users.deleteRule = "id = @request.auth.id"` again, `memberships.user` and `org_memberships.user` no longer cascade and are optional (tombstones without a person), rate limit `users:delete` (5 per minute); `pb_hooks/users.pb.js` with `lib/accounts.js` checks the password (`invalid_password`), refuses the only admin of an organization that is not closed (`organizations`/`last_admin`, the names in the message), soft-deletes the memberships, revokes the user's open invitations and clears the references in the delete's transaction. `keepLastAdmin` no longer applies in a closed organization. Migration `1796700000_account_deletion.js`.
- 2026-11-21: Language versions (**ADR-0053**, issue #804): `songs.work_id` (group ID, UUID), `songs.language` (`de|gsw|en|fr|it|es|pt|nl|other`) and the server-maintained `songs.content_revision`, the revision of the last change of anything but those two fields. The conflict check refuses an update whose base revision is older than `content_revision` (instead of any other revision), so a link change never makes a text change a conflict; a request that changes only `work_id` and/or `language` needs no base revision and keeps `updated_by` (a librarian linking a leader's own song does not take it from them, ADR-0023). A group ID used by a song of another organization is refused (`work_id`/`other_organization`). Hooks in `songs.pb.js`, `sync.pb.js` and `lib/songs.js`; migration `1796800000_language_versions.js`.
- 2026-11-23: Song review and mistake reports (**ADR-0060**, issue #987): `songs.review_state` (`""` = approved, `to_review`), `songs.review_reason` and the server-maintained `reviewed_by` / `reviewed_at`; the review fields are last writer wins like the link fields of ADR-0053 (no base revision, `content_revision` and `updated_by` kept), and an approved song has no reason. New synced collection `song_reports` (song, organization, author, category, comment, location JSON, optional protected screenshot ≤ 1 MB, status `open|resolved|withdrawn`, resolution, `resolved_by` / `resolved_at`, `revision`, `updated_by`, `deleted`, `purged`): everyone of the organization creates reports for themselves on songs not deleted; members read only their own, librarians, organization admins, band leaders and set planners all; the author changes or withdraws an open report; whoever may edit the song resolves or reopens it; `author`, `resolved_by` and `resolved_at` are set by `pb_hooks/song_reports.pb.js`; a screenshot is added once and never replaced. Reports follow their song into the trash and back (`songs.pb.js`), are purged with it as tombstones without text, location and screenshot (`lib/trash.js`) and deleted with a purged organization. Migration `1797000000_song_review.js`.
- 2026-11-27: PocketBase's unused default fields of `users` (issue #1197, deny by default): `avatar` (a public file field that allowed SVG) is removed; `emailVisibility` is a system field and stays, but the create and update rules refuse setting it to true and the migration clears it on every account, so members of the same organization never get an address through the users listRule (the lineup's addresses come from the route of ADR-0061); `name` stays as the server-maintained display name of ADR-0062. Migration `1797400000_lock_user_fields.js`; the test harness can now revert migrations (`PocketBase.downgrade`).
- 2026-12-05: Membership tombstones (**ADR-0052**, issue #1525): the unique indexes `idx_org_memberships_user_org` and `idx_memberships_user_band` cover memberships with a person only (`WHERE user != ''`), so an organization or band can hold the tombstones of several deleted accounts. Migration `1797800000_membership_tombstone_indexes.js`.
- 2026-12-05: Version label (**ADR-0077**, issue #1509): `songs.version_label`, free text of at most 40 characters on one line (no control characters), trimmed by the song hooks. It is a link field like `work_id` and `language` (`LINK_FIELDS` in `lib/songs.js`): a request that changes only link fields needs no base revision, keeps `content_revision` and `updated_by`. No new rule: whoever may edit the song sets it. Migration `1797700000_version_label.js`, tests in `version_label_test.dart` and the permission matrix test.
- 2026-12-06: Limits outside the storage limit (**ADR-0070**, issue #1619): `song_reports.screenshot_bytes`, the size of the screenshot, set by the server from the uploaded file and counted against the organization's storage limit (migration `1798100000_screenshot_bytes.js` fills it in); `pb_hooks/limits.pb.js` refuses a user's new song, set, report or annotation over the limit of its collection (`record_limit_reached`).
- 2026-12-19: Time of day of a set (issue #1838): `setlists.gig_date` keeps its type and now also carries the time of day the admin chooses, as a UTC timestamp like before. A set without a time is stored at local midnight, as every set was before, so old sets and old clients need no migration; the app shows a time only when it is not 00:00 local time (a gig at midnight shows no time). Sets of one day sort by the timestamp, so a set without a time comes first.
- 2026-12-19: Several dates for one set (**ADR-0088**, issue #1840): `setlists.extra_dates`, a JSON array of at most 20 further dates after `gig_date`, which stays the first date; validated and normalised by `pb_hooks/lib/set_dates.js` and cleared for a set without a gig date. No new rule: whoever may edit the set sets its dates; older apps keep the field by not sending it. Migration `1798500000_set_extra_dates.js`.
- 2026-12-29: Simultaneous updates of a song (issue #1958): PocketBase loads a record before the save transaction and saves all of its fields, so two updates with the same base revision could both pass the conflict check, and a change of a link or review field could write back the old text and `content_revision`. The song hook now opens the transaction itself, loads the stored song in it, applies the fields of the request and then checks the base revision.
- 2026-12-30: The hooks take every list of collections from one module, `pb_hooks/lib/collections.js` (#2036), including those of their registrations; before, the same names were repeated in nine files. `server/test/collections_test.dart` walks the schema and fails when a collection with a revision, or one that belongs to an organization, band or song, is missing in a list. No behaviour changes.
- 2026-12-30: **Memberships in rules are joined by key** (#2026, migration `1798600000_keyed_membership_rules.js`): each `@collection.memberships:x` or `@collection.org_memberships:x` was a join without a condition, so the cost of a list grew with all memberships on the server, squared or cubed with several of them. With 20 organizations of 15 people, 60 bands and 400 songs a pull ran into PocketBase's query timeout; with back-relations (`band.memberships_via_band`) it takes about 30 ms on the same machine, and about 130 ms with four times as many people (lists without a filter still go through all records once). All rules changed, also those for writing and the ones realtime checks for each connected client. `@collection` is no longer allowed in a rule (`server/AGENTS.md`, checked by a test).
- 2026-12-30: Body brought up to date with the decisions of the log (#2042): organizations own songs and files, the roles of ADR-0023, the collections added since; entries that had slipped under *Open points* are back in this log. No behaviour changes.
- 2026-12-30: The server checks the shape of `setlists.items` (a list of objects whose known fields have the right type; `pb_hooks/lib/set_items.js`), and the app leaves out what is malformed instead of ending the sync. An item whose ID another set on the device has gets a new ID there, so a set never takes the items of another one.
- 2026-12-30: Frozen plays and the conflict check of sets (#2136): the server-maintained, hidden `setlists.content_revision` is the revision of the last change of a set by more than `played` (`contentChanged` in `pb_hooks/lib/set_items.js`; empty values and left out ones are the same). Migration `1799000000_setlist_content_revision.js` fills it with `revision`.

## Open points

- Version history for songs (ADR-0004 open point) could reuse the revision counter.
