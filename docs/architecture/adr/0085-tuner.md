# ADR-0085: Tuner for guitar and bass with the microphone

- **Status:** Accepted
- **Date:** 2026-12-16

## Context

A musician who has only a phone at hand needs a second app to tune a guitar or a
bass. The owner wants to do this with setDING alone (#1804).

What exists today:

- setDING plays sound (the click of the drummer mode, `flutter_soloud`, ADR-0026)
  but records none. No library it uses gives the app the microphone signal.
- The Android manifest **removes** the microphone permission that the camera plugin
  brings along. The iOS usage text says that setDING does not record sound
  (ADR-0073), and the Play Console declaration says that there is no microphone
  permission (ADR-0067).
- The settings know the instrument and whether the bass has 4 or 5 strings (#940).

Low notes are the hard part. The low B of a 5-string bass is 30.87 Hz: one period
lasts 32 ms, and the small microphone of a phone picks up the fundamental only
weakly. The overtones carry most of the signal.

## Decision

### Scope

- A **chromatic** tuner: note name and deviation in cents for any note, **plus the
  strings** of guitar (E A D G B E) and bass (E A D G, or B E A D G with 5 strings)
  in standard tuning. The nearest string is found automatically.
- The instrument setting preselects guitar or bass. Other instruments start
  chromatic.
- The **reference pitch** A4 is adjustable, 440 Hz by default.
- Note names follow the B/H notation setting.
- The tuner opens **from the overview only** (ADR-0045). Live mode is unchanged.
- Not included: other tunings, a tuning stored per song, reference tones.

### Audio input

- The package **`record`** streams 16-bit PCM, mono, on every platform setDING
  supports. Automatic gain, echo cancelling and noise suppression stay off, since
  they distort a decaying string.
- It sits behind an interface in `app/lib/audio/`, so tests feed signals without a
  microphone.

### Pitch detection

- **Own code in pure Dart**, based on the period of the signal (autocorrelation
  family, such as YIN or McLeod), not on the strongest frequency. The period stays
  right when the fundamental is weak.
- The analysis window is long enough for several periods of the low B. Readings are
  smoothed, and an unclear signal shows no note instead of a wrong one.
- Target, checked with synthetic signals: within 1 cent for a steady tone from B0 to
  E5, and no octave errors.

### Privacy and permissions

- The microphone is asked for when the tuner is opened, never at the start of the
  app. It runs only while the tuner is visible and stops when the app goes to the
  background.
- Audio is analysed in memory on the device. It is **never stored, logged or sent**.
- Without permission or microphone, the tuner says so; the rest of the app is not
  affected. The microphone is an optional feature on Android, so devices without
  one can still install setDING.
- The same PR updates the Android manifest, the iOS and macOS usage texts, the
  macOS audio input entitlement (needed with the hardened runtime, ADR-0080), the
  Play Console declaration and the privacy policy.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **`record` and own pitch detection** (chosen) | All six platforms; BSD licence; maintained and widely used; detection testable and tunable for bass | A new dependency; the detection is our own code to maintain; Linux needs `parecord` installed |
| `flutter_recorder` | All six platforms; by the author of `flutter_soloud` | Far fewer users; native code built with the app |
| `mic_stream` | Simple stream | GPL, not allowed with our licence; no Windows, Linux or web |
| `flutter_audio_capture` | MIT licence | No Windows, macOS or web |
| `pitch_detector_dart` for the detection | Less own code | No release since April 2024; behaviour for the low B not under our control |
| Reference tones only, tuning by ear | No microphone, no permission | Does not replace a tuner app |
| No tuner | No work, narrower app | A second app stays necessary |

## Consequences

- setDING asks for the microphone for the first time. Users and store reviewers see
  a new permission, so its purpose must be clear.
- On a loud stage a microphone tuner is unreliable. A pedal or clip-on tuner stays
  the better choice there; the website says so.
- Synthetic signals do not replace real instruments: each release that changes the
  detection is checked by hand with a guitar and a bass.
- Other tunings or a tuning per song can build on this later.

## Decision log

- 2026-12-16: Proposed. Owner decisions on the scope (#1804): chromatic plus the
  strings of guitar and bass in standard tuning; opened from the overview only.
- 2026-12-16: Accepted by the owner (#1804).
- 2026-12-16: Implemented (#1804). The owner tried the prototype on an Android phone:
  all strings were recognised. The audio worklet of `record` runs on the web under
  our Content Security Policy (`app/integration_test/web/tuner_test.dart`). The
  overview opens the tuner with a card of its own, since the app bar has no room
  left on phones. The reference pitch (430 to 450 Hz) is a personal setting.
- 2026-12-16: On iOS the tuner gives the audio session back when it stops (#1828):
  `record` leaves the whole app in *play and record*, where the click (ADR-0026)
  probably no longer reaches Bluetooth in-ears.

## Open points

- Check on an iPad (TestFlight build): tune, close the tuner, start the click with
  Bluetooth in-ears.
