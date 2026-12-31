---
name: release
description: Release a setDING version - pre-release (vX.Y.Z-beta.N / -rc.N) or final release, including maintenance-branch patch releases. Covers the mandatory pre-release-or-final question, version number, changelog, What's new, screenshots, release gate, signed tag, release build, server and website deploy and the App Store step. Use whenever the owner asks for a release, a version, a tag or a deploy of a released version.
---

# Release

Binding sources: [`git-workflow.md`](../../../docs/development/git-workflow.md) §10
and [`releases.md`](../../../docs/development/releases.md). Each step only after
the previous one succeeded.

## 0. Ask first (mandatory)

Before choosing a number or touching anything, ask the owner with
AskUserQuestion: **pre-release** (`vX.Y.Z-beta.N` / `-rc.N`, test server only,
Google Play open testing with the production server, ADR-0069) **or final release**? Never infer it from the wording,
the previous release or the state of `main`.

If a fix must reach production while `main` holds unreleased work, also ask
whether to release from a maintenance branch `release/X.Y.x` (releases.md,
"Patch release from a maintenance branch").

Run `make triage` and show the owner every open issue without a label before
going on: a reported bug may have to go into this release.

## 1. Version number

`git describe --tags --abbrev=0`, then `git log --oneline vLAST..`. Highest bump
wins: `feat` -> minor, `fix`/`perf` -> patch, breaking (`!`) -> major (minor
before 1.0.0). If devices must update, the changelog starts with
`### Update required` and the incompatible PR has raised `MIN_CLIENT_VERSION`
(`server/pb_hooks/lib/compat.js`). Propose the number to the owner.

## 2. Release PR `chore(release): vX.Y.Z`

Use the `issue-to-merge` skill for branch, worktree, gate and merge. The PR:

- [ ] `version: X.Y.Z` in `app/pubspec.yaml` (no build number).
- [ ] `make changelog` -> rewrite for users (one entry per visible change,
      related PRs merged, ADR/PR refs kept, no CI/tests/docs-process items),
      as `## [X.Y.Z] - YYYY-MM-DD` below `## [Unreleased]`, plus the compare
      link `[X.Y.Z]: https://github.com/setDING/setDING/compare/vPREV...vX.Y.Z`
      at the end. Categories in order: Update required, Added, Changed,
      Deprecated, Removed, Fixed, Security.
- [ ] `app/assets/whats_new.json`: entry `"X.Y.Z"` (pre-release: its full
      version, only what is new since the version before) with **only
      the most important features, at most 7 lines, one feature per line**: never
      two independent changes on one line, leave the others out instead of
      merging lines, most important first. Same count in
      `de` (de-CH, no "ß") and `en`. Reread every line before committing: if it
      names two changes, split it.
- [ ] `tool/release/testflight_notes.json`: an own "What to Test" for iPhone and
      iPad under the same version (de and en, same count) when some of the
      notes concern only Android, Windows or Linux; without an entry
      TestFlight shows the general notes.
- [ ] `make screenshots` (all, no `ONLY`), commit what changed.
- [ ] `make release-gate` on the final branch state (takes long; run in the
      background). It replaces `make check` as the gate.

## 3. Tag and build

On the merged `main` (or the maintenance branch), in an up-to-date checkout:

```bash
git tag -s vX.Y.Z -m "setDING X.Y.Z" && git push origin vX.Y.Z
gh run watch    # the Release workflow
```

The workflow first runs the full check of the tagged commit (job `check`, about
half an hour, #2040) and builds nothing when it fails.

macOS and iOS do not hold up the release: the macOS files are added when their
build is done. Without a runner, `apple-retry.yml` starts them again every hour;
after another passing failure, `gh run rerun <id> --failed` (same tag). The
release is complete only when they have passed. The job `testflight-testers` then
hands the iOS build to the external testers; when it fails, repeat it with
`gh workflow run testflight.yml` (docs/development/releases.md, iOS and TestFlight).

If another job fails nothing is published: fix in a normal PR and release the
**next patch version**. Never move or reuse a pushed tag.

## 4. Server and website

```bash
make server-release VERSION=X.Y.Z    # pre-release goes to staging automatically
make server-site VERSION=X.Y.Z       # final releases
```

Check `serverVersion` in `https://api.setding.app/api/setding/config`
(`api.setding.dev` for a pre-release).

## 5. App Store (final releases only)

Once the job `testflight` of the release run passed; it does not wait for macOS.

```bash
gh workflow run appstore.yml -f version=X.Y.Z
```

Submitting for review, promoting in the Play Console and anything in the stores
is the owner's step: never do it, only report that it is ready.

## 6. Report

Comment on the release PR: version, build number, server version, the build
attached to the App Store version, and what the owner still has to do. For a
maintenance-branch release, carry the changelog section and the What's new
entry over to `main` in a PR.
