#!/usr/bin/env bash
# Validates CycloneDX SBOMs against the specification with the official
# cyclonedx-cli (ADR-0037), pinned with its checksum in tool/fetch-tool.sh: it
# runs in release jobs that may write to the release.
#
#   tool/sbom/validate.sh <file>.cdx.json…
set -euo pipefail

[ $# -gt 0 ] || { echo "usage: validate.sh <file>.cdx.json…" >&2; exit 64; }

cli="$("$(dirname "${BASH_SOURCE[0]}")/../fetch-tool.sh" cyclonedx)"

for sbom in "$@"; do
  echo "validate: $sbom (cyclonedx-cli $(basename "$(dirname "$cli")"))"
  "$cli" validate --input-file "$sbom" --input-format json --input-version v1_6 --fail-on-errors
done
