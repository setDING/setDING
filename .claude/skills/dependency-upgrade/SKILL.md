---
name: dependency-upgrade
description: Upgrade external libraries of setDING (pub, npm, Flutter, PocketBase, pinned tools, Gradle SBOM plugin, server Dockerfile) or pick up Renovate's weekly PR. Covers upgrade-guard against parallel upgrades, `make upgrade`, pins, special libraries (sqlite3, drift) and the strict dependency check. Use when the dependency check fails or warns, when a library must be raised, or for a Renovate PR.
---

# Dependency upgrade

Binding source: [`docs/development/dependencies.md`](../../../docs/development/dependencies.md)
(ADR-0071). Rule: always the newest version, within 10 days of a release.

## 0. Guard (mandatory)

```bash
make upgrade-guard
```

If it lists another worktree, an open PR or an `agent:in-progress` issue that
touches dependencies: **do not upgrade in parallel**. Wait for that PR's merge
and upgrade on top, or leave it to that session. `UPGRADE_FORCE=1` only for a
deliberate parallel upgrade of a *different* library.

A feature branch never raises a library on the side: an upgrade is its own PR
(`chore(deps): …`, see the `issue-to-merge` skill).

## Renovate PR

Pick it up like any PR: worktree on its branch, rebase if `main` moved,
`make check` (strict, since a pubspec changes), squash merge with the owner's
identity and the trailer. If the lock file is wrong, `make upgrade` on its
branch; if it fails otherwise, fix on the branch or leave a comment.

## By hand

1. `make deps` shows what is outdated (strict; `DEPS_GRACE_DAYS=10 make deps`
   for the grace view).
2. Raise constraints in the `pubspec.yaml` of `app`, `packages/chordpro`,
   `server`, `tool/sbom` as needed; a new major version may need code changes.
3. `make upgrade` (guard, pub upgrade everywhere, then the check).
4. Special cases:
   - `sqlite3`: update `app/web/sqlite3.wasm` and its pin ([web.md](../../../docs/development/web.md)).
   - `drift`: `make codegen`.
   - Flutter: `FLUTTER_VERSION` in the `Makefile`, with the code changes.
   - PocketBase: `PB_VERSION` and the `pocketbase` package together, after
     reading both changelogs, with the SHA-256 sums in
     `tool/server/pocketbase.sha256`; steps in
     [dependencies.md, PocketBase](../../../docs/development/dependencies.md#pocketbase).
     Renovate never brings it: check it with every upgrade, also when picking up
     Renovate's PR. A security release at once; tell the owner about it.
   - ShellCheck, geckodriver, Caddy: version + SHA-256 in `tool/fetch-tool.sh`.
   - Gradle CycloneDX plugin: `tool/sbom/gradle/cyclonedx.init.gradle`.
   - Server base image: digest in `tool/server-dist/Dockerfile`; Linux release
     image: digest in `tool/release/linux.Dockerfile`.
   - npm (`website/`): `make upgrade` runs `npm update`; a major needs the
     range in `package.json` raised, then `npm install`.
5. Pins: a `# Pinned …` comment with a reason directly above the line, and the
   same package in `ignoreDeps` of `renovate.json` (checked by
   `tool/test_renovate_config.py`). Add or release both together.

## Gate

Upgrades touch several areas: run `make check-full`.
