# ADR-0090: Signed updates of the Windows app and the AppImage

- **Status:** Proposed
- **Date:** 2026-12-30

## Context

The Windows app (ADR-0035) and the Linux AppImage (ADR-0038) update themselves: after
a tap on *Install* they download the setup or the AppImage from the GitHub release
and check it against `SHA256SUMS` of **the same release**. That finds a broken
download, not a forged one: whoever can replace files of a release replaces the
checksum, too. A stolen GitHub token or a compromised release job is enough, and the
new file runs with the rights of the person.

The other apps have this protection: Android installs only updates with the same
key, the App Store and Google Play sign theirs, and the macOS app accepts only an
update of the same Developer ID (ADR-0080).

On 2026-11-29 the owner removed cosign signatures of the server image and of
`SHA256SUMS` as overkill (ADR-0063). They were made by the release workflow itself,
and nothing checked them. Here the app checks the signature before it runs a file.

The version to install comes from the setDING server (ADR-0036), which reports it
only after `make server-release`. So there is already a step on the owner's machine
between the GitHub release and the moment the apps offer it.

## Decision

### What is signed

The release gets two more files:

- **`UPDATES`**: a text with the version and the SHA-256 of the files the apps
  install by themselves:

  ```
  setding-update 1
  version 0.33.0
  <sha256>  setding-0.33.0-windows-x64-setup.exe
  <sha256>  setding-0.33.0-linux-x64.AppImage
  ```

- **`UPDATES.sig`**: the Ed25519 signature of exactly these bytes, in Base64.

`SHA256SUMS` stays for downloads by hand and for the server bundles. It is not the
signed file, because the macOS files are added to it after the release (#2001).

### The key

- An **Ed25519 key pair made by the owner**, with a passphrase, on the owner's
  machine and in an offline copy. It is never a GitHub secret, never in the
  repository, and agents do not handle it (as in ADR-0014 §4).
- A **second pair as a reserve**, made at the same time and kept offline only. The
  app contains both public keys and accepts either.
- *Lost key:* sign with the reserve and ship a new reserve key in that release.
- *Leaked key:* the same, and the release removes the leaked key. Apps that have not
  updated yet still accept it, so an attacker needs the key **and** the release.

### Signing

`make release-sign VERSION=X.Y.Z`, run by the owner after the GitHub release is
published and before `make server-release`:

1. The tag must exist locally with a valid signature of the owner.
2. It downloads the setup and the AppImage and checks their **build provenance**:
   `publish` attests them with `actions/attest` (used for the image already), and
   `gh attestation verify` demands `release.yml`, this tag and its commit. So a file
   that was replaced after the build does not get signed.
3. It writes `UPDATES`, signs it with `openssl` (which asks for the passphrase),
   checks the signature with the public key of the app and uploads both files.

`make server-release` refuses a version without a valid `UPDATES.sig`, also for
pre-releases. So no app offers an update it would then refuse.

### The check in the app

On *Install* the app downloads `UPDATES` and `UPDATES.sig` and goes on only if

- the signature is valid for one of its public keys;
- the first line is the format it knows, and the version is the one it asked for,
  so an older signed release cannot be passed off as the new one;
- the file is listed, and the download has its checksum (as today).

Otherwise nothing is installed and the installed app stays as it is. A missing
signature says that the update is not ready yet, a wrong one that the update could
not be verified, with the link to the release page. There is no way to skip the check.

The signature is checked in Dart with the package
[`cryptography`](https://pub.dev/packages/cryptography) (Apache-2.0). macOS keeps
its own check (ADR-0080).

### Transition

The first release with the check is still installed by older apps without it. From
that release on, every release must be signed.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| Checksum only (status quo) | No work | A replaced release reaches every Windows and AppImage user who taps *Install* |
| **Own key on the owner's machine** (chosen) | A stolen GitHub account or a changed workflow cannot sign; free; no account | A step with a passphrase for every release and pre-release; the owner must keep the key |
| Own key as a GitHub secret | No manual step | A compromised release job signs its own files. Required approval of the environment `release` helps against a stolen token, not against a compromised tool in the job |
| The app checks GitHub's build provenance itself | No key to keep | Needs Sigstore verification in Dart, and trusts the workflow of whoever controls the repository |
| Authenticode certificate for Windows | Also removes the SmartScreen warning | Identity check, costs, not for Linux; can be added later (ADR-0035) |
| GPG signature embedded in the AppImage | A known format | Needs `gpg` on the device or OpenPGP in Dart; not for Windows |
| `minisign` or `ssh-keygen -Y` | Ready-made tools | Own file formats to parse in the app; `openssl` signs the plain text |

## Consequences

- Replacing files of a release, or its checksums, no longer reaches the installed
  Windows and AppImage apps.
- **Not covered:** the first installation from the website or GitHub (still
  *unknown publisher* on Windows), malicious code that is merged and released by the
  owner, a compromised build runner or dependency, and downloads by hand.
- Android stays as it is. Its key is a secret of the environment `release`, so a
  required reviewer there is still worthwhile.
- Every release needs the owner at the keyboard; an agent can prepare it but not
  finish it.
- Without both keys no installed Windows or AppImage app can update itself again:
  everybody would have to install the next version by hand once.
- One more package in the app and two more files in the release.

### Implementation

Two PRs, in this order:

1. The release side: provenance in `publish`, `tool/release/sign-updates.sh` with
   `make release-sign` and `make release-keygen`, the check in `make server-release`.
   Tests with throwaway keys and a stand-in `gh`, as in `tool/test_release_assets.py`.
2. The app side: the public keys, the check in `app/lib/update/app_update.dart`, the
   two messages in six languages. Tests: valid, changed text, wrong key, reserve
   key, older version, missing signature, file not listed. A signature made with
   `openssl` is a test fixture, so both sides stay compatible.

Between them the owner makes the two key pairs and gives the public keys. The
documents to change are `releases.md`, the `release` skill, ADR-0021, ADR-0035,
ADR-0038, ADR-0063 and the website page on installing.

## Decision log

- 2026-12-30: Proposed (#2129) after the owner asked for a plan. Tried with a throwaway
  key: a signature made with `openssl` 4.1 is accepted by `cryptography` 2.9.0 in
  Dart, and one changed bit is refused.

## Open points

- Whether the owner accepts the manual step for every release (otherwise: the key as
  a GitHub secret with a required reviewer).
- Whether `make server-release` should check the provenance of the server bundle in
  the same way; today it checks `SHA256SUMS` only.
