#!/usr/bin/env bash
# Installs a server bundle on one of the owner's hosts (make server-install,
# make server-release; ADR-0014, ADR-0063 §7): copies tool/server/install.sh,
# backup-now.sh, the systemd unit of the self-hosting docs and the bundle,
# and runs install.sh there as root (directly or with sudo -n).
#
#   deploy.sh                 a bundle built now from the working tree (or SRC),
#                             stamped X.Y.Z-dev+<commit> (test servers)
#   deploy.sh --release X.Y.Z the bundle published with the GitHub Release vX.Y.Z,
#                             checked against its SHA256SUMS, whose cosign
#                             signature is verified first (#1305; cosign is
#                             required; releases before 0.24.0 have none)
#
# Environment:
#   SERVER          SSH target (required)
#   SSH             ssh command (default: ssh)
#   SRC             checkout to build from (default: the repository root)
#   SERVER_VERSION  version to stamp a built bundle with (default:
#                   tool/release/version-stamp.sh)
#   COSIGN          cosign binary (default: cosign)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SERVER="${SERVER:?SERVER is not set}"
SSH="${SSH:-ssh}"
fail() { echo "deploy: $*" >&2; exit 1; }
# The first release whose SHA256SUMS is signed (#1305).
FIRST_SIGNED=0.24.0

release=""
if [ "${1:-}" = --release ]; then
  release="${2:?usage: deploy.sh --release X.Y.Z}"
  release="${release#v}"
fi

# shellcheck disable=SC2086 # SSH may carry options
arch="$($SSH "$SERVER" dpkg --print-architecture)"
case "$arch" in amd64 | arm64) ;; *) fail "unsupported architecture on $SERVER: $arch" ;; esac

setup="$(mktemp -d)"
trap 'rm -rf "$setup"' EXIT

if [ -n "$release" ]; then
  command -v gh >/dev/null || fail "the GitHub CLI (gh) is required"
  # Only the X.Y.Z part counts: 0.24.0-beta.2 is signed, 0.23.1 is not.
  base="${release%%-*}"
  signed=1
  if [ "$(printf '%s\n' "$base" "$FIRST_SIGNED" | sort -V | head -n1)" != "$FIRST_SIGNED" ]; then
    signed=""
  fi
  if [ -n "$signed" ]; then
    COSIGN="${COSIGN:-cosign}"
    command -v "$COSIGN" >/dev/null ||
      fail "cosign is required to verify the release (https://docs.sigstore.dev/cosign/)"
  fi
  asset="setding-server-$release-linux-$arch.tar.gz"
  echo "Bundle: $asset (GitHub Release v$release)"
  patterns=(--pattern "$asset" --pattern SHA256SUMS)
  [ -n "$signed" ] && patterns+=(--pattern SHA256SUMS.sigstore.json)
  gh release download "v$release" --repo setDING/setDING "${patterns[@]}" --dir "$setup" ||
    fail "v$release has no published $asset"
  [ -f "$setup/$asset" ] || fail "v$release has no published $asset"
  [ -f "$setup/SHA256SUMS" ] || fail "v$release has no SHA256SUMS"
  if [ -n "$signed" ]; then
    [ -f "$setup/SHA256SUMS.sigstore.json" ] || fail "v$release has no signature of SHA256SUMS"
    COSIGN="$COSIGN" "$ROOT/tool/server-dist/verify-sums.sh" "$setup" >/dev/null 2>"$setup/verify.log" || {
      cat "$setup/verify.log" >&2
      fail "the signature or the checksum of $asset does not verify"
    }
    echo "Signature: verified (release workflow on a version tag)"
  else
    echo "Signature: none (releases before $FIRST_SIGNED are not signed)"
    (cd "$setup" && sha256sum --ignore-missing -c SHA256SUMS >/dev/null) ||
      fail "$asset does not match SHA256SUMS"
  fi
  mv "$setup/$asset" "$setup/bundle.tar.gz"
  rm -f "$setup/SHA256SUMS" "$setup/SHA256SUMS.sigstore.json" "$setup/verify.log"
else
  src="${SRC:-$ROOT}"
  version="${SERVER_VERSION:-$("$ROOT/tool/release/version-stamp.sh" "$src")}"
  echo "Bundle: built from $src, $version ($arch)"
  case "$version" in
    *-dev+*) echo "Not a release; production gets releases only (make server-release)." ;;
  esac
  built="$(ARCH="$arch" OUT="$setup/out" SERVER_VERSION="$version" SRC="$src" \
    "$ROOT/tool/server-dist/build-bundle.sh")"
  mv "$built" "$setup/bundle.tar.gz"
  rm -rf "$setup/out"
fi

cp "$ROOT/tool/server/install.sh" "$ROOT/tool/server/backup-now.sh" "$setup/"
# The unit the self-hosting docs show (the same in both languages).
"$ROOT/tool/server-dist/doc-example.py" native setding.service >"$setup/setding.service"

# shellcheck disable=SC2016 # expanded on the server
remote='d=$(mktemp -d /tmp/setding-setup.XXXXXX) && tar -C "$d" -xzf - &&
  if [ "$(id -u)" -eq 0 ]; then bash "$d/install.sh" "$d"; else sudo -n bash "$d/install.sh" "$d"; fi;
  s=$?; rm -rf "$d"; exit $s'
# shellcheck disable=SC2086 # SSH may carry options
tar -czf - -C "$setup" . | $SSH "$SERVER" "$remote"
