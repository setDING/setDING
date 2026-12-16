# ADR-0086: Set as a playlist in ProPresenter

- **Status:** Proposed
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
- Release builds on Android and iOS refuse plain HTTP (Flutter's network policy).
- A page served over HTTPS may not call plain HTTP, so the web client cannot use it.

## Decision

1. **Network API, not a file.** The native apps write a set to a **new** playlist in
   ProPresenter. Existing playlists and presentations are never changed.
2. **Songs are matched by title** with the presentations in ProPresenter's libraries
   (case, accents and punctuation ignored; a longer name only if it is the only one).
   Markers become headers; a song that is not found becomes a placeholder, or a header
   where placeholders are refused.
3. **Local network only.** Plain HTTP is allowed for these requests alone (zone value
   `flutter.io.allow_http`), not app-wide, and only to local addresses.
4. **Prototype first.** A test page in the developer mode (*ProPresenter test*) tries
   every kind of item in a playlist of its own and logs requests and answers, without
   lyrics. The feature itself is designed after a test with a real ProPresenter.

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
  was implemented.

## Decision log

- 2026-12-16: Proposed with the prototype (#1806).

## Open points

- What a real ProPresenter accepts (item kinds, both ways to write a presentation), on
  which versions and platforms.
- Remembering a match made by hand, and the address of ProPresenter.
- Arrangements: can the song's sequence choose an arrangement of the presentation?
- Export of the lyrics for songs missing in ProPresenter.
- Who may export: everyone who sees the set, or set planners only?
