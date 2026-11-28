#!/usr/bin/env bash
# Verifies the cosign signature of a release's SHA256SUMS and the files next
# to it (ADR-0063 §1, #1305) with the commands of the self-hosting docs
# (*Without Docker*, block "cosign verify-blob"), so the published commands
# cannot rot: the release workflow runs them right after signing, and
# tool/server/deploy.sh before it installs a published bundle.
#
#   verify-sums.sh <dir>    <dir> holds SHA256SUMS, SHA256SUMS.sigstore.json
#                           and the release files to check (others may miss)
#
# COSIGN overrides the cosign binary (tests).
set -euo pipefail

if [[ $# -ne 1 || ! -d "$1" ]]; then
  echo "usage: $0 <dir>" >&2
  exit 2
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

command="$("$here/doc-example.py" native "cosign verify-blob")"
if [[ "$command" != "cosign verify-blob SHA256SUMS --bundle SHA256SUMS.sigstore.json "* ]]; then
  echo "verify-sums: the documented command must start with" \
    "'cosign verify-blob SHA256SUMS --bundle SHA256SUMS.sigstore.json'" >&2
  exit 1
fi
command="${command/#cosign/\"\$COSIGN\"}"

cd "$1"
COSIGN="${COSIGN:-cosign}" bash -euo pipefail -c "$command"
