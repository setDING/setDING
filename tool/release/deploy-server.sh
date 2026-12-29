#!/usr/bin/env bash
# Deploys the server from a release tag once its release build passed
# (make server-release; git workflow section 10, ADR-0014, ADR-0021).
#
#   deploy-server.sh [x.y.z]     (default: the newest release tag)
#
# 0. The tag (tool/release/release_tag.py, ADR-0069): production gets final
#    releases only (default the newest final tag); staging also gets
#    pre-releases (default the newest tag, pre-releases included).
# 1. The tag must exist and be on origin/main or on a maintenance branch
#    origin/release/* (tool/release/tag-on-release-branch.sh).
# 2. Waits until the tag's run of the Release workflow has published the GitHub
#    Release; refuses to deploy otherwise, so the apps for this version can be
#    downloaded before the server may refuse older ones (ADR-0029). It does not
#    wait for the Apple jobs (#2001), except for the macOS files of a release
#    that requires an update.
# 3. Installs the server bundle published with the release (checked against
#    its SHA256SUMS, tool/server/deploy.sh --release) and checks the version.
#
# Environment: SERVER (the server), TARGET (prod or staging, default prod) and
# SSH, as in the Makefile.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SERVER="${SERVER:?SERVER is not set}"
SSH="${SSH:-ssh}"
TARGET="${TARGET:-prod}"

fail() { echo "server-release: $*" >&2; exit 1; }
step() { printf '\n==> %s\n' "$*"; }

command -v gh >/dev/null || fail "the GitHub CLI (gh) is required"

step "Release tag"
git -C "$ROOT" fetch -q --tags origin
tag="$("$ROOT/tool/release/release_tag.py" "$TARGET" "${1:-}")" || exit 1
git -C "$ROOT" rev-parse -q --verify "refs/tags/$tag^{commit}" >/dev/null ||
  fail "tag $tag does not exist"
"$ROOT/tool/release/tag-on-release-branch.sh" "$tag" "$ROOT" ||
  fail "tag $tag is not on origin/main or a maintenance branch origin/release/*"
version="${tag#v}"
echo "$tag"

step "Release build"
# GitHub's --branch/--event filters miss tag runs, so the unfiltered list is
# matched by tag name and commit (tool/release/release_run.py, #1432). A run
# just pushed can take a moment to appear: retry for RUN_WAIT seconds.
commit="$(git -C "$ROOT" rev-parse "$tag^{commit}")"
find_run() {
  gh run list --workflow release.yml --limit 100 \
    --json databaseId,event,headBranch,headSha,status,conclusion |
    "$ROOT/tool/release/release_run.py" "$tag" "$commit"
}
run="$(find_run)"
waited=0
while [ -z "$run" ] && [ "$waited" -lt "${RUN_WAIT:-120}" ]; do
  sleep 10
  waited=$((waited + 10))
  run="$(find_run)"
done
[ -n "$run" ] || fail "no release build for $tag; push the tag first"
read -r id _ <<<"$run"
[[ "$id" =~ ^[0-9]+$ ]] || fail "unexpected release build '$run' for $tag"
published() {
  gh run view "$id" --json status,jobs |
    "$ROOT/tool/release/release_run.py" --published
}
result="$(published)"
if [ "$result" = waiting ]; then
  echo "Waiting for run $id to publish the release …"
  while [ "$result" = waiting ]; do
    sleep "${RUN_POLL:-30}"
    # A network error is no result: ask again.
    result="$(published)" || result=waiting
  done
fi
[ "$result" = success ] ||
  fail "release build $id for $tag did not publish ('$result'); nothing deployed (fix it and release the next patch version)"
assets="$(gh release view "$tag" --json assets --jq '.assets[].name')" ||
  fail "the release build passed, but there is no GitHub Release $tag"
# The new server may refuse older apps, so the update must be there for macOS
# too (iOS and Google Play come from their stores).
if ! grep -qx "setding-$version-macos.zip" <<<"$assets"; then
  notes="$(git -C "$ROOT" show "$tag:CHANGELOG.md" |
    "$ROOT/tool/release/changelog.py" --file /dev/stdin notes "$version")" ||
    fail "no changelog section for $version"
  ! grep -qx '### Update required' <<<"$notes" ||
    fail "$tag requires an update, but its macOS files are not in the release yet; deploy again when they are (gh run rerun $id --failed, if there was no runner)"
  echo "The macOS files are not in the release yet; they follow."
fi
echo "run $id published GitHub Release $tag"

step "Deploy $tag to $SERVER"
# The bundle published with the release, as self-hosters get it (ADR-0063 §7).
SERVER="$SERVER" SSH="$SSH" "$ROOT/tool/server/deploy.sh" --release "$version"

step "Check"
# shellcheck disable=SC2086 # SSH may carry options
deployed="$($SSH "$SERVER" cat /opt/setding/current/VERSION)"
[ "$deployed" = "$version" ] || fail "the server reports '$deployed', expected $version"
echo "Server runs setDING $version."
