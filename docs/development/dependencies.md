# External libraries

**Rule (owner decision 2026-11-16): external libraries are always used in
their newest version.** A new release is taken over **within 10 days**
(owner decision 2026-11-28, ADR-0071): Renovate's weekly PR brings it, a
security update at once.

- Direct dependencies and dev_dependencies of `packages/chordpro`, `server`,
  `tool/sbom` and `app` must be the latest release on pub.dev.
- The CycloneDX Gradle plugin of the SBOM (`tool/sbom/gradle/cyclonedx.init.gradle`,
  ADR-0037) must be the latest release on the Gradle plugin portal; raise its
  version in the init script by hand.
- The distroless base image of the server image (`tool/server-dist/Dockerfile`,
  ADR-0063) must be pinned to the current digest of its tag, and no newer Debian
  series of it may exist; raise the `FROM` line by hand (the digest from the
  check's message).
- The check tools pinned in `tool/fetch-tool.sh` (ShellCheck, Caddy; issue
  #644) must be the latest GitHub release; raise them by hand
  ([operations tests](operations-tests.md)).
- **PocketBase** (`PB_VERSION` in the `Makefile`, ADR-0004) and its Dart SDK
  (`pocketbase` in `app/pubspec.yaml`) must be the latest release; raise both
  by hand ([PocketBase](#pocketbase)).
- Transitive dependencies must be the newest version the other packages
  allow.
- Exceptions are deliberate pins only, marked in `pubspec.yaml` with a
  `# Pinned …` comment directly above the line and a reason. `pocketbase` is
  pinned only so that Renovate does not raise it without the server; the check
  still reports a newer release of it.

`tool/check-deps.sh` enforces this (`make deps` runs it alone). It dates
every outdated library by its **first newer release** (pub.dev, npm, GitHub
Releases, the Gradle plugin portal, the Go module proxy, Flutter's release list; `tool/deps_age.py`) and, with
`DEPS_GRACE_DAYS=<n>`, fails only on those released more than n days ago;
younger ones are listed as pending with their due date. A date it cannot get
counts as outdated, except the server image's new digest (distroless images
carry no date), which counts as pending. `make check` (`tool/check.sh`)
chooses the mode:

| Run | Mode | Outdated library |
|---|---|---|
| The branch changes a `pubspec.yaml`/`pubspec.lock`, `package.json`/its lock, the SBOM's Gradle plugin, the `Dockerfile` or `tool/server/pocketbase.sha256` (an upgrade PR, also with `make check-full`) | strict | fails, whatever its age: an upgrade takes every release there is |
| `make check-full`, `make release-gate`, the nightly check, and `make check` when it runs every job | grace (10 days) | fails only if released more than 10 days ago |
| Any other `make check` | warn | warns, so a new upstream release does not block unrelated changes (#684) |

The website's packages are judged as `website/package-lock.json` names them:
`npm outdated` compares what is installed, so the check first installs from the
lock file (`npm ci`) when `website/node_modules` is missing or differs from it,
for example after a pull or a rebase (`tool/npm_lock.py`, #1773).

`make deps` alone is strict (`DEPS_GRACE_DAYS=10 make deps` shows the grace
view). Upgrade in its own PR. It queries the registries; without network it
warns and skips.

## Renovate: the weekly upgrade PR

Renovate (hosted GitHub App, ADR-0071) opens the upgrade PRs; its
configuration is [`renovate.json`](../../renovate.json) in the repository root.

- **One grouped PR per week** (Monday before 06:00, Europe/Zurich) with every
  update that is not a major version; each major version gets its own PR,
  because it may need code changes. **Security updates** (GitHub's alerts and
  the OSV database) get their PR at once, outside the schedule. No automerge.
- The **10-day grace period** of the dependency check covers one weekly cycle
  plus a few days to merge; a release Renovate's PR did not bring in time
  (e.g. a stuck major version, or PocketBase, ShellCheck, geckodriver and cyclonedx-cli,
  which stay by hand) turns the nightly check red.
- **Covered:** pub (the four `pubspec.yaml`, constraints raised like
  `make upgrade`, with `pubspec.lock`), npm (`website/`), the GitHub Actions
  (every action is pinned to a commit with the version as a comment,
  `@<sha> # v1.2.3`, #1623; Renovate raises both, `make check` refuses a tag) and the JDK of `setup-java` in `release.yml`, the server
  image's `Dockerfile` and the Linux release image's `linux.Dockerfile` (their
  digests), the images of the QEMU and Buildx steps in `release.yml`
  (`BINFMT_IMAGE`, `BUILDKIT_IMAGE`: their digests), the SBOM's Gradle plugin, `FLUTTER_VERSION` in the
  `Makefile` and the Caddy version of `tool/fetch-tool.sh`.
- **By hand:** the pinned packages (`ignoreDeps`), `PB_VERSION` with
  the `pocketbase` package ([PocketBase](#pocketbase)), ShellCheck, geckodriver and cyclonedx-cli (their
  SHA-256 sums in `tool/fetch-tool.sh`), the Android build files in
  `app/android/` (they follow Flutter's template) and the pubspec SDK
  constraints. A file pattern in `renovate.json` only adds to Renovate's
  defaults; a file is excluded by a `packageRules` entry with
  `enabled: false`.
- **Pins:** `ignoreDeps` must name exactly the packages with a `# Pinned …`
  line; `tool/test_renovate_config.py` (in `make check` whenever a
  `pubspec.yaml` or `renovate.json` changes) fails otherwise. Adding or
  releasing a pin changes both in the same PR.
- The **Dependency Dashboard** issue lists the pending, scheduled and ignored
  updates; ticking an update there makes Renovate open its PR at once.
- **Merging:** an agent picks the PR up like any other: rebase if `main`
  moved, `make check` (strict, since a pubspec changes), squash merge with the
  owner's identity and the `Co-Authored-By` trailer. A failing PR is fixed on
  its branch (e.g. `make upgrade` there if the lock file is not right) or left
  with a comment. `upgrade-guard` counts its open PR as a running upgrade, so
  nobody raises libraries by hand meanwhile.

## Updating by hand

**First check that no other session is already raising a dependency**
(owner rule 2026-11-23, #995). Parallel upgrades in several worktrees raise
the same library twice, conflict in the lock files and waste a full check.
`make upgrade` runs this check first; before raising a constraint, a pinned
tool or the Gradle plugin by hand, run it alone:

```bash
make upgrade-guard   # stop if dependencies are already being changed elsewhere
make upgrade         # upgrade-guard, pub upgrade in all packages, then the check
```

`tool/upgrade_guard.py` stops with a list of what it found:

- other local worktrees (`.worktrees/`) whose branch or uncommitted changes
  touch a dependency file (a `pubspec.yaml` or `pubspec.lock`,
  `website/package.json` or its lock, the SBOM's Gradle plugin,
  `tool/fetch-tool.sh`, `tool/server/pocketbase.sha256`, the server image's `Dockerfile`, the Linux release image's `linux.Dockerfile`),
- open pull requests that change such a file,
- open `agent:in-progress` issues whose title is about dependencies
  (deps, dependency, upgrade, bump).

A `pubspec.yaml` change of only the `version:` line (a release) does not
count; the branch's own PR and issue are skipped. Without `gh` or network it
warns that pull requests and issues were not checked. When it finds
something, coordinate instead of upgrading in parallel: wait for that PR's
merge and upgrade on top, or leave the upgrade to that session. A feature
branch never raises a library on the side; that is an upgrade PR of its own.
`UPGRADE_FORCE=1 make upgrade` overrides the check only for a deliberate
parallel upgrade of a different library.

If the check reports a direct dependency, raise its constraint in
`pubspec.yaml` (a new major version may need code changes and its own PR),
then run `make upgrade` and `make check`. Libraries with extra files have
their own steps:

- `sqlite3`: update `app/web/sqlite3.wasm` and its pin
  ([web.md](web.md)).
- `drift`: run `make codegen`; the web worker is compiled from the new
  version by `make web`.

## PocketBase

The server binary and the Dart SDK are upgraded by hand, together and in one
PR (ADR-0004). Renovate and GitHub's security alerts do not know the binary,
so **every dependency upgrade and every look at `make deps` includes
PocketBase**, and a release that fixes a security issue is taken over at once,
not within the grace period.

1. Read the [changelog](https://ganigeorgiev.com/pocketbase/pocketbase/files/CHANGELOG.md)
   from the pinned version up to the newest one: security fixes, breaking
   changes (⚠️) and what they mean for `server/pb_hooks` and
   `server/pb_migrations`. The page needs JavaScript; without a browser, read
   the same file from the Go module proxy, which `make deps` asks as well:

   ```bash
   curl -fsS -o /tmp/pb.zip https://proxy.golang.org/ganigeorgiev.com/pocketbase/pocketbase/@v/v<version>.zip && unzip -p /tmp/pb.zip '*/CHANGELOG.md' | less
   ```

2. Read the [SDK's changelog](https://pub.dev/packages/pocketbase/changelog),
   above all what it does with the session by itself: the app decides about
   it (ADR-0016), and SDK 0.26 and 0.27 each added something to switch off
   (`PocketBaseSession`).
3. Raise `PB_VERSION` in the `Makefile` and replace the lines in
   `tool/server/pocketbase.sha256` with those of `linux_amd64`, `linux_arm64`,
   `darwin_amd64` and `darwin_arm64` from the release's `checksums.txt`
   (`https://ganigeorgiev.com/meta/pocketbase/pocketbase/download/v<version>/checksums.txt`);
   `make check` fails while one is missing.
4. Raise `pocketbase` in `app/pubspec.yaml`, keep its `# Pinned …` line, and
   run `flutter pub get` in `app/`.
5. Run `make check-full`, and add an entry to the decision log of ADR-0004.
6. The server gets it with the next release
   ([server.md](../operations/server.md)). Tell the owner when it fixes a
   security issue: they decide whether to release at once.
