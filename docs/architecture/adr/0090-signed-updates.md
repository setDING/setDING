# ADR-0090: Signed updates of the Windows app and the AppImage

- **Status:** Accepted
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
`SHA256SUMS` lists the two new files like all others.

### The key

- One **Ed25519 key pair made by the owner**. The private key is the secret
  `UPDATE_SIGNING_KEY` of a new GitHub environment **`update-signing`**, with an
  offline copy at the owner's (GitHub does not show a secret again). It is never in
  the repository, and agents do not handle it (as in ADR-0014 §4).
- The app contains a **list** of public keys and accepts a signature of any of them,
  so the key can be changed.
- *Changing the key, also after a leak:* a release signed with the old key brings the
  new public key into the app; the releases after it are signed with the new one,
  and a later release removes the old one. Apps that have not updated yet still
  accept a leaked key, so an attacker needs the key **and** the release.

### The environment

Only tags `v*` may use `update-signing`, and only the job below names it. It has no
reviewer: a release needs no step by hand. It is separate from the environment
`release`, so the five jobs there cannot read the key.

### Signing

A new job **`sign-updates`** in `release.yml`, for tags only, after `linux` and
`windows` and before `publish`:

1. Like every job it needs `version`, which refuses a tag that is not on `main` or a
   maintenance branch (ADR-0021).
2. It takes the setup and the AppImage from the artifacts of this run, writes
   `UPDATES`, signs it with the runner's `openssl` and checks the signature with the
   public key in the app's source.
3. `publish` needs this job, so **no release is published without a signature**.

The job is the only one that gets the key. It runs only the checkout and the
artifact download of GitHub, both pinned to a commit, and one script of the
repository; it installs nothing.

### The check in the app

On *Install* the app downloads `UPDATES` and `UPDATES.sig` and goes on only if

- the signature is valid for one of its public keys;
- the first line is the format it knows, and the version is the one it asked for,
  so an older signed release cannot be passed off as the new one;
- the file is listed, and the download has its checksum (as today).

Otherwise nothing is installed and the installed app stays as it is. A missing
or wrong signature gives the message that the update could not be verified, with the
link to the release page. There is no way to skip the check.

The signature is checked in Dart with the package
[`cryptography`](https://pub.dev/packages/cryptography) (Apache-2.0). macOS keeps
its own check (ADR-0080).

### Transition

The first release with the check is still installed by older apps without it. From
that release on, every release must be signed.

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| A second key pair as a reserve, kept offline | Updates go on when the key and its copy are lost | One more key to keep; after a leak it helps no more than a new pair |
| Checksum only (status quo) | No work | A replaced release reaches every Windows and AppImage user who taps *Install* |
| **Key as a GitHub secret, signed automatically** (chosen, owner) | No step at all; the other jobs never see the key | Whoever can push a `v*` tag can get a file signed |
| The same with a required approval by the owner | Also stops a pushed tag, unless the token may approve, too | A click for every release and pre-release, and all platforms wait for it |
| Key on the owner's machine, signing by hand before `make server-release` | A stolen GitHub account cannot sign either | A command with a passphrase on one machine for every release and pre-release |
| Reviewer on the environment `release` instead of an own one | Also protects the Android key and the store accounts | Several approvals per release |
| The app checks GitHub's build provenance itself | No key to keep | Needs Sigstore verification in Dart, and trusts the workflow of whoever controls the repository |
| Authenticode certificate for Windows | Also removes the SmartScreen warning | Identity check, costs, not for Linux; can be added later (ADR-0035) |
| GPG signature embedded in the AppImage | A known format | Needs `gpg` on the device or OpenPGP in Dart; not for Windows |
| `minisign` or `ssh-keygen -Y` | Ready-made tools | Own file formats to parse in the app; `openssl` signs the plain text |

## Consequences

- Replacing files of a published release, or its checksums, no longer reaches the
  installed Windows and AppImage apps. Neither does a release job other than
  `sign-updates`.
- **Not covered:**
  - Whoever can **push a `v*` tag**, with the owner's GitHub account or a token of
    it: the tag may point to a commit with a changed workflow, which gets the key.
    The tests do not stop this, as that commit can change them, too. Today only the
    owner has write access; a ruleset keeps existing `v*` tags from being moved or
    deleted.
  - A compromised `linux` or `windows` build of the same run: its file is signed
    like any other.
  - The first installation from the website or GitHub (still *unknown publisher* on
    Windows), and downloads by hand.
  - Malicious code that is merged and released.
- Android stays as it is: its key is a secret of the environment `release`, without
  a reviewer.
- Without the key and its copy no installed Windows or AppImage app can update itself again:
  everybody would have to install the next version by hand once.
- One more package in the app and two more files in the release.

### Implementation

Two PRs, in this order:

1. The release side: the list of public keys, `tool/release/sign-updates.sh`, the job `sign-updates`, and
   `make update-keygen` for the owner. Tests with throwaway keys, as in
   `tool/test_release_assets.py`; one checks that no other job names the
   environment and that `publish` needs this one.
2. The app side: the check in `app/lib/update/app_update.dart`, the
   message in six languages. Tests: valid, changed text, wrong key, second
   key of the list, older version, missing signature, file not listed. A signature made with
   `openssl` is a test fixture, so both sides stay compatible.

Before the first one is merged, the owner makes the key pair, sets up the
environment and gives the public key. The documents to change are `releases.md`,
the `release` skill, ADR-0021, ADR-0035, ADR-0038, ADR-0063 and the website page on
installing.

## Decision log

- 2026-12-30: Proposed (#2129) after the owner asked for a plan. Tried with a throwaway
  key: a signature made with `openssl` 4.1 is accepted by `cryptography` 2.9.0 in
  Dart, and one changed bit is refused.
- 2026-12-30: Owner decision: the key is a **GitHub secret and signing is
  automatic**, instead of a key on the owner's machine with a command per release. A
  required approval per release was proposed and rejected by the owner: no step by
  hand.
- 2026-12-30: Accepted by the owner, with one key pair instead of a second one as a
  reserve.
- 2026-12-30: Release side implemented (#2131): job `sign-updates`, `tool/release/sign-updates.sh`, `make update-keygen`, which also creates the environment and writes the public key into the app's source.
- 2026-12-30: App side implemented (#2132): `verifiedChecksums` in `app/lib/update/app_update.dart`. Only a missing file (HTTP 404) counts as a missing signature; another error of GitHub gives the usual message to try again.

## Open points

- Whether `UPDATES` should also list the server bundles, so `make server-release`
  checks the signature; today it checks `SHA256SUMS` only.
- When a second person gets write access: limit who creates `v*` tags in the ruleset.
