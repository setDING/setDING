#!/usr/bin/env bash
# Succeeds when a release tag is on origin/main or on a maintenance branch
# origin/release/* (docs/development/releases.md, "Patch release from a
# maintenance branch", #1532); fails otherwise. Used by make server-release and
# make server-site, which deploy only what was released from those branches.
#
#   tag-on-release-branch.sh <tag> [repository]   (default: this repository)
set -euo pipefail

tag="${1:?usage: tag-on-release-branch.sh <tag> [repository]}"
repo="${2:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"

commit="$(git -C "$repo" rev-parse -q --verify "refs/tags/$tag^{commit}")" || exit 1
while read -r ref; do
  if git -C "$repo" merge-base --is-ancestor "$commit" "$ref"; then exit 0; fi
done < <(git -C "$repo" for-each-ref --format='%(refname)' \
  refs/remotes/origin/main 'refs/remotes/origin/release/*')
exit 1
