# Performance on devices

setDING's first quality goal is reliability on stage (architecture README,
section 2). Unit and widget tests cannot show whether page turns stay smooth
on a real tablet, so `make perf` measures the stage-relevant paths on a
USB-connected Android device (issue #270).

## Running the measurement

```bash
make perf                 # one device connected
make perf DEVICE=<id>     # several devices: id from `adb devices`
make perf ONLY=beat_chords,beat_drums   # only these scenarios
make perf ONLY=click_latency            # the way from a touch to the click
make perf ONLY=click_stress CLICK_VARIANTS=buffer512 CLICK_SECONDS=900
```

- Turn on USB debugging on the device and accept the computer's key.
- [`tool/perf.sh`](../../tool/perf.sh) builds the app in **profile mode** and
  runs [`app/integration_test/performance_test.dart`](../../app/integration_test/performance_test.dart)
  with `flutter drive`; [`app/test_driver/perf_driver.dart`](../../app/test_driver/perf_driver.dart)
  writes the timelines and summaries to `app/build/perf/`, and
  [`tool/perf-summary.py`](../../tool/perf-summary.py) prints a table.
- The test runs in the app's **own data directory** on the device. The first
  run seeds 400 songs, two PDF-only songs (a scan-like PDF close to the
  limit of 1 MB for a PDF, ADR-0070, and a small one) and a set of 30 songs.
- The app is built as its own application **`app.setding.itest`** ("setDING
  Test"), as in `make android-test`: a release or beta installation on the
  device and its data are never touched. `flutter drive` removes the app after
  the run, so every run seeds its data again. It must be given the finished
  APK (`--use-application-binary`): on 2026-12-31 it took the ID from the
  project instead and removed the release installed on the tablet.
- Semantics are switched off in the test (the `testWidgets` default would add
  their cost to every frame); they only run when an accessibility service such
  as TalkBack is active.
- `fitSong` and `measureBlocks` emit timeline events, so slow frames can be
  attributed in the timelines (`*.timeline.json`, e.g. in Perfetto or
  `chrome://tracing`); so do the preparation of live pages
  (`LivePreparation.step` between frames, `LivePreparation.complete` when a
  page has to be built at once).
- The VM keeps the timeline in a ring buffer of about 32,000 events. The test
  records only the streams the summaries need (`Dart`, `Embedder`, `GC`) and
  long scenarios in parts (e.g. ten page turns), which the driver joins again;
  it warns when a part comes close to the buffer size. Before #296 the live
  scenarios filled the buffer, so only their last seconds were measured.

### Scenarios

| Key | What happens |
|---|---|
| `song_list_scroll` | Six flings down and up through the library of 400 songs, in portrait |
| `song_search` | Four queries typed letter by letter (120 ms apart), each cleared, in portrait; the keyboard opens at the first letter |
| `live_portrait` | Live mode of the set in portrait, 90 page turns with the arrow key |
| `live_landscape` | The same in landscape (PDF spreads, more columns) |
| `beat_chords` | Twenty seconds of a running beat in live mode, landscape: the dots in the header of the chord sheet, without the click (#2020) |
| `beat_drums` | The same in the drummer view, with the ball over the dots, which moves on every frame |
| `editor_typing` | Typing a line into a long song with the live preview |
| `click_latency` | Only when named in `ONLY=`: eight starts of the click by a touch per variant of the audio engine, heard with the device's microphone (#2022) |
| `click_stress` | Only when named: the click plays (almost silent) while pages turn, for `CLICK_SECONDS` (60) per variant |
| `click_touch` | Only when named: how long after the finger a touch is handled, while pages turn; the touches come from a hand or `adb shell input tap` |

The budget per frame is 16.7 ms at 60 Hz, for the UI thread (build) and the
raster thread each.

The beat scenarios draw only the frames that the app asks for. Flutter's test
binding otherwise asks for another frame after every one, so all scenarios
measured before 2026-12-31, and the others still, show 60 frames per second
also where the app rests.

### Measuring the click

`make perf ONLY=click_latency` needs a quiet room and the media volume at
about half. For in-ears, hold one of them to the device's microphone. The
results are the lines `perf: click_latency …`:

- *beats heard*: from the beat, counted from the touch, to its sound at the
  microphone. The microphone's own delay is in it, the same in every variant,
  so compare variants, not absolute values.
- *first click behind the beat*: how much later than the beats the first
  click comes, without the delay of the microphone.
- `CLICK_VARIANTS=buffer2048,buffer512` limits the variants
  ([`click_latency.dart`](../../app/integration_test/click_latency.dart)).
- For the gaps in the sound, read the column *Underruns* of the app's track in
  `adb shell dumpsys media.audio_flinger` while `click_stress` runs.

## Results

### 2026-12-31: a running beat on the reference tablet (#2020)

Galaxy Tab S5e (SM-T720, Android 15), profile build, twenty seconds of the
beat, only the frames that the app asks for. Before: `2b0f3e52`, before the
layers and the listenable painters of #2020; after: these and the rest
between two changes. Totals in seconds, the rest in ms:

| Scenario | | frames | build total | build avg | raster total | raster avg | raster p99 | raster >16ms |
|---|---|---|---|---|---|---|---|---|
| beat_chords | before | 1206 | 1.2 | 1.0 | 19.8 | 16.4 | 26.8 | 709 |
| beat_chords | after, run 1 | 95 | 0.6 | 5.8 | 1.3 | 14.0 | 17.4 | 14 |
| beat_chords | after, run 2 | 94 | 0.6 | 6.0 | 1.3 | 14.4 | 17.0 | 20 |
| beat_drums | before | 1191 | 2.7 | 2.3 | 18.7 | 15.7 | 26.0 | 614 |
| beat_drums | after, run 1 | 1193 | 1.7 | 1.4 | 18.7 | 15.7 | 30.0 | 571 |
| beat_drums | after, run 2 | 1202 | 1.7 | 1.4 | 21.2 | 17.6 | 29.3 | 859 |

- **Each frame draws the whole screen again** on the raster thread, about
  15 ms here (Impeller with OpenGL ES), whatever changed in it. Layers of
  their own spare the UI thread, not the raster thread.
- **Chord sheet:** a ticker asked for 60 frames per second for a few dots
  that light and go out, which kept the raster thread busy all the time. The
  display now rests until the next change.
- **Drummer view with the ball:** it moves on every frame, so the frames
  stay; the UI thread needs about 40 % less per frame.

### 2026-12-31: from the touch to the click (#2022)

Galaxy Tab S5e (SM-T720, Android 15), profile build, the tablet's own speaker,
`flutter_soloud` 5.6.1. Eight starts and sixteen beats per variant, median
(range) in ms:

| Audio engine | beats heard | first click behind the beat |
|---|---|---|
| buffer 2048 (until now) | 165.0 (164.4 to 165.0) | 2.0 (1.8 to 2.7) |
| buffer 1024 | 143.4 (142.6 to 143.4) | 2.0 (1.6 to 2.9) |
| **buffer 512** (now, on Android) | 135.6 (134.9 to 135.9) | 2.2 (1.7 to 2.6) |
| buffer 256 | 124.5 (124.5 to 124.5) | 2.3 (2.0 to 2.6) |
| render-ahead 4096, period 512 | 132.1 (131.3 to 132.1) | 90.7 (1.7 to 129.0) |
| render-ahead 4096, period 256 | 123.7 (123.1 to 124.3) | 101.0 (2.1 to 112.2) |
| buffer 2048 at 48 kHz | 165.3 (164.9 to 165.3) | 2.5 (1.7 to 3.1) |
| buffer 512 at 48 kHz | 130.3 (129.9 to 130.3) | 2.0 (1.8 to 2.4) |
| render-ahead 4096, period 256 at 48 kHz | 128.4 (127.2 to 128.4) | 84.2 (1.9 to 122.5) |

- **The buffer is the lever.** 512 instead of 2048 frames brings every click
  about 30 ms sooner, 256 about 40 ms.
- **The first click fits the beats** within 3 ms in every variant without the
  ring. The up to 46 ms expected from reading the code do not occur here:
  Android asks for the sound in small pieces, whatever the buffer.
- **The render-ahead ring** delays the first click by about 100 ms in most
  starts.
- **48 kHz**, the tablet's own rate, gives nothing: Android does not grant its
  fast path either way.
- `getHardwareOutputLatency()` read 94 to 110 ms once the sound ran, and 0 just
  after a start; it does not contain the buffer. `startAudioDevice` took 2 to
  4 ms, a whole `start()` the same.
- **Touch:** handled 3.3 ms after the finger (median of 157 touches during
  page turns; the slowest 18.8, 13.5 and 10.5 ms).
- **Gaps:** 60 s of page turns with a buffer of 2048, 1024, 512 and 256 each,
  and 15 minutes with 512: no underrun counted by Android (read during the
  runs), and the engine lost no time against the wall clock.
- The first start of the audio engine after the start of the app failed in 3
  of 6 runs and worked at the second try (#2164).

Not measured: wired and Bluetooth in-ears, an iPad.

### 2026-12-30: opening a long PDF, on a Linux desktop only (#2024)

Not the reference tablet: none was connected. The time from opening live mode
to the first page of a PDF of 50 pages (vector lines and text, not a scan),
measured by the scenario itself, one run each on the same desktop as below:

| pdf_open | first visit | next visit |
|---|---|---|
| before: all pages scanned first | 172 ms | 157 ms |
| after: the shown pages first, the crop stored | 79 ms | 56 ms |

Each time includes the route to live mode. **Open:** the same on the
reference tablet (`make perf ONLY=pdf_open`), also with a scanned PDF, whose
pages take longer to render.

### 2026-12-30: a far jump and a rotation, on a Linux desktop only (#2023)

Not the reference tablet: none was connected. Measured as for #2020 below
(Ryzen 9 7950X, profile build, own data directory), one run each, before and
after the songs of the whole set were fitted ahead in idle time. Ten jumps
across the set of 30 songs by the progress bar and six turns of the window
between landscape and portrait; build time of the longest frames in ms, and
the time spent fitting songs (`fitSong`) in them:

| Scenario | | longest frames | songs fitted in a frame |
|---|---|---|---|
| live_jump | before | 78, 66, 64, 37, 37 | 7 frames, 4 to 30 ms each |
| live_jump | after | 57, 56, 50, 31, 19 | none |
| live_rotate, first turn | before | 135 | 3 songs, 29 ms |
| live_rotate, first turn | after | 85 | 1 song, 33 ms |
| live_rotate, later turns | before | 92 to 104 | none (fits still cached) |
| live_rotate, later turns | after | 87 to 125 | none (fits still cached) |

- **Far jump:** the fit is gone from the frame. What is left is the layout of
  the new page (up to 50 ms for a long song), which a jump cannot prepare
  without keeping every page built.
- **Rotation:** only the song on stage is fitted in the frame of the first
  turn; its neighbours follow between frames. The rest is the layout of the
  whole window, the same as before.
- Fitting one song ahead took 3 to 5 ms on average, 21 ms at most, between
  frames.

**Open:** the same scenarios on the reference tablet (`make perf
ONLY=live_jump,live_rotate`), where a first `fitSong` took 42 ms (see below).

### 2026-12-30: a running beat, on a Linux desktop only (#2020)

Not the reference tablet: none was connected. Measured with the same test on
a Linux desktop (Ryzen 9 7950X, profile build, 60 Hz), in a data directory of
its own (`SETDING_DATA_DIR`, `XDG_DATA_HOME`), before and after the beat
widgets got layers of their own and the ball and the flowing pie were drawn
from a listenable instead of a rebuild. Frames stay far below the budget
there, so the table gives the **work of the UI thread over the 20 seconds**
(about 1220 frames), summed from the timeline, in ms:

| Scenario | | builds | build | layout | paint | semantics |
|---|---|---|---|---|---|---|
| beat_chords | before | 119 | 5.7 | 8.9 | 35.0 | 94.2 |
| beat_chords | after | 117 | 3.7 | 6.3 | 28.0 | 84.7 |
| beat_drums | before | 1288 | 37.6 | 42.3 | 65.0 | 52.5 |
| beat_drums | after | 164 | 7.4 | 9.7 | 37.8 | 24.1 |

- **Drummer view with the ball:** the row of the dots was rebuilt on every
  frame; now only when a beat or a subdivision lights. Build, layout, paint
  and semantics together fall from about 197 ms to 79 ms.
- **Chord sheet:** the dots change twice per beat, so there was little to
  gain; paint falls by about 0.15 ms per change. On the desktop the costly
  part of such a frame is the semantics update (up to 2.6 ms), which runs
  there although the test switches it off; on a tablet it only runs with an
  accessibility service.
- Raster times were the same within the spread of the runs (0.6 to 1.0 ms
  per frame).
- A frame was still produced on every vsync while a beat ran, as every beat
  widget has a ticker.

The tablet's figures are in the section of 2026-12-31 above.

### 2026-11-17: Samsung Galaxy Tab S5e (SM-T720)

Snapdragon 670 (Adreno 615), 3.7 GB RAM, Android 15, 1600 × 2560 px at
60 Hz; Impeller with the **OpenGL ES** backend. Profile build of main at
`f65a6e6` plus timeline markers. Times in ms.

| Scenario | frames | build avg | build p99 | build worst | build >16ms | raster avg | raster p99 | raster worst | raster >16ms |
|---|---|---|---|---|---|---|---|---|---|
| song_list_scroll | 322 | 0.5 | 0.8 | 1.3 | 0 | 8.3 | 10.8 | 12.7 | 0 |
| song_search | 257 | 1.7 | 23.9 | 29.5 | 9 | 6.5 | 9.3 | 32.8 | 1 |
| live_portrait | 173 | 2.1 | 34.4 | 77.1 | 6 | 10.7 | 20.7 | 27.5 | 9 |
| live_landscape | 173 | 2.2 | 33.9 | 97.1 | 6 | 11.7 | 26.7 | 31.1 | 18 |
| editor_typing | 44 | 1.0 | 2.3 | 2.3 | 0 | 5.8 | 8.9 | 8.9 | 0 |

A second run with `make perf` gave the same picture with some spread on the
raster thread: live mode 5–6 build frames over budget (worst 72–90 ms),
4 (landscape) and 20 (portrait) raster frames over budget (worst 32–56 ms),
search 5 frames over budget (worst 78 ms). Compare runs by their order of
magnitude, not single frames.

Memory (RSS): 238 MB after start, 296 MB after the song list, 335 MB after
live mode in portrait, 389 MB after landscape (incl. the large PDF), peak
416 MB; no further growth in the editor.

Start-up: cold start to the first Android frame 1.2–1.4 s (`am start -W`,
three runs); Flutter's first frame (the splash) 0.29 s after the engine starts
(`--trace-startup`).

**Findings**

- **Song list and editor are smooth:** no frame over budget, also with 400
  songs and the live preview.
- **Search:** about two frames per query over budget (18–30 ms) when the
  results arrive; the time is in layout and build of the result list
  (highlighted titles and lyrics snippets). Not stage-relevant, slightly
  visible as a stutter while typing. (A closer look in #297 found these
  frames while the keyboard opens, not when the results arrive; see below.)
- **Live mode, UI thread:** 6 of 173 frames over budget per orientation,
  always at a song change (these runs measured only the last seconds of the
  live scenarios, see the timeline buffer above and the next section):
  - one frame of 77–97 ms when a song is fitted for the first time
    (`fitSong` 42 ms, of which `measureBlocks` 27–30 ms); the fit cache
    makes later visits cheap;
  - frames of 29–38 ms in which the next song, built ahead since #262, is
    built and laid out, or the previous one is disposed (`FINALIZE TREE`
    13–25 ms). These happen at the start of the turn animation, where a
    dropped frame is most visible.
- **Live mode, raster thread:** 9 (portrait) and 18 (landscape) frames over
  budget, worst 27–31 ms, all in the Impeller OpenGL ES flush
  (`ReactorGLES`) during turn animations; the average (11–12 ms) leaves little
  headroom on this GPU.
- No blank pages were seen at turns; the large PDF renders without visible
  delay in the timelines.
- **Accessibility:** with semantics on (accessibility services active), song
  changes cost another 30–55 ms per frame (`SEMANTICS`) for the text of the
  song pages.

### 2026-11-17: song search (#297)

Same tablet, profile builds. The song list and search scenarios now run in
portrait whatever position the tablet was left in (in landscape the
keyboard did not resize the app, so its frames were missing from the
measurement). Before: main at `826edfb` with that change; after: this
change on the same base. Three runs each, times in ms. "Gaps" counts the
frames dropped on screen: pauses of 25–60 ms between two presented frames.

| song_search | frames | build avg | build p99 | build worst | build >16ms | build >8ms | raster avg | raster p99 | raster worst | raster >16ms | gaps |
|---|---|---|---|---|---|---|---|---|---|---|---|
| before, run 1 | 245 | 1.5 | 14.9 | 34.9 | 1 | 9 | 7.9 | 12.5 | 13.2 | 0 | 11 |
| before, run 2 | 262 | 1.5 | 12.4 | 41.2 | 2 | 10 | 7.9 | 11.9 | 14.1 | 0 | 10 |
| before, run 3 | 260 | 1.5 | 14.2 | 30.4 | 3 | 9 | 8.0 | 11.2 | 13.2 | 0 | 13 |
| after, run 1 | 233 | 1.1 | 4.2 | 4.6 | 0 | 0 | 8.9 | 19.7 | 25.5 | 16 | 7 |
| after, run 2 | 249 | 1.3 | 4.9 | 35.5 | 1 | 2 | 8.9 | 17.0 | 25.0 | 29 | 5 |
| after, run 3 | 241 | 1.1 | 4.5 | 5.8 | 0 | 0 | 8.9 | 17.2 | 24.6 | 27 | 3 |

In the second run after, the slow frame is a 33 ms garbage collection in
`PAINT`, the other one over 8 ms (9.5 ms) the first frame of the
scenario. Two earlier runs before the change, without the fixed
orientation and on the old application ID, had 8–9 frames over budget
(worst 40–45 ms), like the first results above.

**Findings**

- **The slow frames were the keyboard opening, not the results.** All
  frames over 8 ms fell into the about 0.4 s in which the keyboard opens at
  the first letter. Once it was open, every frame of the search (results
  arriving, highlighting, snippets, clearing) took less than 6 ms already
  before the change.
- In each frame of the keyboard animation the height of the screen
  changed, and every screen that picks its layout in a `LayoutBuilder`
  built its whole content again: the song list (the section headers of all
  400 songs and every visible song), and the sets and settings kept behind
  the other tabs of the home screen (the settings' category list alone
  took about 4 ms per frame with build profiling on). `BreakpointBuilder`
  (`app/lib/ui/widgets/breakpoint_builder.dart`) builds again only when the
  value it picks from the constraints (wide or not, the number of columns)
  changes, so the keyboard animation now takes 1–6 ms per frame on the UI
  thread. The song list also computes its section headers only when the
  songs, their order, the notation or the language change.
- A changed search keeps the songs shown until the new songs and their
  hits are both there, and then replaces them in one frame, instead of a
  progress indicator, the songs and then their highlighting in separate
  frames.
- **Fewer dropped frames, more raster frames over 16 ms.** Before, the
  keyboard animation ran at about 30 frames per second (every second frame
  dropped on the UI thread); now 3–7 gaps per run remain instead of
  10–13. The raster thread, however, has 16–29 frames over 16 ms per run
  after the change, none before:
  - in the first run, frames of the keyboard animation, now at up to 60
    frames per second, take 15–21 ms in the Impeller OpenGL ES flush
    (`ReactorGLES`, as in live mode);
  - in the other two, a stretch of about 0.5 s in which the UI thread only
    composites (under 1 ms per frame, the same frames as before the change)
    takes 16–17 ms per frame on the raster thread, exactly one frame
    interval, where it took 8 ms before. The frames are still presented
    every 16.7 ms there. The cause is not known; the GPU clocking down
    while the UI thread is idle would fit the pattern, but was not
    checked.

### 2026-11-17: Song changes without work in the turn frames (#296)

Same device. Before: main at `c58d11d`; after: the branch of #296 (runs 1–2 on
main `e696aec`, run 3 on main `3932921` with the page hint). Both recorded in
parts (above), so the whole live scenarios are measured for the first time:
about 30 song changes and the pages of the long songs and PDFs per
orientation, then presses at the end of the set. Two runs before, three
after; build = UI thread, times in ms.

| Run | Scenario | frames | build avg | build p99 | build worst | build >16ms | raster >16ms |
|---|---|---|---|---|---|---|---|
| before 1 | live_portrait | 841 | 5.1 | 78.6 | 165.5 | 69 | 200 |
| before 1 | live_landscape | 812 | 5.3 | 89.1 | 132.4 | 67 | 233 |
| before 2 | live_portrait | 843 | 5.1 | 73.6 | 186.9 | 68 | 229 |
| before 2 | live_landscape | 816 | 5.2 | 79.7 | 136.3 | 65 | 280 |
| after 1 | live_portrait | 1304 | 2.6 | 15.2 | 33.2 | 10 | 253 |
| after 1 | live_landscape | 1285 | 2.8 | 17.9 | 31.9 | 20 | 339 |
| after 2 | live_portrait | 1304 | 2.7 | 17.6 | 38.1 | 17 | 339 |
| after 2 | live_landscape | 1272 | 2.7 | 16.6 | 31.2 | 16 | 278 |
| after 3 | live_portrait | 1299 | 2.7 | 16.7 | 47.7 | 20 | 397 |
| after 3 | live_landscape | 1288 | 2.7 | 16.7 | 31.4 | 16 | 389 |

The other scenarios did not change (song list, search and editor within the
spread of earlier runs). Memory (RSS) grows more during live mode than before:
from the search step to the end of landscape +134/+142 MB before, +193/+200 MB
after. The recorded timelines stay in the app until the test ends (they are
reported at the end), and the preparation steps add about 40,000 timeline
events per orientation (119,000 instead of 77,000, 31 instead of 20 MB as
JSON), which accounts for most of it. Pages are taken down after each turn
(tests check that only the neighbours stay built). Memory numbers of
`make perf` include the recorded timelines, so they are an upper bound.

**Before: every song change dropped frames in the turn animation.** Per song
change and orientation about 2–3 UI frames over budget, all in the 300 ms turn
animation (26 + 30 + 13 of 69 in portrait):

- the first frame of the turn built the song after next, which the page view
  builds when it comes into its cache: `fitSong` 35–93 ms (two `measureBlocks`
  passes) plus building and laying out the song, 67–187 ms;
- the frame in the middle of the turn rebuilt all pages, because the page
  change rebuilt the live screen and with it every song (21–35 ms);
- the last frame disposed the song left behind (`FINALIZE TREE` 12–20 ms).

A long song split into pages also built its next page when it was turned to
(about 60 ms).

**After:** the neighbours are prepared in idle time after the turn (ADR-0007):
the fit runs between frames (`LivePreparation.step`), the song is built four
lines per frame (whole blocks), all its pages included, and the song left
behind is kept until the turn is over and then taken down in the same steps;
page widgets are kept, so a rebuild of the live screen does not build the
songs again. No frame of a turn fits, builds or disposes a song any more (no
`fitSong` in any frame), and the worst UI frame went from 132–187 ms to 31–48
ms. What is left over budget:

- most frames are preparation steps in idle time (12–19 per run): laying out a
  block of the song that is not shown yet takes up to 30 ms on this device (a
  verse with chords is a few dozen paragraphs). Nothing moves on the screen
  then, so they are not visible as a stutter;
- 3–5 frames per run in a turn: the first paint of the page coming in (`PAINT`
  13–23 ms) and young-generation garbage collections (`Scavenge` up to 45 ms,
  also in some preparation steps).

The raster thread is unchanged: 250–400 frames over budget in the Impeller
OpenGL ES flush during turn animations (the earlier section counted only the
end of the scenarios).

### 2026-11-18: Raster thread and rendering backend (#312)

Same tablet, profile builds of main at `1ae9fd4` (v0.9.0), one run per
backend. The question was whether the raster frames over budget in live mode
and in the search (sections above) come from the Impeller OpenGL ES backend
and whether another backend avoids them. Raster thread, times in ms.

| Scenario | Impeller GLES avg | p99 | worst | >16ms | Skia avg | p99 | worst | >16ms |
|---|---|---|---|---|---|---|---|---|
| song_list_scroll | 8.6 | 11.0 | 17.6 | 1 | 5.2 | 8.0 | 13.5 | 0 |
| song_search | 8.0 | 15.7 | 25.0 | 2 | 5.4 | 7.7 | 14.7 | 0 |
| live_portrait | 12.6 | 30.2 | 63.1 | 402 | 5.4 | 22.6 | 61.9 | 46 |
| live_landscape | 11.4 | 34.7 | 59.8 | 276 | 5.4 | 19.1 | 56.0 | 77 |
| editor_typing | 6.1 | 9.3 | 9.3 | 0 | 4.3 | 7.2 | 7.8 | 0 |

The UI thread and memory were the same with both backends.

- **Impeller Vulkan** (`io.flutter.embedding.android.ImpellerBackend` =
  `vulkan` in the manifest) does not start on this tablet: the engine aborts
  with `Check failed: android_context_->IsValid(). Could not create surface
  from invalid Android context.` (Adreno Vulkan driver from December 2020).
  Impeller does not fall back to OpenGL ES when Vulkan is forced, so forcing
  it would break the app on such devices.
- **Skia** (`io.flutter.embedding.android.EnableImpeller` = `false`) halves
  the average raster time and cuts the live-mode frames over budget by a
  factor of 4–9; the worst frames (about 60 ms) remain. Flutter logs that
  this opt-out is deprecated and will be removed in an upcoming release.
- **Impeller OpenGL ES** (the default on this tablet) is still where the
  time goes: the flush in `ReactorGLES` during turn animations. Live mode
  redraws text-heavy pages of 1600 × 2560 px in every frame of a turn, and
  this Adreno 615 has little headroom for it.
- **Song search:** 2 raster frames over budget in this run, compared with
  16–29 per run after #297. One run does not tell whether this changed.
- The GPU clock hypothesis (#297) was not checked: the clock in
  `/sys/class/kgsl` is not readable without root on this device.
- The app has no expensive layers in live mode or the search (no blur,
  shader masks or clips; the count-in overlay paints nothing while hidden).

**Decision: setDING stays on Impeller** (the Flutter default). The tablet is
not a recent device, newer ones use Impeller with Vulkan, and the Skia
opt-out is going away, so building on it would only postpone the problem.
The raster frames over budget on older Adreno GPUs with OpenGL ES are a
known limitation; no blank pages or missed page turns were seen.

`make perf` was broken from #340 until this measurement: the test did not
override the personal settings store, which `main()` provides since then.
