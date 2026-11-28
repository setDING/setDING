#!/usr/bin/env bash
# Verifies the cosign signature of a server image (ADR-0063 §2b) with the
# command of the self-hosting docs (*Docker*, "Verify the image"), so the
# published command cannot rot: the release workflow runs it right after
# signing and fails when it does not verify.
#
#   verify-image.sh <image>     e.g. ghcr.io/setding/setding-server@sha256:…
#
# The image of the documented command is replaced by <image>; everything else
# (OIDC issuer, the identity of the release workflow on a tag) runs as the
# docs show it. COSIGN overrides the cosign binary (tests).
set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "usage: $0 <image>" >&2
  exit 2
fi
image="$1"
# Only plain references, so the image can go into the command unquoted.
if ! [[ "$image" =~ ^[a-z0-9./-]+(:[A-Za-z0-9._-]+|@sha256:[0-9a-f]{64})$ ]]; then
  echo "verify-image: not an image reference: $image" >&2
  exit 2
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

command="$("$here/doc-example.py" docker "cosign verify")"
documented='ghcr\.io/setding/setding-server:[0-9][0-9A-Za-z.-]*'
if [[ "$(grep -oE "$documented" <<<"$command" | wc -l)" -ne 1 || "$command" != cosign\ verify\ * ]]; then
  echo "verify-image: the documented command must be 'cosign verify' of one" \
    "ghcr.io/setding/setding-server:<version> image" >&2
  exit 1
fi
command="$(sed -E "s#$documented#$image#" <<<"$command")"
command="${command/#cosign/\"\$COSIGN\"}"

COSIGN="${COSIGN:-cosign}" bash -euo pipefail -c "$command"
