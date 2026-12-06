# ADR-0078: Several accounts on one device with a quick switch

- **Status:** Proposed
- **Date:** 2026-12-06

## Context

Some devices are shared: a tablet of a church or a music school is used by
several people, who play in different bands. Each person has an own account,
because personal adjustments (ADR-0020), annotations (ADR-0032) and personal
settings (ADR-0027) belong to a person and the roles differ per band
(ADR-0023).

The app stores exactly one session (ADR-0016). Changing the person means
signing out and signing in again with email address and password, on a tablet
keyboard, often shortly before a rehearsal or a service. The practical way
around it is one account for the device that is a member of every band, which
gives up everything ADR-0020 introduced for shared devices.

What the client does today (issue #1586):

- **Personal data is separated per user** on the device (`owner_id` on
  overlays, annotations and personal settings) and stays there after signing
  out (ADR-0016), except on web (ADR-0018).
- **One session:** `SecureSessionStore` holds a single entry.
- **One view of organizations and bands per device:** `BandService.store`
  replaces it with the view of the user who signed in, and only once the
  server has answered. After a change of account while offline, the device
  still shows the bands of the previous user and not those of the new one.
- **The outbox has no owner** (`sync_outbox`: collection, record ID, version).
  Changes one user made offline are pushed with the token of the next user:
  the server refuses them or records the wrong person.
- Songs, sets and attachments of an organization exist once on the device,
  whoever pulled them.

The last three points are weaknesses of signing out and in on a shared device
already today; a quick switch makes them common instead of rare.

## Decision

1. **Remembered accounts, one active.** A device remembers the sessions of
   several accounts of the configured server. Exactly one is **active**:
   everything the app shows, changes and syncs belongs to it, as with the
   single session today. Accounts are never active at the same time.
2. **Session storage.** Each remembered session is an entry of its own in the
   platform's secure storage (ADR-0016), plus which one is active. Without
   secure storage the app remembers nothing and starts signed out, as today.
   Changing the server URL forgets all remembered accounts, as it signs out
   today.
3. **Adding and removing.** *Add account* signs in a further account (sign in,
   or join with an invitation) and makes it active. *Sign out* becomes
   *Remove account from this device*: it deletes that session; the next
   remembered account becomes active, or the app is signed out. The data stays
   on the device as after signing out today (ADR-0016). Deleting the own
   account (ADR-0052) removes its session and data as today.
4. **Quick switch.** The overview (ADR-0045) shows the active person in the
   app bar; tapping it lists the remembered accounts (name, and the bands as a
   second line), *Add account* and *Manage accounts* (settings → account &
   sync). Choosing an account switches without a password and returns to the
   overview. There is no switch in live mode.
5. **What a switch changes.** The active user ID changes; with it the personal
   adjustments, annotations and personal settings (theme, language,
   instrument), which are already stored per owner. Device settings (ADR-0027)
   and the local library ("On this device", ADR-0017) belong to the device and
   stay the same for every account.
6. **Organizations and bands per account.** The device stores which
   organizations and bands each remembered account sees, with its roles,
   instead of one view per device. A switch shows the view of the new account
   at once, also offline; the next sync refreshes it. The data of an
   organization stays stored once and is shown when the active account sees
   that organization. What no remembered account sees is hidden as today.
7. **Pending changes belong to the account that made them.** An outbox entry
   records its user. Only the entries of the active account are pushed. Before
   a switch the app pushes the pending changes of the current account if the
   server is reachable; otherwise they wait until that account is active
   again, and the account list marks the account ("changes not sent yet").
8. **Sync.** Only the active account syncs. A switch starts a sync, unless the
   sync mode is manual. When the app starts and the server is reachable, the
   sessions of all remembered accounts are refreshed (sliding expiry,
   ADR-0016), so an account that is used rarely does not expire after 30 days
   as long as the device is used. A session the server rejects is removed
   from the list, and the person signs in again.
9. **Security on a shared device.** Whoever holds the device can act as every
   remembered account, with its roles. This is the purpose on a shared tablet,
   and it is no more than the single remembered session allows today, but for
   more accounts. The sign-in dialog therefore says so when an account is
   added to a device that already remembers one, and *Remove account from
   this device* is one tap away in the account list. Nothing changes on the
   server: it enforces the permissions of the token it receives (ADR-0023),
   and no token gains rights through this ADR.
10. **Web client.** Not offered: signing out there deletes the local database
    (ADR-0018), and a browser profile is the browser's way to separate people.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **Remembered accounts, one active** (proposed) | Switch in two taps, also offline; keeps personal data per person; no server change | Session store, view per account and outbox owner have to be built; every remembered account is open to whoever holds the device |
| Keep signing out and in | No work | Password on a tablet keyboard at every change; needs the network; the weaknesses above (view, outbox) remain |
| One account per device, member of every band | No work, works today | Everybody shares key, capo, notes and annotations; roles cannot differ per person; against ADR-0020 |
| Several accounts active at once, all syncing in the background | Every account is always up to date | Much more complex sync and error handling; unclear who a change belongs to; no benefit on stage |
| A local database per account | Clean separation, no view or outbox ownership needed | Songs and PDFs of the same organization stored once per account; the local library would have to be shared separately |
| User profiles of the operating system | No work in the app | Android tablets only, slow to switch, not on iOS or in one Windows session |
| Switch protected by a PIN per account | Protects an admin account on a shared device | Another secret to forget; weak protection without device encryption per account; can be added later (open point) |

## Consequences

- Client only: session store, the cached view of organizations and bands, the
  outbox (new column, schema migration) and the UI. No server change, no new
  dependency, no change to the permission matrix (ADR-0023).
- Fixes the two weaknesses of changing accounts that exist today: the bands
  of the previous person shown while offline, and pending changes pushed as
  the wrong person.
- New UI texts in all languages, a screenshot and a website page section
  (ADR-0030); tests for switching offline, for pending changes of an inactive
  account and for expired sessions.
- A remembered account that leaves all bands of the device's organizations
  still has a session until someone removes it or the server rejects it.
- ADR-0016 gets a decision log entry when this ADR is accepted.

## Decision log

- 2026-12-06: Proposed after the owner's question about people sharing one
  device across bands (issue #1586).

## Open points

- **A PIN or the device's biometrics** before switching to an account, at
  least for accounts with an admin role?
- **Two accounts change the same record offline.** A record is pushed as a
  whole, so the account that syncs first also sends the other one's change
  and is recorded as its author. Accept this, or keep a switch from happening
  while changes of an organization both accounts see are pending?
- **A limit** for the number of remembered accounts (the account list stays
  usable up to about ten)?
- **Suggest the account** from the lineup of the next set (ADR-0061)?
- Should *Remove account from this device* offer to delete that person's
  adjustments and annotations from the device too?
