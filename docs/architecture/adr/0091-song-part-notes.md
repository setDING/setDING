# ADR-0091: Personal notes on song parts

- **Status:** Accepted
- **Date:** 2027-01-01

## Context

A drummer asked for notes in the song map of the drummer view (#2172): that a part
has a break, or where an accent falls. What exists does not cover it:

- **Drum notes in the song** (`{comment-drums: …}`, ADR-0026) show in the song map,
  but need the right to edit the song and are the same for every drummer.
- The **personal note** of a song (ADR-0006) is one text for the whole song and does
  not show in the drummer view. ADR-0006 already plans notes anchored to a section.
- **Freehand annotations** (ADR-0032) are not offered beside the song map (#1757). The
  map scrolls and changes with the font size, the sequence and the screen, so a
  stroke would lose its place.

A break is often what makes one chorus differ from the others, while a groove applies
to every chorus. Both must be possible.

## Decision

### A personal text note on a block of the song map

1. A block of the song map can carry a **typed note**: plain text, line breaks
   allowed, at most **200 characters**, at most **100 notes** per song.
2. The note is **personal** (layer 3, ADR-0006): only its author sees it, it needs no
   right to edit the song, and the ChordPro text is never changed.
3. It belongs to the **song**, not to a set, like every personal adjustment: it shows
   in every set with the song.

### Where it applies

| Scope | Shows on | Example |
|---|---|---|
| **Only here** (default) | This part, at this time it is played | The second chorus |
| **Every …** | Every part of the same kind | *Every chorus*, *Every verse* |

- A switch in the dialog changes the scope.
- A block shows at most one note of each scope, the one for every part first. Changing
  the scope to one that already has a note joins the two texts, on separate lines; if
  that is longer than 200 characters, the dialog says so and does not save.

### Anchor

- **Only here:** the kind of the part, its number, and whether it is played for the
  first, second, … time in the song map (`verse 2, 1st time`; `chorus, 2nd time`). The number is
  that of the section the block plays, so `V` and `V1` in a sequence mean the same.
- **Every …:** the kind alone. For a part with a name of its own (`Coda`) its name is
  the kind.
- A repeated part (`C x2`) is **one block** and counts as one time. A note for the
  second pass says so in its text ("2nd time: break").
- **A note whose place does not exist** in the sequence shown (the song was changed, or
  a set plays the chorus only once) is not lost: it shows at the **end of the song
  map** under *Notes without their part*, with the name of its part, and can be edited
  or deleted there. It returns to its block when the place exists again.

### Editing

- Every block has a small **note button** (touch target at least 48 px) while it can
  take another note. A tap on a note opens it. Both are targets of their own and never
  turn a page; the rest of the map keeps its tap zones and scrolling (ADR-0026).
- The dialog has the text field, the scope, *Delete* (with undo) and **chips** that
  insert a common word: break, fill, stop, accent, softer, louder. The chips insert
  text in the language of the app; the note stays plain text.
- The beat and the click go on while the dialog is open. The page turner and the
  keyboard shortcuts turn no page while the text field has the focus.

### Where it shows

| Place | Notes on parts |
|---|---|
| Song map, every screen size | Yes, large, beside the drum notes of the song, with a note icon and another colour to tell them apart; follows the font size of the drummer view |
| Set list of the drummer view | No |
| Chord sheet, song view, song PDF (ADR-0074) | No |
| Lyrics projection (ADR-0068) | **Never sent** |
| Backup (ADR-0043) | Included with the personal adjustments |
| Song export and set archive | Not included, as they are personal |

The song map stays for the instrument drums only (ADR-0026).

### Data and sync

- **Client:** a nullable JSON column `personal_overlays.part_notes` (anchor → text), in
  one repeatable schema migration (ADR-0084).
- **Server:** no change of schema, rules or hooks. In the `data` of the overlay every
  note is a **key of its own**, `part_note:<anchor>`. The server and the client merge
  `data` key by key (ADR-0020, #2028), so notes written offline on two devices of a
  person both survive; for the same note the last one sent wins. A deleted note is a
  key named in `data_keys` and missing in `data`.
- 100 notes of 200 characters fit into the limit of `data` (100 kB) in the languages
  of the app. The limits are checked in the app.
- **Older apps** from 0.32.0 send only the keys they changed, those before send all the
  keys they know: both keep the notes on the server and do not show them.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **Typed notes on a part, scope selectable** (chosen) | Says break and groove alike; scales with the font; readable from the kit | Two scopes to explain |
| Only this place | One rule | A groove has to be typed for every chorus |
| Only every part of a kind | Simplest anchor | No break in one chorus only, the case that was asked for |
| Freehand drawing on the song map | Rhythms can be drawn | Needs a fixed layout; takes the tap zones; thin strokes are hard to read from the kit |
| Show the existing note of the song in the drummer view | No new data | Not at the part; can still follow on its own |
| Anchor to the source line, as for strokes | Exists already | One chorus written once is played several times; lines move when the song is edited |
| One `part_notes` key with all notes | One field | Two devices overwrite each other's notes |
| Notes in the song for everyone (`{comment-drums}`) | Exists already | Needs the right to edit; shared |

## Consequences

- A drummer prepares and corrects their own notes without asking anybody.
- Inserting a verse or renumbering parts can move a note to another part or to the end
  of the map, as the anchor is the number of the part and not its words.
- The `chordpro` package gives each song map block its anchor; it needs tests for
  sequences, chorus recalls, numbered and named parts.
- The reader of `data` must accept any number of `part_note:` keys, and the merge needs
  tests for two devices, for deleting, and for older apps.

## Decision log

- 2027-01-01: Proposed (#2172). Owner's direction: notes per part of the song, for this
  place only by default, switchable to all parts of the same kind.
- 2027-01-01: Accepted by the owner (#2172). Implementation: data and sync #2173, song
  map and dialog #2174.
- 2027-01-01: Data and sync implemented (#2173): `personal_overlays.part_notes` (schema
  69), one `part_note:` key per note, backup archive, `PartAnchor` in the `chordpro`
  package. The upgrade loads all adjustments again, so a device that is updated later
  also gets the notes written before.
- 2027-01-01: Song map and dialog implemented (#2174): a personal note is a tinted box
  (`secondaryContainer`) with the icon of one sheet, or of several for every part of the
  kind; the note button is at the end of the block and offers the scope that is still
  free. The control bar gets no action, so there is none for the quick button.

## Open points

- The size and colour of the notes, after a test on a tablet at the drum kit.
- Whether these notes should also show on the chord sheet for other instruments.
- Whether the personal note of the song should show in the drummer view.
