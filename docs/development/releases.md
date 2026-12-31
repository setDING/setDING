# Release builds

How setDING is built for distribution: on GitHub Actions from a tag for Linux,
Android, Windows and macOS (ADR-0021, ADR-0072), and locally for Linux (ADR-0019). iOS and store
releases are not covered yet; iOS is built nightly as an unsigned test
build ([apple-builds.md](apple-builds.md)).

## Releasing a version (CI)

The full sequence and its rules are in the git workflow (section 10); each step
only after the previous one succeeded. **An agent asked for a release first asks
the owner whether it is a [pre-release](#pre-releases) or a final release**, and
only then picks the version number and starts. Before it, run `make release-gate` on
`main`: every check with the dependency check fatal (`make check-full`), the
Linux release build in its container with its SBOMs (`make sbom`, the same build
as the release workflow's Linux job, so a native build hook that does not compile
there fails before the tag, #1133), the server release test `tool/server-dist/release-test.sh` (the bundle and image of
this machine's architecture and the update from the previous release, see
[Server release test](#server-release-test)), then the integration tests `make web-test` in Chrome or Chromium and in Firefox
([web-tests.md](web-tests.md)), the end-to-end tests `make e2e`
([e2e-tests.md](e2e-tests.md)) and `make android-test` ([android-tests.md](android-tests.md)). The emulator the
Android tests start is stopped at the end.

[`tool/release-gate.sh`](../../tool/release-gate.sh) runs the full check first; when
it fails, nothing else runs. Then three strands run at the same time (#1312),
each with its own log in `build/release-gate/<strand>.log`
(`tail -f` follows one):

| Strand | Steps |
|---|---|
| `docker` | `make sbom`, then the server release test |
| `web` | the web integration tests in Chrome and in Firefox, side by side (each builds into its own `app/build/web-itest-<browser>`) |
| `devices` | the end-to-end tests, then the Android integration tests: one after the other, so their timing-sensitive tests do not compete |

A failing step does not stop the others: the gate prints each strand's result
and duration (and of each of its steps), the last 200 lines of every failed
strand's log, and fails. Ctrl-C stops every strand, and each test script
cleans up after itself (servers, emulator). `RELEASE_GATE_PARALLEL=0 make
release-gate` runs every step one after another with the output on the terminal
and stops at the first failure. `tool/build-web.sh` moves the compiled
`drift_worker.js` into `app/web/` with one rename, so web builds that run at the
same time never read a half-written worker. The builds also never write the committed translations in
`app/lib/l10n/generated/`: they are generated only by `make l10n` (#1329, ADR-0008).

1. Merge a `chore(release): vX.Y.Z` PR that sets `version: X.Y.Z` in
   `app/pubspec.yaml`, without a build number (CI sets it), and adds the version's
   section to [`CHANGELOG.md`](../../CHANGELOG.md) (see [Changelog](#changelog)) and its
   notes to `app/assets/whats_new.json` (see [What's new in the app](#whats-new-in-the-app)).
   Choose the number by the rules in [Version numbers](#version-numbers).
   The PR also runs `make screenshots` and commits the images in `docs/screenshots/`
   that changed: feature PRs render only their own screenshots, so the others are
   brought up to date here ([docs/screenshots/README.md](../screenshots/README.md)).
2. Tag `main` and push the tag:

   ```bash
   git tag -s vX.Y.Z -m "setDING X.Y.Z" && git push origin vX.Y.Z
   ```

   The workflow builds a tag only if it is on `origin/main` or on a maintenance
   branch `origin/release/*` (`tool/release/tag-on-release-branch.sh`, #1761);
   a tag on any other commit fails in the `version` job, before anything is
   built or signed. A pushed tag `v*` cannot be moved or deleted (ruleset
   *Protect release tags*, [git workflow](git-workflow.md), section 12): a
   wrong tag is followed by the next version, not corrected.

3. The workflow [`release.yml`](../../.github/workflows/release.yml) first runs the
   **full check** of the tagged commit (job `check`, `make check-full`, about half an
   hour; #2040): when it fails, nothing is built or published. The fix is a normal PR
   and the next version; only after a passing reason (e.g. a download that failed) start
   it again with `gh run rerun <run id> --failed`. It fails, too, on a library older than
   the grace period, as `make release-gate` does before the tag. A manual run (a test
   build) skips the check, unless it uploads to TestFlight.

   Then it builds and publishes the GitHub Release `vX.Y.Z` with:

   | File | Content |
   |---|---|
   | `setding-X.Y.Z-android.apk` | APK for arm64 devices, signed with the release key |
   | `setding-X.Y.Z-linux-x64.tar.gz` | Linux bundle, built like `make release-linux` |
   | `setding-X.Y.Z-linux-x64.AppImage` | The same bundle as an AppImage, which updates itself (ADR-0038) |
   | `setding-X.Y.Z-windows-x64-setup.exe` | Windows installer, from which the installed app updates itself (ADR-0035) |
   | `setding-X.Y.Z-windows-x64.zip` | Windows build with the Visual C++ runtime |
   | `setding-X.Y.Z-macos.dmg` | macOS disk image to install from: `setDING.app` and a link to *Applications*, the image signed, notarised and stapled itself (#1705, ADR-0080) |
   | `setding-X.Y.Z-macos.zip` | macOS app (`setDING.app`, universal, signed with Developer ID and notarised; ADR-0072, ADR-0080), which the installed app's self update downloads |
   | `setding-server-X.Y.Z-linux-amd64.tar.gz`, `…-arm64.tar.gz` | Server bundles ([Server bundle](#server-bundle), ADR-0063) |
   | `setding-X.Y.Z-sbom.zip` | The CycloneDX SBOM of each file above (`<file>.cdx.json`; [SBOM](#sbom), ADR-0037) |
   | `UPDATES`, `UPDATES.sig` | The checksums of the AppImage and the Windows setup with their signature ([Update signing key](#update-signing-key-once-owner), ADR-0090) |
   | `SHA256SUMS` | Checksums of the files above |

   **macOS follows on its own (#2001).** GitHub's macOS runners are often not
   available, so the release is published without them. The job `macos-files`
   adds the two macOS files, their checksums and SBOMs and the full download
   table to the published release (`tool/release/add-macos-files.sh`) once the
   `macos` job is done; until then the table says that macOS follows, and the
   macOS app that its update is not ready yet. If the Apple jobs got no runner, the
   workflow [`apple-retry.yml`](../../.github/workflows/apple-retry.yml) starts
   them again every hour, for up to 7 days, as long as no newer version replaces
   the release (#2005). A job that ran and failed is not repeated: the issue *ci: the
   Apple build of vX.Y.Z is missing* opens. After a passing reason (e.g. Apple's
   notary service was down), start only what is missing, with the same tag and build
   number:

   ```bash
   gh run rerun <run id> --failed
   ```

   A release is complete only when these jobs have passed too.

   The AAB and the IPA are never among them (Google Play, TestFlight). The text
   of the release ends with a **download table**: the file for each platform
   with a direct link, then the other files in one line, right above the list
   of assets, so nobody has to read that list ([Changelog](#changelog)).

   After the GitHub Release, the job `play` uploads the same build as an AAB to
   the **internal track** of Google Play ([Google Play](#google-play), ADR-0067;
   a pre-release to the open testing track);
   a failing `play` job does not undo the GitHub Release. Promote the release in
   the Play Console once it was checked on a device.

   After the GitHub Release, the job `server-image` pushes the server image
   `ghcr.io/setding/setding-server:X.Y.Z` for amd64 and arm64 (final releases also
   as `X.Y` and `latest`), built from the same tested bundles.

   **The build must pass.** Watch it with `gh run watch`; if a job other than the
   Apple ones fails, no release is published. The job `server` builds and tests the server bundles and images
   for both architectures before anything is published (arm64 under QEMU). Fix the cause in a PR and release the next patch version; never
   move or reuse a pushed tag.
4. Update the server from the tag:

   ```bash
   make server-release            # newest tag; or VERSION=X.Y.Z
   ```

   It waits until the tag's release build has published the GitHub Release and
   refuses to deploy otherwise. It does not wait for macOS and iOS, except when the
   version's changelog section has *Update required*: then it refuses until the
   macOS files are in the release, so no Mac is locked out without an update. Then it installs the server bundle published with the
   release on production (checked against `SHA256SUMS`, a backup of the data before)
   and checks the version (`curl -s https://api.setding.app/api/setding/config` shows
   `"serverVersion":"X.Y.Z"`). From then on the server also reports
   `"latestClientVersion":"X.Y.Z"`, and the installed apps show that a new version
   is available (ADR-0036).
5. Deploy the website of the release (its documentation and *What's new*), which
   the server deploy no longer does (ADR-0063 §8):

   ```bash
   make server-site VERSION=X.Y.Z
   ```
6. For a final release, prepare the App Store version, so its build is never picked
   by hand ([App Store](#app-store)); the owner then submits it for review:

   ```bash
   gh workflow run appstore.yml -f version=X.Y.Z
   ```

The tag must equal `v` + the version in `pubspec.yaml`, otherwise the workflow fails.
Tags with a suffix (`v1.2.0-beta.1`) become pre-releases, which Obtainium skips by
default ([Pre-releases](#pre-releases)).

## Patch release from a maintenance branch

A final release is normally tagged on `main`. When a fix must reach production
while `main` already holds unreleased features (or a pre-release version), the
owner can ask for a patch release of the last final version instead
([git workflow](git-workflow.md), section 10; first done for 0.25.1, #1530):

1. Merge the fix to `main` as usual, with its regression test.
2. Create the maintenance branch from the last final tag and cherry-pick the fix:

   ```bash
   git push origin 'vX.Y.Z^{commit}:refs/heads/release/X.Y.x'
   git worktree add -b chore/<issue>-release-X.Y.Z+1 .worktrees/<dir> origin/release/X.Y.x
   git cherry-pick -x <squash commit of the fix on main>
   ```

   The push creates the branch; from then on the ruleset of `main` holds for
   it too (PR required, no force push, no deletion; [git workflow](git-workflow.md),
   section 12).

3. Release PR with base `release/X.Y.x`: version, changelog section and "What's
   new" entry as for any release. **The dependency check of the gate is strict**
   (the PR changes `pubspec.yaml`), so libraries released since the last tag are
   upgraded on the branch too (`make upgrade`) and listed under *Changed*.
   Screenshots are rendered again only if something visible changed.
4. `make release-gate` in the branch's worktree, squash merge, then tag the
   maintenance branch and push the tag; the release workflow, `make server-release
   VERSION=…` and `make server-site VERSION=…` work as for a tag on `main`: all
   three take a tag only if it is on `origin/main` or on a branch `origin/release/*`
   (`tool/release/tag-on-release-branch.sh`).
5. Carry the changelog section (in version order, below a newer pre-release), its
   link and the "What's new" entry over to `main` in a PR. The changelog check
   accepts a final release dated after a newer pre-release for this case.

A pre-release of the next version that is already published stays the newer
version. The fix must already be on `main`, so the next release contains it.

## Pre-releases

A pre-release tries a version on devices before Google Play and production
(ADR-0069). It is a tag `vX.Y.Z-<pre>` such as `v1.3.0-beta.1` or `v1.3.0-rc.1`:

1. Merge a `chore(release): v1.3.0-beta.1` PR like for a release: `version:
   1.3.0-beta.1` in `app/pubspec.yaml` and a `## [1.3.0-beta.1]` section in
   `CHANGELOG.md` (the workflow checks it), and its notes as `"1.3.0-beta.1"` in
   `app/assets/whats_new.json` (see [What's new in the app](#whats-new-in-the-app)).
2. Tag and push it: `git tag -s v1.3.0-beta.1 -m "setDING 1.3.0-beta.1" && git push
   origin v1.3.0-beta.1`. The Release workflow publishes a **GitHub pre-release**
   with all assets and uploads its AAB to Google Play's **open testing** track,
   which reaches the testers after Google's review (no promotion needed); the iOS build goes
   to TestFlight like a final release's ([iOS and TestFlight](#ios-and-testflight)).
3. Deploy its server to the **test server**: `make server-release
   VERSION=1.3.0-beta.1` (staging is the default for a pre-release; production
   refuses it). Without `VERSION`, production always gets the newest final tag.
4. Install it with Obtainium: in the app's entry, switch on **Include
   prereleases**. The final release of the version updates it later (it has a
   higher build number).

The GitHub apps of a pre-release (and its iOS build) use
**`https://api.setding.dev`** as their default server (`SETDING_SERVER_URL`).
Its **Google Play** bundle does not: open testers on Play use the production
server, which may not know the pre-release's new features yet (the app says so
when the server is older than itself, #1947). An installation that is already signed in keeps
the server of its session, so updating from a release to a pre-release (and
back) neither signs out nor switches servers; to test the pre-release server,
choose `api.setding.dev` in the settings. Its update check and minimum version
(ADR-0029, ADR-0036) come from that server.

### Secrets of the release

The signing keys and the store accounts (the Android release key, the Google
Play upload key and service account, the App Store Connect API key, the
Developer ID certificate) are secrets of the GitHub environment **`release`**,
not of the repository (#1765). GitHub hands them only to a job that names the
environment (`environment: release`), and the environment allows only runs on
`main`, on a maintenance branch `release/*` and on a tag `v*` (Settings →
Environments → release → Deployment branches and tags). A branch that changes
the workflow therefore cannot read them.

- A new secret goes into the environment: `gh secret set <name> --env release`.
- The key of the app updates is the exception: it has an environment of its own
  ([Update signing key](#update-signing-key-once-owner)).
- A job that reads a secret names the environment;
  `tool/test_release_environment.py` fails otherwise.
- **A signed test build runs from `main`** (or a maintenance branch): on any
  other branch the jobs that sign (`android`, `macos`, `ios`) are refused by
  the environment and fail, while `linux`, `windows` and `server` build.

### Build numbers and test builds

The build number (Android `versionCode`, shown in the settings as `0.8.0 (42)`) is the
Release workflow's run number. Releases and test builds share this counter, so every
build that leaves CI has its own number, and a later build always has a higher one.
It is never written to `pubspec.yaml`. Failed runs leave gaps; that does no harm.

A **test build** during development is a manual run (GitHub → Actions → Release → Run
workflow, or `gh workflow run Release --ref <branch>`). It builds the same files as
workflow artifacts named `setding-X.Y.Z-buildN-…`, without publishing a release.
Only a run from `main` or a maintenance branch is signed
([Secrets of the release](#secrets-of-the-release)).
Local builds (`make apk`, `make release`) have no meaningful build number.

**No build caches:** the jobs of `release.yml` restore no GitHub Actions cache (Flutter
SDK, pub, Gradle). A tag build could restore the caches written on `main`, and every
workflow that runs there can write them, also the nightly check, which runs code of npm
packages for the website. The builds take a few minutes longer for it.
`tool/test_release_environment.py` fails when a job uses a cache.

## Changelog

[`CHANGELOG.md`](../../CHANGELOG.md) follows
[Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/), newest version first.
**The section of a version is the text of its GitHub Release:** the `publish` job of
`release.yml` publishes it with `tool/release/changelog.py notes --downloads X.Y.Z`
(the changes, the compare link, then the download table) instead of GitHub's generated
notes, so the two never differ. The table is written by the tool
(`APP_DOWNLOADS`, `OTHER_DOWNLOADS`), not kept in `CHANGELOG.md`; a new or
renamed release file changes it there (`tool/test_release_assets.py` compares it
with the workflow). A fix to the text of a published release is made in
`CHANGELOG.md` and copied to the release:

```bash
tool/release/changelog.py notes --downloads X.Y.Z | gh release edit vX.Y.Z --notes-file -
```

For a release up to v0.28.0-beta.1, leave out `--downloads` or check the links:
its SBOMs are single files, it has no `…-sbom.zip`.

The release PR writes the section; feature PRs do not touch the changelog (parallel
PRs would conflict in it):

1. `make changelog` drafts it from the commits since the last tag, grouped by
   category (`feat` → *Added*, `fix` → *Fixed*, `perf`/`refactor`/dependency
   upgrades/breaking commits → *Changed*) with PR links; commits that are probably
   not relevant to users are listed in a comment.
2. Rewrite it for users: one entry per user-visible change in plain words, related
   PRs merged into one entry, ADR and PR references kept. Leave out what users and
   server operators do not notice (proposed ADRs, docs of the development process,
   tests, CI and build changes, `chore(release)`). Website changes count when they
   are new user documentation.
3. Add it below `## [Unreleased]` (if any) as `## [X.Y.Z] - YYYY-MM-DD` (release
   date), with the link `[X.Y.Z]: https://github.com/setDING/setDING/compare/vPREV...vX.Y.Z`
   at the end of the file.

Categories, in this order, only those with entries: *Update required* (setDING-specific,
see [Version numbers](#version-numbers)), *Added*, *Changed*, *Deprecated*, *Removed*,
*Fixed*, *Security*. Incompatible changes start with `**Breaking:**`.

`make check` validates the format and requires a section for the version in
`app/pubspec.yaml`, so a version bump without a changelog section fails the test
gate; the release workflow checks the same before it builds.

## What's new in the app

After an update the app offers short notes about the new version once, in the app
language (ADR-0041). They live in [`app/assets/whats_new.json`](../../app/assets/whats_new.json)
and are written by the release PR together with the changelog section:

```json
"X.Y.Z": {
  "de": ["Kurzer Satz für Benutzer."],
  "en": ["Short sentence for users."]
}
```

- **One line per feature:** a line is about exactly one change, in one short sentence
  (a second one only to explain the same change). Never put independent changes on one
  line, neither as two sentences nor joined by "and", a comma or a semicolon; two
  changes to the same screen are still two lines.
- **Only the most important features, at most 7 lines**, fewer for a small release. Leave
  the others out instead of merging lines: *All changes* in the dialog opens the full
  changelog. Most important first: Google Play shows only the lines that fit into 500
  characters.
- Write for band members: what they can do now, in plain words, without PR or ADR
  references and without changes they do not notice.
- The same number of notes in de-CH (no "ß") and en.
- An empty list (`"de": [], "en": []`) on purpose says nothing, e.g. for a patch
  without user-visible changes.
- A pre-release has its own entry under its full version (`"X.Y.Z-beta.1"`): what
  is new since the version before it (the last final release or the pre-release
  before). Only the apps of pre-releases show it, and Google Play's open testing
  track as its *What's new*; the website skips it. The entries of pre-releases stay in the file, and the final release writes
  its own entry `"X.Y.Z"` for everything since the last final release.

`make check` (`app/test/whats_new_test.dart`) fails when the version in
`app/pubspec.yaml` (also a pre-release) has no entry or the entries break these rules.

The website shows the same notes on its news page (https://setding.app/news/) and
the newest version in its header ([website](website.md#news-page-and-version)); it
is updated by `make server-site VERSION=X.Y.Z`.

## Version numbers

setDING uses Semantic Versioning for the whole product (ADR-0028). The rules are
about whether devices still work with the server:

| Bump | When |
|---|---|
| **Major** | Clients of the previous major version no longer work correctly with the server or data; all devices of a band must update |
| **Minor** | New features that older clients of the same major version tolerate (new fields they ignore, automatic local migrations) |
| **Patch** | Fixes only, nothing new and nothing incompatible |

Before 1.0.0, a minor bump also covers incompatible changes. Take the highest bump
implied by the commits since the last tag (`git log --oneline vLAST..`): `feat` →
minor, `fix`/`perf` → patch, a breaking commit (`!`) → major (minor before 1.0.0).
When devices must be updated, start the changelog section with an
**`### Update required`** category. The server is deployed from `main`, so a server change must not break
released clients of the current major version.

### Releases that require an update

The server refuses apps older than `MIN_CLIENT_VERSION` in
`server/pb_hooks/lib/compat.js` with HTTP 426, and the app asks for an update
(ADR-0029). For a release with an incompatible change:

1. The PR with the incompatible change raises `MIN_CLIENT_VERSION` to the coming
   release version (e.g. `1.0.0`).
2. Tag the release and wait until the GitHub Release is published, so the new APK
   and packages can be downloaded (Obtainium).
3. Only then deploy the server with `make server-release`, which waits for the
   build and the GitHub Release itself. Deploying first would lock every band out
   before an update exists.

## Android release key (once, owner)

Android only installs updates signed with the same key, so all releases use one
release key stored in the secrets of the environment `release`
([Secrets of the release](#secrets-of-the-release)). The owner creates it once:

```bash
make android-keystore
```

This writes `~/.local/share/setding/android-release.jks` and a `key.properties`
next to it (override the path with `ANDROID_KEYSTORE=…`), and sets the secrets
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and
`ANDROID_KEY_PASSWORD` of the environment with `gh`. **Back up both files** (e.g. in a password
manager): if the key is lost, installed apps can no longer be updated. Never commit
them; `key.properties` and `*.jks` are ignored by git.

To sign a local `make apk` with the release key, copy that `key.properties` to
`app/android/key.properties`. Without it, local builds use the machine's debug key;
such an APK cannot be updated by a release APK (uninstall first).

## Update signing key (once, owner)

The job `sign-updates` signs the checksums of the Windows setup and the AppImage
(`UPDATES`, ADR-0090), before `publish`: without a signature that the app accepts,
no release is published. Its key is the secret `UPDATE_SIGNING_KEY` of the GitHub
environment `update-signing`, which only tags `v*` may use. The owner creates it once:

```bash
make update-keygen
```

This writes the private key to `~/.local/share/setding/update-signing-key.pem`
(override the path with `UPDATE_SIGNING_KEY_FILE=…`), creates the environment with the
secret and adds the public key to `app/lib/update/update_keys.dart`; commit that file.
**Back up the private key** (e.g. in a password manager): GitHub does not show it
again, and without it the installed apps cannot update themselves any more.

**Changing the key**, also when it may have leaked:

1. Move the old key file aside and run `make update-keygen`. It adds the new public key
   next to the old one and replaces the secret.
2. Put the old key back into the secret for one more release, so the installed apps
   accept it: `gh secret set UPDATE_SIGNING_KEY --env update-signing < <old key file>`.
3. After that release, set the secret to the new key. A later release removes the old
   public key.

## Installing on Android with Obtainium

1. Install [Obtainium](https://github.com/ImranR98/Obtainium) (from its GitHub
   releases or F-Droid).
2. In Obtainium: **Add app** → source URL `https://github.com/setDING/setDING` → **Add**.
3. Install setDING from there. Obtainium checks the GitHub Releases for new
   versions and offers the update.

An app installed earlier with `make apk` (debug key) must be uninstalled first.

## Google Play

Google Play delivers the same app `app.setding` as the APK of the GitHub Release
(ADR-0067). Play App Signing re-signs the AAB with the **release key**, so Play
installs and Obtainium installs update each other and the App Links keep one
fingerprint (`SETDING_ANDROID_CERT_SHA256`).

The `android` job builds the AAB `setding-X.Y.Z-android.aab` (arm64, same build
number) after the APK, signed with the **upload key**; the `play` job uploads it
on tag builds to the internal track (a pre-release to the **open testing** track,
`beta` in the API, ADR-0069) with the version's notes from
`app/assets/whats_new.json` as *What's new* (de-DE and en-US like the listing in `docs/store/play/`, cut to 500
characters, a generic text when the version has none; `tool/release/play_notes.py`).
Manual test builds build the AAB too (when the upload key is set) but upload
nothing; beta and itest builds are never uploaded. A pre-release's AAB is built
without the staging server of its GitHub builds, so it defaults to production. The AAB is not a GitHub Release
asset.

### Setting up (once, owner)

1. **Upload key:**

   ```bash
   make android-upload-keystore
   ```

   writes `~/.local/share/setding/play-upload.jks` (override with
   `ANDROID_UPLOAD_KEYSTORE=…`), `upload-key.properties` and
   `upload-certificate.pem` next to it, and sets the secrets
   `PLAY_UPLOAD_KEYSTORE_BASE64`, `PLAY_UPLOAD_KEYSTORE_PASSWORD`,
   `PLAY_UPLOAD_KEY_ALIAS` and `PLAY_UPLOAD_KEY_PASSWORD`. Back up the keystore
   and its properties; Google support can reset a lost upload key.
2. **Create the app** in the Play Console with the package name `app.setding`.
3. **Play App Signing with the release key** (*Test and release → App integrity →
   Play App Signing*, choose to use your own key, *Export and upload a key from
   Java keystore*): download `pepk.jar` and Google's encryption key, then

   ```bash
   java -jar pepk.jar --keystore=$HOME/.local/share/setding/android-release.jks \
     --alias=setding --output=setding-release-key.zip --include-cert \
     --rsa-aes-encryption --encryption-key-path=encryption_public_key.pem
   ```

   and upload `setding-release-key.zip` together with `upload-certificate.pem`.
   Never let Google generate the app signing key: Play and Obtainium installs
   would no longer update each other. Afterwards the app signing certificate's
   SHA-256 in *App integrity* must equal the fingerprint of the release key.
4. **First release by hand:** run a test build with the upload key
   (`gh workflow run release.yml --ref main`), download the `play` artifact and
   upload the AAB to the internal track in the Play Console. The API cannot create
   the app's first release.
5. **Service account** (after step 2: the app must exist to grant access to it).
   The `play` job signs in with it instead of a person. No link between a Google
   Cloud project and the Play developer account is needed any more (the former
   *API access* page of the Play Console is gone).
   1. In the [Google Cloud console](https://console.cloud.google.com), with the
      Google account of the Play Console, create a project (e.g. `setding-play`;
      free, only a container for the service account).
   2. *APIs & Services → Library*: enable the **Google Play Android Developer
      API**.
   3. *IAM & Admin → Service accounts → Create service account*, e.g.
      `play-upload`; skip the roles and user access (it needs no Google Cloud
      roles). Copy its address
      (`play-upload@setding-play.iam.gserviceaccount.com`).
   4. On the service account: *Keys → Add key → Create new key → JSON*. The
      downloaded file is its password. In a Google Workspace organization the
      policy `iam.disableServiceAccountKeyCreation` may forbid keys.
   5. In the Play Console, *Users and permissions → Invite new users*: the
      service account's address, under *App permissions* only setDING with only
      **Release apps to testing tracks** (promotion to production stays with the
      owner), no account permissions. A service account does not have to accept the
      invitation; the permission can take a few hours to apply (until then the
      API answers "The caller does not have permission").
   6. Store the key and then remove the downloaded file (keep a copy with the
      other keys):

      ```bash
      gh secret set PLAY_SERVICE_ACCOUNT_JSON --env release < ~/Downloads/setding-play-xxxxxxxx.json
      ```

6. While the app is still a **draft** in the Play Console (before its first
   review), Play only accepts draft releases: set
   `gh variable set PLAY_RELEASE_STATUS --body draft` and delete the variable
   (`gh variable delete PLAY_RELEASE_STATUS`) once the app is reviewed. A draft
   release is rolled out by hand in the Play Console (*Review release → Start
   rollout*).

Personal developer accounts must also run a closed test with at least 12 testers
for 14 days before they may publish to production; see #1142 for the listing and
policy forms.

`googlePlayListed` in `website/src/google-play.ts` shows the Google Play section
of the installation page (Google Play first, Obtainium second); it is `true`
since the app is in production (#1951). Set it to `false` only if the app leaves
Google Play.

## Testing a local build next to a release (Android)

```bash
make android-install
```

builds the working tree and installs it on the USB-connected device (USB debugging
on) as **setDING Beta** with its own application ID `app.setding.beta`, then starts
it. It is a separate app next to the release from Obtainium: its own data, sign-in
and settings, so the release installation stays untouched. Running it again updates
the beta in place. `DEVICE=<id>` picks a device when several are connected (`adb
devices`), `BETA_MODE=debug|profile` builds another mode (default `release`).

Settings → About shows the beta's version with `beta` and the commit it was built
from instead of the build number, e.g. `0.16.0 (beta, 39f2c1b)`, with `-dirty`
after the commit when the working tree had uncommitted changes. A local build has
no build number (Android falls back to 1); a release shows the number of its
release workflow run, e.g. `0.16.0 (30)`. The diagnostic log starts with the same line.
The make target passes the commit as `--dart-define=SETDING_BUILD_COMMIT=…`; the
version sent to the server and used for "What's new" stays the plain version from
`pubspec.yaml`, so update checks work as in a release.

The beta is switched on by the environment variable `SETDING_ANDROID_BETA=1`
(`app/android/app/build.gradle.kts`); `make apk` and the CI release builds don't
set it. Invitation links over `https://api.setding.app/invite/…` open only the
release app automatically (the server's App Links file names `app.setding`); in the
beta, use the invitation page's open button (`setding://`, Android then asks which
of the two apps) or paste the link under "Bands → Join". Remove the beta with
`adb uninstall app.setding.beta`.

## Windows

The release contains the installer `setding-X.Y.Z-windows-x64-setup.exe` (Inno
Setup, `app/windows/installer/setding.iss`, ADR-0035) and the portable zip. The
setup installs per user without administrator rights and updates an existing
installation in place. The installed app learns about a newer release from the
update check (`latestClientVersion`, ADR-0036) and installs it after a tap: it
downloads `setding-X.Y.Z-windows-x64-setup.exe` from the release of the tag
`vX.Y.Z`, checks it against that release's signed `UPDATES` (ADR-0090) and runs it silently. So
every release must contain the setup, `UPDATES` **and** `UPDATES.sig` under these names (the
`publish` job does both), and the server is deployed from the tag only after the
release exists (`make server-release` checks this).

Nothing is code-signed, so Windows SmartScreen warns when the downloaded setup (or
the zip's `setding.exe`) is first started ("More info" → "Run anyway"). Updates from
inside the app do not trigger the warning.

To try the setup before a release, start a test build
(`gh workflow run release.yml --ref <branch>`) and download the `windows` artifact
from the run. Never change the `AppId` in `setding.iss`: it identifies the
installation that updates replace.

## macOS

The release contains `setding-X.Y.Z-macos.zip` with `setDING.app`, a universal
build (arm64 and x86_64) of the `macos` job on the image `xcode-27` (ADR-0072),
and the disk image `setding-X.Y.Z-macos.dmg` with the same app and a link to
`/Applications`, which people install from (#1705). The installation page and
the download table of the release text name the disk image; the zip is for
the self update (below) and must keep its name.

**Signing and notarisation (ADR-0080, #1654).** The job archives the app
signed ad hoc with the hardened runtime (`ENABLE_HARDENED_RUNTIME=YES` on the
command line, not in the project, so the ad-hoc builds stay as they are), then
`xcodebuild -exportArchive` signs it with the team's **Developer ID
Application** certificate (`app/macos/ExportOptions.plist`, method
`developer-id`). The certificate and its key come from the secrets as a
`.p12` and live in a keychain of their own for the length of the job. The job
checks the team's signature and the timestamp on the app and every framework
and the hardened runtime on the app (it applies to the process; the
frameworks of the build hooks are signed without it), sends a zip to Apple's notary service (`notarytool
submit --wait` with the App Store Connect API key; the notary log is printed
when the app is not accepted), **staples** the ticket to the bundle and asks
Gatekeeper (`spctl --assess`). Only then are the published zip, its SBOM and
`SHA256SUMS` made, so a downloaded app starts with a double click, also
offline. Releases up to 0.27.1 were signed ad hoc: there Gatekeeper refuses
the first start until the user clicks *Open Anyway* in *System Settings →
Privacy & Security*.

**The disk image (#1705).** From the stapled app the job makes the disk image
(`hdiutil create`, HFS+, compressed): `setDING.app` and a link to
`/Applications`, so Finder shows the familiar window to drag the app into.
It signs the image with the same certificate (`codesign --timestamp`), sends it
to the notary service as well, staples the ticket to it and asks Gatekeeper
(`spctl --assess --type open`). It then mounts the image and checks the link,
the app's signature and its ticket. `tool/release/macos-notarise.sh` submits
both the zip and the image. Without the certificate the image is not signed.
The image has an SBOM of its own, made from the zip's contents (`--contents`).

The job waits 30 minutes for the notary service. Apple looks longer at the
first submissions of a team (hours, seen in the test runs of #1654); the job
then fails with the submission's ID, and a later run takes minutes. On a Mac,
`xcrun notarytool info <id>` and `xcrun notarytool history` (with `--key`,
`--key-id`, `--issuer` of the API key) show what became of a submission.

Without the certificate in the secrets (a fork) the job builds as before,
signed ad hoc and not notarised, and says so in a warning; with the
certificate but without one of the other secrets it fails. The nightly and
branch builds of `ios.yml` are always ad hoc.

**Setting up (once, owner).** A cloud-managed certificate like on iOS is not
possible: the API key is refused for Developer ID certificates (test run of
#1654), and only the **account holder** can create one.

1. Create a key and a certificate signing request on your own machine (the
   key never leaves it except inside the `.p12`):
   `openssl genrsa -out developer-id.key 2048` and
   `openssl req -new -key developer-id.key -out developer-id.csr -subj "/CN=setDING Developer ID"`.
2. [developer.apple.com → Certificates](https://developer.apple.com/account/resources/certificates/add)
   → *Developer ID Application*, profile type *G2 Sub-CA*, upload
   `developer-id.csr`, download `developerID_application.cer`.
3. Pack both into a `.p12` with a new password:
   `openssl x509 -inform DER -in developerID_application.cer -out developer-id.pem` and
   `openssl pkcs12 -export -legacy -inkey developer-id.key -in developer-id.pem -out developer-id.p12`
   (`-legacy`: the keychain of macOS does not read the newer encryption of
   OpenSSL 3).
4. Store the secrets in the environment `release` (`gh secret set <name> --env release`), then keep the `.p12` and its password in the
   password manager and delete the other files:

   | Secret | Content |
   |---|---|
   | `MACOS_DEVELOPER_ID_P12_BASE64` | `base64 -w0 developer-id.p12` |
   | `MACOS_DEVELOPER_ID_P12_PASSWORD` | The password of the `.p12` |

   The job also uses the App Store Connect secrets of
   [iOS](#setting-up-once-owner-1) (API key for the notary service, team ID).

The certificate is valid for five years; apps signed before it expires keep
running, since the signature carries a timestamp. Renew it the same way before
then. A leaked key is revoked in the developer portal (this also blocks the
apps signed with it, so ask Apple first).

After the first start the app updates itself from
the update hint (*Install*, #1349): it downloads `setding-X.Y.Z-macos.zip` of
the release, checks it against `SHA256SUMS` and swaps the contents of its
bundle, so every release must contain the zip under this name. An app that may
not write to its bundle links to the release page instead.

**Who signed the update (ADR-0080, #1655).** Before the swap the app checks the
unpacked update with `codesign --verify --deep --strict`. An app signed with
Developer ID reads its own team from its signature (`codesign -dvv`) and adds
the requirement that the update is signed with a Developer ID certificate of
the same team (`-R`), so it takes no update that is signed ad hoc or by anybody
else, even with matching checksums. The team is not written into the code: a
fork signed by another team requires that team. An app signed ad hoc (releases
up to 0.27.1, test builds) checks only that the signature is intact, which
lets it update to the first signed release. The `macos` job runs this check
with the real tools on the signed app
(`app/test/macos_self_update_test.dart`).

To try it before a release, start a test build
(`gh workflow run release.yml --ref <branch>`; `-f macos_only=true` skips the
other platforms and the SBOM check) and download the `macos` artifact,
or the nightly build of `ios.yml` ([apple-builds.md](apple-builds.md)).

## iOS and TestFlight

iOS reaches the testers through **TestFlight** (ADR-0073). The `ios` job of the
Release workflow (image `xcode-27`) archives the app without signing, then
`xcodebuild -exportArchive` signs it with **automatic signing**: the App Store
Connect API key lets Xcode create a cloud-managed distribution certificate and
the App Store profile, so no certificate or profile is kept anywhere
(`app/ios/ExportOptions.plist`). The job checks the signature and the build
number and **validates** the IPA with App Store Connect (`altool
--validate-app`) in every run, test builds included. The `testflight` job
uploads it (`altool --upload-app`):

- a tag (pre-release and final release) after the GitHub Release exists;
- a manual run only with the input `testflight`:
  `gh workflow run release.yml --ref <branch> -f testflight=true`; it uses the
  production server by default, like every test build.
  `-f ios_only=true` skips the other platforms (and the SBOM check), for a
  quick TestFlight test.

The IPA is a workflow artifact (`ios`), not a GitHub Release asset. The build
number is the Release workflow's run number, as on every platform; a
pre-release and its final release share the version (`1.3.0`; Apple takes
only `X.Y.Z`, so the workflow drops the suffix), the build number tells them
apart. From April 2027 App Store Connect takes only uploads built with the
iOS 27 SDK (ITMS-90725), so the Apple jobs run on GitHub's image `xcode-27`
(Xcode 27) instead of `macos-latest`
([apple-builds.md](apple-builds.md#runner-image)). After the upload, App Store Connect processes the
build (a few minutes up to an hour) and mails the owner if something is wrong
with it (for example a missing usage description, ITMS-90683).

**Handing a build to the testers:** for every tag the job `testflight-testers`
([`testflight_release.py`](../../tool/release/testflight_release.py), #2168)
waits up to 90 minutes until Apple has processed the build. Then it fills
*What to Test* (a text that is there already stays), has the testers notified,
submits the build for Beta App Review when it needs one and adds it to the group
of external testers: *setDING testers*, or the name in the repository variable
`TESTFLIGHT_GROUP`. The first build of every version goes through Beta App Review
(about a day), with the demo account on the test server; later builds of the same
version do not. TestFlight builds expire after 90 days.

*What to Test* is the version's notes in `app/assets/whats_new.json`, in the
languages of the app's TestFlight page (German, English). They cover all
platforms, so when some of them tell nothing to people on an iPad (Android,
Windows or Linux only) or the testers should try something in particular, the
release PR adds an own text to
[`testflight_notes.json`](../../tool/release/testflight_notes.json), in the same
format under the same full version.

No other job waits for this one. When it fails, `apple-retry.yml` opens an issue;
Apple reviews one build of a version at a time, so a pre-release right after
another can be refused until the first is reviewed. Repeat it, or only look at a
build:

```bash
gh workflow run testflight.yml -f version=X.Y.Z-beta.N -f build=<build number>
```

```bash
gh workflow run testflight.yml -f version=X.Y.Z-beta.N -f build=<build number> -f check_only=true
```

The build of a manual run is handed out by the owner in App Store Connect (the
app → *TestFlight* → the build), or with this workflow.

### App Store

A pre-release and its final release are both in App Store Connect as version
`X.Y.Z`, so the build of an App Store version is **never picked by hand**
(#1641: version 0.27.0 went out with the build of 0.27.0-beta.1, which talks
to the test server). Once the job `testflight` of the final tag's release build
passed (macOS may still be missing, #2144):

```bash
gh workflow run appstore.yml -f version=X.Y.Z
```

The workflow [`appstore.yml`](../../.github/workflows/appstore.yml) takes the
build number from the Release workflow run of the tag `vX.Y.Z`, creates the
App Store version `X.Y.Z` if it does not exist, attaches that build and fills
the "What's New" texts (German, English) from `app/assets/whats_new.json`
([`appstore_version.py`](../../tool/release/appstore_version.py)) that are empty
or still the text App Store Connect copied from the previous version (#1700); a
text written by hand stays. It refuses
a version with a suffix, a build that is still processing or expired, and a
version whose build can no longer be changed. **It does not submit:** the owner
checks the version in App Store Connect and submits it for review there.

```bash
gh workflow run appstore.yml -f version=X.Y.Z -f check_only=true
```

only reports the build the version has, and fails unless it is the one of the
final release: run it before the version is released (for example while it
waits for review). The build of a released version cannot be replaced; a wrong
one is fixed with the next patch version.

### Setting up (once, owner)

#1350: Apple Developer Program (team `LCZ5XZ7487`), the App ID `app.setding`
(no capabilities), the app in App Store Connect, a team API key (role
*Admin*, see ADR-0073) and the secrets of the environment `release`:

| Secret | Content |
|---|---|
| `APP_STORE_CONNECT_API_KEY` | Content of the `.p8` file |
| `APP_STORE_CONNECT_API_KEY_ID` | Key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID |
| `APPLE_TEAM_ID` | Team ID |

Like the Google Play secrets they are secrets of the environment `release`
([Secrets of the release](#secrets-of-the-release)): forks do not get them,
and only maintainers start the workflow. Revoking the key in App Store
Connect stops the uploads, not the installed builds.

**The app's Info.plist** declares `ITSAppUsesNonExemptEncryption = NO` (only
HTTPS; no export compliance question per build) and a usage description for
every protected API a plugin links, also unused ones. A new plugin
that links such an API needs its text in the same PR, or the upload fails.

**The update hint** is off on iOS (ADR-0036): TestFlight and the App Store
update the app.

## SBOM

Every release file gets a CycloneDX SBOM (`<file>.cdx.json`, ADR-0037); the
GitHub Release carries all of them as one archive, `setding-X.Y.Z-sbom.zip`
(the workflow artifacts keep the single files). It names `setDING`, the release version and the SHA-256 of exactly
that file, and lists only what the file ships: the Dart packages compiled into
the app, packages with bundled assets, the platform's plugins, native libraries
of build hooks (SQLite, PDFium, …), the Flutter version, on Android the Gradle
release dependencies, on Windows the Visual C++ runtime (and Inno Setup in the
setup), on macOS the frameworks of the build hooks (symbolic links in the zip are
skipped), in the AppImage its runtime (with libfuse). Licences come from pub.dev and the Maven POMs.

The generator is the Dart tool in [`tool/sbom`](../../tool/sbom) (tests in
`make check`). Each build job of `release.yml` runs `tool/sbom.sh generate` and
`tool/sbom.sh check` (name, version, hash); the `sbom` job validates all SBOMs
with cyclonedx-cli (`tool/sbom/validate.sh`). The build needs pub.dev and the
Gradle plugin portal.

Locally:

```bash
make sbom          # Linux release (tar.gz, AppImage) with its SBOMs, validated
tool/sbom.sh check --sbom <file>.cdx.json --artifact <file> --version X.Y.Z
```

For another platform, build with
`--extra-gen-snapshot-options=--print-instructions-sizes-to=<abs. path>` and run
`tool/sbom.sh generate --platform android|windows-x64 --app app --artifact <file>
--instruction-sizes <path>` (Android also `--gradle-bom`, see the Android job).

When the tool stops (a package without a licence, an unknown licence, a shipped
package missing from `pubspec.lock`, a native library missing from the file), fix
the cause or extend the tool deliberately; never drop the check.

Vulnerabilities and licences are evaluated on GitHub (Dependabot, dependency
review; ADR-0037).

**Server bundles and image** (ADR-0063): the `server` job runs
`tool/server-dist/sbom.sh <main.dart.js.map> <bundles…>`, which writes
`<bundle>.cdx.json` with `tool/sbom.sh generate-server`: the web client's Dart
packages from the source map of its `main.dart.js` (built with
`WEB_SOURCE_MAP`, the map is not shipped), its asset packages and
`sqlite3.wasm`, PocketBase with the SHA-256 of its binary, the Go modules of its
build information (`go version -m`, licences from deps.dev) and the Go runtime,
and Flutter. The `server-image` job writes the image's SBOM with `tool/sbom.sh
generate-image` (both bundles' SBOMs and the distroless base, identified by the
image digest), checks and validates it and attests it to the image on ghcr.io
(`actions/attest` with `sbom-path`, without a storage record in the
organization's Linked Artifacts, #1345); check it with
`gh attestation verify oci://ghcr.io/setding/setding-server:X.Y.Z --owner setDING
--predicate-type https://cyclonedx.org/bom`. The `server` job needs Go and deps.dev
in addition.

## Server bundle

The server is released as a bundle per architecture (ADR-0063):
`setding-server-<version>-linux-<arch>.tar.gz` with the pinned PocketBase, the
hooks (stamped with the version), the migrations, the web client in `pb_public`,
`VERSION` and `LICENSES/`, plus a `SHA256SUMS` file. Build it locally with

```bash
make server-bundle
```

into `build/server-dist/` (`ARCH=arm64` for the other architecture, `WEB_DIR=<dir>`
to bundle an existing web build instead of building one). The release workflow
builds, tests and publishes it. `server/test/bundle_test.dart` builds a
bundle and starts it as it is and with the example systemd unit
of the self-hosting docs ([operations tests](operations-tests.md)).

## Server image

The Docker image (ADR-0063) is built from a bundle on a distroless base
(`tool/server-dist/Dockerfile`, non-root user 65532, `pb_data` as a volume,
`HEALTHCHECK` with `pocketbase healthcheck`):

```bash
make server-image
```

builds a bundle for this machine and the image `setding-server:<version>`
(`BUNDLE=<.tar.gz>` to package an existing bundle, `IMAGE=<name:tag>` for another
name). The release workflow builds it for amd64 and arm64 and pushes it to
ghcr.io. `server/test/image_test.dart` starts it with the example compose file
of the self-hosting docs ([operations tests](operations-tests.md)).

**Once, after the first release with an image (owner):** the package
`setding-server` on GitHub is private when it is first pushed. Make it public
(GitHub → Packages → setding-server → Package settings → Change visibility), so
self-hosters can pull it without signing in.

## Server release test

`tool/server-dist/release-test.sh` builds the server artifacts of a release and
tests exactly those, so nothing about them is tested by hand. Per architecture
(`ARCHS`, default this machine's):

1. the bundle (`build-bundle.sh`) and the image built from it (`build-image.sh`);
2. the previous release (the newest final tag that does not contain `HEAD`):
   its bundle from the GitHub Release, or built from the tag's source when that
   release has none (`previous-bundle.sh`), and its image from ghcr.io, or
   built from that bundle;
3. `server/test/bundle_test.dart`, `image_test.dart` and `upgrade_test.dart`
   against these artifacts (`SETDING_TEST_BUNDLE`, `SETDING_TEST_IMAGE`,
   `SETDING_TEST_PREVIOUS_BUNDLE`, `SETDING_TEST_PREVIOUS_IMAGE`). The upgrade
   test writes data with the previous release (a band, a song, a PDF), updates
   as the docs describe (the bundle link switched, the image tag changed) and
   checks that the new release serves and changes it.

It needs Docker; another architecture needs QEMU (binfmt) and `docker buildx`.
`make release-gate` runs it for this machine, the release workflow for amd64
and arm64.

**No image of the release build comes from Docker Hub** (#1832), which refused
the GitHub runners during the release of 0.30.0: the base of the Linux release
image comes from `public.ecr.aws/docker/library` (Amazon's copy of the Docker
Official Images), QEMU and BuildKit from `mirror.gcr.io` (Google's mirror of
Docker Hub; `BINFMT_IMAGE` and `BUILDKIT_IMAGE` in `release.yml`), all pinned
by digest. `tool/test_release_images.py` refuses an image from Docker Hub.

## Linux (local)

```bash
make release
```

The result is `app/build/setding-<version>-<commit>-linux-x64.tar.gz`, the same
bundle as `….AppImage` and an SBOM for each (`….cdx.json`; `make release-linux`
does the same; it needs pub.dev for the SBOMs' licences). It is built from the **committed** state
(`HEAD`); commit first, uncommitted changes only print a warning and are not included.

### Requirements

Docker (`DOCKER=podman` works too). make builds a local image
`setding-release-linux:<flutter-version>` from `tool/release/linux.Dockerfile`
(Debian bookworm, pinned by digest, with Flutter and the Linux build dependencies; Docker's cache
reuses it until the file or `FLUTTER_VERSION` changes) and
runs `flutter build linux --release` in it. Pub packages are cached in the Docker
volume `setding-release-pub-cache`. CI runs the same target.

### Why a container

A binary linked on the development machine (CachyOS with `znver4` repositories) is
marked as requiring x86-64-v4 and does not start on CPUs without AVX-512 ("CPU ISA
level is lower than required"). The Debian container links against a baseline glibc.
`tool/release/check-isa.sh` fails the build if any file in the bundle requires more
than x86-64-v2; it can also check any bundle by hand:

```bash
tool/release/check-isa.sh app/build/linux/x64/debug/bundle
```

### Installing

Unpack the archive on the target machine and run `setding` in the unpacked folder.
Requires GTK 3 and libsecret, which desktop distributions include.

To add setDING to the application menu, run `./install-desktop-entry.sh` in the
unpacked folder once (again after moving the folder; `--uninstall` removes it). It
installs a desktop entry and the icon for the current user under
`~/.local/share`. Under Wayland (KDE, GNOME) the window only shows the setDING
icon with this entry, because the compositor looks the icon up through the
`.desktop` file named after the app ID `app.setding`.

### AppImage

`tool/release/build-linux.sh` also packs the bundle as an AppImage (ADR-0038) with
appimagetool and the type-2 runtime; both are downloaded into the release image and
pinned by version and SHA-256 in `tool/release/linux.Dockerfile` (update both values
together). Make the AppImage executable and start it; it needs FUSE (`fusermount`),
which desktop distributions include.

The AppImage updates itself: it learns about a newer release from the update check
(`latestClientVersion`, ADR-0036), downloads `setding-X.Y.Z-linux-x64.AppImage` from
the release of the tag `vX.Y.Z`, checks it against the signed `UPDATES` (ADR-0090), replaces its own file
and restarts. Every release must therefore contain the AppImage under this name. The
unpacked tar.gz never updates itself.

The AppImage has no desktop entry outside its file. *Settings → Storage & info →
Add to application menu* writes one with the icon to `~/.local/share`, like
`install-desktop-entry.sh` of the tar.gz (#1006); if the AppImage is moved, the app
points the entry at its new place when it starts.
