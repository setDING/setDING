# ADR-0086: Set as a playlist in ProPresenter

- **Status:** Accepted
- **Date:** 2026-12-16

## Context

Churches show lyrics with ProPresenter. Whoever runs it builds the playlist of the
service by hand from the same set the band already has in setDING. The owner asked
whether a set can be handed to ProPresenter so that it creates the playlist (#1806).
Most of the band's songs are already in the ProPresenter library.

- ProPresenter has a documented network API over plain HTTP
  (<https://openapi.propresenter.com/>): it lists libraries and presentations, creates
  playlists and sets their contents. It cannot create or import presentations. The
  description names no authentication.
- The description does not settle which kinds of playlist items can be written, and
  its example and its schema show two ways to write a presentation.
- A first test with ProPresenter 22.1 on Windows (API v1, 908 presentations in three
  libraries, 2026-12-20) showed:
  - Creating a playlist and replacing its contents work, without authentication.
  - A presentation is stored with its UUID as the ID of the item. ProPresenter adds the
    `presentation_info` with the arrangement *Standard* and gives the item a new ID.
  - The ID of every item needs a UUID string; `null` is refused. `presentation_info`
    needs `arrangement_name`.
  - One bad item makes ProPresenter refuse the whole list (HTTP 400).
- A second test on the same ProPresenter (2026-12-29, setDING 0.31.0, 912
  presentations) stored a whole set, 10 of 10 entries, in one request:
  - Headers (with their colour) and placeholders are accepted with a generated UUID.
  - A presentation is accepted with its UUID alone and with `presentation_info`,
    `target_uuid` and the arrangement ProPresenter had given it. The short form is
    enough, ProPresenter fills in the rest.
  - The arrangement ProPresenter fills in differs: *Standard* with a UUID for one song,
    *Master* with an empty UUID for others.
  - Every song of the set was found by its title.
  - The API ran on port 1025, not on the 50001 the app assumes.
- Release builds on Android and iOS refuse plain HTTP (Flutter's network policy).
- A page served over HTTPS may not call plain HTTP, so the web client cannot use it.

## Decision

1. **Network API, not a file.** The native apps write a set to a **new** playlist in
   ProPresenter. Existing playlists and presentations are never changed; exporting a set
   again creates another playlist, old ones are deleted in ProPresenter.
2. **Songs are matched by title** with the presentations in ProPresenter's libraries
   (case, accents and punctuation ignored; a longer name only if it is the only one).
   Markers become headers; a song that is not found becomes a placeholder, or a header
   where placeholders are refused. Headers and placeholders get a generated UUID. Items
   ProPresenter refuses are left out: a partly filled playlist is wanted, as it still
   saves most of the work (owner, 2026-12-20).
   The playlist is named by a pattern with the placeholders `{yyyy}`, `{yy}`, `{mm}`,
   `{dd}` and `{name}`, e.g. `{yyyy}-{mm}-{dd}-{name}`: the next date of the set, or the
   plain set name if it has none. The pattern is a personal setting (ADR-0027); without
   one the playlist gets the set name.
3. **Local network only.** Plain HTTP is allowed for these requests alone (zone value
   `flutter.io.allow_http`), not app-wide, and only to local addresses.
4. **Prototype first.** A test page in the developer mode (*ProPresenter test*) tries
   every kind of item in a playlist of its own and logs requests and answers, without
   lyrics. The feature itself is designed after a test with a real ProPresenter
   (points 5 to 9).
5. **A format of the set's export dialog**, next to the PDF and the setDING archive. It is
   offered only if all of these hold:
   - *ProPresenter* is switched on in the settings (a device setting, off by default),
   - the person may edit the band's sets (band leaders, set planners and organization
     admins, `canManageSets`),
   - the app is a native one, not the web client.

   The role only decides what the app shows. The setDING server takes no part in the
   export, and everyone who sees the set could build the playlist by hand, so there is no
   server rule.
6. **Preview before the export.** It lists every entry of the set with the presentation
   found. For a song without a match, or with a wrong one, the person can search the
   presentations and choose one. A song left without a match becomes a placeholder with
   its title.

   **Messages:** progress while connecting and creating the playlist; afterwards the
   name of the playlist and how many entries it has, with only the entries that need
   attention below (placeholders for missing songs, entries ProPresenter refused). If
   ProPresenter cannot be reached, a plain message points to the same network and
   ProPresenter's network setting. Requests and answers go to the diagnostic log,
   without lyrics; the technical details stay on the test page.
7. **Settings.** Below the switch are the address with its port and the naming pattern. A
   button tests the connection without exporting anything and shows the version of
   ProPresenter and the number of presentations, or the error. The export connects to
   the stored address by itself.
8. **Stored on the device only:** the address of ProPresenter with its port, filled in the
   next time, and the matches made by hand. A match whose presentation no longer exists
   is ignored, and the song is matched by title again. Neither needs a server field.
9. **Left for later:** choosing an arrangement by the song's sequence (ProPresenter sets
   its own until then) and lyrics as text files for missing songs.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| Network API | Documented by the vendor, uses the presentations and designs already there | Same network needed, no new songs, not in the browser |
| Writing a `.proplaylist` file | No network, could contain the songs | Undocumented protobuf format known only from reverse engineering, own slide design, duplicate songs |
| Lyrics as text files to import | Simple, adds missing songs | No playlist, imported one by one |
| Own lyrics projection (ADR-0068) | Exists, follows the band | Does not help where ProPresenter runs the whole service |

## Consequences

- Whoever is in the same network can reach ProPresenter's API; setDING changes nothing
  about that.
- The prototype is not described on the website, like the MIDI test before ADR-0039
  was implemented. The export itself is, with a screenshot.
- Who exports from another device enters the address and the matches made by hand there
  again.
- Repeated exports leave several playlists of the same name in ProPresenter.

## Decision log

- 2026-12-16: Proposed with the prototype (#1806).
- 2026-12-20: First test with a real ProPresenter (see *Context*): songs are accepted,
  but the playlist stayed empty because headers and placeholders were sent without a
  UUID. The prototype sends one now and leaves out refused items (#1856).
- 2026-12-20: Naming pattern for the playlist (owner request, #1858). Personal while this
  is a prototype, so that it needs no server field (owner decision).
- 2026-12-29: Second test (see *Context*): headers, placeholders and both ways to write a
  presentation are accepted, a whole set is stored in one request (#1990). Not tested:
  choosing another arrangement, a placeholder within a set.
- 2026-12-29: Design of the export (owner decisions, #1990): in the export dialog of the
  set, for set planners and leaders, once switched on in the settings; always a new
  playlist; missing songs are chosen by hand or become placeholders; address and matches
  stay on the device; the naming pattern stays personal; arrangements and lyrics files
  come later.
- 2026-12-29: The prototype also tests arrangements (#1992): it sends every song of a set
  once per arrangement it has in ProPresenter to a new playlist and compares what is
  stored with what was sent, apart from the arrangement ProPresenter sets itself. The
  API description names `arrangement_name` only, not the arrangements of a presentation.
- 2026-12-29: Status messages of the export and a connection test in the settings added to
  the design (owner request, #1994).
- 2026-12-29: Accepted by the owner and implemented (#1996), without arrangements. A song
  can also be made a placeholder by hand when its title finds the wrong presentation.

## Open points

- Other versions than 22.1, and macOS; a placeholder within a set (only tried alone).
- Later: can the song's sequence choose an arrangement of the presentation? The
  prototype tests whether ProPresenter accepts another arrangement than its own; the test
  on site is open.
- Later: export of the lyrics for songs missing in ProPresenter.
