#!/usr/bin/env bash
# Sends a file to Apple's notary service and waits for its answer (ADR-0080):
# the zip of the macOS app and the disk image (#1705). Prints the notary log
# when the file is not accepted. Stapling is left to the caller.
#
#   ASC_KEY_PATH=… ASC_KEY_ID=… ASC_ISSUER_ID=… \
#     tool/release/macos-notarise.sh <file.zip|file.dmg> <what>
#
# <what> names the file in the error messages ("the macOS app").
set -euo pipefail

file="${1:?usage: macos-notarise.sh <file> <what>}"
what="${2:?usage: macos-notarise.sh <file> <what>}"
: "${ASC_KEY_PATH:?}" "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}"
key=(--key "$ASC_KEY_PATH" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID")

answer="$(mktemp)"
trap 'rm -f "$answer"' EXIT
xcrun notarytool submit "$file" "${key[@]}" \
  --wait --timeout 30m --output-format json > "$answer" 2>&1 || true
cat "$answer"
status="$(sed -n 's/.*"status":"\([^"]*\)".*/\1/p' "$answer" | tail -1)"
id="$(sed -n 's/.*"id":"\([^"]*\)".*/\1/p' "$answer" | tail -1)"
echo "Notarisation of $what: ${status:-no answer} (submission ${id:-unknown})"
if [ -z "$status" ] && grep -q 'Timeout' "$answer"; then
  # Apple looks longer at the first submissions of a team (hours); the
  # submission goes on and later ones take minutes.
  echo "::error::Apple's notary service has not finished submission $id ($what) within 30 minutes; run the workflow again later (docs/development/releases.md#macos)"
  exit 1
fi
if [ "$status" != Accepted ]; then
  if [ -n "$id" ]; then
    xcrun notarytool log "$id" "${key[@]}" || true
  fi
  echo "::error::Apple's notary service did not accept $what"
  exit 1
fi
