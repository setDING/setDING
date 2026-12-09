# ADR-0081: Set planners see the sets of the other bands of their organization

- **Status:** Proposed
- **Date:** 2026-12-09

## Context

A set is visible to its band, the organization's admins and the substitutes in its
lineup (ADR-0023, ADR-0061). Nobody else in the organization sees it.

Organizations with several bands plan together, though. A church with several
worship bands is the typical case. Whoever plans next Sunday's service wants to see:

- what the other bands played in the past weeks and months, and **how**: the order
  of the service with its markers (ADR-0047), the songs, their key, tempo and
  sequence;
- what the other bands plan for the coming weeks, so the same songs do not come
  up on two Sundays in a row.

What exists today does not answer this:

- The organization-wide play history (ADR-0046 v3) shows, per song, which bands
  played it, with the last date, key and count. By decision it returns **no set
  names and no set contents**, so the flow of a service cannot be seen.
- Organization admins see every set, but making a set planner an organization
  admin hands them the whole organization.
- Making a planner a set planner of every band also gives them **write** access to
  the other bands' sets.

Owner decisions (2026-12-09, #1674):

- People who may plan sets in a band (band leaders and set planners) see the sets
  of the organization's other bands **read-only**, synced and available offline.
- Only the **past 12 months and the upcoming sets** are shown.
- **Notes and the lineup** are not shown.

Forces:

- **Permissions on the server** (owner rule #632, ADR-0023): anyone can call the
  PocketBase API directly. A rule that is enforced only in the client is no rule.
- **PocketBase rules work per record, not per field.** If the `setlists` rules
  were widened, every field would go out with the record, including the lineup
  and the item notes.
- **Offline-first** (ADR-0001): planning happens at home, in the church office or
  in the rehearsal room, often without a reliable network.
- ADR-0061 has solved the same problem for substitutes. It uses a server route
  that computes what the caller may see from their own memberships, returns only
  the needed fields and is stored on the device. The rules of `setlists` stay per
  band.

## Decision

### 1. Who sees what

An **org set viewer** is a person who is a band leader (`memberships.role =
admin`) or a set planner (`planner`) of **at least one** non-deleted band of an
organization. For each such organization, they see the sets of the
organization's **other** bands: the bands they are not a member of. They see the
sets of their own bands as before.

A set is included when all of the following hold:

- it is not deleted, and its band is not deleted;
- it has a gig date, which lies **no more than 12 months before today** or
  **after today** (the upcoming sets). Sets without a gig date are drafts and
  are left out.

Organization admins already see every set and gain nothing. Librarians and band
members (role `member`) get no new right. A librarian who is also a set planner
of a band is an org set viewer through that band role.

### 2. Fields

The route returns per set:

- the set's ID, name, gig date and venue, and its band's ID and name;
- the items, in order:
  - **song items** with the song, the set-specific transposition and sequence,
    and the frozen `played` values (ADR-0046);
  - **markers** (ADR-0047) with icon and text, because they carry the flow of the
    service (welcome, reading, prayer, sermon). A marker's text is stored in the
    item's `note` and limited to 24 characters, so it is a label, not a note.

The route leaves out:

- the **notes** (`note`) of song items;
- the **lineup** (`lineup`, `lineup_custom`), so no names of people;
- `origin`, `updated_by` and every other field, including fields added later.
  The route builds an allowlist of fields instead of copying the record.

It also returns the **band arrangements** (ADR-0025) of the songs in these sets
(key, tempo, sequence), like the substitute route of ADR-0061. The client needs
them to show the key of an upcoming set, which has no `played` values yet, and
the approximate key of a past set without them ("≈ D", ADR-0046 *Fallback*).

Songs and attachments are not part of the route. The viewer sees them already as
a member of the organization (ADR-0017).

### 3. Server

- The rules of `setlists` and `arrangements` **stay per band** and are not
  widened.
- A new route `GET /api/setding/org-sets` computes the result from the caller's
  own band memberships and returns nothing else. It works like
  `GET /api/setding/lineup` (ADR-0061) and the plays route (ADR-0046 v3).
- API tests cover:
  - a band leader and a set planner see the other bands' sets in the window;
  - they see no set outside the window, no draft, no deleted set and no set of
    another organization;
  - the response contains no notes, no lineup and no `origin`;
  - band members, librarians without a band role, people of another
    organization and anonymous callers get nothing;
  - a viewer whose last leader or planner role ends gets nothing at the next
    call.
- ADR-0023's matrix gets the row *See the sets of the other bands of the
  organization, read-only, past 12 months and upcoming, without notes and lineup
  (ADR-0081)*: org admin ✓ (all sets already), librarian –, band leader ✓, set
  planner ✓, member –.

### 4. Device

- The client calls the route at **every sync** and **replaces** its stored
  result, so a set that leaves the window, is deleted or loses the right
  disappears at the next sync without a delta or tombstone (as in ADR-0061). The
  result is stored locally for offline use, with the time of the last sync.
- These sets are never edited. The client never freezes `played` in them
  (ADR-0046), because only clients with set rights in the set's own band do that.
- The sets of other bands do not count as plays of the viewer's band. The
  repertoire and the play history of the band (ADR-0046 v1/v2) stay per band.

### 5. Where the client shows it

- The **Sets tab** of a band in which the person plans sets gets *Sets of other
  bands* (*Sets anderer Bands*) in its ⋮ menu, next to *Repertoire*. It opens a
  read-only list: upcoming sets first, then the past ones, newest first; each
  entry shows the band, the date, the name and the venue. A filter chooses the
  band.
- A tap opens the set **read-only**, like a substitute's set (ADR-0061): the
  items with markers, and per song the sounding key, tempo and sequence. The key
  comes from `played` for a past set, from the band arrangement otherwise; a
  derived key is marked approximate. Songs open in the song view as usual.
- New UI texts go into all ARB files (ADR-0008). The website page about sets
  shows the list and the read-only set in a screenshot, in both languages
  (AGENTS.md).

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| Widen the `setlists` and `arrangements` list rules to the organization's band leaders and set planners | Normal delta sync, little server code | Rules are per record: lineup names and item notes go out with every set, and the 12-month window becomes a complex rule; contradicts ADR-0061's "rules stay per band" |
| **Server route, stored on the device** (chosen) | Only allowlisted fields leave the server; the window is computed on the server; offline; same pattern as ADR-0061 | One more route and local table; the whole result is fetched at every sync |
| Opt-in per band (*Sets visible to the organization*) | Each band decides | A new band field and setting; the owner wants it for every band; can be added later (open point) |
| Server route, online only | No local storage | No planning without a network (ADR-0001) |
| Extend the organization play history (ADR-0046 v3) with tempo and sequence | Small change, no new right | Song by song only; the order of a service and its markers stay invisible |
| Make planners set planners or organization admins of the other bands | No code | Grants write access or the whole organization, not read-only |

## Consequences

- Set planners plan with the whole organization in view, offline, without
  getting write access to other bands or seeing their people and notes.
- Every band's sets of the past 12 months and upcoming are visible to the
  leaders and planners of the other bands of the organization. This is a change
  for existing organizations; release notes and the website say so.
- The sync gets one more route call. Its result grows with the number of bands
  and sets in the window. That is a few hundred sets for a large organization,
  without attachments.
- ADR-0023's matrix and its server tests gain a row; ADR-0046's statement that
  set names and contents stay inside the band is narrowed to the play history
  route.
- The implementation follows in its own issues (server route and tests, client
  storage and sync, list and read-only view with screenshot and website page).

## Decision log

- 2026-12-09: Proposed (#1674). Owner decisions: band leaders and set planners
  see the other bands' sets read-only and offline; past 12 months and upcoming
  sets; notes and lineup are not shown.

## Open points

- **Opt-out per band:** should a band be able to hide its sets from the other
  bands (a band setting for leaders), for example a youth band or a private
  project?
- **Item notes:** song items carry notes such as "start a cappella". They are
  left out here as decided. Should notes that describe the music be shown after
  all, perhaps through a separate public note?
- **Copy as a template:** should a viewer be able to copy a set of another band
  into their own band as a new set (like the set import of ADR-0043, with
  `origin`)?
- **Set editor hints:** should the song picker of the set editor say that
  another band plays a song in an upcoming set ("Band B, Sun 14.12.")?
- **Live mode:** should a read-only set of another band open in live mode, or
  only in the set view?
- **Window:** is 12 months back the right length, or should it follow the band's
  `stale_after_months` (ADR-0046)?
