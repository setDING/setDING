# Changelog

All notable changes to setDING are documented in this file. The section of a
version is also the text of its [GitHub Release](https://github.com/setDING/setDING/releases).

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html)
with the setDING-specific bump rules of
[ADR-0028](docs/architecture/adr/0028-versioning-scheme.md).

## [0.34.0-beta.2] - 2027-01-01

The first test version of 0.34.0; 0.34.0-beta.1 was not published. The song list shows and finds the subtitle and says how many songs it shows, the arrangement of a band marks what differs from the song, and the play history can show the whole organization. The server has no changes.

### Added

- **Subtitle in the song list:** the song list and the song picker of a set show the subtitle below the title. The search finds it and marks the hit, also when it looks only in the titles ([ADR-0012](docs/architecture/adr/0012-full-chordpro-support.md), [#2204](https://github.com/setDING/setDING/pull/2204))
- **Number of songs:** a line above the filters says how many songs the list shows, and of how many while a search or filter narrows it. The song picker of a set has it too ([#2201](https://github.com/setDING/setDING/pull/2201))
- **Esc clears the search** of the song list and of the song picker of a set, wherever the focus is. An open selection is closed first ([ADR-0049](docs/architecture/adr/0049-keyboard-shortcuts.md), [#2203](https://github.com/setDING/setDING/pull/2203))
- **Play history of the whole organization:** the *Played* panel of a song can show the plays of all bands of the organization together ([ADR-0046](docs/architecture/adr/0046-song-play-history.md), [#2198](https://github.com/setDING/setDING/pull/2198))

### Changed

- **Arrangement of a band:** the panel always lists key, sequence and tempo. A value that differs from the song is marked and names the song's own one below ([ADR-0025](docs/architecture/adr/0025-band-arrangements.md), [#2197](https://github.com/setDING/setDING/pull/2197))
- **Subtitle before the artist:** the song view and the editor preview show the subtitle in a line of its own above the artist, and live mode shows it first in their common line, so it is no longer cut off behind several authors ([ADR-0012](docs/architecture/adr/0012-full-chordpro-support.md), [#2206](https://github.com/setDING/setDING/pull/2206))

## [0.33.0] - 2027-01-01

Everything since 0.32.0, including what the pre-releases 0.33.0-beta.1 and 0.33.0-beta.2 tried. Drummers write their own notes on the parts of the song map, each click sound has its own pitch, and live mode shows clearly when a song goes on on another page. The click is heard sooner on Android: if you have measured the audio delay on an Android device, measure it again.

### Added

- **Notes on the song map:** drummers write their own notes on the parts of a song, e.g. a break in the second chorus, for this place only or for all parts of the same kind. Only you see them; they work offline and sync with your account. Notes whose part is gone wait at the end of the map ([ADR-0091](docs/architecture/adr/0091-song-part-notes.md), [#2184](https://github.com/setDING/setDING/pull/2184), [#2188](https://github.com/setDING/setDING/pull/2188))
- **Pitch of the click:** a slider below the click sounds makes the chosen sound up to twelve semitones higher or lower. Each sound keeps its own pitch, and the setting syncs with your account ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2190](https://github.com/setDING/setDING/pull/2190))
- **Song continues on another page:** the bottom bar of live mode says so and names the parts that follow, and the pages of the song are taller and numbered in the progress bar ([ADR-0007](docs/architecture/adr/0007-live-mode.md), [#2186](https://github.com/setDING/setDING/pull/2186))
- **Beta versions on Windows and Linux:** *Offer beta versions, too* under *Settings → Storage & info* also offers test versions, which are installed like any other update after a tap on *Install*. It is off by default; only with it the app asks GitHub for the newest version ([ADR-0036](docs/architecture/adr/0036-update-check.md), [ADR-0069](docs/architecture/adr/0069-pre-release-channel.md), [#2157](https://github.com/setDING/setDING/pull/2157))
- **Suggestions by any word:** the editor suggests directives by the start of any word of their name, so `{ver` finds `start_of_verse` ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#2155](https://github.com/setDING/setDING/pull/2155))
- **Chords with (4):** *Fix automatically* writes chords such as `[F(4)]` from SongSelect as `[F(add4)]` ([#2153](https://github.com/setDING/setDING/pull/2153))

### Changed

- **Larger text in live mode:** when a long line needs more room, its column gets wider and the others narrower, if that makes the text of the song clearly larger ([ADR-0007](docs/architecture/adr/0007-live-mode.md), [#2189](https://github.com/setDING/setDING/pull/2189))
- **Header of the song map:** above the parts there is only the title, in bold, so more parts fit ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2177](https://github.com/setDING/setDING/pull/2177), [#2179](https://github.com/setDING/setDING/pull/2179))
- **Switch for the lyrics projection:** it is switched on per device in the settings; while it is off, live mode does not offer *Project lyrics*. A device that has projected before stays switched on ([ADR-0068](docs/architecture/adr/0068-lyrics-projection-local-server.md), [#2147](https://github.com/setDING/setDING/pull/2147))
- **Click on Android:** every click is heard about 30 ms sooner. An audio delay measured before on Android is about 30 ms too large, so measure it again ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2165](https://github.com/setDING/setDING/pull/2165))
- **Beat display:** it redraws only when a beat or a subdivision changes, which gives the device less to do ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2165](https://github.com/setDING/setDING/pull/2165))
- **6/8, 9/8 and 12/8 without the accent:** with the accent on the 1 switched off, all eighths of the click sound the same; sixteenths in between stay quieter ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2163](https://github.com/setDING/setDING/pull/2163))
- External libraries are raised to their newest versions, among them Flutter 3.50.4, `flutter_soloud` 5.6.2 and `pdfrx` 3.10.0 ([#2143](https://github.com/setDING/setDING/pull/2143), [#2150](https://github.com/setDING/setDING/pull/2150), [#2167](https://github.com/setDING/setDING/pull/2167), [#2194](https://github.com/setDING/setDING/pull/2194))

### Fixed

- **Beep of the click:** it strikes at once instead of seeming to come after the beat ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2187](https://github.com/setDING/setDING/pull/2187))
- **Click after a cold start:** when the audio of the device fails to start at first, the app tries again at once, so the click is ready for the first tap ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2191](https://github.com/setDING/setDING/pull/2191))
- **Sharps in chords:** chords such as `F#m7` are no longer drawn with gaps around the `#` on Linux, and accidentals stand at the height of the letters, also in PDFs ([#2151](https://github.com/setDING/setDING/pull/2151))
- **Refused uploads** name the missing permission instead of a general error ([#2141](https://github.com/setDING/setDING/pull/2141))

## [0.33.0-beta.2] - 2026-12-31

The second test version of 0.33.0: the click is heard sooner on Android. If you have measured the audio delay on an Android device, measure it again.

### Changed

- **Click on Android:** every click is heard about 30 ms sooner. An audio delay measured before on Android is about 30 ms too large, so measure it again ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2165](https://github.com/setDING/setDING/pull/2165))
- **Beat display:** it redraws only when a beat or a subdivision changes, which gives the device less to do ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2165](https://github.com/setDING/setDING/pull/2165))
- **6/8, 9/8 and 12/8 without the accent:** with the accent on the 1 switched off, all eighths of the click sound the same; sixteenths in between stay quieter ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2163](https://github.com/setDING/setDING/pull/2163))
- The audio library `flutter_soloud` is raised to 5.6.2 ([#2167](https://github.com/setDING/setDING/pull/2167))

## [0.33.0-beta.1] - 2026-12-31

The first test version of 0.33.0. The Windows and Linux apps offer beta versions by choice, the lyrics projection has a switch, and the editor finds directives by any word of their name.

### Added

- **Beta versions on Windows and Linux:** *Offer beta versions, too* under *Settings → Storage & info* also offers test versions, which are installed like any other update after a tap on *Install*. It is off by default; only with it the app asks GitHub for the newest version ([ADR-0036](docs/architecture/adr/0036-update-check.md), [ADR-0069](docs/architecture/adr/0069-pre-release-channel.md), [#2157](https://github.com/setDING/setDING/pull/2157))
- **Suggestions by any word:** the editor suggests directives by the start of any word of their name, so `{ver` finds `start_of_verse` ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#2155](https://github.com/setDING/setDING/pull/2155))
- **Chords with (4):** *Fix automatically* writes chords such as `[F(4)]` from SongSelect as `[F(add4)]` ([#2153](https://github.com/setDING/setDING/pull/2153))

### Changed

- **Switch for the lyrics projection:** it is switched on per device in the settings; while it is off, live mode does not offer *Project lyrics*. A device that has projected before stays switched on ([ADR-0068](docs/architecture/adr/0068-lyrics-projection-local-server.md), [#2147](https://github.com/setDING/setDING/pull/2147))
- External libraries are raised to their newest versions, among them Flutter 3.50.4 ([#2143](https://github.com/setDING/setDING/pull/2143), [#2150](https://github.com/setDING/setDING/pull/2150))

### Fixed

- **Sharps in chords:** chords such as `F#m7` are no longer drawn with gaps around the `#` on Linux, and accidentals stand at the height of the letters, also in PDFs ([#2151](https://github.com/setDING/setDING/pull/2151))
- **Refused uploads** name the missing permission instead of a general error ([#2141](https://github.com/setDING/setDING/pull/2141))

## [0.32.0] - 2026-12-30

Everything since 0.31.0, including what the pre-releases 0.32.0-beta.1 to 0.32.0-beta.4 tried. Live mode syncs by hand and gets a quick button with your own actions, the beat starts exactly on the tap and follows the eighths of 6/8, a set can be exported to ProPresenter, and the editor names, renames and renumbers sections. Syncing is more reliable when several devices change the same thing, and the server closes several security gaps, so operators should update soon.

### Added

- **Sync in live mode:** *Sync now* in the *More* menu brings the changes of the others onto the stage, e.g. in a rehearsal. The place in the set, the tempo for tonight and a running beat stay; automatic syncs remain paused ([ADR-0089](docs/architecture/adr/0089-manual-sync-in-live-mode.md), [#2099](https://github.com/setDING/setDING/pull/2099))
- **Quick button in live mode:** a half transparent button in the bottom corner opens one to five actions you choose and order, such as leaving live mode or *Sync now*; with one action it runs it directly. It can be switched off and syncs with your account ([ADR-0007](docs/architecture/adr/0007-live-mode.md), [#2119](https://github.com/setDING/setDING/pull/2119), [#2120](https://github.com/setDING/setDING/pull/2120))
- **Sync on the overview:** a button in the app bar shows whether everything is synced, changes wait or something is wrong, and a tap starts a sync ([ADR-0045](docs/architecture/adr/0045-overview-start-screen.md), [#2089](https://github.com/setDING/setDING/pull/2089))
- **Changes that do not get through:** *Account & sync* lists changes the server keeps failing on, with the last error; you send one again or discard it ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#2084](https://github.com/setDING/setDING/pull/2084))
- **Signed updates on Windows and for the AppImage:** from this version on, the app installs an update only with a valid signature of the project ([ADR-0090](docs/architecture/adr/0090-signed-updates.md), [#2133](https://github.com/setDING/setDING/pull/2133), [#2135](https://github.com/setDING/setDING/pull/2135))
- **Export to ProPresenter:** the export dialog of a set creates a new playlist in a ProPresenter on the same network. A preview shows which presentation each song gets, and another one can be chosen by hand; markers become headers, songs without a presentation placeholders. Leaders and set planners switch it on per device under *Settings → Screen & live mode*, where the connection can be tested; not in the browser ([ADR-0086](docs/architecture/adr/0086-propresenter-playlist.md), [#1997](https://github.com/setDING/setDING/pull/1997))
- **Arrangements in the ProPresenter test:** the test page of the developer mode checks whether ProPresenter accepts another arrangement for a song than its own ([ADR-0086](docs/architecture/adr/0086-propresenter-playlist.md), [#1993](https://github.com/setDING/setDING/pull/1993))
- **Eighths of 6/8:** the large beat display always shows at least the eighths of 6/8, 9/8 and 12/8, and their tempo reads `♩. = 52` in live mode, in the song header and in the song PDF ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#1964](https://github.com/setDING/setDING/pull/1964))
- **Sort by the band's key:** the order menu of the song list and of the song picker of a set offers *Band's key* besides the key the song is written in ([ADR-0025](docs/architecture/adr/0025-band-arrangements.md), [#1967](https://github.com/setDING/setDING/pull/1967))
- **Second toolbar row in the editor:** from tablet size on, buttons move chords and lines and duplicate, delete or comment out lines; the row can be hidden per device. *More* stays open while moving, also on phones ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1975](https://github.com/setDING/setDING/pull/1975))
- **Section labels in the editor:** every inserted section has a label, already selected for typing, and Enter or Tab goes on to the content; verses are counted, and typing a label suggests names. *Rename section* (F2) in *More* selects the label of the section at the cursor and adds a missing one ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1978](https://github.com/setDING/setDING/pull/1978), [#1983](https://github.com/setDING/setDING/pull/1983))
- **Renumber verses:** a command in *More* numbers the verses from top to bottom and adjusts the song sequence in the text; a band's own sequence stays as it is ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1986](https://github.com/setDING/setDING/pull/1986))
- **Hidden parts in live mode:** a filled chip in the header names the parts hidden by the personal settings; a tap on it, or *More*, shows them for this song until live mode is left ([ADR-0007](docs/architecture/adr/0007-live-mode.md), [#1984](https://github.com/setDING/setDING/pull/1984))
- **Several part names in one label:** a section labelled `Intro / Instrumental` counts as both parts in the song sequence, so a block played twice is written once ([ADR-0012](docs/architecture/adr/0012-full-chordpro-support.md), [#1972](https://github.com/setDING/setDING/pull/1972))
- **Hint about an older server:** the app says once when the server is older than the app, so that new features may not work yet; the hint stays under *Help & info* in the settings ([ADR-0029](docs/architecture/adr/0029-minimum-client-version.md), [#1953](https://github.com/setDING/setDING/pull/1953))
- **Google Play open testing:** pre-releases are available to the open testers on Google Play; there the app uses the production server by default ([ADR-0069](docs/architecture/adr/0069-pre-release-channel.md), [#1949](https://github.com/setDING/setDING/pull/1949))
- **Search titles only:** a **T** in the search field of the song list and of the song picker of a set limits the search to song titles; the choice is kept on the device and shared by both lists ([ADR-0051](docs/architecture/adr/0051-ui-design-rules.md), [#1931](https://github.com/setDING/setDING/pull/1931))
- **Links in the song details:** the song details of the editor have a *Sources* section to add, edit and remove the YouTube, Spotify and other links of the song ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1929](https://github.com/setDING/setDING/pull/1929))

### Changed

- **Start the beat with the whole beat area:** in the drummer view a touch anywhere on the beat starts and stops it, instead of a small button ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2011](https://github.com/setDING/setDING/pull/2011))
- **The beat starts on the tap:** it counts from the moment the finger comes down, also with a long press of the pedal ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2015](https://github.com/setDING/setDING/pull/2015), [#2088](https://github.com/setDING/setDING/pull/2088))
- **Listen to the click sounds:** choosing a click sound in the settings plays one bar of it ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2076](https://github.com/setDING/setDING/pull/2076))
- **Smoother live mode:** the songs of the whole set are prepared ahead, a PDF appears before all of its pages were scanned, and a running beat needs less power ([ADR-0007](docs/architecture/adr/0007-live-mode.md), [#2057](https://github.com/setDING/setDING/pull/2057), [#2064](https://github.com/setDING/setDING/pull/2064), [#2065](https://github.com/setDING/setDING/pull/2065))
- **Set changed on two devices:** the newer version is kept instead of the last one sent, and the app says so ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#2075](https://github.com/setDING/setDING/pull/2075), [#2106](https://github.com/setDING/setDING/pull/2106))
- **Personal adjustments changed on two devices** are merged field by field instead of replaced as a whole ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#2077](https://github.com/setDING/setDING/pull/2077))
- **Faster imports:** signed-in people may upload more songs at once; 500 songs take about 16 seconds ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#2086](https://github.com/setDING/setDING/pull/2086))
- **Server with many people:** pulling changes no longer slows down with the number of people on the server ([ADR-0023](docs/architecture/adr/0023-finer-grained-roles.md), [#2070](https://github.com/setDING/setDING/pull/2070))
- **Limits for the text of songs, sets and annotations** keep one account from filling the disk of the server; operators change them with environment variables ([ADR-0070](docs/architecture/adr/0070-attachment-storage-quota.md), [#2128](https://github.com/setDING/setDING/pull/2128))
- **The trash** counts its 30 days from the moment the server learns of a deletion, so what a device deleted offline does not disappear early ([ADR-0043](docs/architecture/adr/0043-backup-archive-and-trash.md), [#2117](https://github.com/setDING/setDING/pull/2117))
- **macOS follows later:** a release no longer waits for its macOS files, which are added when they are built; until then the app says that its update is not ready yet ([ADR-0021](docs/architecture/adr/0021-release-builds-github-actions.md), [#2002](https://github.com/setDING/setDING/pull/2002))
- **Click in 6/8:** by default the click now plays every eighth of 6/8, 9/8 and 12/8, with the main beats stressed. *Off* is now called *Main beats only* and must be chosen again if you had it set, for all songs or per song ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#1970](https://github.com/setDING/setDING/pull/1970))
- **Play statistics by song:** linked versions of a song are one entry with the sum of their plays, with each version and its own count below ([ADR-0046](docs/architecture/adr/0046-song-play-history.md), [#1976](https://github.com/setDING/setDING/pull/1976))
- **Key in the song list:** the key of a song stands in the details line before the tempo instead of in a square in front of the title ([ADR-0025](docs/architecture/adr/0025-band-arrangements.md), [#1971](https://github.com/setDING/setDING/pull/1971))
- **Search field ready at once:** the search of the song list and of the song picker takes the focus when the screen or the songs tab is shown ([#1931](https://github.com/setDING/setDING/pull/1931))
- **A tap selects the search text,** so typing replaces the old search; a second tap places the cursor. This applies to every search field ([ADR-0051](docs/architecture/adr/0051-ui-design-rules.md), [#1938](https://github.com/setDING/setDING/pull/1938))
- **The band's key without asking:** a key chosen for a song in a set becomes the band's key at once, with *Undo*, when no other set of the band has the song, played sets included; otherwise it stays the key of this set. *Use as the band's key* no longer asks when no other upcoming set changes with it, and still asks first when one does ([ADR-0025](docs/architecture/adr/0025-band-arrangements.md), [#1933](https://github.com/setDING/setDING/pull/1933), [#1940](https://github.com/setDING/setDING/pull/1940), [#1945](https://github.com/setDING/setDING/pull/1945))
- **Sets on wide screens:** the list of sets keeps its place next to the detail area also when the band has no sets yet, so the band switcher no longer jumps ([#1941](https://github.com/setDING/setDING/pull/1941))
- External libraries are raised to their newest versions, among them PocketBase 0.44.0, `pdfrx` 3.9.2 and `sqlite3` 3.9.5 ([#1943](https://github.com/setDING/setDING/pull/1943), [#1950](https://github.com/setDING/setDING/pull/1950), [#1957](https://github.com/setDING/setDING/pull/1957), [#1963](https://github.com/setDING/setDING/pull/1963), [#2054](https://github.com/setDING/setDING/pull/2054), [#2134](https://github.com/setDING/setDING/pull/2134))

### Fixed

- **Missing records after a sync:** attachments, arrangements, adjustments and annotations that arrived before their song, and records changed during a long pull, are no longer left out ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#2058](https://github.com/setDING/setDING/pull/2058), [#2059](https://github.com/setDING/setDING/pull/2059), [#2096](https://github.com/setDING/setDING/pull/2096))
- **One failing record no longer blocks the others:** a sync goes on with the next change, and nothing waits for ever for a song that was deleted before its first sync ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#2062](https://github.com/setDING/setDING/pull/2062), [#2098](https://github.com/setDING/setDING/pull/2098))
- **Simultaneous changes:** two changes of a song, or of annotations and settings, that reach the server at the same moment no longer overwrite each other ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#2007](https://github.com/setDING/setDING/pull/2007), [#2063](https://github.com/setDING/setDING/pull/2063))
- **Erased strokes stay erased,** also on a device that was offline for months ([ADR-0032](docs/architecture/adr/0032-freehand-annotations.md), [#2078](https://github.com/setDING/setDING/pull/2078))
- **Sync stops when live mode opens,** also one that was already running ([ADR-0007](docs/architecture/adr/0007-live-mode.md), [#2066](https://github.com/setDING/setDING/pull/2066))
- **Beat after quick turns:** only the beat of the song on stage starts, and its display follows ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2049](https://github.com/setDING/setDING/pull/2049), [#2050](https://github.com/setDING/setDING/pull/2050))
- **Tempo changes while the click runs** no longer leave a second click playing beside the first ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2051](https://github.com/setDING/setDING/pull/2051))
- **Measuring the audio delay** counts a tap at the touch and no longer comes out too small; if you measured it before, measure it again ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#2014](https://github.com/setDING/setDING/pull/2014), [#2055](https://github.com/setDING/setDING/pull/2055))
- **When the app cannot start,** it shows the error and what to do instead of staying on the splash screen ([#2083](https://github.com/setDING/setDING/pull/2083))
- **Purging the trash:** one record that cannot be deleted no longer stops the others, and an immediate purge of a band clears the lineup of its sets, too ([ADR-0043](docs/architecture/adr/0043-backup-archive-and-trash.md), [#2067](https://github.com/setDING/setDING/pull/2067), [#2068](https://github.com/setDING/setDING/pull/2068))
- **Failed server update:** the deploy goes back to the previous version with its data ([ADR-0014](docs/architecture/adr/0014-server-hosting.md), [#2079](https://github.com/setDING/setDING/pull/2079))
- **Closing bar line of chord grids:** `|.` is drawn as a thick line, in the song view and in the song PDF, instead of as its characters ([ADR-0012](docs/architecture/adr/0012-full-chordpro-support.md), [#1989](https://github.com/setDING/setDING/pull/1989))
- **Song PDFs no longer freeze the app:** songs with very high blocks, tall images or long personal notes can be exported, alone and with a set list ([ADR-0074](docs/architecture/adr/0074-songs-as-pdf.md), [#1960](https://github.com/setDING/setDING/pull/1960))
- **Chords after a key change in the song:** stacked verses and choruses, *Chords in verse 1 only* and choruses shown only once now keep the chords of parts that sound in another key, also in the song PDF ([ADR-0040](docs/architecture/adr/0040-stacked-verses.md), [#1982](https://github.com/setDING/setDING/pull/1982))
- **Undo in the editor:** a command chosen before the first tap in the text can be undone ([#1986](https://github.com/setDING/setDING/pull/1986))
- **Set without a name:** *Save* in *New set* and *Edit set* says that the name is required instead of doing nothing ([#1927](https://github.com/setDING/setDING/pull/1927))
- **Key history in a set:** the hint with the last plays of a song stays visible while the keys scroll, and it no longer counts the play of the set itself ([ADR-0046](docs/architecture/adr/0046-song-play-history.md), [#1936](https://github.com/setDING/setDING/pull/1936), [#1940](https://github.com/setDING/setDING/pull/1940))

### Security

- **Self-hosted servers behind a proxy:** protect `/api/collections/_superusers/` like the admin UI `/_/`; the example configuration and the server instructions are updated ([ADR-0063](docs/architecture/adr/0063-self-hosting-distribution.md), [#2123](https://github.com/setDING/setDING/pull/2123))
- **Invitations:** a revoked invitation cannot be made valid again, and one from before no longer lets a person back in who left or was removed ([ADR-0023](docs/architecture/adr/0023-finer-grained-roles.md), [#2072](https://github.com/setDING/setDING/pull/2072), [#2124](https://github.com/setDING/setDING/pull/2124))
- **Accounts:** only signed-in people can read names of accounts ([ADR-0023](docs/architecture/adr/0023-finer-grained-roles.md), [#2124](https://github.com/setDING/setDING/pull/2124))
- **Signing out of the web client** also signs out tabs that are reopened later ([#2115](https://github.com/setDING/setDING/pull/2115))
- **The diagnostic log** no longer contains access tokens ([#2126](https://github.com/setDING/setDING/pull/2126))
- **Requests for organizations and mistake reports** have stricter limits; withdrawing a report deletes its screenshot on the server ([ADR-0079](docs/architecture/adr/0079-request-an-organization.md), [#2118](https://github.com/setDING/setDING/pull/2118), [#2125](https://github.com/setDING/setDING/pull/2125))
- **Stricter checks** of set contents, file names and invitations that the app and the server receive ([#2071](https://github.com/setDING/setDING/pull/2071), [#2073](https://github.com/setDING/setDING/pull/2073), [#2113](https://github.com/setDING/setDING/pull/2113), [#2114](https://github.com/setDING/setDING/pull/2114))
- **Backups of the server** are written by its own user instead of root, and fetched copies are readable by their owner only ([ADR-0014](docs/architecture/adr/0014-server-hosting.md), [#2121](https://github.com/setDING/setDING/pull/2121), [#2127](https://github.com/setDING/setDING/pull/2127))

## [0.32.0-beta.4] - 2026-12-29

Third pre-release of 0.32.0 for testing (Google Play open testing, or Obtainium with *Include prereleases*); 0.32.0-beta.3 was not published. A set can be exported to ProPresenter as a playlist.

### Added

- **Export to ProPresenter:** the export dialog of a set creates a new playlist in a ProPresenter on the same network. A preview shows which presentation each song gets, and another one can be chosen by hand; markers become headers, songs without a presentation placeholders. Leaders and set planners switch it on per device under *Settings → Screen & live mode*, where the connection can be tested; not in the browser ([ADR-0086](docs/architecture/adr/0086-propresenter-playlist.md), [#1997](https://github.com/setDING/setDING/pull/1997))
- **Arrangements in the ProPresenter test:** the test page of the developer mode checks whether ProPresenter accepts another arrangement for a song than its own ([ADR-0086](docs/architecture/adr/0086-propresenter-playlist.md), [#1993](https://github.com/setDING/setDING/pull/1993))

### Changed

- **macOS follows later:** a release no longer waits for its macOS files, which are added when they are built; until then the app says that its update is not ready yet ([ADR-0021](docs/architecture/adr/0021-release-builds-github-actions.md), [#2002](https://github.com/setDING/setDING/pull/2002))

### Fixed

- **Closing bar line of chord grids:** `|.` is drawn as a thick line, in the song view and in the song PDF, instead of as its characters ([ADR-0012](docs/architecture/adr/0012-full-chordpro-support.md), [#1989](https://github.com/setDING/setDING/pull/1989))

## [0.32.0-beta.2] - 2026-12-28

Second pre-release of 0.32.0 for testing (Google Play open testing, or Obtainium with *Include prereleases*). Beat display and click follow the eighths of 6/8, the song list sorts by the band's key, linked versions of a song are summed up in the play statistics, the editor names, renames and renumbers sections and gets a second toolbar row on tablets, live mode shows hidden parts with a tap, and song PDFs no longer freeze the app.

### Added

- **Eighths of 6/8:** the large beat display always shows at least the eighths of 6/8, 9/8 and 12/8, and their tempo reads `♩. = 52` in live mode, in the song header and in the song PDF ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#1964](https://github.com/setDING/setDING/pull/1964))
- **Sort by the band's key:** the order menu of the song list and of the song picker of a set offers *Band's key* besides the key the song is written in ([ADR-0025](docs/architecture/adr/0025-band-arrangements.md), [#1967](https://github.com/setDING/setDING/pull/1967))
- **Second toolbar row in the editor:** from tablet size on, buttons move chords and lines and duplicate, delete or comment out lines; the row can be hidden per device. *More* stays open while moving, also on phones ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1975](https://github.com/setDING/setDING/pull/1975))
- **Section labels in the editor:** every inserted section has a label, already selected for typing, and Enter or Tab goes on to the content; verses are counted, and typing a label suggests names. *Rename section* (F2) in *More* selects the label of the section at the cursor and adds a missing one ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1978](https://github.com/setDING/setDING/pull/1978), [#1983](https://github.com/setDING/setDING/pull/1983))
- **Renumber verses:** a command in *More* numbers the verses from top to bottom and adjusts the song sequence in the text; a band's own sequence stays as it is ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1986](https://github.com/setDING/setDING/pull/1986))
- **Hidden parts in live mode:** a filled chip in the header names the parts hidden by the personal settings; a tap on it, or *More*, shows them for this song until live mode is left ([ADR-0007](docs/architecture/adr/0007-live-mode.md), [#1984](https://github.com/setDING/setDING/pull/1984))
- **Several part names in one label:** a section labelled `Intro / Instrumental` counts as both parts in the song sequence, so a block played twice is written once ([ADR-0012](docs/architecture/adr/0012-full-chordpro-support.md), [#1972](https://github.com/setDING/setDING/pull/1972))
- **Hint about an older server:** the app says once when the server is older than the app, so that new features may not work yet; the hint stays under *Help & info* in the settings ([ADR-0029](docs/architecture/adr/0029-minimum-client-version.md), [#1953](https://github.com/setDING/setDING/pull/1953))
- **Google Play open testing:** pre-releases are available to the open testers on Google Play; there the app uses the production server by default ([ADR-0069](docs/architecture/adr/0069-pre-release-channel.md), [#1949](https://github.com/setDING/setDING/pull/1949))

### Changed

- **Click in 6/8:** by default the click now plays every eighth of 6/8, 9/8 and 12/8, with the main beats stressed. *Off* is now called *Main beats only* and must be chosen again if you had it set, for all songs or per song ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#1970](https://github.com/setDING/setDING/pull/1970))
- **Play statistics by song:** linked versions of a song are one entry with the sum of their plays, with each version and its own count below ([ADR-0046](docs/architecture/adr/0046-song-play-history.md), [#1976](https://github.com/setDING/setDING/pull/1976))
- **Key in the song list:** the key of a song stands in the details line before the tempo instead of in a square in front of the title ([ADR-0025](docs/architecture/adr/0025-band-arrangements.md), [#1971](https://github.com/setDING/setDING/pull/1971))
- External libraries are raised to their newest versions, among them the PDF library `pdfrx` 3.9.1 ([#1950](https://github.com/setDING/setDING/pull/1950), [#1957](https://github.com/setDING/setDING/pull/1957), [#1963](https://github.com/setDING/setDING/pull/1963))

### Fixed

- **Song PDFs no longer freeze the app:** songs with very high blocks, tall images or long personal notes can be exported, alone and with a set list ([ADR-0074](docs/architecture/adr/0074-songs-as-pdf.md), [#1960](https://github.com/setDING/setDING/pull/1960))
- **Chords after a key change in the song:** stacked verses and choruses, *Chords in verse 1 only* and choruses shown only once now keep the chords of parts that sound in another key, also in the song PDF ([ADR-0040](docs/architecture/adr/0040-stacked-verses.md), [#1982](https://github.com/setDING/setDING/pull/1982))
- **Undo in the editor:** a command chosen before the first tap in the text can be undone ([#1986](https://github.com/setDING/setDING/pull/1986))

## [0.32.0-beta.1] - 2026-12-21

First pre-release of 0.32.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). The song search has the focus at once, can search titles only and selects its text on a tap, the links of a song are edited in the song details, and a key chosen in a set becomes the band's key without asking when no other set has the song.

### Added

- **Search titles only:** a **T** in the search field of the song list and of the song picker of a set limits the search to song titles; the choice is kept on the device and shared by both lists ([ADR-0051](docs/architecture/adr/0051-ui-design-rules.md), [#1931](https://github.com/setDING/setDING/pull/1931))
- **Links in the song details:** the song details of the editor have a *Sources* section to add, edit and remove the YouTube, Spotify and other links of the song ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1929](https://github.com/setDING/setDING/pull/1929))

### Changed

- **Search field ready at once:** the search of the song list and of the song picker takes the focus when the screen or the songs tab is shown ([#1931](https://github.com/setDING/setDING/pull/1931))
- **A tap selects the search text,** so typing replaces the old search; a second tap places the cursor. This applies to every search field ([ADR-0051](docs/architecture/adr/0051-ui-design-rules.md), [#1938](https://github.com/setDING/setDING/pull/1938))
- **The band's key without asking:** a key chosen for a song in a set becomes the band's key at once, with *Undo*, when no other set of the band has the song, played sets included; otherwise it stays the key of this set. *Use as the band's key* no longer asks when no other upcoming set changes with it, and still asks first when one does ([ADR-0025](docs/architecture/adr/0025-band-arrangements.md), [#1933](https://github.com/setDING/setDING/pull/1933), [#1940](https://github.com/setDING/setDING/pull/1940), [#1945](https://github.com/setDING/setDING/pull/1945))
- **Sets on wide screens:** the list of sets keeps its place next to the detail area also when the band has no sets yet, so the band switcher no longer jumps ([#1941](https://github.com/setDING/setDING/pull/1941))
- External libraries are raised to their newest versions (PDF library `pdfrx` 3.8.1) ([#1943](https://github.com/setDING/setDING/pull/1943))

### Fixed

- **Set without a name:** *Save* in *New set* and *Edit set* says that the name is required instead of doing nothing ([#1927](https://github.com/setDING/setDING/pull/1927))
- **Key history in a set:** the hint with the last plays of a song stays visible while the keys scroll, and it no longer counts the play of the set itself ([ADR-0046](docs/architecture/adr/0046-song-play-history.md), [#1936](https://github.com/setDING/setDING/pull/1936), [#1940](https://github.com/setDING/setDING/pull/1940))

## [0.31.0] - 2026-12-21

Everything since 0.30.0, including what the pre-releases 0.31.0-beta.1 to 0.31.0-beta.3 tried. The ChordPro editor is reworked: chords are set by tapping the preview, a warning triangle lists problems, an outline moves sections and a new song starts by pasting text. In a sync conflict you compare both versions of a song. A set can have several dates, a time of day and be duplicated, the tuner knows ukulele, violin and your own tunings, and the song list has an alphabet bar and shows tempo and tags on a line of their own.

### Added

- **Edit chords in the preview:** with *Edit chords*, a tap on a syllable, a chord or the gap between two words in the preview of the editor sets, changes or deletes the chord; a bar offers the chords of the song and its key. Chords also move to the next syllable or gap, with the keyboard too ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1874](https://github.com/setDING/setDING/pull/1874), [#1875](https://github.com/setDING/setDING/pull/1875), [#1889](https://github.com/setDING/setDING/pull/1889))
- **Problems in the text:** a warning triangle in the editor shows how many places will probably not appear as intended, such as a chord setDING does not understand. A tap lists them with an explanation and goes to the place. In the text they are marked and explained ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1855](https://github.com/setDING/setDING/pull/1855), [#1881](https://github.com/setDING/setDING/pull/1881))
- **Outline:** *More → Outline* lists the sections of the song to jump to, move and duplicate them. New verses continue the numbers of the others ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1880](https://github.com/setDING/setDING/pull/1880))
- **Copy chords:** *More → Copy chords* takes the chords of one section over to others, line by line onto the matching syllables ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1876](https://github.com/setDING/setDING/pull/1876))
- **Transpose the text:** *More → Transpose* changes the chords and the key in the text for good, for the whole song or the selection ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1883](https://github.com/setDING/setDING/pull/1883))
- **Start a new song:** the empty editor offers to paste text, with chords above the lyrics and sections recognised, or to begin with a template ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1882](https://github.com/setDING/setDING/pull/1882))
- **Drafts:** text that is not saved yet is kept on the device and offered again the next time the song is opened in the editor ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1870](https://github.com/setDING/setDING/pull/1870))
- **Editor settings:** *More → Editor settings* sets the font size of the text, which follows at once and applies to this device only, and the automatic closing of brackets and sections ([ADR-0027](docs/architecture/adr/0027-personal-settings-sync.md), [#1892](https://github.com/setDING/setDING/pull/1892), [#1894](https://github.com/setDING/setDING/pull/1894), [#1900](https://github.com/setDING/setDING/pull/1900))
- **Compare versions in a sync conflict:** *Compare versions* in the conflict notice of a song shows both versions side by side, on a phone one above the other, with the differences marked; you decide right there which one stays ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#1896](https://github.com/setDING/setDING/pull/1896))
- **Several dates for one set:** *Add date* in the set dialog plays the same set more than once, e.g. in the 9:30 and the 11:00 service or on several Sundays. The set is listed once with all its dates and stays upcoming while one of them is, and every past date counts as a play in the play history. Older versions of the app show only the first date ([ADR-0088](docs/architecture/adr/0088-several-dates-per-set.md), [#1849](https://github.com/setDING/setDING/pull/1849))
- **Time of day for a set:** a set with a date can have an optional time, shown next to the date everywhere; sets of the same day are ordered by it ([ADR-0015](docs/architecture/adr/0015-server-data-model.md), [#1847](https://github.com/setDING/setDING/pull/1847))
- **Duplicate a set:** the ⋮ menu of a set copies it with its songs, markers, lineup, date and venue, under a new name ([#1846](https://github.com/setDING/setDING/pull/1846))
- **Add a song twice to a set:** in the song picker a chosen song has a **+** to add it once more; the badge shows all its places in the set ([#1910](https://github.com/setDING/setDING/pull/1910))
- **Alphabet bar in the song list:** a bar at the right edge lists the letters, artists or keys of the list; a tap or a drag jumps there. The song picker of a set has it too ([ADR-0051](docs/architecture/adr/0051-ui-design-rules.md), [#1905](https://github.com/setDING/setDING/pull/1905))
- **More tunings:** the tuner has a menu of tunings: chromatic, guitar (standard, Drop D, half step down, DADGAD, Open G), bass with 4 and 5 strings, ukulele and violin. Your own tunings have a name and 1 to 12 strings, can start from a built-in one and sync between your devices; the tuner remembers the last tuning chosen ([ADR-0085](docs/architecture/adr/0085-tuner.md), [#1845](https://github.com/setDING/setDING/pull/1845))
- **First day of the week:** under *Settings → General* the calendar starts its weeks on Monday or Sunday, or as the app language does (*As language*); a personal setting that syncs between your devices ([ADR-0027](docs/architecture/adr/0027-personal-settings-sync.md), [#1843](https://github.com/setDING/setDING/pull/1843))
- **Name of the ProPresenter playlist:** the test of ProPresenter can name the playlist by a pattern with the date and the name of the set ([ADR-0086](docs/architecture/adr/0086-propresenter-playlist.md), [#1859](https://github.com/setDING/setDING/pull/1859))

### Changed

- **Toolbar of the editor:** one row with the most used buttons, everything else under *More*. The eye hides the preview, or on a phone switches between text and preview ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1872](https://github.com/setDING/setDING/pull/1872))
- **Saving keeps the editor open,** so you can save now and then and keep writing ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1870](https://github.com/setDING/setDING/pull/1870))
- **The line of the cursor** is highlighted in the text and in the preview, which follows the cursor ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1871](https://github.com/setDING/setDING/pull/1871), [#1890](https://github.com/setDING/setDING/pull/1890))
- **Improvements in one bar:** the hints on what setDING can convert in a song are one bar, applied together or one by one ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1873](https://github.com/setDING/setDING/pull/1873), [#1878](https://github.com/setDING/setDING/pull/1878))
- **Sequence editor:** equal parts that end up next to each other merge into one entry with a repeat, e.g. `V, V` becomes `V x2` ([#1920](https://github.com/setDING/setDING/pull/1920))
- **Stacked verses with differences:** verses and choruses are stacked even when one has an extra line at the end or an extra chord; such a chord is shown in parentheses with the numbers of the verses that play it, in the song view and in the PDF ([ADR-0040](docs/architecture/adr/0040-stacked-verses.md), [#1914](https://github.com/setDING/setDING/pull/1914))
- **Tempo and tags in the song tile:** they have a line of their own below the artist, the tempo with a speed icon and the tags as small chips ([#1918](https://github.com/setDING/setDING/pull/1918), [#1922](https://github.com/setDING/setDING/pull/1922))
- **Sections of the song list** start with a thin divider, so a new letter stands out ([#1921](https://github.com/setDING/setDING/pull/1921))
- **Play statistics:** a set with a time of day counts as played two hours after its start, not only the next day ([ADR-0046](docs/architecture/adr/0046-song-play-history.md), [#1906](https://github.com/setDING/setDING/pull/1906))
- **Reference pitch of the tuner:** tapping the pitch opens a field to type it; the range grows to 415–466 Hz ([ADR-0085](docs/architecture/adr/0085-tuner.md), [#1841](https://github.com/setDING/setDING/pull/1841))
- **Drawing with a finger:** *Draw annotations with a finger* is now on by default, so drawing works at once on devices without a stylus. Stylus users switch it off to keep turning pages with their fingers; settings saved before keep their value ([ADR-0032](docs/architecture/adr/0032-freehand-annotations.md), [#1844](https://github.com/setDING/setDING/pull/1844))
- External libraries are raised to their newest versions (audio library `flutter_soloud` 5.6.1, `jni` 1.3.0, `path_provider` 2.1.7, `pdf` 3.14.0, `pdfrx` 3.7.1) ([#1851](https://github.com/setDING/setDING/pull/1851), [#1897](https://github.com/setDING/setDING/pull/1897))

### Fixed

- **Repeats in the sequence:** the × of an entry like `C x2` removes one repeat instead of the whole entry ([#1911](https://github.com/setDING/setDING/pull/1911))
- **Ending in the sequence:** a section labelled *Ending*, *End* or *Schluss* gets the code `End` instead of `Outro` ([#1912](https://github.com/setDING/setDING/pull/1912))
- **Bar lines in a section:** a verse, chorus or bridge that holds only bar lines is offered for conversion to a chord grid too and keeps its label ([#1853](https://github.com/setDING/setDING/pull/1853))
- **ProPresenter test:** the test playlist stayed empty because ProPresenter refused some of its items; the songs now arrive ([ADR-0086](docs/architecture/adr/0086-propresenter-playlist.md), [#1857](https://github.com/setDING/setDING/pull/1857))

## [0.31.0-beta.3] - 2026-12-20

Third pre-release of 0.31.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). The song list has an alphabet bar to jump through it and shows tempo and tags on a line of their own, a song can be added twice to a set, verses that differ by a line or a chord are still stacked, and a gig counts as played two hours after it starts.

### Added

- **Alphabet bar in the song list:** a bar at the right edge lists the letters, artists or keys of the list; a tap or a drag jumps there. The song picker of a set has it too ([ADR-0051](docs/architecture/adr/0051-ui-design-rules.md), [#1905](https://github.com/setDING/setDING/pull/1905))
- **Add a song twice to a set:** in the song picker a chosen song has a **+** to add it once more; the badge shows all its places in the set ([#1910](https://github.com/setDING/setDING/pull/1910))

### Changed

- **Stacked verses with differences:** verses and choruses are stacked even when one has an extra line at the end or an extra chord; such a chord is shown in parentheses with the numbers of the verses that play it, in the song view and in the PDF ([ADR-0040](docs/architecture/adr/0040-stacked-verses.md), [#1914](https://github.com/setDING/setDING/pull/1914))
- **Tempo and tags in the song tile:** they have a line of their own below the artist, the tempo with a speed icon and the tags as small chips ([#1918](https://github.com/setDING/setDING/pull/1918), [#1922](https://github.com/setDING/setDING/pull/1922))
- **Sections of the song list** start with a thin divider, so a new letter stands out ([#1921](https://github.com/setDING/setDING/pull/1921))
- **Play statistics:** a set with a time of day counts as played two hours after its start, not only the next day ([ADR-0046](docs/architecture/adr/0046-song-play-history.md), [#1906](https://github.com/setDING/setDING/pull/1906))
- **Sequence editor:** equal parts that end up next to each other merge into one entry with a repeat, e.g. `V, V` becomes `V x2` ([#1920](https://github.com/setDING/setDING/pull/1920))

### Fixed

- **Repeats in the sequence:** the × of an entry like `C x2` removes one repeat instead of the whole entry ([#1911](https://github.com/setDING/setDING/pull/1911))
- **Ending in the sequence:** a section labelled *Ending*, *End* or *Schluss* gets the code `End` instead of `Outro` ([#1912](https://github.com/setDING/setDING/pull/1912))
- **Editor font size:** the settings say that it applies to this device only ([#1900](https://github.com/setDING/setDING/pull/1900))

## [0.31.0-beta.2] - 2026-12-20

Second pre-release of 0.31.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). The ChordPro editor is reworked: chords are set by tapping the preview, a warning triangle lists problems, an outline moves sections, chords are copied from verse to verse, its font size is adjustable, and a new song starts by pasting text. In a sync conflict you compare both versions of a song.

### Added

- **Edit chords in the preview:** with *Edit chords*, a tap on a syllable, a chord or the gap between two words in the preview of the editor sets, changes or deletes the chord; a bar offers the chords of the song and its key. Chords also move to the next syllable or gap, with the keyboard too ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1874](https://github.com/setDING/setDING/pull/1874), [#1875](https://github.com/setDING/setDING/pull/1875), [#1889](https://github.com/setDING/setDING/pull/1889))
- **Problems in the text:** a warning triangle in the editor shows how many places will probably not appear as intended, such as a chord setDING does not understand. A tap lists them with an explanation and goes to the place. In the text they are marked and explained ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1855](https://github.com/setDING/setDING/pull/1855), [#1881](https://github.com/setDING/setDING/pull/1881))
- **Outline:** *More → Outline* lists the sections of the song to jump to, move and duplicate them. New verses continue the numbers of the others ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1880](https://github.com/setDING/setDING/pull/1880))
- **Copy chords:** *More → Copy chords* takes the chords of one section over to others, line by line onto the matching syllables ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1876](https://github.com/setDING/setDING/pull/1876))
- **Transpose the text:** *More → Transpose* changes the chords and the key in the text for good, for the whole song or the selection ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1883](https://github.com/setDING/setDING/pull/1883))
- **Start a new song:** the empty editor offers to paste text, with chords above the lyrics and sections recognised, or to begin with a template ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1882](https://github.com/setDING/setDING/pull/1882))
- **Drafts:** text that is not saved yet is kept on the device and offered again the next time the song is opened in the editor ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1870](https://github.com/setDING/setDING/pull/1870))
- **Compare versions in a sync conflict:** *Compare versions* in the conflict notice of a song shows both versions side by side, on a phone one above the other, with the differences marked; you decide right there which one stays ([ADR-0004](docs/architecture/adr/0004-backend-and-sync.md), [#1896](https://github.com/setDING/setDING/pull/1896))
- **Editor settings:** *More → Editor settings* sets the font size of the text, which follows at once, and the automatic closing of brackets and sections; the font size is kept per device ([ADR-0027](docs/architecture/adr/0027-personal-settings-sync.md), [#1892](https://github.com/setDING/setDING/pull/1892), [#1894](https://github.com/setDING/setDING/pull/1894))
- **Name of the ProPresenter playlist:** the test of ProPresenter can name the playlist by a pattern with the date and the name of the set ([ADR-0086](docs/architecture/adr/0086-propresenter-playlist.md), [#1859](https://github.com/setDING/setDING/pull/1859))

### Changed

- **Toolbar of the editor:** one row with the most used buttons, everything else under *More*. The eye hides the preview, or on a phone switches between text and preview ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1872](https://github.com/setDING/setDING/pull/1872))
- **Saving keeps the editor open,** so you can save now and then and keep writing ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1870](https://github.com/setDING/setDING/pull/1870))
- **The line of the cursor** is highlighted in the text and in the preview, which follows the cursor ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1871](https://github.com/setDING/setDING/pull/1871), [#1890](https://github.com/setDING/setDING/pull/1890))
- **Improvements in one bar:** the hints on what setDING can convert in a song are one bar, applied together or one by one ([ADR-0003](docs/architecture/adr/0003-chordpro-source-format.md), [#1873](https://github.com/setDING/setDING/pull/1873), [#1878](https://github.com/setDING/setDING/pull/1878))

### Fixed

- **Bar lines in a section:** a verse, chorus or bridge that holds only bar lines is offered for conversion to a chord grid too and keeps its label ([#1853](https://github.com/setDING/setDING/pull/1853))
- **ProPresenter test:** the test playlist stayed empty because ProPresenter refused some of its items; the songs now arrive ([ADR-0086](docs/architecture/adr/0086-propresenter-playlist.md), [#1857](https://github.com/setDING/setDING/pull/1857))

## [0.31.0-beta.1] - 2026-12-19

Pre-release of 0.31.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). The tuner knows ukulele, violin, alternative and your own tunings, a set can be duplicated and have a time of day and several dates, the calendar's first day of the week is a setting, and fingers draw annotations by default.

### Added

- **More tunings:** the tuner has a menu of tunings: chromatic, guitar (standard, Drop D, half step down, DADGAD, Open G), bass with 4 and 5 strings, ukulele and violin. Your own tunings have a name and 1 to 12 strings, can start from a built-in one and sync between your devices; the tuner remembers the last tuning chosen ([ADR-0085](docs/architecture/adr/0085-tuner.md), [#1845](https://github.com/setDING/setDING/pull/1845))
- **Several dates for one set:** *Add date* in the set dialog plays the same set more than once, e.g. in the 9:30 and the 11:00 service or on several Sundays. The set is listed once with all its dates and stays upcoming while one of them is, and every past date counts as a play in the play history. Older versions of the app show only the first date ([ADR-0088](docs/architecture/adr/0088-several-dates-per-set.md), [#1849](https://github.com/setDING/setDING/pull/1849))
- **Time of day for a set:** a set with a date can have an optional time, shown next to the date everywhere; sets of the same day are ordered by it ([ADR-0015](docs/architecture/adr/0015-server-data-model.md), [#1847](https://github.com/setDING/setDING/pull/1847))
- **Duplicate a set:** the ⋮ menu of a set copies it with its songs, markers, lineup, date and venue, under a new name ([#1846](https://github.com/setDING/setDING/pull/1846))
- **First day of the week:** under *Settings → General* the calendar starts its weeks on Monday or Sunday, or as the app language does (*As language*); a personal setting that syncs between your devices ([ADR-0027](docs/architecture/adr/0027-personal-settings-sync.md), [#1843](https://github.com/setDING/setDING/pull/1843))

### Changed

- **Reference pitch of the tuner:** tapping the pitch opens a field to type it; the range grows to 415–466 Hz ([ADR-0085](docs/architecture/adr/0085-tuner.md), [#1841](https://github.com/setDING/setDING/pull/1841))
- **Drawing with a finger:** *Draw annotations with a finger* is now on by default, so drawing works at once on devices without a stylus. Stylus users switch it off to keep turning pages with their fingers; settings saved before keep their value ([ADR-0032](docs/architecture/adr/0032-freehand-annotations.md), [#1844](https://github.com/setDING/setDING/pull/1844))

## [0.30.0] - 2026-12-16

Everything since 0.29.0, including what the pre-releases 0.30.0-beta.1 and 0.30.0-beta.2 tried. The app has a tuner for guitar and bass, markers in a set can hold a longer text that live mode shows in large type, the play statistics cover any period, band or the whole organization, the click is louder, two fingers zoom the page while drawing, and the link in the mail to reset a password works.

### Added

- **Tuner:** the overview opens a tuner for guitar and bass (4 or 5 strings) that listens through the microphone and recognises the string by itself; **Chromatic** shows every note for all other instruments. The reference pitch A can be set between 430 and 450 Hz. The microphone runs only while the tuner is open, and nothing is recorded or sent ([ADR-0085](docs/architecture/adr/0085-tuner.md), [#1818](https://github.com/setDING/setDING/pull/1818), [#1829](https://github.com/setDING/setDING/pull/1829))
- **Notes on markers:** a marker in a set can hold a longer text of up to 5000 characters, such as a reading or an announcement. Live mode shows it in large type, and turning goes through the whole text before the next item. A symbol in the set shows which markers have notes. The whole band can read them; they are not in the printed set list, never in the lyrics projection and not visible to other bands ([ADR-0087](docs/architecture/adr/0087-marker-notes.md), [#1822](https://github.com/setDING/setDING/pull/1822), [#1824](https://github.com/setDING/setDING/pull/1824), [#1825](https://github.com/setDING/setDING/pull/1825))
- **Play statistics:** the most played songs of the repertoire can be shown for 12 months, all time, a year or any range of days, with the least played first if you like, and for another band or the whole organization. All members of the organization see when a song was played, not the sets themselves ([ADR-0046](docs/architecture/adr/0046-song-play-history.md), [#1807](https://github.com/setDING/setDING/pull/1807))
- **Zoom while drawing:** in drawing mode of live mode, two fingers zoom the page (up to 4×) and move it, so fine notes can be drawn precisely; the notes stay where they belong on the page. While zoomed, taps and swipes do not turn the page. **Whole page** in the drawing toolbar, a page turn and leaving drawing mode show the whole page again ([ADR-0032](docs/architecture/adr/0032-freehand-annotations.md), [#1792](https://github.com/setDING/setDING/pull/1792))
- **ProPresenter test:** the developer mode has a test page that connects to a ProPresenter in the local network and creates a new test playlist from a set, to find out what ProPresenter accepts ([#1811](https://github.com/setDING/setDING/pull/1811))

### Changed

- **Add marker** is a button of its own next to **Add songs** instead of an entry in the ⋮ menu of the set ([ADR-0047](docs/architecture/adr/0047-set-markers-with-icons.md), [#1820](https://github.com/setDING/setDING/pull/1820))
- **Louder click:** the click sounds are clearly louder (about 10 dB) without distorting, and the volume of the click goes up to 200 % ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#1791](https://github.com/setDING/setDING/pull/1791))
- External libraries are raised to their newest versions (Flutter 3.50.3, audio library `flutter_soloud` 5.6.0, `file_picker` 13.6.3, `go_router` 18.2.1) ([#1783](https://github.com/setDING/setDING/pull/1783), [#1785](https://github.com/setDING/setDING/pull/1785), [#1795](https://github.com/setDING/setDING/pull/1795), [#1823](https://github.com/setDING/setDING/pull/1823))

### Fixed

- **Links in account mails:** the links to reset a password and to confirm an address led to a page only the operator of the server could open. They now open a page of the server in the browser, in the six languages of the app ([ADR-0016](docs/architecture/adr/0016-client-authentication.md), [#1809](https://github.com/setDING/setDING/pull/1809))
- **Several accounts:** switching quickly between accounts on one device could mix up their personal settings, adjustments and annotations, drop changes of the account signed out, or bring the previous account back. Devices already affected load the settings of every account again at the next sync ([ADR-0078](docs/architecture/adr/0078-several-accounts-on-one-device.md), [#1780](https://github.com/setDING/setDING/pull/1780), [#1808](https://github.com/setDING/setDING/pull/1808), [#1819](https://github.com/setDING/setDING/pull/1819))
- **Sync of personal PDFs and adjustments:** a personal PDF no longer stays deleted after the deletion of its song is undone, an adjustment of a song deleted and restored meanwhile is sent again, and *Keep both* in a conflict now syncs the copy's adjustments and uploads ([#1788](https://github.com/setDING/setDING/pull/1788))
- **Last synced:** the time of a sync comes from the same clock as the warning about an old sync ([#1778](https://github.com/setDING/setDING/pull/1778))

## [0.30.0-beta.2] - 2026-12-13

Same content as 0.30.0-beta.1, whose release build failed and was not published (installed with Obtainium with *Include prereleases*; not on Google Play). The click is louder and its volume goes up to 200 %, two fingers zoom the page while drawing freehand notes in live mode, and sync keeps the personal settings of several accounts apart and no longer loses personal PDFs or adjustments in rare cases.

### Added

- **Zoom while drawing:** in drawing mode of live mode, two fingers zoom the page (up to 4×) and move it, so fine notes can be drawn precisely; the notes stay where they belong on the page. While zoomed, taps and swipes do not turn the page. **Whole page** in the drawing toolbar, a page turn and leaving drawing mode show the whole page again ([ADR-0032](docs/architecture/adr/0032-freehand-annotations.md), [#1792](https://github.com/setDING/setDING/pull/1792))

### Changed

- **Louder click:** the click sounds are clearly louder (about 10 dB) without distorting, and the volume of the click goes up to 200 % ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#1791](https://github.com/setDING/setDING/pull/1791))

### Fixed

- **Several accounts:** switching quickly between accounts on one device could mix up their personal settings, adjustments and annotations, or drop changes of the account signed out ([ADR-0078](docs/architecture/adr/0078-several-accounts-on-one-device.md), [#1780](https://github.com/setDING/setDING/pull/1780))
- **Sync of personal PDFs and adjustments:** a personal PDF no longer stays deleted after the deletion of its song is undone, an adjustment of a song deleted and restored meanwhile is sent again, and *Keep both* in a conflict now syncs the copy's adjustments and uploads ([#1788](https://github.com/setDING/setDING/pull/1788))
- **Last synced:** the time of a sync comes from the same clock as the warning about an old sync ([#1778](https://github.com/setDING/setDING/pull/1778))

## [0.30.0-beta.1] - 2026-12-13

Pre-release of 0.30.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). The click is louder and its volume goes up to 200 %, two fingers zoom the page while drawing freehand notes in live mode, and sync keeps the personal settings of several accounts apart and no longer loses personal PDFs or adjustments in rare cases.

### Added

- **Zoom while drawing:** in drawing mode of live mode, two fingers zoom the page (up to 4×) and move it, so fine notes can be drawn precisely; the notes stay where they belong on the page. While zoomed, taps and swipes do not turn the page. **Whole page** in the drawing toolbar, a page turn and leaving drawing mode show the whole page again ([ADR-0032](docs/architecture/adr/0032-freehand-annotations.md), [#1792](https://github.com/setDING/setDING/pull/1792))

### Changed

- **Louder click:** the click sounds are clearly louder (about 10 dB) without distorting, and the volume of the click goes up to 200 % ([ADR-0026](docs/architecture/adr/0026-drummer-mode.md), [#1791](https://github.com/setDING/setDING/pull/1791))

### Fixed

- **Several accounts:** switching quickly between accounts on one device could mix up their personal settings, adjustments and annotations, or drop changes of the account signed out ([ADR-0078](docs/architecture/adr/0078-several-accounts-on-one-device.md), [#1780](https://github.com/setDING/setDING/pull/1780))
- **Sync of personal PDFs and adjustments:** a personal PDF no longer stays deleted after the deletion of its song is undone, an adjustment of a song deleted and restored meanwhile is sent again, and *Keep both* in a conflict now syncs the copy's adjustments and uploads ([#1788](https://github.com/setDING/setDING/pull/1788))
- **Last synced:** the time of a sync comes from the same clock as the warning about an old sync ([#1778](https://github.com/setDING/setDING/pull/1778))

## [0.29.0] - 2026-12-11

Everything since 0.28.0. Each person can attach PDFs to a song that only they see, live mode can keep a space for handwritten notes free below the sequence, the set can be reordered in live mode, drummers see the subdivisions of the beat and get a layout that reads from the kit, the editor warns about unknown chords and a key that does not fit, and the macOS app comes as a disk image.

### Added

- **My PDFs:** everyone in an organization, substitutes included, can attach their own PDFs to a song under **My PDFs** below the band's attachments (at most 1 MB each, 5 per song and 5 MB per person by default). Only their owner sees them, in live mode too, where they are choices of the live view like the band's PDFs; organization admins, librarians and band leaders do not see them. They sync between the owner's devices, can be renamed, saved and deleted with Undo, and stay at the song for 30 days after deleting. The organization screen shows your own storage next to the organization's ([ADR-0083](docs/architecture/adr/0083-personal-pdf-attachments.md), [#1730](https://github.com/setDING/setDING/pull/1730), [#1737](https://github.com/setDING/setDING/pull/1737))
- **My PDFs in backups and archives:** the full backup holds your own PDFs and offers **My PDFs** when restoring; the organization backup never holds them. The export of a set or song archive offers **My PDFs** together with the attachments, off by default; imported, they become ordinary attachments ([#1740](https://github.com/setDING/setDING/pull/1740))
- **Server operators:** personal PDFs live in the new collection `personal_attachments`, readable and writable only by their owner, and count toward the organization's storage. `SETDING_PERSONAL_STORAGE_LIMIT_MB` (default 5) limits each person, `SETDING_MAX_PERSONAL_PDFS_PER_SONG` (default 5) each song. The daily purge removes deleted ones after 30 days, those of a purged song with the song, and those of a person 30 days after they left the organization ([#1728](https://github.com/setDING/setDING/pull/1728), [#1733](https://github.com/setDING/setDING/pull/1733))
- **Space for notes in live mode:** live mode can keep a space free between the sequence and the song for handwritten notes, *None*, *Small* or *Large*: for a song in the **Font** menu of the control bar or in its personal adjustments, and as the personal default under *Settings → Screen & live mode*. *Fit to page* takes the space into account ([ADR-0082](docs/architecture/adr/0082-live-note-space.md), [#1727](https://github.com/setDING/setDING/pull/1727), [#1734](https://github.com/setDING/setDING/pull/1734), [#1736](https://github.com/setDING/setDING/pull/1736))
- **Reorder the set in live mode:** the set overview of live mode moves items by a drag handle. Band leaders and set planners change the set itself; everyone else gets a temporary order on their device only, marked as *Temporary order*, with *Back to the set's order*. The item on stage stays on stage ([#1738](https://github.com/setDING/setDING/pull/1738))
- **See the subdivisions of the beat:** the new personal setting **Show subdivisions** below *Beat display* (off, as the click, eighths, sixteenths, triplets) shows the subdivisions in the large beat, also without the click. **Subdivision style** chooses how: small dots between the beats, rings around the beat dots, pie circles that fill in steps or smoothly, or a ball that bounces from beat to beat on tablets ([#1747](https://github.com/setDING/setDING/pull/1747), [#1750](https://github.com/setDING/setDING/pull/1750), [#1752](https://github.com/setDING/setDING/pull/1752), [#1754](https://github.com/setDING/setDING/pull/1754))
- **Unknown chords:** the editor underlines a chord it does not understand, such as the typo `[AB]`, the save warning names it and the song gets the warning badge. Chords from `{define}` and `{chord}`, `[N.C.]`, annotations and optional chords stay valid ([#1749](https://github.com/setDING/setDING/pull/1749))
- **Key that does not fit:** the editor warns when `{key}` does not fit the chords of the song and names the keys that do. With a `{capo}` it explains that `{key}` names the key of the shapes, not the sounding key ([#1753](https://github.com/setDING/setDING/pull/1753))
- **Tempo in the set overview:** the set shows each song's tempo, the band arrangement's or else the song's `{tempo}`: in its own column left of the key on tablets and desktops, after the artist on phones ([#1756](https://github.com/setDING/setDING/pull/1756))
- **macOS disk image:** the release has `setding-X.Y.Z-macos.dmg` to install from, with the app and a link to *Applications*, signed and notarised like the app. The zip stays for the update from inside the app ([ADR-0080](docs/architecture/adr/0080-macos-developer-id-notarisation.md), [#1711](https://github.com/setDING/setDING/pull/1711))

### Changed

- **Drummer view on tablets:** in landscape the beat is a band across the full width at the top, with the set and the song map below it at half the width each. The set is set in larger type to be read from the kit, and the beat dots are as large as the room allows ([#1726](https://github.com/setDING/setDING/pull/1726), [#1731](https://github.com/setDING/setDING/pull/1731))
- **Drummer control bar:** it no longer offers key, capo, chord view, verse chords, diagrams and annotations, which the drummer view never shows. The font is one setting of the device for the set list and the song map of every song ([#1758](https://github.com/setDING/setDING/pull/1758))
- **Server operators:** a request for an organization and its approve and decline links are open for 7 days instead of 30, and a stale request no longer blocks a new one. Every decision mails the operator the request and its outcome, and the mail with the links says not to forward it ([ADR-0079](docs/architecture/adr/0079-request-an-organization.md), [#1708](https://github.com/setDING/setDING/pull/1708))
- External libraries are raised to their newest versions (database library `drift` 2.36.0, PDF library `pdfrx` 3.7.0, `http` 1.7.0, `file_picker` 13.6.1, QR scanner `flutter_zxing` 4.2.0) ([#1772](https://github.com/setDING/setDING/pull/1772))

### Fixed

- **App that no longer started after an update:** an update interrupted during its first start could leave the local database half upgraded, and the app then failed on every start (`duplicate column name`, seen on macOS). An upgrade now either completes or leaves the database untouched, and a database already left half upgraded is repaired at the next start ([ADR-0084](docs/architecture/adr/0084-atomic-repeatable-database-upgrades.md), [#1739](https://github.com/setDING/setDING/pull/1739))

### Security

- **Release builds:** the release workflow builds a tag only if it is on `main` or a maintenance branch, checks PocketBase against pinned checksums and the base image against a pinned digest, and hands the signing keys only to runs on `main`, a maintenance branch or a release tag. Release tags can no longer be moved or deleted ([#1762](https://github.com/setDING/setDING/pull/1762), [#1766](https://github.com/setDING/setDING/pull/1766))

## [0.28.0] - 2026-12-09

Everything since 0.27.1, including what the pre-releases 0.28.0-beta.1 and 0.28.0-beta.2 tried. Band leaders and set planners see the sets of the organization's other bands, live mode is easier to leave on purpose and harder to leave by accident, the set list prints in one column, each song can have its own accent on the 1, the macOS app starts without *Open Anyway*, and adding a further account with an invitation link works.

### Added

- **Sets of the other bands:** band leaders and set planners see the sets of the other bands of their organization read-only (the past 12 months and the upcoming ones), from the button next to **Repertoire** in the sets tab, also offline. They show name, date, venue, songs with key and sequence and the markers, but no notes and no lineup. A set can be copied as a new set of the own band, without date, venue and transposition, and a song in the song list and in the song picker of a set names the nearest set of another band that has it within four weeks before or after today ([ADR-0081](docs/architecture/adr/0081-sets-of-other-bands.md), [#1683](https://github.com/setDING/setDING/pull/1683), [#1684](https://github.com/setDING/setDING/pull/1684), [#1685](https://github.com/setDING/setDING/pull/1685))
- **Server operators:** the sets of the other bands come from the new route `GET /api/setding/org-sets`, which returns only these fields and only to band leaders and set planners; the access rules of the sets stay per band. Apps show them once the server runs this version ([#1682](https://github.com/setDING/setDING/pull/1682))
- **Leaving live mode:** a bar at the top shows with the live controls, with a back arrow at the top left and the title; the ✕ closes the controls. The back button or gesture of the device leaves live mode only when repeated within 3 seconds, every way out asks first while the lyrics are projected, **Resume** after leaving a set continues at the same item, page and playing time, and a turn past the end of the set says so ([#1659](https://github.com/setDING/setDING/pull/1659))
- **Controls close when you turn:** every turn in live mode (tap zone, swipe, page turner or key, jump to another item) closes the controls and the bar at the top; no timer closes them ([#1661](https://github.com/setDING/setDING/pull/1661))
- **Tap zones in the first-visit hint:** while the hint of live mode shows the first time, the three tap zones are drawn over the stage in their real widths with what a tap does there ([#1663](https://github.com/setDING/setDING/pull/1663))
- **Accent on the 1 per song:** the accent of the click can be set for each song, in the tempo row of live mode and in the personal adjustments of a song, like subdivisions and grouping; a running beat changes at the next bar line. It is a personal adjustment and overrides the setting for that song only ([#1667](https://github.com/setDING/setDING/pull/1667))
- **macOS, signed and notarised:** the macOS app is signed with a Developer ID certificate and checked by Apple (notarised), so a downloaded app opens with a double click instead of *System Settings → Privacy & Security → Open Anyway*. A signed app installs only updates signed by the same developer. An installed copy of 0.27.1 or older updates itself as usual; macOS may ask once for the login password of the keychain, or the app asks you to sign in again ([ADR-0080](docs/architecture/adr/0080-macos-developer-id-notarisation.md), [#1658](https://github.com/setDING/setDING/pull/1658), [#1670](https://github.com/setDING/setDING/pull/1670), [#1671](https://github.com/setDING/setDING/pull/1671))

### Changed

- **Set list PDF in one column:** the set list stands in one column in every orientation, so the sequence of a song stays on one line; the title column is as wide as the longest title, and the font is the largest at which the set fits on one page (a long set takes a second page instead of a font below 12 pt). Landscape stays the default, portrait can be chosen, and a page setup remembered on a device is kept ([ADR-0074](docs/architecture/adr/0074-songs-as-pdf.md), [#1649](https://github.com/setDING/setDING/pull/1649), [#1651](https://github.com/setDING/setDING/pull/1651))
- **Downloads of a release:** the GitHub Release ends with a table that says which file is for which device, and the software bills of materials (SBOMs) come as one archive `…-sbom.zip` instead of single files; the iOS app is no longer attached, it comes through TestFlight and the App Store ([#1687](https://github.com/setDING/setDING/pull/1687), [#1689](https://github.com/setDING/setDING/pull/1689), [#1691](https://github.com/setDING/setDING/pull/1691))
- External libraries are raised to their newest versions within their constraints (PDF library `pdfrx` 3.6.0, `uuid` 4.7.0) ([#1669](https://github.com/setDING/setDING/pull/1669), [#1697](https://github.com/setDING/setDING/pull/1697))

### Fixed

- **Add account with an invitation link:** *Add account* → *Join with invitation* now offers to create or sign in a further account with the link. Before, it said "already a member" when the account signed in was in that organization, or it added the account signed in instead of a new one ([ADR-0078](docs/architecture/adr/0078-several-accounts-on-one-device.md), [#1693](https://github.com/setDING/setDING/pull/1693))
- Long band names stay readable in the band switcher: the role is the subtitle of each row and the name takes at most two lines ([#1665](https://github.com/setDING/setDING/pull/1665))
- **Server operators:** `install.sh` waits up to five minutes when another `apt-get` holds the package lock, and does all package work before it switches to the new bundle, so an update no longer stops halfway ([#1644](https://github.com/setDING/setDING/pull/1644))

## [0.28.0-beta.2] - 2026-12-09

Second pre-release of 0.28.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). Adding a further account on a shared device with an invitation link works also when the account signed in is already in that organization, and the GitHub Release lists its downloads in a table.

### Changed

- **Downloads of a release:** the GitHub Release ends with a table that says which file is for which device, and the software bills of materials (SBOMs) come as one archive `…-sbom.zip` instead of single files; the iOS app is no longer attached, it comes through TestFlight and the App Store ([#1687](https://github.com/setDING/setDING/pull/1687), [#1689](https://github.com/setDING/setDING/pull/1689), [#1691](https://github.com/setDING/setDING/pull/1691))

### Fixed

- **Add account with an invitation link:** *Add account* → *Join with invitation* now offers to create or sign in a further account with the link. Before, it said "already a member" when the account signed in was in that organization, or it added the account signed in instead of a new one ([ADR-0078](docs/architecture/adr/0078-several-accounts-on-one-device.md), [#1693](https://github.com/setDING/setDING/pull/1693))

## [0.28.0-beta.1] - 2026-12-09

Pre-release of 0.28.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). Band leaders and set planners see the sets of the organization's other bands, live mode is easier to leave on purpose and harder to leave by accident, the set list prints in one column, each song can have its own accent on the 1, and the macOS app starts without *Open Anyway*.

### Added

- **Sets of the other bands:** band leaders and set planners see the sets of the other bands of their organization read-only (the past 12 months and the upcoming ones), from the button next to **Repertoire** in the sets tab, also offline. They show name, date, venue, songs with key and sequence and the markers, but no notes and no lineup. A set can be copied as a new set of the own band, without date, venue and transposition, and a song in the song list and in the song picker of a set names the nearest set of another band that has it within four weeks before or after today ([ADR-0081](docs/architecture/adr/0081-sets-of-other-bands.md), [#1683](https://github.com/setDING/setDING/pull/1683), [#1684](https://github.com/setDING/setDING/pull/1684), [#1685](https://github.com/setDING/setDING/pull/1685))
- **Server operators:** the sets of the other bands come from the new route `GET /api/setding/org-sets`, which returns only these fields and only to band leaders and set planners; the access rules of the sets stay per band. Apps show them once the server runs this version ([#1682](https://github.com/setDING/setDING/pull/1682))
- **Leaving live mode:** a bar at the top shows with the live controls, with a back arrow at the top left and the title; the ✕ closes the controls. The back button or gesture of the device leaves live mode only when repeated within 3 seconds, every way out asks first while the lyrics are projected, **Resume** after leaving a set continues at the same item, page and playing time, and a turn past the end of the set says so ([#1659](https://github.com/setDING/setDING/pull/1659))
- **Controls close when you turn:** every turn in live mode (tap zone, swipe, page turner or key, jump to another item) closes the controls and the bar at the top; no timer closes them ([#1661](https://github.com/setDING/setDING/pull/1661))
- **Tap zones in the first-visit hint:** while the hint of live mode shows the first time, the three tap zones are drawn over the stage in their real widths with what a tap does there ([#1663](https://github.com/setDING/setDING/pull/1663))
- **Accent on the 1 per song:** the accent of the click can be set for each song, in the tempo row of live mode and in the personal adjustments of a song, like subdivisions and grouping; a running beat changes at the next bar line. It is a personal adjustment and overrides the setting for that song only ([#1667](https://github.com/setDING/setDING/pull/1667))
- **macOS, signed and notarised:** the macOS app is signed with a Developer ID certificate and checked by Apple (notarised), so a downloaded app opens with a double click instead of *System Settings → Privacy & Security → Open Anyway*. A signed app installs only updates signed by the same developer. An installed copy of 0.27.1 or older updates itself as usual; macOS may ask once for the login password of the keychain, or the app asks you to sign in again ([ADR-0080](docs/architecture/adr/0080-macos-developer-id-notarisation.md), [#1658](https://github.com/setDING/setDING/pull/1658), [#1670](https://github.com/setDING/setDING/pull/1670), [#1671](https://github.com/setDING/setDING/pull/1671))

### Changed

- **Set list PDF in one column:** the set list stands in one column in every orientation, so the sequence of a song stays on one line; the title column is as wide as the longest title, and the font is the largest at which the set fits on one page (a long set takes a second page instead of a font below 12 pt). Landscape stays the default, portrait can be chosen, and a page setup remembered on a device is kept ([ADR-0074](docs/architecture/adr/0074-songs-as-pdf.md), [#1649](https://github.com/setDING/setDING/pull/1649), [#1651](https://github.com/setDING/setDING/pull/1651))
- External libraries are raised to their newest versions within their constraints (PDF library `pdfrx` 3.6.0) ([#1669](https://github.com/setDING/setDING/pull/1669))

### Fixed

- Long band names stay readable in the band switcher: the role is the subtitle of each row and the name takes at most two lines ([#1665](https://github.com/setDING/setDING/pull/1665))
- **Server operators:** `install.sh` waits up to five minutes when another `apt-get` holds the package lock, and does all package work before it switches to the new bundle, so an update no longer stops halfway ([#1644](https://github.com/setDING/setDING/pull/1644))

## [0.27.1] - 2026-12-07

### Changed

- External libraries are raised to their newest patch versions (PDF library `pdfrx` 3.4.2) ([#1640](https://github.com/setDING/setDING/issues/1640))

### Fixed

- **iOS, App Store:** version 0.27.0 in the App Store was the build of the pre-release 0.27.0-beta.1, whose default server is the test server `api.setding.dev`. A newly installed app therefore signed in and registered on the test server instead of `api.setding.app`. 0.27.1 is the final build with the right default server. If you installed 0.27.0 from the App Store and signed in with it, the app stays on the test server after the update: *Settings → Account & sync* shows the server. Remove the account from the device there and sign in on `api.setding.app`; an account created on the test server does not exist on `api.setding.app`. Android, Windows, macOS, Linux and the web client were not affected ([#1640](https://github.com/setDING/setDING/issues/1640))

## [0.27.0] - 2026-12-06

Everything since 0.26.0, including what the pre-release 0.27.0-beta.1 tried. Several people can share one device and switch between their accounts, tags are easier to give and keep tidy, PDF songs fill more of the screen in live mode, and a new organization can be requested on an invite-only server.

### Added

- **Several accounts on one device:** the overview shows who is signed in; its menu lists the accounts of the device with their bands and switches between them without a password, also offline. **Add account** signs in another person, and *Settings → Account & sync* lists and removes the other accounts. Changes made offline belong to the account that made them and are sent only by it, and each account sees its own bands and substitute bands. *Sign out* became **Remove from this device**, which can send the pending changes first ([ADR-0078](docs/architecture/adr/0078-several-accounts-on-one-device.md), [#1603](https://github.com/setDING/setDING/pull/1603), [#1606](https://github.com/setDING/setDING/pull/1606), [#1611](https://github.com/setDING/setDING/pull/1611), [#1614](https://github.com/setDING/setDING/pull/1614), [#1616](https://github.com/setDING/setDING/pull/1616), [#1617](https://github.com/setDING/setDING/pull/1617))
- **Request an organization:** on an invite-only server whose operator set a contact address, **Request an organization** in the settings (*Organization & bands*) and on the sign-in screen asks for the organization's name and a note. The app sends the request to the server, shows the open request and lets you withdraw it; where the server does not take requests, it opens a prepared mail to the operator instead ([ADR-0079](docs/architecture/adr/0079-request-an-organization.md), [#1608](https://github.com/setDING/setDING/pull/1608), [#1612](https://github.com/setDING/setDING/pull/1612))
- **Server operators:** `SETDING_OPERATOR_CONTACT` sets the contact address the app offers on an invite-only server. With `SETDING_ORG_REQUESTS=on` (and SMTP) the server takes requests for a new organization: the operator gets a mail with a link to approve and one to decline; approving creates the organization with the asking account as its admin, or invites a person without an account. Off by default ([#1605](https://github.com/setDING/setDING/pull/1605), [#1610](https://github.com/setDING/setDING/pull/1610))
- **PDF songs without the white margin:** live mode cuts off the white margin of PDF songs automatically, so the sheet is larger. The switch **Cut off the white margin of PDFs** in the attachments of a song keeps the margin for that song, for you only ([#1580](https://github.com/setDING/setDING/pull/1580))
- **A temporary key in live mode:** members who may not edit the set can still change the key of a song in live mode from a set. It applies on their device only, until they leave live mode; the stage marks it as temporary and names the set's key ([#1607](https://github.com/setDING/setDING/pull/1607))
- **Use as the band's key:** the key choice of a song in a set (set screen and live mode) offers to take the chosen key over as the band's key, which every later set starts from. The set sounds the same, and the band's other sets follow the new key ([#1593](https://github.com/setDING/setDING/pull/1593))
- **Band and Original in the key choice of a set:** the entry of the band's key is named *Band*, the key the song is written in *Original* ([#1597](https://github.com/setDING/setDING/pull/1597))
- **Tempo in the set list PDF:** the printable set list shows the tempo of each song between key and sequence ([#1572](https://github.com/setDING/setDING/pull/1572))
- **Edit the names of people:** organization admins correct the first name, last name and nickname of the people of their organization with **Edit name** in the person's ⋮ menu ([#1577](https://github.com/setDING/setDING/pull/1577))
- **Whom an option applies to:** options of a song, a set and live mode show with an icon and a sentence whether they are personal, for the set, for the band or for the organization ([#1583](https://github.com/setDING/setDING/pull/1583))
- **Tag suggestions in the editor:** after `{tag: ` the editor suggests the tags the song library already uses ([#1557](https://github.com/setDING/setDING/pull/1557))
- **Tags in the song details:** the *Song details* dialog of the editor has a **Tags** field above the sequence, with the library's tags as suggestions ([#1558](https://github.com/setDING/setDING/pull/1558))
- **Hint for a tag spelled differently:** when a song writes a tag differently from the library (e.g. *advent* instead of *Advent*), the editor says so and **Adopt** takes over the library's spelling ([#1559](https://github.com/setDING/setDING/pull/1559))
- **Manage tags:** **⋮ → Manage tags …** in the song list shows every tag with its number of songs and renames it, merges it into another tag or removes it from all songs. Songs you may not edit are skipped and counted ([#1560](https://github.com/setDING/setDING/pull/1560))
- **Tag several songs at once:** select songs in the song list and add a tag to all of them or remove one ([#1561](https://github.com/setDING/setDING/pull/1561))
- **Tags on import:** the import dialog has a **Tags** field; every imported song gets these tags ([#1562](https://github.com/setDING/setDING/pull/1562))
- **More tag filters:** the *Tags* filter of the song list and the song picker of a set offers **Only songs with all chosen tags** and **Without tags** ([#1563](https://github.com/setDING/setDING/pull/1563))
- **Tags in the song view:** a song shows its tags below its header; a tap on one opens the song list filtered by it. Live mode does not show them ([#1564](https://github.com/setDING/setDING/pull/1564))
- **Hyphen between split syllables:** when a chord inside a word is wider than the syllable below it, a hyphen fills the gap, so the word no longer reads like two. The song PDF prints it too, also in stacked verses ([ADR-0040](docs/architecture/adr/0040-stacked-verses.md), [#1546](https://github.com/setDING/setDING/pull/1546), [#1548](https://github.com/setDING/setDING/pull/1548))

### Changed

- **Clearer organization and band screens:** every section is set apart, shows its number of entries (*Bands (3)*, *People (7)*) and carries its action in its header (*New band*, *Invite*, *Add member*, *New person*). People are listed in two columns on wide screens, ordered by role, and the open invite links are a collapsible entry below them ([#1570](https://github.com/setDING/setDING/pull/1570))
- A pre-release shows its own "What's new" notes instead of those of the last final release ([#1569](https://github.com/setDING/setDING/pull/1569))
- External libraries are raised to their newest versions (`pdfrx` 3.4.0, `file_picker` 13.5.0, `sqlite3` 3.9.3)

### Fixed

- The sync tile no longer says that attachments are still being loaded after a finished sync: attachments of songs in the trash are not counted, and the number follows the downloads ([#1574](https://github.com/setDING/setDING/pull/1574))
- With **Open after import** ticked, the song of a song archive (`.setDING.zip`) with exactly one song now opens after the import, like a single ChordPro file ([#1545](https://github.com/setDING/setDING/pull/1545))

### Security

- The mail address of a contact can no longer be probed through filters and sorting by people who may not see it ([#1626](https://github.com/setDING/setDING/pull/1626))
- A member can no longer fill the server's disk: songs per organization, sets per band, open mistake reports and annotations per person are limited, and report screenshots count against the organization's storage limit. Server operators adjust or switch off each limit with an environment variable ([#1631](https://github.com/setDING/setDING/pull/1631))
- In the mails about a request for an organization only the links the server writes can be clicked ([#1627](https://github.com/setDING/setDING/pull/1627))
- Android: the app's data is kept out of Android's cloud backup and device-to-device transfer; setDING has its own backups and loads the shared data from the server again ([#1628](https://github.com/setDING/setDING/pull/1628))
- **Server operators:** with `SETDING_SETTINGS_KEY` set, the server encrypts its stored settings (the SMTP password among them), also in backups; `install.sh` generates the key. Without the variable nothing changes ([#1633](https://github.com/setDING/setDING/pull/1633))

## [0.27.0-beta.1] - 2026-12-05

Pre-release of 0.27.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). It makes tags easier to give, keep tidy and filter by, and joins syllables that a chord pulls apart with a hyphen.

### Added

- **Tag suggestions in the editor:** after `{tag: ` the editor suggests the tags the song library already uses ([#1557](https://github.com/setDING/setDING/pull/1557))
- **Tags in the song details:** the *Song details* dialog of the editor has a **Tags** field above the sequence, with the library's tags as suggestions ([#1558](https://github.com/setDING/setDING/pull/1558))
- **Hint for a tag spelled differently:** when a song writes a tag differently from the library (e.g. *advent* instead of *Advent*), the editor says so and **Adopt** takes over the library's spelling ([#1559](https://github.com/setDING/setDING/pull/1559))
- **Manage tags:** **⋮ → Manage tags …** in the song list shows every tag with its number of songs and renames it, merges it into another tag or removes it from all songs. Songs you may not edit are skipped and counted ([#1560](https://github.com/setDING/setDING/pull/1560))
- **Tag several songs at once:** select songs in the song list and add a tag to all of them or remove one ([#1561](https://github.com/setDING/setDING/pull/1561))
- **Tags on import:** the import dialog has a **Tags** field; every imported song gets these tags ([#1562](https://github.com/setDING/setDING/pull/1562))
- **More tag filters:** the *Tags* filter of the song list and the song picker of a set offers **Only songs with all chosen tags** and **Without tags** ([#1563](https://github.com/setDING/setDING/pull/1563))
- **Tags in the song view:** a song shows its tags below its header; a tap on one opens the song list filtered by it. Live mode does not show them ([#1564](https://github.com/setDING/setDING/pull/1564))
- **Hyphen between split syllables:** when a chord inside a word is wider than the syllable below it, a hyphen fills the gap, so the word no longer reads like two. The song PDF prints it too, also in stacked verses ([ADR-0040](docs/architecture/adr/0040-stacked-verses.md), [#1546](https://github.com/setDING/setDING/pull/1546), [#1548](https://github.com/setDING/setDING/pull/1548))

### Fixed

- With **Open after import** ticked, the song of a song archive (`.setDING.zip`) with exactly one song now opens after the import, like a single ChordPro file ([#1545](https://github.com/setDING/setDING/pull/1545))

## [0.26.0] - 2026-12-05

Everything since 0.25.0, tried in the pre-releases 0.26.0-beta.1 and beta.2.

### Added

- **Versions of a song:** besides language versions a song can now have other versions with different lyrics or chords, for example acoustic, short, simplified or live. They are linked under **⋮ → Versions …** (the former *Language versions …*), and each can get a short **label**; versions that share a language are named by it, e.g. *English · Acoustic*. All versions are equal, there is no original ([ADR-0077](docs/architecture/adr/0077-song-versions.md), [#1519](https://github.com/setDING/setDING/pull/1519), [#1521](https://github.com/setDING/setDING/pull/1521), [#1524](https://github.com/setDING/setDING/pull/1524))
- **Create version …** in the song menu asks for the label, copies the ChordPro text into a new linked song and opens it in the editor; attachments and band arrangements stay with the original ([#1534](https://github.com/setDING/setDING/pull/1534))
- **Versions in the song list:** the label is a small tag after the title, the search finds a song by it, and the icon for songs with other versions is the translate icon only when they differ in language ([#1526](https://github.com/setDING/setDING/pull/1526))
- **Versions in archives:** song, set and backup archives keep the label (`versionLabel`), and so does copying songs into another song library ([#1533](https://github.com/setDING/setDING/pull/1533))
- **Lyrics projection with several versions in the second language:** the one with the same label as the song on stage is shown, otherwise the one without a label ([#1529](https://github.com/setDING/setDING/pull/1529))
- **Time of day and playing time in live mode:** two device settings (*Screen & live mode*, off by default) show the time and the minutes since live mode opened in the info line; a tap on the playing time starts it again at zero ([#1508](https://github.com/setDING/setDING/pull/1508))
- **Battery level in live mode:** a device setting shows the battery in the info line, in the warning colour at 20 % or less when not charging ([#1520](https://github.com/setDING/setDING/pull/1520))
- **Low battery in *Ready to play*:** the overview warns when the device is at 25 % or less and not on the charger ([#1523](https://github.com/setDING/setDING/pull/1523))
- **Violin:** a new instrument with chord diagrams on a fingerboard without frets – a dot where the finger stops the string, guide lines for the fingers of first position and the finger numbers below. A chord is a double stop on two adjacent strings, as a bow can sustain it; the personal setting *Violin chords* switches to the full chord across all four strings. Instruments typed as *Geige* or *Fiddle* get the diagrams too, and the song PDF prints them ([#1496](https://github.com/setDING/setDING/pull/1496), [#1500](https://github.com/setDING/setDING/pull/1500))
- **Chord tones:** a personal setting writes the notes of every chord below its name in the chord diagrams, e.g. D F# A, in your notation and for the chord as you play it. Instruments without a diagram (vocals, flute) get the chord name with its tones, and the song PDF prints the same ([#1498](https://github.com/setDING/setDING/pull/1498))
- **Show and hide the chord diagrams of a song** in the *More* menu of live mode and in the song's personal panel. It is a personal adjustment; a song without one follows the setting of the device and the song ([#1502](https://github.com/setDING/setDING/pull/1502))
- **A device default for chords in verses and stacked choruses** (*Settings → Screen & live mode*): a song without an own choice follows it, the choice of a song still wins ([#1494](https://github.com/setDING/setDING/pull/1494))
- **Search in the settings:** a search field at the top of the settings finds an option by its name and opens it in its category ([#1476](https://github.com/setDING/setDING/pull/1476))
- **The next gig under each song:** the song list and the song picker of a set write out the upcoming set a song is played in and its date, instead of a calendar icon whose explanation needed a long press ([#1481](https://github.com/setDING/setDING/pull/1481))
- **Labels in the live control bar** on wide screens: each control says what it does (Exit, Set, Verses, Draw, Key, …); the rarely used *Project lyrics* and *Report a mistake …* moved into a **More** menu (⋮) at its end, which shows a dot while projecting; *Smaller*, *Larger* and *Fit to page* are one **Font size** menu ([#1477](https://github.com/setDING/setDING/pull/1477), [#1488](https://github.com/setDING/setDING/pull/1488), [#1490](https://github.com/setDING/setDING/pull/1490), [#1492](https://github.com/setDING/setDING/pull/1492))

### Changed

- **Sync is automatic by default** on new installations; a device that already has a sync mode keeps it ([#1472](https://github.com/setDING/setDING/pull/1472))
- **Phones:** the song editor's toolbar is one row that scrolls sideways, so more of the song stays visible with the keyboard open; in a set the song title gets the width, and songs are moved with a long press instead of a handle ([#1474](https://github.com/setDING/setDING/pull/1474), [#1475](https://github.com/setDING/setDING/pull/1475))
- **Bands:** *Add member* explains that it takes in someone who is already in the organization, *Invite people* has a link icon, and *Leave band* / *Leave organization* moved into the danger zone ([#1479](https://github.com/setDING/setDING/pull/1479))
- **Screen may turn off:** live mode says so once when it starts, where the power settings can still be changed; while playing only a small icon stays, a tap on it repeats the message ([#1484](https://github.com/setDING/setDING/pull/1484))
- The editor's *Sections* menu starts in song order – Verse, Pre-chorus, Chorus, Bridge, with Ctrl+1 to Ctrl+4 in sequence – and the chord button reads *Chord* instead of "[ ]" ([#1480](https://github.com/setDING/setDING/pull/1480))
- External libraries are raised to their newest versions (audio library `flutter_soloud` 5.5.1)

### Fixed

- The lyrics projection also pairs a version whose language was only detected, not set by hand, and no longer pairs a song with another version in its own language ([#1535](https://github.com/setDING/setDING/pull/1535))
- Deleting an account no longer fails when an account of the same organization or band was deleted before ([#1527](https://github.com/setDING/setDING/pull/1527))
- Song view: *Report a mistake …* and *Mistake reports* form their own group in the ⋮ menu, which shows a dot while reports are open, and a divider sets the attachments apart in the title bar ([#1504](https://github.com/setDING/setDING/pull/1504))
- In the song picker with two columns, the number of the selection order sits on the checkbox of its own song instead of next to the song in the other column ([#1478](https://github.com/setDING/setDING/pull/1478))
- On wide screens the song search, the filters and the list start at the same left edge ([#1483](https://github.com/setDING/setDING/pull/1483))

## [0.26.0-beta.2] - 2026-12-05

Second pre-release of 0.26.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). It adds versions of a song beyond languages and the clock, playing time and battery level in live mode.

### Added

- **Versions of a song:** besides language versions a song can now have other versions with different lyrics or chords, for example acoustic, short, simplified or live. They are linked under **⋮ → Versions …** (the former *Language versions …*), and each can get a short **label**; versions that share a language are named by it, e.g. *English · Acoustic*. All versions are equal, there is no original ([ADR-0077](docs/architecture/adr/0077-song-versions.md), [#1519](https://github.com/setDING/setDING/pull/1519), [#1521](https://github.com/setDING/setDING/pull/1521), [#1524](https://github.com/setDING/setDING/pull/1524))
- **Create version …** in the song menu asks for the label, copies the ChordPro text into a new linked song and opens it in the editor; attachments and band arrangements stay with the original ([#1534](https://github.com/setDING/setDING/pull/1534))
- **Versions in the song list:** the label is a small tag after the title, the search finds a song by it, and the icon for songs with other versions is the translate icon only when they differ in language ([#1526](https://github.com/setDING/setDING/pull/1526))
- **Versions in archives:** song, set and backup archives keep the label (`versionLabel`), and so does copying songs into another song library ([#1533](https://github.com/setDING/setDING/pull/1533))
- **Lyrics projection with several versions in the second language:** the one with the same label as the song on stage is shown, otherwise the one without a label ([#1529](https://github.com/setDING/setDING/pull/1529))
- **Time of day and playing time in live mode:** two device settings (*Screen & live mode*, off by default) show the time and the minutes since live mode opened in the info line; a tap on the playing time starts it again at zero ([#1508](https://github.com/setDING/setDING/pull/1508))
- **Battery level in live mode:** a device setting shows the battery in the info line, in the warning colour at 20 % or less when not charging ([#1520](https://github.com/setDING/setDING/pull/1520))
- **Low battery in *Ready to play*:** the overview warns when the device is at 25 % or less and not on the charger ([#1523](https://github.com/setDING/setDING/pull/1523))

### Changed

- External libraries are raised to their newest versions (audio library `flutter_soloud` 5.5.1)

### Fixed

- The lyrics projection also pairs a version whose language was only detected, not set by hand, and no longer pairs a song with another version in its own language ([#1535](https://github.com/setDING/setDING/pull/1535))
- Deleting an account no longer fails when an account of the same organization or band was deleted before ([#1527](https://github.com/setDING/setDING/pull/1527))
- Song view: *Report a mistake …* and *Mistake reports* form their own group in the ⋮ menu, which shows a dot while reports are open, and a divider sets the attachments apart in the title bar ([#1504](https://github.com/setDING/setDING/pull/1504))

## [0.26.0-beta.1] - 2026-12-04

Pre-release of 0.26.0 for testing (installed with Obtainium with *Include prereleases*; not on Google Play). It works through a usability review of the app and adds the violin and more choices for the chord diagrams.

### Added

- **Violin:** a new instrument with chord diagrams on a fingerboard without frets – a dot where the finger stops the string, guide lines for the fingers of first position and the finger numbers below. A chord is a double stop on two adjacent strings, as a bow can sustain it; the personal setting *Violin chords* switches to the full chord across all four strings. Instruments typed as *Geige* or *Fiddle* get the diagrams too, and the song PDF prints them ([#1496](https://github.com/setDING/setDING/pull/1496), [#1500](https://github.com/setDING/setDING/pull/1500))
- **Chord tones:** a personal setting writes the notes of every chord below its name in the chord diagrams, e.g. D F# A, in your notation and for the chord as you play it. Instruments without a diagram (vocals, flute) get the chord name with its tones, and the song PDF prints the same ([#1498](https://github.com/setDING/setDING/pull/1498))
- **Show and hide the chord diagrams of a song** in the *More* menu of live mode and in the song's personal panel. It is a personal adjustment; a song without one follows the setting of the device and the song ([#1502](https://github.com/setDING/setDING/pull/1502))
- **A device default for chords in verses and stacked choruses** (*Settings → Screen & live mode*): a song without an own choice follows it, the choice of a song still wins ([#1494](https://github.com/setDING/setDING/pull/1494))
- **Search in the settings:** a search field at the top of the settings finds an option by its name and opens it in its category ([#1476](https://github.com/setDING/setDING/pull/1476))
- **The next gig under each song:** the song list and the song picker of a set write out the upcoming set a song is played in and its date, instead of a calendar icon whose explanation needed a long press ([#1481](https://github.com/setDING/setDING/pull/1481))
- **Labels in the live control bar** on wide screens: each control says what it does (Exit, Set, Verses, Draw, Key, …); the rarely used *Project lyrics* and *Report a mistake …* moved into a **More** menu (⋮) at its end, which shows a dot while projecting; *Smaller*, *Larger* and *Fit to page* are one **Font size** menu ([#1477](https://github.com/setDING/setDING/pull/1477), [#1488](https://github.com/setDING/setDING/pull/1488), [#1490](https://github.com/setDING/setDING/pull/1490), [#1492](https://github.com/setDING/setDING/pull/1492))

### Changed

- **Sync is automatic by default** on new installations; a device that already has a sync mode keeps it ([#1472](https://github.com/setDING/setDING/pull/1472))
- **Phones:** the song editor's toolbar is one row that scrolls sideways, so more of the song stays visible with the keyboard open; in a set the song title gets the width, and songs are moved with a long press instead of a handle ([#1474](https://github.com/setDING/setDING/pull/1474), [#1475](https://github.com/setDING/setDING/pull/1475))
- **Bands:** *Add member* explains that it takes in someone who is already in the organization, *Invite people* has a link icon, and *Leave band* / *Leave organization* moved into the danger zone ([#1479](https://github.com/setDING/setDING/pull/1479))
- **Screen may turn off:** live mode says so once when it starts, where the power settings can still be changed; while playing only a small icon stays, a tap on it repeats the message ([#1484](https://github.com/setDING/setDING/pull/1484))
- The editor's *Sections* menu starts in song order – Verse, Pre-chorus, Chorus, Bridge, with Ctrl+1 to Ctrl+4 in sequence – and the chord button reads *Chord* instead of "[ ]" ([#1480](https://github.com/setDING/setDING/pull/1480))

### Fixed

- In the song picker with two columns, the number of the selection order sits on the checkbox of its own song instead of next to the song in the other column ([#1478](https://github.com/setDING/setDING/pull/1478))
- On wide screens the song search, the filters and the list start at the same left edge ([#1483](https://github.com/setDING/setDING/pull/1483))

## [0.25.1] - 2026-12-05

### Changed

- External libraries are raised to their newest patch versions (audio library `flutter_soloud` 5.5.1) ([#1531](https://github.com/setDING/setDING/pull/1531))

### Fixed

- **Deleting an account** failed with a server error when another account of the same organization or band had been deleted before, for example after deleting an account, signing up again and joining the same organization. The fix is in the server ([#1527](https://github.com/setDING/setDING/pull/1527))

## [0.25.0] - 2026-12-04

Everything since 0.24.0, tried in the pre-releases 0.25.0-beta.1 to beta.5.

### Added

- **Song sheets as PDF** (ADR-0074): *Export …* of one or several songs offers *Song sheet as PDF* – the songs as the band plays them (key, sequence and tempo of the band, chords in your notation), every part printed once with the order in the sequence, as large as fits one page (in two columns if that is larger), with the song's copyright and CCLI number at the bottom and a bookmark per song. *With my adjustments* prints your own key, display and notes. Every part is printed in one style, so the PDF looks the same whoever exports it ([#1368](https://github.com/setDING/setDING/pull/1368), [#1376](https://github.com/setDING/setDING/pull/1376))
- **The set list PDF with the songs:** *Attach the songs* puts the song sheets of the set after the set list in one file, with the key and sequence for the set; the set list names the page of each song ([#1369](https://github.com/setDING/setDING/pull/1369))
- **Paper size and orientation** for every PDF export (A4, A5, US Letter; the set list in landscape with two columns, songs in portrait by default), a setDING footer on every page and a **QR code** on the set list that opens the set in setDING ([#1365](https://github.com/setDING/setDING/pull/1365))
- **A short introduction on the first start:** a new installation shows a few welcome pages – your instrument, joining a band, sets, the song editor and live mode – each with a picture that matches the device's layout and *Skip*; the first time you open live mode or the editor, a one-time hint explains it. *Show introduction* in the settings shows it again (ADR-0076) ([#1450](https://github.com/setDING/setDING/pull/1450), [#1454](https://github.com/setDING/setDING/pull/1454), [#1456](https://github.com/setDING/setDING/pull/1456), [#1458](https://github.com/setDING/setDING/pull/1458))
- **Suggested sequence:** for a song without a sequence, the song details and the editor's sequence dialog suggest one generated from the song's parts in their order; it is only saved when you confirm it ([#1447](https://github.com/setDING/setDING/pull/1447), [#1449](https://github.com/setDING/setDING/pull/1449))
- **Capo in live mode:** change your personal capo right in the live control bar, next to the key, without leaving live mode ([#1414](https://github.com/setDING/setDING/pull/1414))
- **Preview in another key:** the editor preview can show the song in another key to compare it, without changing the song ([#1408](https://github.com/setDING/setDING/pull/1408))
- **Conversions in the song view:** whoever may edit a song sees above it what the editor could convert and converts it all with one tap, with Undo ([#1421](https://github.com/setDING/setDING/pull/1421))
- **German section labels:** the editor shows a hint for German labels such as `Vers 1` or `Refrain` and translates them all with one tap; the conversions have their own *Convert* menu ([#1420](https://github.com/setDING/setDING/pull/1420))
- **Long grid rows:** the editor offers to split grid rows of more than 4 bars at bar lines ([#1428](https://github.com/setDING/setDING/pull/1428))
- **Yellow for annotations**, and the drawing toolbar picks colour and line width from one drop-up button each ([#1410](https://github.com/setDING/setDING/pull/1410), [#1419](https://github.com/setDING/setDING/pull/1419))
- **Support setDING:** the builds from GitHub (Linux, Android APK, Windows, macOS) and the web client link the support page with tips on Ko-fi in *Storage & info*, and show a hint about it once after a while; the website has a support page and button (ADR-0075) ([#1438](https://github.com/setDING/setDING/pull/1438), [#1439](https://github.com/setDING/setDING/pull/1439), [#1441](https://github.com/setDING/setDING/pull/1441))
- The macOS app updates itself ([#1353](https://github.com/setDING/setDING/pull/1353)), and every app can check for an update by hand under *Storage & info* ([#1355](https://github.com/setDING/setDING/pull/1355))
- Visitors of a set or song link who are not signed in learn on the web sign-in page what setDING is ([#1372](https://github.com/setDING/setDING/pull/1372))

### Changed

- **Clearer sequence codes:** only verse (`V`), chorus (`C`) and bridge (`B`) keep a single letter; the other parts are short words – `Intro`, `PreC`, `PostC`, `Inter`, `Tag`, `Outro` – so Intro, Interlude and Instrumental no longer get mixed up. New parts *Turnaround* (`Turn`) and *Breakdown* (`Break`). Songs with the old codes keep working ([#1380](https://github.com/setDING/setDING/pull/1380))
- **Copy to song library:** copying songs is now called *Copy to song library*, and the band picker for copying a set groups the bands by organization ([#1381](https://github.com/setDING/setDING/pull/1381))
- The German name of the organization role *Bibliothek* is now *Songpflege* ([#1417](https://github.com/setDING/setDING/pull/1417))
- Updated libraries ([#1435](https://github.com/setDING/setDING/pull/1435))

### Fixed

- In a set, the band's key wins over your personal key: the two are no longer added up; your personal capo still applies ([#1416](https://github.com/setDING/setDING/pull/1416))
- A change made on another device while a slow sync runs is no longer missed: a sync requested during a sync runs once more afterwards ([#1434](https://github.com/setDING/setDING/pull/1434))
- A chord over a space (`[Am7b5] Es`) no longer pushes the next word behind the whole chord: the word starts behind the root of the chord, as in ChordPro, in the app and in the song PDF ([#1382](https://github.com/setDING/setDING/pull/1382))
- Live mode no longer lets a song run off the screen when it shows many chord diagrams or a personal note in a narrow column, and the song sequence is shown larger than the title, readable from a distance ([#1384](https://github.com/setDING/setDING/pull/1384), [#1386](https://github.com/setDING/setDING/pull/1386), [#1407](https://github.com/setDING/setDING/pull/1407))
- Scrubbing on the set progress bar starts sooner and follows the finger smoothly ([#1411](https://github.com/setDING/setDING/pull/1411))
- Long menus and the end of the editor no longer hide behind the Android navigation bar ([#1422](https://github.com/setDING/setDING/pull/1422))
- PDF exports print ♭ and ♯ in titles, sequences and markers, and grid rows in the song PDF no longer run into the next column: they are split at bar lines ([#1367](https://github.com/setDING/setDING/pull/1367), [#1427](https://github.com/setDING/setDING/pull/1427))

## [0.25.0-beta.5] - 2026-12-04

Pre-release with the latest changes before the final 0.25.0 (installed with Obtainium with *Include prereleases*; not on Google Play).

### Added

- **A short introduction on the first start:** a new installation shows a few welcome pages – your instrument, joining a band, sets, the song editor and live mode – each with a picture and *Skip*; the first time you open live mode or the editor, a one-time hint explains it. *Show introduction* in the settings shows it again (ADR-0076) ([#1450](https://github.com/setDING/setDING/pull/1450))
- **Suggested sequence:** for a song without a sequence, the song details and the editor's sequence dialog suggest one generated from the song's parts in their order; it is only saved when you confirm it ([#1447](https://github.com/setDING/setDING/pull/1447), [#1449](https://github.com/setDING/setDING/pull/1449))
- **Support setDING:** the builds from GitHub (Linux, Android APK, Windows, macOS) and the web client link the support page with tips on Ko-fi in *Storage & info*, and show a hint about it once after a while; the website has a support page and button (ADR-0075) ([#1438](https://github.com/setDING/setDING/pull/1438), [#1439](https://github.com/setDING/setDING/pull/1439), [#1441](https://github.com/setDING/setDING/pull/1441))

### Fixed

- A change made on another device while a slow sync runs is no longer missed: a sync requested during a sync runs once more afterwards ([#1434](https://github.com/setDING/setDING/pull/1434))

## [0.25.0-beta.4] - 2026-12-02

Pre-release with the latest changes before the final 0.25.0 (installed with Obtainium with *Include prereleases*; not on Google Play).

### Added

- **Capo in live mode:** change your personal capo right in the live control bar, next to the key, without leaving live mode ([#1414](https://github.com/setDING/setDING/pull/1414))
- **Preview in another key:** the editor preview can show the song in another key to compare it, without changing the song ([#1408](https://github.com/setDING/setDING/pull/1408))
- **Conversions in the song view:** whoever may edit a song sees above it what the editor could convert and converts it all with one tap, with Undo ([#1421](https://github.com/setDING/setDING/pull/1421))
- **German section labels:** the editor shows a hint for German labels such as `Vers 1` or `Refrain` and translates them all with one tap; the conversions have their own *Convert* menu ([#1420](https://github.com/setDING/setDING/pull/1420))
- **Long grid rows:** the editor offers to split grid rows of more than 4 bars at bar lines ([#1428](https://github.com/setDING/setDING/pull/1428))
- **Yellow for annotations**, and the drawing toolbar picks colour and line width from one drop-up button each ([#1410](https://github.com/setDING/setDING/pull/1410), [#1419](https://github.com/setDING/setDING/pull/1419))

### Changed

- The German name of the organization role *Bibliothek* is now *Songpflege* ([#1417](https://github.com/setDING/setDING/pull/1417))

### Fixed

- In a set, the band's key wins over your personal key: the two are no longer added up; your personal capo still applies ([#1416](https://github.com/setDING/setDING/pull/1416))
- The song sequence in live mode is shown larger than the title, readable from a distance ([#1407](https://github.com/setDING/setDING/pull/1407))
- Scrubbing on the set progress bar starts sooner and follows the finger smoothly ([#1411](https://github.com/setDING/setDING/pull/1411))
- Long menus and the end of the editor no longer hide behind the Android navigation bar ([#1422](https://github.com/setDING/setDING/pull/1422))
- Grid rows in the song PDF no longer run into the next column: they are split at bar lines ([#1427](https://github.com/setDING/setDING/pull/1427))

## [0.25.0-beta.3] - 2026-11-30

Same content as 0.25.0-beta.2, whose release build failed and was not published (installed with Obtainium with *Include prereleases*; not on Google Play).

### Changed

- **Song PDFs look the same whoever exports them:** every part is printed in one style, without background colours and with a bar only at the chorus, instead of following your own song display (ADR-0074) ([#1376](https://github.com/setDING/setDING/pull/1376))
- **Clearer sequence codes:** only verse (`V`), chorus (`C`) and bridge (`B`) keep a single letter; the other parts are short words – `Intro`, `PreC`, `PostC`, `Inter`, `Tag`, `Outro` – so Intro, Interlude and Instrumental no longer get mixed up. New parts *Turnaround* (`Turn`) and *Breakdown* (`Break`). Songs with the old codes keep working ([#1380](https://github.com/setDING/setDING/pull/1380))
- **Copy to song library:** copying songs is now called *Copy to song library*, and the band picker for copying a set groups the bands by organization ([#1381](https://github.com/setDING/setDING/pull/1381))

### Fixed

- A chord over a space (`[Am7b5] Es`) no longer pushes the next word behind the whole chord: the word starts behind the root of the chord, as in ChordPro, in the app and in the song PDF ([#1382](https://github.com/setDING/setDING/pull/1382))
- Live mode no longer lets a song run off the screen when it shows many chord diagrams or a personal note in a narrow column ([#1384](https://github.com/setDING/setDING/pull/1384), [#1386](https://github.com/setDING/setDING/pull/1386))

## [0.25.0-beta.2] - 2026-11-30

Pre-release with the feedback on 0.25.0-beta.1 before the final 0.25.0 (installed with Obtainium with *Include prereleases*; not on Google Play).

### Changed

- **Song PDFs look the same whoever exports them:** every part is printed in one style, without background colours and with a bar only at the chorus, instead of following your own song display (ADR-0074) ([#1376](https://github.com/setDING/setDING/pull/1376))
- **Clearer sequence codes:** only verse (`V`), chorus (`C`) and bridge (`B`) keep a single letter; the other parts are short words – `Intro`, `PreC`, `PostC`, `Inter`, `Tag`, `Outro` – so Intro, Interlude and Instrumental no longer get mixed up. New parts *Turnaround* (`Turn`) and *Breakdown* (`Break`). Songs with the old codes keep working ([#1380](https://github.com/setDING/setDING/pull/1380))
- **Copy to song library:** copying songs is now called *Copy to song library*, and the band picker for copying a set groups the bands by organization ([#1381](https://github.com/setDING/setDING/pull/1381))

### Fixed

- A chord over a space (`[Am7b5] Es`) no longer pushes the next word behind the whole chord: the word starts behind the root of the chord, as in ChordPro, in the app and in the song PDF ([#1382](https://github.com/setDING/setDING/pull/1382))
- Live mode no longer lets a song run off the screen when it shows many chord diagrams or a personal note in a narrow column ([#1384](https://github.com/setDING/setDING/pull/1384), [#1386](https://github.com/setDING/setDING/pull/1386))

## [0.25.0-beta.1] - 2026-11-30

Pre-release to try the PDF exports before the final 0.25.0 (installed with Obtainium with *Include prereleases*; not on Google Play).

### Added

- **Song sheets as PDF** (ADR-0074): *Export …* of one or several songs offers *Song sheet as PDF* – the songs as the band plays them (key, sequence and tempo of the band, chords in your notation), every part printed once with the order in the sequence, as large as fits one page (in two columns if that is larger), with the song's copyright and CCLI number at the bottom and a bookmark per song. *With my adjustments* prints your own key, display and notes ([#1368](https://github.com/setDING/setDING/pull/1368))
- **The set list PDF with the songs:** *Attach the songs* puts the song sheets of the set after the set list in one file, with the key and sequence for the set; the set list names the page of each song ([#1369](https://github.com/setDING/setDING/pull/1369))
- **Paper size and orientation** for every PDF export (A4, A5, US Letter; the set list in landscape with two columns, songs in portrait by default), a setDING footer on every page and a **QR code** on the set list that opens the set in setDING ([#1365](https://github.com/setDING/setDING/pull/1365))
- Visitors of a set or song link who are not signed in learn on the web sign-in page what setDING is ([#1372](https://github.com/setDING/setDING/pull/1372))
- The macOS app updates itself ([#1353](https://github.com/setDING/setDING/pull/1353)), and every app can check for an update by hand under *Storage & info* ([#1355](https://github.com/setDING/setDING/pull/1355))

### Fixed

- ♭ and ♯ in titles, sequences and markers now print in PDF exports ([#1367](https://github.com/setDING/setDING/pull/1367))

## [0.24.0] - 2026-11-29

Everything since 0.23.1, tried in the pre-releases 0.24.0-beta.1 to beta.5.

### Added

- **Project the lyrics** from live mode (ADR-0068): *Project lyrics* in the live controls serves the lyrics without chords to any browser in the same network – a projector laptop, a TV or OBS – with a QR code to open it. The slides follow the set and the page of the song; a projection bar names the projected section, moves to the previous or next slide, blanks the screen and shows a hint when a song has no `{copyright}`. Settings for colours, font, alignment, lines per slide, the copyright, a second language, set markers and a preview of the next slide; a lower-third page for livestreams in OBS; the page turner can move through the slides; the address stays the same on a device, *New address* locks out old links. Native apps only, not the web client ([#1173](https://github.com/setDING/setDING/pull/1173), [#1174](https://github.com/setDING/setDING/pull/1174), [#1175](https://github.com/setDING/setDING/pull/1175), [#1176](https://github.com/setDING/setDING/pull/1176), [#1177](https://github.com/setDING/setDING/pull/1177), [#1182](https://github.com/setDING/setDING/pull/1182), [#1184](https://github.com/setDING/setDING/pull/1184), [#1186](https://github.com/setDING/setDING/pull/1186), [#1190](https://github.com/setDING/setDING/pull/1190))
- **setDING for macOS:** `setding-0.24.0-macos.zip` runs on Macs with Apple silicon and Intel. It is not notarised by Apple, so macOS asks once: *System Settings → Privacy & Security → Open Anyway*; the installation page of the handbook explains it ([#1331](https://github.com/setDING/setDING/pull/1331), [#1334](https://github.com/setDING/setDING/pull/1334))
- **Images in songs:** `{image}` attachments are uploaded and synced like PDFs; the web client loads them on demand ([#1235](https://github.com/setDING/setDING/pull/1235), [#1236](https://github.com/setDING/setDING/pull/1236), [#1237](https://github.com/setDING/setDING/pull/1237))
- **Storage limit per organization** (ADR-0070): an organization may keep up to 25 MB of PDFs and images on the server (`SETDING_ORG_STORAGE_LIMIT_MB` for self-hosters). The app shows the size limit and the storage used, names a full storage and uploads again once there is room, and names the PDFs an import skipped for their size; a single deleted PDF can be purged from the trash at once ([#1230](https://github.com/setDING/setDING/pull/1230), [#1231](https://github.com/setDING/setDING/pull/1231), [#1232](https://github.com/setDING/setDING/pull/1232), [#1233](https://github.com/setDING/setDING/pull/1233), [#1234](https://github.com/setDING/setDING/pull/1234))
- A warning before you use plain `http` for a public server ([#1209](https://github.com/setDING/setDING/pull/1209))
- Installs from Google Play are pointed to Google Play for updates ([#1151](https://github.com/setDING/setDING/pull/1151))
- Pre-releases through Obtainium (*Include prereleases*) and the test server ([#1179](https://github.com/setDING/setDING/pull/1179))
- Security headers for the web client and the landing page ([#1210](https://github.com/setDING/setDING/pull/1210))

### Changed

- Updated libraries ([#1239](https://github.com/setDING/setDING/pull/1239), [#1274](https://github.com/setDING/setDING/pull/1274), [#1299](https://github.com/setDING/setDING/pull/1299), [#1340](https://github.com/setDING/setDING/pull/1340))

### Fixed

- Changes the server refuses are no longer lost or sent again and again: refused song, set and adjustment changes are undone with a message, a refused new song stays in the local library, refused reports, contacts, arrangements, annotations, settings and attachment changes are handled, and a new entry that failed with a server error is kept and sent again ([#1228](https://github.com/setDING/setDING/pull/1228), [#1238](https://github.com/setDING/setDING/pull/1238), [#1262](https://github.com/setDING/setDING/pull/1262), [#1265](https://github.com/setDING/setDING/pull/1265), [#1270](https://github.com/setDING/setDING/pull/1270), [#1271](https://github.com/setDING/setDING/pull/1271), [#1272](https://github.com/setDING/setDING/pull/1272))
- A set keeps its item when the song is deleted on another device; attachments the server no longer shows disappear from the device; song reports are loaded again when your role changes; and further sync differences between devices found by a long test are fixed ([#1207](https://github.com/setDING/setDING/pull/1207), [#1256](https://github.com/setDING/setDING/pull/1256), [#1266](https://github.com/setDING/setDING/pull/1266), [#1275](https://github.com/setDING/setDING/pull/1275))
- Too many attempts at signing in, signing up, joining with an invitation or deleting the account now show "Too many attempts. Wait a minute, then try again." instead of a general server error ([#1325](https://github.com/setDING/setDING/pull/1325))
- When a firewall or proxy in a company or school network blocks the connection (e.g. Zscaler refusing a newly registered domain), signing in says that the answer did not come from a setDING server instead of "Not allowed, or the band no longer exists.", and changes waiting to be synced are kept and sent again later ([#1336](https://github.com/setDING/setDING/pull/1336))
- iOS: the app explains why it asks for the Local Network permission when it syncs with an own server at home ([#1326](https://github.com/setDING/setDING/pull/1326))
- Server: invitations are revoked when their creator loses the right to invite; the invitation key is used at its full length and no tokens appear in the request log; the unused avatar field is gone and the e-mail visibility of users is locked ([#1205](https://github.com/setDING/setDING/pull/1205), [#1208](https://github.com/setDING/setDING/pull/1208), [#1215](https://github.com/setDING/setDING/pull/1215))
- Self-hosting: the trusted proxy header is set with `SETDING_TRUSTED_PROXY_HEADER`, so the rate limits work behind a reverse proxy, and the reverse proxy docs no longer suggest `X-Real-IP` ([#1206](https://github.com/setDING/setDING/pull/1206), [#1325](https://github.com/setDING/setDING/pull/1325))

## [0.24.0-beta.5] - 2026-11-29

Pre-release with the first macOS app before the final 0.24.0 (installed with Obtainium with *Include prereleases*; not on Google Play).

### Added

- setDING for macOS: `setding-0.24.0-beta.5-macos.zip` runs on Macs with Apple silicon and Intel. It is not notarised by Apple, so macOS asks once: *System Settings → Privacy & Security → Open Anyway*; the installation page of the handbook explains it ([#1331](https://github.com/setDING/setDING/pull/1331), [#1334](https://github.com/setDING/setDING/pull/1334))

### Fixed

- When a firewall or proxy in a company or school network blocks the connection (e.g. Zscaler refusing a newly registered domain), signing in now says that the answer did not come from a setDING server instead of "Not allowed, or the band no longer exists.", and changes waiting to be synced are kept and sent again later ([#1336](https://github.com/setDING/setDING/pull/1336))

## [0.24.0-beta.4] - 2026-11-29

Pre-release with the fixes since 0.24.0-beta.3 before the final 0.24.0 (installed with Obtainium with *Include prereleases*; not on Google Play).

### Fixed

- Too many attempts at signing in, signing up, joining with an invitation or deleting the account now show "Too many attempts. Wait a minute, then try again." instead of a general server error; the rate limits of sign-up, invitations and account deletion are tested, and the reverse proxy docs no longer suggest `X-Real-IP` ([#1325](https://github.com/setDING/setDING/pull/1325))
- iOS: the app explains why it asks for the Local Network permission when it syncs with an own server at home ([#1326](https://github.com/setDING/setDING/pull/1326))

## [0.24.0-beta.3] - 2026-11-29

Pre-release to try image attachments, the storage limit per organization and many sync fixes before the final 0.24.0 (installed with Obtainium with *Include prereleases*; not on Google Play). The release build of 0.24.0-beta.2 failed, so 0.24.0-beta.2 was never published: this is the first pre-release with these changes.

### Added

- **Images in songs:** `{image}` attachments are uploaded and synced like PDFs; the web client loads them on demand ([#1235](https://github.com/setDING/setDING/pull/1235), [#1236](https://github.com/setDING/setDING/pull/1236), [#1237](https://github.com/setDING/setDING/pull/1237))
- **Storage limit per organization** (ADR-0070): an organization may keep up to 25 MB of PDFs and images on the server (`SETDING_ORG_STORAGE_LIMIT_MB` for self-hosters). The app shows the size limit and the storage used, names a full storage and uploads again once there is room, and names the PDFs an import skipped for their size ([#1230](https://github.com/setDING/setDING/pull/1230), [#1231](https://github.com/setDING/setDING/pull/1231), [#1232](https://github.com/setDING/setDING/pull/1232), [#1234](https://github.com/setDING/setDING/pull/1234))
- A single deleted PDF can be purged from the trash at once ([#1233](https://github.com/setDING/setDING/pull/1233))
- A warning before you use plain `http` for a public server ([#1209](https://github.com/setDING/setDING/pull/1209))
- Security headers for the web client and the landing page ([#1210](https://github.com/setDING/setDING/pull/1210))

### Changed

- Updated libraries ([#1239](https://github.com/setDING/setDING/pull/1239), [#1274](https://github.com/setDING/setDING/pull/1274), [#1299](https://github.com/setDING/setDING/pull/1299))

### Fixed

- Changes the server refuses are no longer lost or sent again and again: refused song, set and adjustment changes are undone with a message, a refused new song stays in the local library, refused reports, contacts, arrangements, annotations, settings and attachment changes are handled, and a new entry that failed with a server error is kept and sent again ([#1228](https://github.com/setDING/setDING/pull/1228), [#1238](https://github.com/setDING/setDING/pull/1238), [#1262](https://github.com/setDING/setDING/pull/1262), [#1265](https://github.com/setDING/setDING/pull/1265), [#1270](https://github.com/setDING/setDING/pull/1270), [#1271](https://github.com/setDING/setDING/pull/1271), [#1272](https://github.com/setDING/setDING/pull/1272))
- A set keeps its item when the song is deleted on another device; attachments the server no longer shows disappear from the device; song reports are loaded again when your role changes; and further sync differences between devices found by a long test are fixed ([#1207](https://github.com/setDING/setDING/pull/1207), [#1256](https://github.com/setDING/setDING/pull/1256), [#1266](https://github.com/setDING/setDING/pull/1266), [#1275](https://github.com/setDING/setDING/pull/1275))
- Server: invitations are revoked when their creator loses the right to invite; the invitation key is used at its full length and no tokens appear in the request log; the unused avatar field is gone and the e-mail visibility of users is locked ([#1205](https://github.com/setDING/setDING/pull/1205), [#1208](https://github.com/setDING/setDING/pull/1208), [#1215](https://github.com/setDING/setDING/pull/1215))
- Self-hosting: the trusted proxy header is set with `SETDING_TRUSTED_PROXY_HEADER`, so the rate limits work behind a reverse proxy ([#1206](https://github.com/setDING/setDING/pull/1206))

## [0.24.0-beta.1] - 2026-11-27

Pre-release to try the lyrics projection on devices before the final 0.24.0 (installed with Obtainium with *Include prereleases*; not on Google Play).

### Added

- **Project the lyrics** from live mode (ADR-0068): *Project lyrics* in the live controls serves the lyrics without chords to any browser in the same network – a projector laptop, a TV or OBS – with a QR code to open it. The slides follow the set and the page of the song; a projection bar moves to the previous or next slide, blanks the screen and shows a hint when a song has no `{copyright}`. Native apps only, not the web client ([#1173](https://github.com/setDING/setDING/pull/1173), [#1174](https://github.com/setDING/setDING/pull/1174), [#1175](https://github.com/setDING/setDING/pull/1175), [#1176](https://github.com/setDING/setDING/pull/1176))
- Projection settings: colours, font, alignment, lines per slide, copyright on every or on the first and last slide, a second language from the song's language versions, set markers as text, a preview of the next slide, and the section (*Verse 1*, *Chorus*) small above the lyrics ([#1177](https://github.com/setDING/setDING/pull/1177), [#1186](https://github.com/setDING/setDING/pull/1186))
- A lower-third page with a transparent background for livestreams in OBS ([#1175](https://github.com/setDING/setDING/pull/1175))
- *Turning pages moves the slides*: the page turner first moves through the slides of a song, then to the next song ([#1182](https://github.com/setDING/setDING/pull/1182))
- The projection bar names the projected section above the slide position, e.g. *Chorus* over *3/8* ([#1190](https://github.com/setDING/setDING/pull/1190))
- The projection address stays the same on a device; *New address* locks out old links ([#1184](https://github.com/setDING/setDING/pull/1184))
- Installs from Google Play are pointed to Google Play for updates ([#1151](https://github.com/setDING/setDING/pull/1151))
- Pre-releases through Obtainium and the test server ([#1179](https://github.com/setDING/setDING/pull/1179))

## [0.23.1] - 2026-11-27

The release build of 0.23.0 failed, so 0.23.0 was never published: **this is the first release with the changes listed under [0.23.0](https://github.com/setDING/setDING/blob/main/CHANGELOG.md#0230---2026-11-27)** (people without an account in the lineup, share links for sets and songs, QR code scan to join, and more).

### Changed

- Updated libraries ([#1136](https://github.com/setDING/setDING/pull/1136))

### Fixed

- The Linux release builds again with the QR code scanner's native code; nothing changes for Linux users ([#1134](https://github.com/setDING/setDING/pull/1134))

## [0.23.0] - 2026-11-27

### Added

- **People without an account** in a set's lineup (ADR-0064): admins add contacts such as stand-ins to the organization, put them in a set's lineup next to the members, see them in the set view and the set list, and can send them a personal invitation that turns the contact into an account ([#1105](https://github.com/setDING/setDING/pull/1105), [#1108](https://github.com/setDING/setDING/pull/1108), [#1109](https://github.com/setDING/setDING/pull/1109), [#1110](https://github.com/setDING/setDING/pull/1110))
- **Share links** for sets and songs (ADR-0065): *Share link* in the set and song menu; the link opens the set or song in the app, in the right band, or says that it is not available on this device. In the web client every screen has its own address, and the browser's back and forward buttons and a reload work ([#1120](https://github.com/setDING/setDING/pull/1120), [#1121](https://github.com/setDING/setDING/pull/1121), [#1124](https://github.com/setDING/setDING/pull/1124))
- On Android and iOS, join a band by scanning the invitation's QR code ([#1104](https://github.com/setDING/setDING/pull/1104))
- Held beats (`.`) in chord grids show as dots, so the beats of a bar can be counted ([#1092](https://github.com/setDING/setDING/pull/1092))
- Converting a song (magic wand, *Convert all*, import) translates German section labels into English, and a German comment heading becomes the matching section ([#1088](https://github.com/setDING/setDING/pull/1088))
- The website has a privacy policy and a legal notice ([#1119](https://github.com/setDING/setDING/pull/1119))
- For server operators: every server bundle and the server image come with a CycloneDX SBOM; the server keeps request logs for 7 days (`SETDING_LOG_DAYS`) ([#1086](https://github.com/setDING/setDING/pull/1086), [#1119](https://github.com/setDING/setDING/pull/1119))

### Changed

- **Breaking for self-hosters:** the project moved to the GitHub organization [setDING](https://github.com/setDING/setDING); the server image is now `ghcr.io/setding/setding-server` (ADR-0066) ([#1128](https://github.com/setDING/setDING/pull/1128))
- Updated libraries ([#1083](https://github.com/setDING/setDING/pull/1083))

### Fixed

- Intro, Interlude, Solo, Outro and Pre-Chorus sections get their own style instead of the verse style ([#1094](https://github.com/setDING/setDING/pull/1094))
- Sets can be exported in the web client ([#1087](https://github.com/setDING/setDING/pull/1087))
- The automatic backup works into folders that reject temporary file names, such as a Nextcloud folder on Android ([#1107](https://github.com/setDING/setDING/pull/1107))
- The SongSelect `{footer}` directive is now `{x_ccli_footer}`, the song info menu no longer offers the CCLI number, and the editor suggests only the *colour* spelling of colour directives ([#1083](https://github.com/setDING/setDING/pull/1083), [#1089](https://github.com/setDING/setDING/pull/1089), [#1091](https://github.com/setDING/setDING/pull/1091))

## [0.22.1] - 2026-11-26

### Changed

- Updated libraries ([#1075](https://github.com/setDING/setDING/pull/1075))

### Fixed

- The server image `ghcr.io/tafli/setding-server` is published, and the release carries only the server bundles of its own version; 0.22.0 had no image and two misplaced bundles ([#1076](https://github.com/setDING/setDING/pull/1076))

## [0.22.0] - 2026-11-26

### Added

- Run the setDING server yourself (ADR-0063): every release now comes with a **server bundle** for Linux (amd64 and arm64) that runs as it is or as a systemd service, and a **Docker image** `ghcr.io/tafli/setding-server`; both contain the web app and are tested before they are published, including the update from the previous release ([#1060](https://github.com/setDING/setDING/pull/1060), [#1061](https://github.com/setDING/setDING/pull/1061), [#1063](https://github.com/setDING/setDING/pull/1063))
- A new website chapter *Self-hosting* explains the installation with Docker or without, the reverse proxy in front, the settings, backups and updates ([#1069](https://github.com/setDING/setDING/pull/1069))
- For server operators: `pocketbase healthcheck`, automatic backups set with `SETDING_BACKUP_CRON` and `SETDING_BACKUP_KEEP` ([#1057](https://github.com/setDING/setDING/pull/1057))

### Changed

- **For server operators:** the server no longer starts without `SETDING_INVITE_KEY`, and says so in its log ([#1057](https://github.com/setDING/setDING/pull/1057))
- Updated libraries ([#1059](https://github.com/setDING/setDING/pull/1059), [#1067](https://github.com/setDING/setDING/pull/1067))

## [0.21.0] - 2026-11-23

### Added

- First and last name for every account, plus an optional nickname (ADR-0062): sign-up and *Change name* ask for them, accounts without a full name are asked once after sign-in, and the setting *Show names as* chooses how other people's names appear in member lists, lineups and recent changes; existing names are split automatically ([#1043](https://github.com/setDING/setDING/pull/1043))
- The editor can translate German section labels such as *Strophe* or *Refrain* into English, for the selected lines or the whole song ([#1038](https://github.com/setDING/setDING/pull/1038))
- In the song display settings, tapping a section in the preview selects its type, and the preview uses the whole page ([#1041](https://github.com/setDING/setDING/pull/1041))
- The CCLI number in the sources panel links to the song on SongSelect ([#1037](https://github.com/setDING/setDING/pull/1037))
- An attachment can be saved as a file ([#1029](https://github.com/setDING/setDING/pull/1029))
- Importing a single song opens it right after the import ([#1030](https://github.com/setDING/setDING/pull/1030))

### Changed

- Sequence chips start dragging after 250 ms instead of 500 ms ([#1028](https://github.com/setDING/setDING/pull/1028))
- Destructive menu actions such as *Delete* come last in every menu, after a divider ([#1032](https://github.com/setDING/setDING/pull/1032))

### Fixed

- Swiss German lyrics are detected as Swiss German instead of German ([#1034](https://github.com/setDING/setDING/pull/1034))

## [0.20.0] - 2026-11-23

### Added

- Lineup per set and substitutes (ADR-0061): choose who plays a set in the set editor, notify the lineup by share menu, copy or mail, and see the lineup on the printable set list; substitutes see only the sets they are planned for, read-only, and the overview shows upcoming substitute gigs and the sets you are planned for ([#1016](https://github.com/setDING/setDING/pull/1016), [#1019](https://github.com/setDING/setDING/pull/1019), [#1020](https://github.com/setDING/setDING/pull/1020), [#1021](https://github.com/setDING/setDING/pull/1021), [#1022](https://github.com/setDING/setDING/pull/1022)); a new website page explains it ([#1023](https://github.com/setDING/setDING/pull/1023))
- Song review and mistake reports (ADR-0060): imported songs are marked *To review* and can be approved one by one or all at once; everyone can report a mistake in a song, also on stage from the live control bar, with a category, a comment and a screenshot with markings; whoever may edit the song resolves the report with an answer, which the reporter is told after the next sync ([#994](https://github.com/setDING/setDING/pull/994), [#999](https://github.com/setDING/setDING/pull/999), [#1000](https://github.com/setDING/setDING/pull/1000), [#1005](https://github.com/setDING/setDING/pull/1005), [#1014](https://github.com/setDING/setDING/pull/1014)); a new website page explains it ([#1017](https://github.com/setDING/setDING/pull/1017))
- The app in Italian, French, Spanish and Portuguese ([#996](https://github.com/setDING/setDING/pull/996))
- In-app help links to the matching page of the documentation ([#998](https://github.com/setDING/setDING/pull/998))
- Roman numerals can be spelled like a chord symbol (`IIm7`) instead of by case (`ii7`), as a setting ([#980](https://github.com/setDING/setDING/pull/980), [#982](https://github.com/setDING/setDING/pull/982)); the website explains both spellings ([#984](https://github.com/setDING/setDING/pull/984))
- Drummer mode on phones and narrow tablets: switch the drum panel between the set and the song map of the current song, with the beat in one third of the screen ([#958](https://github.com/setDING/setDING/pull/958), [#964](https://github.com/setDING/setDING/pull/964), [#967](https://github.com/setDING/setDING/pull/967), [#970](https://github.com/setDING/setDING/pull/970), [#977](https://github.com/setDING/setDING/pull/977))
- In live mode, the Space key starts and stops the beat ([#973](https://github.com/setDING/setDING/pull/973)), and holding and dragging on the set progress bar jumps to a song ([#981](https://github.com/setDING/setDING/pull/981))
- *Show a written-out chorus only once*: a display setting that leaves out a chorus repeated word for word, e.g. in songs from SongSelect ([#962](https://github.com/setDING/setDING/pull/962))
- The editor offers to convert comment headings such as `{comment: Chorus}` into ChordPro sections ([#966](https://github.com/setDING/setDING/pull/966))
- Linux: the AppImage can add itself to the application menu, and `setding://` invitation links open the Linux app ([#1013](https://github.com/setDING/setDING/pull/1013), [#1018](https://github.com/setDING/setDING/pull/1018))

### Changed

- Choruses whose words change are stacked like verses ([#960](https://github.com/setDING/setDING/pull/960))
- Choosing the instrument *Vocals* turns on *Lyrics only*; switching to another instrument brings the chords back ([#1002](https://github.com/setDING/setDING/pull/1002))

## [0.19.0] - 2026-11-22

### Added

- Chord views (ADR-0055): chords can be shown as chord names, Nashville numbers or Roman numerals, as a setting and as a personal adjustment per song, and switched in the live control bar ([#910](https://github.com/setDING/setDING/pull/910), [#912](https://github.com/setDING/setDING/pull/912), [#914](https://github.com/setDING/setDING/pull/914)); a new website page explains the views ([#918](https://github.com/setDING/setDING/pull/918), [#922](https://github.com/setDING/setDING/pull/922))
- Key suggestions (ADR-0056): setDING suggests a key from the chords for songs without `{key}`, also in the import report, and reports an empty or invalid `{key}` as a ChordPro problem ([#924](https://github.com/setDING/setDING/pull/924), [#929](https://github.com/setDING/setDING/pull/929), [#936](https://github.com/setDING/setDING/pull/936))
- Page turner (ADR-0057): pair it in the settings and see whether it is connected; the app asks whether you use one and offers to pair a detected one ([#921](https://github.com/setDING/setDING/pull/921), [#945](https://github.com/setDING/setDING/pull/945))
- Automatic backup of the local library (ADR-0054) into a chosen folder, which the settings show with its full path, and restoring a backup by replacing the local library ([#852](https://github.com/setDING/setDING/pull/852), [#894](https://github.com/setDING/setDING/pull/894), [#858](https://github.com/setDING/setDING/pull/858))
- Overview: a readiness tile with setup hints that jump to the settings, the newest songs, more sets and songs not played for a while ([#917](https://github.com/setDING/setDING/pull/917), [#873](https://github.com/setDING/setDING/pull/873))
- Language versions: choose several at once in a two-pane dialog that names the song and lists only songs not yet chosen; flags in the language dialog and *No language* in the language filter ([#855](https://github.com/setDING/setDING/pull/855), [#859](https://github.com/setDING/setDING/pull/859), [#863](https://github.com/setDING/setDING/pull/863), [#848](https://github.com/setDING/setDING/pull/848), [#836](https://github.com/setDING/setDING/pull/836))
- Trash: delete permanently, a more readable list, and in the sets only shown as a small link when there are deleted sets ([#871](https://github.com/setDING/setDING/pull/871), [#905](https://github.com/setDING/setDING/pull/905))
- Export: one export entry with a format choice for songs and sets; archives are named `*.setDING.zip` ([#872](https://github.com/setDING/setDING/pull/872), [#875](https://github.com/setDING/setDING/pull/875))
- Chord diagrams for 4- or 5-string bass ([#944](https://github.com/setDING/setDING/pull/944))
- A setting to hide the local library ([#869](https://github.com/setDING/setDING/pull/869)); the voice or role setting is optional and can be cleared ([#941](https://github.com/setDING/setDING/pull/941))
- The band switcher groups bands by organization, and the band and song library selection stay in sync ([#867](https://github.com/setDING/setDING/pull/867), [#862](https://github.com/setDING/setDING/pull/862))

### Changed

- The song picker of a set looks and works like the song list ([#885](https://github.com/setDING/setDING/pull/885), [#887](https://github.com/setDING/setDING/pull/887))
- Menus: an icon in front of every action, destructive actions in the error colour, app bar actions in the overflow menu on narrow screens, and *Repertoire* in the set list's overflow menu ([#837](https://github.com/setDING/setDING/pull/837), [#844](https://github.com/setDING/setDING/pull/844), [#850](https://github.com/setDING/setDING/pull/850), [#854](https://github.com/setDING/setDING/pull/854))
- Settings are pinned to the bottom of the navigation rail; storage and backup settings are tidied up; danger zones are a red-tinted tile set apart with a divider ([#943](https://github.com/setDING/setDING/pull/943), [#897](https://github.com/setDING/setDING/pull/897), [#830](https://github.com/setDING/setDING/pull/830), [#892](https://github.com/setDING/setDING/pull/892))
- Personal adjustments use a single-person icon; checkboxes stand in front of their label everywhere ([#849](https://github.com/setDING/setDING/pull/849), [#880](https://github.com/setDING/setDING/pull/880), [#881](https://github.com/setDING/setDING/pull/881))

### Fixed

- Flat and sharp signs in chords are drawn correctly ([#916](https://github.com/setDING/setDING/pull/916))
- New attachment downloads stop as soon as the connection breaks ([#942](https://github.com/setDING/setDING/pull/942))
- Replacing the local library keeps the creation date of songs; copying songs to another library keeps their language version links ([#877](https://github.com/setDING/setDING/pull/877), [#879](https://github.com/setDING/setDING/pull/879))
- Invitations say which role a band invite gives, and that an organization invite joins as member without a band yet ([#904](https://github.com/setDING/setDING/pull/904), [#895](https://github.com/setDING/setDING/pull/895))
- An unknown registration mode is no longer treated as an open server ([#831](https://github.com/setDING/setDING/pull/831))
- *No language* is offered only when songs without a language exist ([#846](https://github.com/setDING/setDING/pull/846))
- The sets page keeps a single ⋮ menu ([#883](https://github.com/setDING/setDING/pull/883)); the overview keeps the version line at the bottom and shows the page turner line without a pairing on Android and Windows ([#898](https://github.com/setDING/setDING/pull/898), [#931](https://github.com/setDING/setDING/pull/931))

## [0.18.0] - 2026-11-22

### Added

- Language versions of a song (ADR-0053): setDING detects the language of a song, lets you set it and filter the song list by it ([#811](https://github.com/setDING/setDING/pull/811), [#812](https://github.com/setDING/setDING/pull/812)); songs in different languages can be linked as versions of one song and are shown in the song view ([#815](https://github.com/setDING/setDING/pull/815)); a set item can switch to another language version ([#820](https://github.com/setDING/setDING/pull/820)), personal adjustments can be copied from another version ([#821](https://github.com/setDING/setDING/pull/821)), and song and backup archives keep the links ([#822](https://github.com/setDING/setDING/pull/822))
- Account: change your display name and password, and delete your own account (ADR-0052) ([#786](https://github.com/setDING/setDING/pull/786), [#790](https://github.com/setDING/setDING/pull/790), [#791](https://github.com/setDING/setDING/pull/791))
- Set markers with an icon and text (ADR-0047): a dialog with an icon picker adds them, and every marker is a divider in the set list ([#735](https://github.com/setDING/setDING/pull/735), [#737](https://github.com/setDING/setDING/pull/737), [#740](https://github.com/setDING/setDING/pull/740))
- Set archive (ADR-0043): an exported set can be imported again as a set, with a clearer import dialog and names for copies; exported PDFs open in the default app ([#712](https://github.com/setDING/setDING/pull/712), [#720](https://github.com/setDING/setDING/pull/720), [#728](https://github.com/setDING/setDING/pull/728))
- Songs can be exported and imported with their attachments ([#793](https://github.com/setDING/setDING/pull/793))
- The SongSelect import removes the CCLI footer and keeps song number and copyright as directives ([#788](https://github.com/setDING/setDING/pull/788)); songs with places the editor offers to convert get a magic wand icon in the song list and the overview and can be converted from it ([#799](https://github.com/setDING/setDING/pull/799), [#801](https://github.com/setDING/setDING/pull/801))
- Song list: the overview's to-do filters as filter chips, a *Played* chip and tag filters in menus, and deleting several selected songs ([#801](https://github.com/setDING/setDING/pull/801), [#818](https://github.com/setDING/setDING/pull/818), [#741](https://github.com/setDING/setDING/pull/741))
- Song editor typing aids: brackets, quotes and section blocks close themselves, section start and end are renamed together, snippets wrap the selected lines, chorus labels are suggested after `{chorus:`; a switch in the settings turns the aids off ([#751](https://github.com/setDING/setDING/pull/751), [#760](https://github.com/setDING/setDING/pull/760), [#761](https://github.com/setDING/setDING/pull/761), [#762](https://github.com/setDING/setDING/pull/762), [#765](https://github.com/setDING/setDING/pull/765), [#764](https://github.com/setDING/setDING/pull/764))
- LilyPond blocks are drawn as notation (a lead-sheet subset) instead of only their source ([#736](https://github.com/setDING/setDING/pull/736))
- The drummer sets the grouping of an odd meter and the subdivisions of the click per song ([#702](https://github.com/setDING/setDING/pull/702))
- A hint says who changed the open song or set when a sync brings changes ([#705](https://github.com/setDING/setDING/pull/705))
- Keyboard shortcuts: Esc goes back on every screen and closes the song selection and editor; E, L, +/-, the arrow keys and search, with a help overview ([#727](https://github.com/setDING/setDING/pull/727), [#734](https://github.com/setDING/setDING/pull/734), [#742](https://github.com/setDING/setDING/pull/742), [#752](https://github.com/setDING/setDING/pull/752))

### Changed

- The offline status of a set shows only problems and warns when the last sync is too old, instead of a green mark on every set ([#769](https://github.com/setDING/setDING/pull/769))
- *Edit set* is a pencil button in the set's app bar; the set list as text was removed ([#715](https://github.com/setDING/setDING/pull/715)); a tap on the set card of the overview opens the set ([#694](https://github.com/setDING/setDING/pull/694))
- Settings in sections with dividers and an icon on every option, in two columns on wide screens; the song display is customised from a row of its own ([#768](https://github.com/setDING/setDING/pull/768), [#781](https://github.com/setDING/setDING/pull/781), [#789](https://github.com/setDING/setDING/pull/789))
- A more consistent UI across screens: shared page widths, dialogs, messages and export flows (ADR-0051); the song editor's save button is easier to see ([#746](https://github.com/setDING/setDING/pull/746), [#750](https://github.com/setDING/setDING/pull/750), [#771](https://github.com/setDING/setDING/pull/771), [#775](https://github.com/setDING/setDING/pull/775), [#753](https://github.com/setDING/setDING/pull/753))

### Fixed

- Chord suffixes of the ChordPro reference list are recognised ([#814](https://github.com/setDING/setDING/pull/814))
- Directives of CCLI SongSelect files are made standard-conforming on import ([#782](https://github.com/setDING/setDING/pull/782))
- *What's new* shows only the current version ([#776](https://github.com/setDING/setDING/pull/776))
- A set marker shows its own text without the icon's name ([#767](https://github.com/setDING/setDING/pull/767))
- Leaving live mode while a song's personal adjustments were loading could raise an error ([#826](https://github.com/setDING/setDING/pull/826))
- *Recent changes* hides songs and sets deleted afterwards ([#706](https://github.com/setDING/setDING/pull/706))
- The Motif XF menu path in the MIDI help is Utility → Control → MIDI ([#697](https://github.com/setDING/setDING/pull/697))

### Security

- The server refuses deleting a user account directly through the API; accounts are deleted only through the account deletion flow ([#783](https://github.com/setDING/setDING/pull/783))

## [0.17.0] - 2026-11-20

### Added

- Overview tab as the new start screen: the next set with *Start live*, songs that need attention (ChordPro problems, sync conflicts, sheet music only), the version, update hint and *What's new* ([#670](https://github.com/setDING/setDING/pull/670)); *Recent changes* lists new and changed songs and sets of other members ([#673](https://github.com/setDING/setDING/pull/673), [#675](https://github.com/setDING/setDING/pull/675), [#668](https://github.com/setDING/setDING/pull/668))
- Song play history (ADR-0046): a song in a past set counts as played, with key, tempo and sequence of that day. The *Played* panel in the song view shows the plays of the band and of the organization's other bands, the set's key picker hints at the last and most played key, and the song picker shows the last play ([#671](https://github.com/setDING/setDING/pull/671), [#682](https://github.com/setDING/setDING/pull/682))
- Band repertoire behind the Sets tab: most played songs, songs not played for a while (threshold per band) and never played songs; the song list sorts by *Last played* and filters by *Never played* / *Not played for a while*; organization admins and librarians see which songs of the library no band played ([#678](https://github.com/setDING/setDING/pull/678), [#682](https://github.com/setDING/setDING/pull/682))
- Trash: deleted songs and sets can be restored for 30 days ([#631](https://github.com/setDING/setDING/pull/631)); organization admins can delete a band and close an organization, both restorable from the trash (ADR-0044) ([#642](https://github.com/setDING/setDING/pull/642), [#646](https://github.com/setDING/setDING/pull/646))
- Backups (ADR-0043): back up a library as a ZIP archive from the song list and import it again ([#636](https://github.com/setDING/setDING/pull/636)); *Back up everything* in the settings saves every library you may back up, your personal adjustments and settings, with a reminder when the local library was not backed up for 30 days ([#641](https://github.com/setDING/setDING/pull/641))
- Keyboard programs per device profile (ADR-0042): a song keeps one program per keyboard, so a keyboard player can switch keyboards without adapting the songs; new profile *Yamaha Motif XF*, all Nord program kinds in the program dialog ([#589](https://github.com/setDING/setDING/pull/589), [#595](https://github.com/setDING/setDING/pull/595), [#596](https://github.com/setDING/setDING/pull/596), [#598](https://github.com/setDING/setDING/pull/598), [#604](https://github.com/setDING/setDING/pull/604))
- Live mode shows the song's keyboard program, lets you edit it and take it over from the keyboard ([#606](https://github.com/setDING/setDING/pull/606), [#610](https://github.com/setDING/setDING/pull/610), [#611](https://github.com/setDING/setDING/pull/611), [#612](https://github.com/setDING/setDING/pull/612)); guided send and receive tests per keyboard in the MIDI test ([#614](https://github.com/setDING/setDING/pull/614), [#616](https://github.com/setDING/setDING/pull/616))
- The editor offers to convert section labels to the form the ChordPro specification recommends (`{start_of_verse: label="Verse 1"}`), which setDING now writes; the import report offers the same ([#676](https://github.com/setDING/setDING/pull/676))
- Tap a stroke to select it with the lasso tool in the annotation editor ([#588](https://github.com/setDING/setDING/pull/588))
- Invitation links show when they were created ([#638](https://github.com/setDING/setDING/pull/638))

### Changed

- *Edit ChordPro* is a pencil button in the song screen's app bar, with the number of ChordPro problems as a badge ([#603](https://github.com/setDING/setDING/pull/603))
- Beta builds show `beta` and the commit instead of the build number in their version ([#654](https://github.com/setDING/setDING/pull/654), [#658](https://github.com/setDING/setDING/pull/658))

### Fixed

- The first press of a page turner in live mode turns the page ([#669](https://github.com/setDING/setDING/pull/669))
- Switching the page turner on or off no longer restarts the app on Android ([#685](https://github.com/setDING/setDING/pull/685))

### Security

- Every permission is enforced and tested on the server; bands and organizations can no longer be deleted directly through the API, and client filters cannot reveal other organizations' data ([#624](https://github.com/setDING/setDING/pull/624), [#630](https://github.com/setDING/setDING/pull/630), [#633](https://github.com/setDING/setDING/pull/633))
- Invitation links are built from the configured app URL, never from the request's Host header ([#621](https://github.com/setDING/setDING/pull/621))

## [0.16.0] - 2026-11-19

### Added

- Keyboard program changes over MIDI (ADR-0039): musicians whose instrument is keyboard connect a keyboard in the new *Keyboard (MIDI)* settings (Nord Stage 3 or generic profile), store a personal keyboard program per song with a test button, and live mode sends it when a song becomes current, with "Send program again" and a connection indicator ([#566](https://github.com/setDING/setDING/pull/566), [#567](https://github.com/setDING/setDING/pull/567), [#569](https://github.com/setDING/setDING/pull/569), [#571](https://github.com/setDING/setDING/pull/571), [#580](https://github.com/setDING/setDING/pull/580))
- Text tool in the annotation editor: type notes onto ChordPro and PDF pages and move, resize, recolour and erase them like stamps ([#577](https://github.com/setDING/setDING/pull/577))
- Invitation links in the organization settings show their band and can be shown again (link and QR code); revoked and expired links are no longer listed ([#581](https://github.com/setDING/setDING/pull/581))
- News page on the website with the notes of every version, and the current version in its header ([#572](https://github.com/setDING/setDING/pull/572), [#574](https://github.com/setDING/setDING/pull/574))

### Changed

- The on-screen keyboard no longer shrinks the page in live mode ([#577](https://github.com/setDING/setDING/pull/577))
- Server operators: `make server-release` adds a random `SETDING_INVITE_KEY` to `pocketbase.env`; links created before this release cannot be shown again, but keep working ([#581](https://github.com/setDING/setDING/pull/581))

## [0.15.0] - 2026-11-19

### Added

- In live mode, parts outside the sequence are shown dimmed at their place in the song; a personal setting hides them as before ([#551](https://github.com/setDING/setDING/pull/551))
- The live mode of a single song applies the sequence of the current band, otherwise the song's own `{x_sequence}` ([#553](https://github.com/setDING/setDING/pull/553)); members of several bands choose the band in the song's arrangement panel ([#557](https://github.com/setDING/setDING/pull/557))
- "What's new" notes are shown once after an app update (ADR-0041) ([#546](https://github.com/setDING/setDING/pull/546))
- Developer mode in the general settings with a category for test features, starting with a MIDI test screen as prototype of program changes (ADR-0039) ([#513](https://github.com/setDING/setDING/pull/513), [#560](https://github.com/setDING/setDING/pull/560))

### Changed

- Settings order: General first among the personal categories, account and organization categories at the bottom ([#549](https://github.com/setDING/setDING/pull/549), [#555](https://github.com/setDING/setDING/pull/555))

### Fixed

- The click no longer runs ahead when the audio engine stands still ([#547](https://github.com/setDING/setDING/pull/547))

## [0.14.0] - 2026-11-19

### Added

- Linux AppImage that updates itself (ADR-0038) ([#504](https://github.com/setDING/setDING/pull/504))
- Open song attachments without starting the live view ([#508](https://github.com/setDING/setDING/pull/508))
- CycloneDX SBOM for every release asset (ADR-0037) ([#509](https://github.com/setDING/setDING/pull/509))
- Personal option to show the chords in the first verse only ([#519](https://github.com/setDING/setDING/pull/519))
- Black/white colour in the song display palette ([#528](https://github.com/setDING/setDING/pull/528))
- Sort chord suggestions in the editor and show them after "Insert chord" ([#529](https://github.com/setDING/setDING/pull/529))
- Stack verses with the same chords line by line ([#531](https://github.com/setDING/setDING/pull/531))
- Monospace font option in the song display settings ([#530](https://github.com/setDING/setDING/pull/530))
- Hyphen between syllables split by a chord in stacked verses ([#534](https://github.com/setDING/setDING/pull/534))
- Black/white song display preset ([#537](https://github.com/setDING/setDING/pull/537)), with bold, larger headings ([#539](https://github.com/setDING/setDING/pull/539))

### Changed

- Upgrade dbus, jni and jni_flutter ([#515](https://github.com/setDING/setDING/pull/515)) and pdfrx to 3.0.3 ([#525](https://github.com/setDING/setDING/pull/525))

### Fixed

- The Android app starts again: jni pinned to 1.1.2 ([#517](https://github.com/setDING/setDING/pull/517))
- Song section names stay in English in every language ([#535](https://github.com/setDING/setDING/pull/535))

## [0.13.0] - 2026-11-18

### Added

- Unobtrusive update check on start (ADR-0036) ([#499](https://github.com/setDING/setDING/pull/499))
- Windows installer with in-app updates (ADR-0035) ([#495](https://github.com/setDING/setDING/pull/495))

## [0.12.0] - 2026-11-18

### Added

- Song sources via `{x_link}` ([#470](https://github.com/setDING/setDING/pull/470)), editable and removable in the sources panel ([#486](https://github.com/setDING/setDING/pull/486))
- Song display styles per section type (ADR-0033): the section role is derived from
  the section name ([#473](https://github.com/setDING/setDING/pull/473)), songs are rendered in the styles ([#475](https://github.com/setDING/setDING/pull/475)), and the settings
  have a song display section with presets, an editor and a preview next to the
  controls ([#474](https://github.com/setDING/setDING/pull/474), [#476](https://github.com/setDING/setDING/pull/476), [#479](https://github.com/setDING/setDING/pull/479)), described in the user guide ([#477](https://github.com/setDING/setDING/pull/477))
- Own settings category for organizations and bands ([#482](https://github.com/setDING/setDING/pull/482))
- Convert CCLI bar lines to chord grids in the editor ([#483](https://github.com/setDING/setDING/pull/483))
- Eye button to show the password on sign-in ([#491](https://github.com/setDING/setDING/pull/491))

### Fixed

- Chord grids are laid out like a table, wide ones scaled to fit ([#487](https://github.com/setDING/setDING/pull/487))
- The server hint in the settings no longer says "only change for testing" ([#492](https://github.com/setDING/setDING/pull/492))
- Sync on Windows trusts the bundled ISRG root certificates ([#493](https://github.com/setDING/setDING/pull/493))

## [0.11.0] - 2026-11-18

### Added

- Section backgrounds for comment headings in the editor ([#466](https://github.com/setDING/setDING/pull/466))
- ChordPro syntax page and drummer mode on the website ([#460](https://github.com/setDING/setDING/pull/460))

### Fixed

- Both erasers show an eraser icon in drawing mode ([#462](https://github.com/setDING/setDING/pull/462))
- Section headings after leading comments are recognised ([#465](https://github.com/setDING/setDING/pull/465))

## [0.10.2] - 2026-11-18

### Fixed

- Restore the readable live play button on narrow screens ([#456](https://github.com/setDING/setDING/pull/456))

## [0.10.1] - 2026-11-18

### Fixed

- Readable live play button on narrow screens ([#451](https://github.com/setDING/setDING/pull/451))

## [0.10.0] - 2026-11-18

### Added

- Personal freehand annotations (ADR-0032) ([#431](https://github.com/setDING/setDING/pull/431)), with larger drawing toolbar
  buttons in live mode ([#448](https://github.com/setDING/setDING/pull/448))
- Beat and set list instead of the song map on phones ([#425](https://github.com/setDING/setDING/pull/425))
- Setting to stop or keep the click in the background ([#426](https://github.com/setDING/setDING/pull/426))
- More screenshots in the user documentation ([#416](https://github.com/setDING/setDING/pull/416), [#418](https://github.com/setDING/setDING/pull/418))

### Changed

- The Android APK is built for arm64 devices only ([#414](https://github.com/setDING/setDING/pull/414))
- The live play button stands out ([#446](https://github.com/setDING/setDING/pull/446))
- New slogan and informal address ("du") on the German website ([#409](https://github.com/setDING/setDING/pull/409))
- Upgrade pdfrx to 3.0.2 and pdfrx_engine to 0.9.5 ([#415](https://github.com/setDING/setDING/pull/415), [#430](https://github.com/setDING/setDING/pull/430), [#436](https://github.com/setDING/setDING/pull/436), [#440](https://github.com/setDING/setDING/pull/440))

### Fixed

- The drummer click plays in the web client ([#413](https://github.com/setDING/setDING/pull/413))
- The beat starts when the audio output does not answer ([#423](https://github.com/setDING/setDING/pull/423))

## [0.9.0] - 2026-11-17

### Added

- Website and user documentation at <https://setding.app> ([#390](https://github.com/setDING/setDING/pull/390)): sets ([#398](https://github.com/setDING/setDING/pull/398)),
  live mode ([#401](https://github.com/setDING/setDING/pull/401)), songs ([#402](https://github.com/setDING/setDING/pull/402)), bands and roles ([#403](https://github.com/setDING/setDING/pull/403)) and settings ([#404](https://github.com/setDING/setDING/pull/404)), and a
  landing page without sidebar ([#405](https://github.com/setDING/setDING/pull/405))

### Changed

- The server runs PocketBase 0.42.3 from its new host ([#391](https://github.com/setDING/setDING/pull/391))

### Fixed

- A failing website step no longer interrupts the server upgrade ([#399](https://github.com/setDING/setDING/pull/399))

## [0.8.0] - 2026-11-17

### Added

- Drummer mode: drums instrument preset and drummer settings ([#344](https://github.com/setDING/setDING/pull/344)), a click engine
  with the audio as the clock ([#347](https://github.com/setDING/setDING/pull/347)), beat display, count-in and tempo on stage
  ([#349](https://github.com/setDING/setDING/pull/349)), start and stop of the beat with the pedal or Enter ([#350](https://github.com/setDING/setDING/pull/350)), and a song map
  layout ([#351](https://github.com/setDING/setDING/pull/351)), also wide with a large beat and the set ([#360](https://github.com/setDING/setDING/pull/360))
- Editor: more section types in the Sections menu ([#359](https://github.com/setDING/setDING/pull/359)); move lines and chords,
  line tools and undo/redo buttons ([#366](https://github.com/setDING/setDING/pull/366)); search with highlighted matches ([#369](https://github.com/setDING/setDING/pull/369)),
  replace ([#376](https://github.com/setDING/setDING/pull/376)) and case-sensitive search and replace ([#380](https://github.com/setDING/setDING/pull/380)); convert
  chords-over-lyrics text to ChordPro ([#370](https://github.com/setDING/setDING/pull/370)); section backgrounds in the ChordPro
  source ([#373](https://github.com/setDING/setDING/pull/373)); a tap in the preview puts the cursor at the tapped character
  ([#374](https://github.com/setDING/setDING/pull/374), [#382](https://github.com/setDING/setDING/pull/382)); drag and drop selected text with the mouse ([#378](https://github.com/setDING/setDING/pull/378)); tap a line
  number to select the line ([#385](https://github.com/setDING/setDING/pull/385))
- Organization admins create bands on the organization screen ([#367](https://github.com/setDING/setDING/pull/367))
- Pull to refresh on the sets and songs lists starts a sync ([#386](https://github.com/setDING/setDING/pull/386))
- The server is deployed after a green release build; builds carry CI build
  numbers ([#346](https://github.com/setDING/setDING/pull/346))

### Fixed

- The server is deployed from a checkout of the release tag outside the
  repository ([#352](https://github.com/setDING/setDING/pull/352))
- People are reloaded when opening an organization or band ([#356](https://github.com/setDING/setDING/pull/356))
- Tap zones cover the whole screen in the wide song map ([#365](https://github.com/setDING/setDING/pull/365))

## [0.7.0] - 2026-11-17

### Added

- Personal settings are synced with the account (ADR-0027) ([#340](https://github.com/setDING/setDING/pull/340))
- Outdated clients are asked to update (minimum client version, ADR-0029) ([#341](https://github.com/setDING/setDING/pull/341))
- Meter model and the `{x_time_grouping}` directive ([#342](https://github.com/setDING/setDING/pull/342))

## [0.6.0] - 2026-11-17

### Changed

- **Breaking:** the app is renamed from RealChord to setDING ([#321](https://github.com/setDING/setDING/pull/321))
- setDING logo and night-blue brand colour ([#323](https://github.com/setDING/setDING/pull/323))

### Fixed

- The server installation restarts sshd through the socket-safe systemctl call ([#322](https://github.com/setDING/setDING/pull/322))

## [0.5.0] - 2026-11-17

### Added

- Registration mode and email verification set by the server operator (ADR-0024) ([#214](https://github.com/setDING/setDING/pull/214))
- Finer-grained roles for organizations and bands (ADR-0023) ([#217](https://github.com/setDING/setDING/pull/217))
- Band arrangements between song and set item (ADR-0025) ([#224](https://github.com/setDING/setDING/pull/224))
- Reorder sequence parts by drag and drop ([#223](https://github.com/setDING/setDING/pull/223)) and edit the song sequence in the
  song details form ([#242](https://github.com/setDING/setDING/pull/242))
- Choose the live view per song in the set list ([#220](https://github.com/setDING/setDING/pull/220))
- Song list: sequence and key badge ([#244](https://github.com/setDING/setDING/pull/244)), tempo and band arrangement hint ([#246](https://github.com/setDING/setDING/pull/246)),
  sorting by title, artist, key or last edit ([#248](https://github.com/setDING/setDING/pull/248), [#260](https://github.com/setDING/setDING/pull/260)), filter by key ([#250](https://github.com/setDING/setDING/pull/250)), two
  columns on wide screens ([#252](https://github.com/setDING/setDING/pull/252)), status icons for conflicts, PDF-only songs and
  upcoming gigs ([#254](https://github.com/setDING/setDING/pull/254)), and highlighted search hits that show where the lyrics
  matched ([#256](https://github.com/setDING/setDING/pull/256))
- Sets: grouped into upcoming, without date and past ([#274](https://github.com/setDING/setDING/pull/274)), past sets collapsed by
  default ([#283](https://github.com/setDING/setDING/pull/283)), and the selected set next to the list on wide screens ([#278](https://github.com/setDING/setDING/pull/278))
- Live mode: only the parts of the sequence in a set ([#259](https://github.com/setDING/setDING/pull/259)), the next song prepared
  before the page turn ([#276](https://github.com/setDING/setDING/pull/276)), larger key, tempo and time signature in the header
  ([#279](https://github.com/setDING/setDING/pull/279)), stage appearance (dark/black) independent of the app theme ([#281](https://github.com/setDING/setDING/pull/281)), page
  turns with Bluetooth page turners and the keyboard ([#284](https://github.com/setDING/setDING/pull/284)) including Arrow Down and
  Arrow Up ([#292](https://github.com/setDING/setDING/pull/292)), a hint that more pages of the song follow ([#306](https://github.com/setDING/setDING/pull/306)), and a progress
  bar of the set ([#313](https://github.com/setDING/setDING/pull/313))
- Undo deletions from a snackbar ([#280](https://github.com/setDING/setDING/pull/280))
- Choose the accent colour ([#301](https://github.com/setDING/setDING/pull/301))
- Warn about text after a directive in the editor and offer a quick fix ([#310](https://github.com/setDING/setDING/pull/310))
- Show songs with ChordPro problems after import, in lists and sets ([#315](https://github.com/setDING/setDING/pull/315))

### Changed

- **Breaking:** the Android application ID is `app.realchord` ([#299](https://github.com/setDING/setDING/pull/299))
- Colour scheme derived from the brand red ([#285](https://github.com/setDING/setDING/pull/285))
- Song settings in side panels; the scope of a setting (personal, set, band, song)
  is shown behind a (?) icon ([#230](https://github.com/setDING/setDING/pull/230), [#232](https://github.com/setDING/setDING/pull/232), [#234](https://github.com/setDING/setDING/pull/234))
- Upgrade pdfrx to 2.13.0 ([#212](https://github.com/setDING/setDING/pull/212))

### Fixed

- The band key is shown only in the band arrangement card ([#228](https://github.com/setDING/setDING/pull/228))
- Band panel buttons aligned with the key picker ([#236](https://github.com/setDING/setDING/pull/236))
- Tidier set list rows and live view choice ([#238](https://github.com/setDING/setDING/pull/238))
- The offline status of a set is an icon, aligned right ([#240](https://github.com/setDING/setDING/pull/240))
- Song title and break label shown only once ([#273](https://github.com/setDING/setDING/pull/273))
- Break labels in the current UI language ([#293](https://github.com/setDING/setDING/pull/293))
- Sequence chips of chorus and pre-chorus can be told apart ([#291](https://github.com/setDING/setDING/pull/291))
- The screen stays on reliably in live mode ([#302](https://github.com/setDING/setDING/pull/302))
- Requests rejected by the server rate limits are retried ([#304](https://github.com/setDING/setDING/pull/304))
- Layouts are kept while the keyboard opens for the song search ([#308](https://github.com/setDING/setDING/pull/308))
- No dropped frames at song changes in live mode ([#307](https://github.com/setDING/setDING/pull/307))

## [0.4.0] - 2026-11-16

### Added

- Edit the main song metadata in a form in the editor ([#192](https://github.com/setDING/setDING/pull/192)), with key and capo
  dropdowns ([#194](https://github.com/setDING/setDING/pull/194))
- Shape key with the sounding key next to the capo ([#198](https://github.com/setDING/setDING/pull/198)), also in the personal capo
  menu ([#200](https://github.com/setDING/setDING/pull/200))
- Selectable chord display style with raised extensions ([#197](https://github.com/setDING/setDING/pull/197))

### Changed

- Upgrade material_ui, cupertino_ui and file_picker ([#191](https://github.com/setDING/setDING/pull/191))

### Fixed

- The sounding key stays the key with a personal capo ([#202](https://github.com/setDING/setDING/pull/202))
- The key is shown next to the capo on the capo button ([#204](https://github.com/setDING/setDING/pull/204))

## [0.3.0] - 2026-11-16

### Added

- Fit-to-page button next to the font size buttons in live mode ([#174](https://github.com/setDING/setDING/pull/174)), also
  without automatic fitting ([#176](https://github.com/setDING/setDING/pull/176))
- Long songs are split into pages instead of scrolling ([#179](https://github.com/setDING/setDING/pull/179)), turned by swiping
  ([#182](https://github.com/setDING/setDING/pull/182))
- Attach-PDF button directly on the song screen ([#180](https://github.com/setDING/setDING/pull/180))
- Fit the song to the screen on the song screen ([#185](https://github.com/setDING/setDING/pull/185))
- Toggle between chords and Nashville numbers in the live control bar ([#186](https://github.com/setDING/setDING/pull/186))

## [0.2.0] - 2026-11-16

### Added

- App version in the settings; failed sign-ins are logged ([#146](https://github.com/setDING/setDING/pull/146))
- Two PDF pages side by side in landscape in live mode ([#153](https://github.com/setDING/setDING/pull/153))
- Logo, shown while the app starts ([#154](https://github.com/setDING/setDING/pull/154), [#160](https://github.com/setDING/setDING/pull/160)) and as the app icon on all
  platforms ([#156](https://github.com/setDING/setDING/pull/156)) and at the top of the navigation rail ([#166](https://github.com/setDING/setDING/pull/166))
- Settings grouped into categories ([#164](https://github.com/setDING/setDING/pull/164))
- Import ChordPro files in the web client ([#165](https://github.com/setDING/setDING/pull/165))
- Choose the song library per organization on the songs tab ([#168](https://github.com/setDING/setDING/pull/168))

### Removed

- Foot pedal and keyboard page turning in live mode ([#152](https://github.com/setDING/setDING/pull/152))

### Fixed

- The app icon is shown under Wayland ([#158](https://github.com/setDING/setDING/pull/158))

## [0.1.1] - 2026-11-16

### Fixed

- The Android app declares the INTERNET permission in its main manifest ([#142](https://github.com/setDING/setDING/pull/142))

## [0.1.0] - 2026-11-16

### Added

- First release, built on GitHub Actions for Linux, Android and Windows ([#138](https://github.com/setDING/setDING/pull/138))

[0.34.0-beta.2]: https://github.com/setDING/setDING/compare/v0.33.0...v0.34.0-beta.2
[0.33.0]: https://github.com/setDING/setDING/compare/v0.32.0...v0.33.0
[0.33.0-beta.2]: https://github.com/setDING/setDING/compare/v0.33.0-beta.1...v0.33.0-beta.2
[0.33.0-beta.1]: https://github.com/setDING/setDING/compare/v0.32.0...v0.33.0-beta.1
[0.32.0]: https://github.com/setDING/setDING/compare/v0.31.0...v0.32.0
[0.32.0-beta.4]: https://github.com/setDING/setDING/compare/v0.32.0-beta.2...v0.32.0-beta.4
[0.32.0-beta.2]: https://github.com/setDING/setDING/compare/v0.32.0-beta.1...v0.32.0-beta.2
[0.32.0-beta.1]: https://github.com/setDING/setDING/compare/v0.31.0...v0.32.0-beta.1
[0.31.0]: https://github.com/setDING/setDING/compare/v0.30.0...v0.31.0
[0.31.0-beta.3]: https://github.com/setDING/setDING/compare/v0.31.0-beta.2...v0.31.0-beta.3
[0.31.0-beta.2]: https://github.com/setDING/setDING/compare/v0.31.0-beta.1...v0.31.0-beta.2
[0.31.0-beta.1]: https://github.com/setDING/setDING/compare/v0.30.0...v0.31.0-beta.1
[0.30.0]: https://github.com/setDING/setDING/compare/v0.29.0...v0.30.0
[0.30.0-beta.2]: https://github.com/setDING/setDING/compare/v0.30.0-beta.1...v0.30.0-beta.2
[0.30.0-beta.1]: https://github.com/setDING/setDING/compare/v0.29.0...v0.30.0-beta.1
[0.29.0]: https://github.com/setDING/setDING/compare/v0.28.0...v0.29.0
[0.28.0]: https://github.com/setDING/setDING/compare/v0.27.1...v0.28.0
[0.28.0-beta.2]: https://github.com/setDING/setDING/compare/v0.28.0-beta.1...v0.28.0-beta.2
[0.28.0-beta.1]: https://github.com/setDING/setDING/compare/v0.27.1...v0.28.0-beta.1
[0.27.1]: https://github.com/setDING/setDING/compare/v0.27.0...v0.27.1
[0.27.0]: https://github.com/setDING/setDING/compare/v0.26.0...v0.27.0
[0.27.0-beta.1]: https://github.com/setDING/setDING/compare/v0.26.0...v0.27.0-beta.1
[0.26.0]: https://github.com/setDING/setDING/compare/v0.25.1...v0.26.0
[0.26.0-beta.2]: https://github.com/setDING/setDING/compare/v0.26.0-beta.1...v0.26.0-beta.2
[0.26.0-beta.1]: https://github.com/setDING/setDING/compare/v0.25.0...v0.26.0-beta.1
[0.25.1]: https://github.com/setDING/setDING/compare/v0.25.0...v0.25.1
[0.25.0]: https://github.com/setDING/setDING/compare/v0.24.0...v0.25.0
[0.25.0-beta.5]: https://github.com/setDING/setDING/compare/v0.25.0-beta.4...v0.25.0-beta.5
[0.25.0-beta.4]: https://github.com/setDING/setDING/compare/v0.25.0-beta.3...v0.25.0-beta.4
[0.25.0-beta.3]: https://github.com/setDING/setDING/compare/v0.25.0-beta.1...v0.25.0-beta.3
[0.25.0-beta.2]: https://github.com/setDING/setDING/compare/v0.25.0-beta.1...v0.25.0-beta.2
[0.25.0-beta.1]: https://github.com/setDING/setDING/compare/v0.24.0...v0.25.0-beta.1
[0.24.0]: https://github.com/setDING/setDING/compare/v0.23.1...v0.24.0
[0.24.0-beta.5]: https://github.com/setDING/setDING/compare/v0.24.0-beta.4...v0.24.0-beta.5
[0.24.0-beta.4]: https://github.com/setDING/setDING/compare/v0.24.0-beta.3...v0.24.0-beta.4
[0.24.0-beta.3]: https://github.com/setDING/setDING/compare/v0.24.0-beta.1...v0.24.0-beta.3
[0.24.0-beta.1]: https://github.com/setDING/setDING/compare/v0.23.1...v0.24.0-beta.1
[0.23.1]: https://github.com/setDING/setDING/compare/v0.22.1...v0.23.1
[0.23.0]: https://github.com/setDING/setDING/compare/v0.22.1...v0.23.0
[0.22.1]: https://github.com/setDING/setDING/compare/v0.22.0...v0.22.1
[0.22.0]: https://github.com/setDING/setDING/compare/v0.21.0...v0.22.0
[0.21.0]: https://github.com/setDING/setDING/compare/v0.20.0...v0.21.0
[0.20.0]: https://github.com/setDING/setDING/compare/v0.19.0...v0.20.0
[0.19.0]: https://github.com/setDING/setDING/compare/v0.18.0...v0.19.0
[0.18.0]: https://github.com/setDING/setDING/compare/v0.17.0...v0.18.0
[0.17.0]: https://github.com/setDING/setDING/compare/v0.16.0...v0.17.0
[0.16.0]: https://github.com/setDING/setDING/compare/v0.15.0...v0.16.0
[0.15.0]: https://github.com/setDING/setDING/compare/v0.14.0...v0.15.0
[0.14.0]: https://github.com/setDING/setDING/compare/v0.13.0...v0.14.0
[0.13.0]: https://github.com/setDING/setDING/compare/v0.12.0...v0.13.0
[0.12.0]: https://github.com/setDING/setDING/compare/v0.11.0...v0.12.0
[0.11.0]: https://github.com/setDING/setDING/compare/v0.10.2...v0.11.0
[0.10.2]: https://github.com/setDING/setDING/compare/v0.10.1...v0.10.2
[0.10.1]: https://github.com/setDING/setDING/compare/v0.10.0...v0.10.1
[0.10.0]: https://github.com/setDING/setDING/compare/v0.9.0...v0.10.0
[0.9.0]: https://github.com/setDING/setDING/compare/v0.8.0...v0.9.0
[0.8.0]: https://github.com/setDING/setDING/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/setDING/setDING/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/setDING/setDING/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/setDING/setDING/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/setDING/setDING/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/setDING/setDING/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/setDING/setDING/compare/v0.1.1...v0.2.0
[0.1.1]: https://github.com/setDING/setDING/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/setDING/setDING/releases/tag/v0.1.0
