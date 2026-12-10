# setDING app

Flutter client for Android, iOS and Windows (ADR-0002). See
[`ARCHITECTURE.md`](../ARCHITECTURE.md) for the map of the code and the
[architecture docs](../docs/architecture/README.md) for decisions and scope.

## Development

```bash
flutter pub get
dart run build_runner build   # after changing lib/data/database.dart
../tool/l10n.sh                # after changing lib/l10n/*.arb (make l10n; builds do not)
flutter run
```

Checks (format, analysis, tests) for the whole repository: `../tool/check.sh`.

Screenshots with real fonts for visual review (`make screenshots` in the
repository root):

```bash
flutter test test_screenshots --dart-define=WRITE_SCREENSHOTS=true   # writes build/screenshots/*.png
flutter test test_screenshots --dart-define=WRITE_SCREENSHOTS=true --name "set archive"   # only matching tests
```

`tool/check.sh` runs the screenshot tests without the define: the screens are
built and rendered, but no files are written.

## Running locally on Linux (development only)

Linux is not a release platform (ADR-0002); it is used to try the app quickly.
Requires `cmake`, `ninja` and GTK 3 development files (on Arch: `sudo pacman -S cmake ninja`).

The `Makefile` in the repository root starts **test instances** with their own data
directory (`.dev-data/`, override with `DATA_DIR=...`), so they never touch the data of
a normally started app:

```bash
make            # list all targets
make dev        # test instance with hot reload (r = reload, q = quit)
make start      # build and start a test instance
make reset      # delete the test instance's data (next start begins fresh)
make check      # all checks – the test gate before every merge
```

A keyboard simulates a Bluetooth page turner (foot pedal) in live mode: right arrow,
Page Down and Space turn forward, left arrow and Page Up back, Escape leaves.

Data locations: the database, settings and PDF attachments live in the app's private
support directory (on Linux `~/.local/share/app.setding/`). Older builds
stored the database in the documents folder; it is moved on the next start.
`SETDING_DATA_DIR` (development only) overrides the directory for database and PDFs.

## Android APK for manual installation

`make apk` builds a release APK and copies it to
`app/build/setding-<version>-<commit>.apk`. It needs the Android SDK
(`ANDROID_HOME`, default `~/Android/Sdk`) and a JDK 17 or later.

- **Install via USB:** enable USB debugging on the tablet (Settings → About →
  tap "Build number" seven times, then Developer options → USB debugging), connect
  it and run `make android-install`. It installs the build as the separate app
  "setDING Beta" next to a release installation
  ([releases.md](../docs/development/releases.md)).
- **Install without a cable:** copy the APK to the tablet (cloud drive, chat, USB
  stick), open it in the file manager and allow "Install unknown apps" for that app
  when asked.

The APK is signed with the **debug key of the machine that built it**
(`~/.android/debug.keystore`). An update installs over an earlier version only if
both were built on the same machine; otherwise uninstall the app first, which
deletes its local data (songs and sets of bands come back through sync, the local
library does not). A release signing key and store releases are still open.

## Structure

| Path | Content |
|---|---|
| `lib/data/` | Drift database, repositories, attachment storage, import/export |
| `lib/settings/` | Device settings (language, notation, Nashville, live mode) |
| `lib/l10n/` | UI texts: `app_de.arb` (reference, Swiss German) and `app_en.arb` |
| `lib/ui/render/` | ChordPro renderer and auto-fit layout |
| `lib/ui/live/` | Live mode (tap zones, swipe, page turner keys, PDF) |
| `lib/ui/songs/`, `lib/ui/sets/` | Library, editor, sets |
| `../packages/chordpro/` | Pure Dart ChordPro parser, transposition, notation, Nashville |
