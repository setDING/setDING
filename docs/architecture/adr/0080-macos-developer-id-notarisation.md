# ADR-0080: The macOS release is signed with Developer ID and notarised

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

The macOS desktop app (ADR-0072) is a release asset
(`setding-X.Y.Z-macos.zip`), **signed ad hoc and not notarised**. Gatekeeper
therefore refuses the first start of a downloaded copy until the user finds
*Open Anyway* in *System Settings → Privacy & Security*. For band members who
are not technical this is the hardest step of the installation, and it looks
like a warning against the app.

ADR-0072 left notarisation as an open point because it needs the Apple
Developer Program. That has changed: the owner is a member, the iOS app is in
the App Store, and the Release workflow already holds an App Store Connect API
key (`APP_STORE_CONNECT_API_KEY`, `…_KEY_ID`, `…_ISSUER_ID`, `APPLE_TEAM_ID`)
with which Xcode signs iOS automatically (ADR-0073).

Constraints:

- The development machines run Linux; everything Apple-specific runs on
  GitHub's macOS runners (image `xcode-27`).
- The app updates itself by swapping the `Contents` of its bundle with those of
  the release zip (#1349), so the zip and its name must stay.
- The app runs without the App Sandbox: the automatic backup folder is a plain
  directory (ADR-0054), the lyrics projection runs a local server (ADR-0068).
- No signing file is kept in the repository; secrets live in GitHub.

## Decision

1. **Distribution stays outside the Mac App Store**, as the zip of the GitHub
   Release. The App Sandbox stays off; nothing changes in what the app may do.
2. **The `macos` job of `release.yml` signs the app with a *Developer ID
   Application* certificate** of the owner's team, with the **hardened
   runtime** and a secure timestamp, for the app, its frameworks and the
   libraries of the build hooks alike. The release build is compiled ahead of
   time, so the release entitlements need no exception of the hardened runtime
   (no JIT, no unsigned memory, no disabled library validation).
3. **The job notarises the app** (`xcrun notarytool submit --wait`, with the
   App Store Connect API key already used for iOS) and **staples the ticket**
   to the bundle (`xcrun stapler staple`). Only then are the final zip, its
   SBOM and `SHA256SUMS` made, so the published zip contains the stapled app
   and a first start works offline.
4. **The job fails unless the result is accepted**: `codesign --verify --deep
   --strict`, the team ID in the signature, `spctl --assess --type execute`
   and `stapler validate`, next to the existing check of the architectures.
5. **The certificate is cloud-managed, like on iOS**: the app is archived and
   exported with `xcodebuild -exportArchive` (method `developer-id`, automatic
   signing, `-allowProvisioningUpdates` with the API key), so no certificate
   and no private key are stored anywhere. **Fallback** if the API key may not
   use a cloud-managed Developer ID certificate: a Developer ID certificate
   created by the owner (account holder), kept as a password-protected `.p12`
   in the GitHub secrets and imported into a temporary keychain of the job.
   Which of the two is used is settled by the first test run and recorded in
   the decision log.
6. **Signing happens where the secrets are, and only there.** Tags and manual
   runs of `release.yml` sign and notarise; `ios.yml` (nightly, branches) keeps
   building ad hoc without secrets, as the compile check and test build of
   ADR-0072. A run without the secrets (a fork) falls back to ad hoc and says
   so instead of failing.
7. **The self update checks who signed the update.** Today it accepts every
   intact signature (`verifyMacApp`); with a real identity it requires the
   team's Developer ID (`codesign --verify -R` with the team ID as the
   designated requirement). An installed ad-hoc copy still checks only that
   the signature is intact, so it can update to the first signed release; from
   then on the requirement applies.
8. **The session stays in the login keychain.** The data protection keychain
   would need a keychain access group and with it a provisioning profile in
   the bundle; nothing is gained for a desktop app that already works.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **Developer ID and notarisation, outside the Mac App Store** (chosen) | The downloaded app starts with a double click; no change to sandbox, backup folder, projection server or self update; uses the membership and the API key that exist | A few minutes more per release build (notarisation); the hardened runtime must be tested with every plugin |
| Stay ad hoc | Nothing to do, no dependency on Apple's notary service | *Open Anyway* stays the hardest step of the installation; the self update cannot tell the owner's build from any other |
| Mac App Store | Installation and updates by the store, found next to the iOS app | App Sandbox with security-scoped bookmarks for the backup folder, entitlements for client and server sockets, no self update, App Review for every release, a second distribution channel to keep; rejected in ADR-0072 for these reasons |
| iOS app on Apple silicon Macs (*Designed for iPad*) | No work: a setting of the iOS app in App Store Connect | Apple silicon only; an iPad app in a window (no desktop behaviour: backup folder, menus, window size); can exist next to the chosen option |
| `.p12` certificate as a secret from the start | Works for certain, independent of the API key's role | A private key in the secrets, to be renewed every five years; only the account holder can create it |
| A `.dmg` or `.pkg` instead of the zip | Familiar *drag to Applications* window | The self update and `SHA256SUMS` are built on the zip; a second asset to sign, notarise and document |

## Consequences

- Installation on macOS becomes: unpack, move to *Applications*, open. The
  handbook's installation page (de and en) loses the *Open Anyway* steps for
  new releases and keeps a short note for older ones.
- Releases depend on Apple's notary service: when it is down or rejects the
  app, the `macos` job fails and with it the release build. The job prints the
  notary log (`notarytool log`) so the reason is in the run.
- The signature's identity is stable from release to release. The login
  keychain and the privacy permissions of macOS are bound to it instead of to
  the hash of one build.
- **Transition:** the first signed release replaces an ad-hoc copy through the
  self update. The keychain entry of the session was made by the ad-hoc app, so
  macOS may ask once for the login password, or the user signs in again. This
  is tested before the release and mentioned in the release notes.
- A Developer ID certificate is valid for five years; apps signed and
  timestamped before it expires keep running. A cloud-managed certificate is
  renewed by Apple.
- The Apple team ID becomes visible in the signature of a public download (it
  is not a secret; the workflow keeps reading it from `APPLE_TEAM_ID`).
- The test builds of branches from `ios.yml` stay ad hoc and still need
  *Open Anyway* ([apple-builds.md](../../development/apple-builds.md)).

## Decision log

- 2026-12-08: Proposed (#1652), after the owner joined the Apple Developer
  Program and the iOS app reached the App Store; takes up the open point
  "Notarisation" of ADR-0072.
- 2026-12-08: Accepted by the owner. Not implemented yet.

## Open points

- Does the App Store Connect API key of ADR-0073 have the role and the
  permission for a cloud-managed Developer ID certificate? Decided by the first
  test run (decision 5).
- What does an installed ad-hoc copy do with its keychain entry after the
  update to a signed build: nothing, one prompt, or a new sign-in?
- Make the iOS app available on Apple silicon Macs as well, or keep it off so
  that Mac users find only the desktop app? (owner decision)
- Sign the Windows setup too (SmartScreen, `releases.md`)? Not part of this
  ADR.
