# ADR-0092: Change history of songs

- **Status:** Accepted
- **Date:** 2027-01-01

## Context

The owner wants to see who changed what and when in the songs (#2212). So far there
is only *Recent changes* on the overview (ADR-0045), from a log on the device: only
changes by others, only what this device noticed while syncing, 30 days, and only
"text changed" or "attachment changed". The card disappears once it was seen.

The server knows who created a song and who changed it last (`created_by`,
`updated_by`, ADR-0015), but neither earlier changes nor earlier texts.

## Decision

### What is recorded

The server keeps one entry per change in the collection **`song_changes`**, with the
song, the organization, the person, the time and the kind:

- `created` and `text`: a new song and every change of its title or ChordPro text, with
  the **title and text after the change**. The text before it is the one of the entry
  before.
- `attachment_added` and `attachment_removed`, with the name of the attachment.
- `baseline`: the text of every song at the time of the migration, with its last
  editor, so that the first recorded change can be compared. Its time is the last
  update of the record, which can be later than the last change of the text (a review
  or a language set since).

Not recorded: sets, band arrangements, personal adjustments and personal PDFs, the
review status, the language and the version group, a new name of an attachment,
deleting and restoring a song, and closing and restoring an organization.

Hooks write the entry in the transaction of the change (`pb_hooks/song_changes.pb.js`),
so a refused change leaves none. `seq`, from the server-wide revision counter, orders
the entries. They are not synced. Songs edited offline appear with the time at which
they were synced; several edits between two syncs are one entry.

### Who sees it

**Whoever sees the song**, so every member of the organization, including earlier
texts. The collection has no API rules; the route
`GET /api/setding/song-changes/{organization}` checks the membership and answers
everyone else with 404. It returns pages of 30 entries, newest first, for the library
or for one song (`song`), with the text before and after. **Nobody** writes, changes or
deletes entries through the API.

### How long it is kept

- **Without a time limit**, as long as the song exists. The entries of a song in the
  trash are hidden. Purging the song (ADR-0043) or its organization (ADR-0044) deletes
  them.
- An **emergency limit** of 200 MB of text per organization
  (`SETDING_MAX_SONG_HISTORY_MB`, `0` or `off` for none) keeps one account from filling
  the disk (ADR-0070): over it, the oldest entries go. Saving a song is never refused
  because of it. A library of 264 songs takes about 0.3 MB.
- Deleting an account (ADR-0052) removes the person from the entries, not the entries.

### In the app

- **Change history** in the ⋮ menu of the song list (the whole library) and in the ⋮
  menu of a song (only this one); also from a song in *Recent changes*. Not for the
  local library, which has no server.
- By day, with the person, the time and what changed in short (key, tempo, title,
  number of lines). A changed text opens to the lines before and after, with the
  comparison of the sync conflicts (ADR-0004).
- Loaded from the server when it is opened and not kept on the device, so it needs a
  connection and says so without one. An older server answers 404, and the app says
  that the history is not available.
- *Recent changes* on the overview stays as it is: it says what is new to this person,
  also offline. Its full list is grouped by day, too.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **History on the server** (chosen) | Complete, the same on every device, with the texts | New collection and route; needs a connection |
| Show what the device has | No server change, works offline | Own changes, older ones and the changed lines are missing |
| Sync the history to the devices | Works offline | Every device stores every earlier text for a rare look |
| Store only the differences | Less space | Every view rebuilds the texts; one broken entry breaks all older ones, and the texts are small |
| Only for those who may edit | Fewer people see earlier texts | Members wonder who changed their song and cannot look |

## Consequences

- Each change of a song stores its text again: a few KB each, also in the backups.
- A text that was removed from a song stays readable in its history until the song is
  purged.
- Restoring an earlier text becomes possible; it is not part of this decision.

## Decision log

- 2027-01-01: Proposed and accepted by the owner (#2212): on the server with the texts,
  for every member, without a time limit except for the emergency limit.

## Open points

- Restoring an earlier text from the history.
