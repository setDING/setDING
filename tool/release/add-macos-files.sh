#!/usr/bin/env bash
# Adds the macOS build to a published GitHub Release (#2001, ADR-0021).
#
#   add-macos-files.sh <x.y.z> <dir>
#
# <dir> holds the disk image, the zip and their SBOMs (*.cdx.json). The SBOMs
# go into the release's SBOM archive, the checksums into its SHA256SUMS, and
# the text gets the full download table. SHA256SUMS is uploaded last: the app
# offers its update only for files listed there. Running it again replaces the
# files. Needs gh with GH_TOKEN and GH_REPO.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
version="${1:?usage: add-macos-files.sh <x.y.z> <dir>}"
dir="$(cd "${2:?usage: add-macos-files.sh <x.y.z> <dir>}" && pwd)"
tag="v$version"
sboms="setding-$version-sbom.zip"
files=("setding-$version-macos.dmg" "setding-$version-macos.zip")

for file in "${files[@]}"; do
  for f in "$file" "$file.cdx.json"; do
    [ -s "$dir/$f" ] || { echo "add-macos-files: $f is missing" >&2; exit 1; }
  done
done

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
gh release download "$tag" --dir "$work" --pattern SHA256SUMS --pattern "$sboms"
(cd "$work" && sha256sum --check --ignore-missing --quiet SHA256SUMS)

(cd "$dir" && zip -q -X "$work/$sboms" -- "${files[@]/%/.cdx.json}")
cp "${files[@]/#/$dir/}" "$work/"
cd "$work"
# Every other line stays as it was published.
awk -v a="${files[0]}" -v b="${files[1]}" -v c="$sboms" \
  '$2 != a && $2 != b && $2 != c' SHA256SUMS > sums
sha256sum -- "${files[@]}" "$sboms" >> sums
sort -k 2 sums > SHA256SUMS

"$ROOT/tool/release/changelog.py" notes --downloads "$version" > notes.md
gh release upload "$tag" --clobber "${files[@]}" "$sboms"
gh release upload "$tag" --clobber SHA256SUMS
gh release edit "$tag" --notes-file notes.md
echo "Added ${files[*]} to $tag"
