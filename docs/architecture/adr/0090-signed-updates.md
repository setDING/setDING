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

- An **Ed25519 key pair made by the owner**. The private key is the secret
  `UPDATE_SIGNING_KEY` of a new GitHub environment **`update-signing`**, with an
  offline copy at the owner's. It is never in the repository, and agents do not
  handle it (as in ADR-0014 §4).
- A **second pair as a reserve**, made at the same time and kept offline only, never
  on GitHub. The app contains both public keys and accepts either.
- *Lost key:* put the reserve into the environment and ship a new reserve key in
  that release.
- *Leaked key:* the same, and the release removes the leaked key. Apps that have not
  updated yet still accept it, so an attacker needs the key **and** the release.

### The environment

`update-signing` has these rules, set by the owner:

- **Required reviewer:** the owner. *Prevent self-review* stays off, since the owner
  also pushes the tags.
- **No bypass** by administrators.
- Only tags `v*` may use it.

It is separate from the environment `release`: that one is used by five jobs that
start at different times, so a reviewer there would have to approve several times
per release. Here it is once.

### Signing

A new job **`sign-updates`** in `release.yml`, for tags only, after `linux` and
`windows` and before `publish`:

1. It waits for the approval of the owner, who gets a mail from GitHub. Before
   approving, the owner checks that it is the release they started: tag and commit.
2. It takes the setup and the AppImage from the artifacts of this run, writes
   `UPDATES`, signs it with the runner's `openssl` and checks the signature with the
   public key in the app's source.
3. `publish` needs this job, so **no release is published without a signature**.

The job is the only one that gets the key. It runs only the checkout and the
artifact download of GitHub, both pinned to a commit, and one script of the
repository; it installs nothing.

**Agents never approve** this job, also when they prepare the release: the approval
is the point of this decision.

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
| Checksum only (status quo) | No work | A replaced release reaches every Windows and AppImage user who taps *Install* |
| **Key as a GitHub secret with required approval** (chosen, owner) | One click per release, from any device; nothing to run; the other jobs never see the key | Whoever controls the owner's GitHub account can approve and sign |
| Key on the owner's machine, signing by hand before `make server-release` | A stolen GitHub account cannot sign either | A command with a passphrase on one machine for every release and pre-release |
| Key as a GitHub secret without approval | No step at all | Every pushed `v*` tag is signed, also by a stolen token |
| Reviewer on the environment `release` instead of an own one | Also protects the Android key and the store accounts | Several approvals per release; five more jobs could read the key |
| The app checks GitHub's build provenance itself | No key to keep | Needs Sigstore verification in Dart, and trusts the workflow of whoever controls the repository |
| Authenticode certificate for Windows | Also removes the SmartScreen warning | Identity check, costs, not for Linux; can be added later (ADR-0035) |
| GPG signature embedded in the AppImage | A known format | Needs `gpg` on the device or OpenPGP in Dart; not for Windows |
| `minisign` or `ssh-keygen -Y` | Ready-made tools | Own file formats to parse in the app; `openssl` signs the plain text |

## Consequences

- Replacing files of a published release, or its checksums, no longer reaches the
  installed Windows and AppImage apps. Neither does a release job other than
  `sign-updates`, nor a stolen token without the right to approve.
- **Not covered:**
  - The owner's **GitHub account**, or a token of it with the scope `repo`: it can
    approve through the API. Such a token of `gh` is on the development machine,
    where agents work. Two-factor sign-in protects the account, not the token.
  - A compromised `linux` or `windows` build of the same run: its file is signed
    like any other.
  - The first installation from the website or GitHub (still *unknown publisher* on
    Windows), and downloads by hand.
  - Malicious code that is merged and released.
- Android stays as it is: its key is a secret of the environment `release`, without
  a reviewer.
- A release waits until the owner approves, also a pre-release; GitHub gives up
  after 30 days. All platforms wait, since `publish` needs the job.
- Without both keys no installed Windows or AppImage app can update itself again:
  everybody would have to install the next version by hand once.
- One more package in the app and two more files in the release.

### Implementation

Two PRs, in this order:

1. The release side: the public keys, `tool/release/sign-updates.sh`, the job `sign-updates`, and
   `make update-keygen` for the owner. Tests with throwaway keys, as in
   `tool/test_release_assets.py`; one checks that no other job names the
   environment and that `publish` needs this one.
2. The app side: the check in `app/lib/update/app_update.dart`, the
   message in six languages. Tests: valid, changed text, wrong key, reserve
   key, older version, missing signature, file not listed. A signature made with
   `openssl` is a test fixture, so both sides stay compatible.

Before the first one is merged, the owner makes the two key pairs, sets up the
environment and gives the public keys. The documents to change are `releases.md`,
the `release` skill, ADR-0021, ADR-0035, ADR-0038, ADR-0063 and the website page on
installing.

## Decision log

- 2026-12-30: Proposed (#2129) after the owner asked for a plan. Tried with a throwaway
  key: a signature made with `openssl` 4.1 is accepted by `cryptography` 2.9.0 in
  Dart, and one changed bit is refused.
- 2026-12-30: Owner decision: the key is a **GitHub secret and signing is automatic,
  with a required approval**, instead of a key on the owner's machine with a command
  per release. The environment is an own one, so there is one approval per release.

## Open points

- Whether `UPDATES` should also list the server bundles, so `make server-release`
  checks the signature; today it checks `SHA256SUMS` only.
- Whether the environment `release` (Android key, store accounts) gets a reviewer,
  too.
