# ADR-0089: Sync by hand in live mode

- **Status:** Accepted
- **Date:** 2026-12-30

## Context

The sync is paused while live mode is open, so nothing changes on stage
(*Sync freeze*, ADR-0007; ADR-0004). What others changed arrives after live mode.

In a rehearsal this is in the way: someone corrects a chord, changes the band's key or
moves a song, and everyone else wants the change now. Today each of them has to leave
live mode, sync and start again. Users have asked for a way to sync from live mode
(#2087).

The reason for the freeze still holds at a gig: nothing may change on stage by itself.
A sync the musician starts is no such surprise.

## Decision

Live mode gets **Sync now**. It runs one sync because the musician asked for it;
**everything automatic stays paused** as before (ADR-0007).

### Starting it

- An entry **Sync now** in the *More* menu (⋮) of the control bar, for everyone who is
  signed in. No page turner key, gesture or hint starts it, so it cannot happen by
  accident while playing.
- Who wants it closer chooses it as an action of the quick button (ADR-0007, #2101); it is
  not among the default ones.
- It lifts the pause for **one run** and sets it again afterwards. Syncs requested
  meanwhile wait for the end of live mode, as today.
- The run is a normal one: it **fetches and sends**. Who made a change in live mode
  taps *Sync now* to send it, then the others tap to fetch it. Nobody's device changes
  because someone else tapped: this is no leader sync (ADR-0007).
- Playing goes on meanwhile: turns, beat and page turner work, nothing waits for the
  network. A second tap during a run starts no other one.

- **Offered after an own change:** when someone who may edit the set changes it for the
  band in live mode (a moved item, the band's key), the message about it offers
  *Sync now*, so sending it is not forgotten.

### Taking over the changes

The stage changes **once**, when the texts, sets and arrangements of the run are
stored, not record by record. PDFs still to be downloaded follow; until then the
previous file stays.

- **The open song is replaced at once** (owner decision) when its text, key, sequence or
  tempo changed. The other songs of the set are renewed as well and fitted ahead in idle
  time again.
- **The place in the set stays.** The item on stage is found again by its ID, wherever
  it is in the new order. The page stays too, or the last one when the song now has
  fewer. An unchanged song on stage does not move at all.
- **The item on stage was removed, or its song deleted:** it stays on stage until the
  next turn, which leads to the neighbour it had. Then it is gone. The same holds when
  the whole set is gone: what is loaded can be played to the end.
- **What is only for now stays:** a key for now, an order for now, the tempo for tonight,
  parts shown for now and the playing time. In an order for now, new items come after
  the item they follow in the set.
- **A running beat goes on** at its tempo; a changed tempo applies from its next start.
  The keyboard program is not sent again for the item on stage.
- **While drawing an annotation**, the change waits until drawing is finished.
- The projected lyrics take over the new version together with the stage.

### Telling the result

One short message: what others changed ("1 song changed"), that everything is up to
date, or why it failed. Without a connection nothing changes on stage and the message
says so. A change counted here is not told again by the hint after live mode (#691). A
song changed on both sides stays a conflict: the own version stays on stage, and the
decision waits until after live mode.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **Sync by hand, open song replaced at once** (chosen) | One tap, everyone sees the same version in the rehearsal | Someone who taps at a gig may see the text change while playing |
| Sync by hand, ask before replacing the open song | Never a surprise | A second tap on every device for something just asked for |
| Sync by hand, the open song only when opened next | The stage stays still | The song being rehearsed, the one that matters, stays old |
| Rehearsal mode with automatic sync | No tap at all | Changes in the middle of a song; easily left on at the gig |
| The planner's change is pushed to all devices | Everyone follows at once | A leader sync, rejected in ADR-0007 |
| Leave live mode and start it again (today) | Nothing to build | Slow, and everyone has to find their place again |

## Consequences

- Live mode can no longer rely on its items being fixed from start to end. The items are
  loaded again and matched by ID; moving items (#1732) already keeps the stage, beat,
  MIDI and prepared pages together and is the base for it.
- A single song played live is renewed the same way.
- The tests need two devices in one set: a changed, moved, added and removed item, each
  with that item on stage, plus a sync without a connection.
- Nothing changes on the server; no new permission.
- The *Sync freeze* of ADR-0007 now covers automatic syncs only.

## Decision log

- 2026-12-30: Proposed (#2087). Owner decision: the open song is replaced at once and
  the place in the set stays.
- 2026-12-30: **Accepted** by the owner, with *Sync now* offered after an own change of
  the set.
- 2026-12-30: Implemented (#2087). `SyncController.syncInLive` runs the one sync,
  `renewItems` matches the items by their set item. The changes also wait while a sheet or
  menu is open over the stage or a turn is moving. The offer after moving items comes once
  the set overview is closed.
- 2026-12-30: Owner decision (#2101): *Sync now* can be chosen as an action of the quick button.
