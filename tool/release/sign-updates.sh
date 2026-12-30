#!/usr/bin/env bash
# Signs the files the installed apps update themselves with (ADR-0090): the
# Windows setup and the Linux AppImage.
#
#   sign-updates.sh <x.y.z> <dir>
#
# Writes <dir>/UPDATES, a text with the version and the SHA-256 of both files,
# and <dir>/UPDATES.sig, its Ed25519 signature in Base64. The private key (PEM)
# comes from UPDATE_SIGNING_KEY (job sign-updates in release.yml). Fails, and
# leaves neither file, unless the app accepts the signature: its public keys
# are in app/lib/update/update_keys.dart (UPDATE_KEYS_FILE for the tests).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
version="${1:?usage: sign-updates.sh <x.y.z> <dir>}"
cd "${2:?usage: sign-updates.sh <x.y.z> <dir>}"
keys="${UPDATE_KEYS_FILE:-$ROOT/app/lib/update/update_keys.dart}"
files=("setding-$version-windows-x64-setup.exe" "setding-$version-linux-x64.AppImage")

fail() {
  echo "sign-updates: $1" >&2
  exit 1
}

[ -n "${UPDATE_SIGNING_KEY:-}" ] ||
  fail "UPDATE_SIGNING_KEY is missing (docs/development/releases.md#update-signing-key-once-owner)"
for file in "${files[@]}"; do
  [ -s "$file" ] || fail "$file is missing"
done

umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
printf '%s\n' "$UPDATE_SIGNING_KEY" >"$work/key.pem"
unset UPDATE_SIGNING_KEY

{
  echo "setding-update 1"
  echo "version $version"
  sha256sum -- "${files[@]}"
} >"$work/UPDATES"
openssl pkeyutl -sign -rawin -inkey "$work/key.pem" -in "$work/UPDATES" -out "$work/sig" ||
  fail "UPDATE_SIGNING_KEY does not sign"
rm "$work/key.pem"

accepted=
while read -r key; do
  # The DER form of an Ed25519 public key: a fixed head and the 32 bytes.
  {
    printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00'
    printf '%s' "$key" | base64 -d
  } >"$work/public.der"
  if openssl pkeyutl -verify -rawin -pubin -keyform DER -inkey "$work/public.der" \
    -in "$work/UPDATES" -sigfile "$work/sig" >/dev/null 2>&1; then
    accepted=1
  fi
done < <(sed -nE "/^const updateKeys/,/;/p" "$keys" | grep -oE "[A-Za-z0-9+/]{43}=")
[ -n "$accepted" ] || fail "the app does not accept this key (${keys#"$ROOT/"})"

install -m 644 "$work/UPDATES" UPDATES
base64 -w 0 "$work/sig" >UPDATES.sig
chmod 644 UPDATES.sig
cat UPDATES
