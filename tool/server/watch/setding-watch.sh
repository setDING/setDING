#!/usr/bin/env bash
# Looks after the owner's production server from another host, the Proxmox at
# home (#2038). Installed by setup.sh in this folder; run by systemd timers as
# the user setding-watch:
#
#   setding-watch fetch    copy the newest backup and the settings file here,
#                          check it and store it encrypted
#
# Settings come from /etc/setding-watch/config (CONFIG for the tests):
#
#   SOURCE       SSH target of the server, e.g. debian@<vps>
#   BACKUP_DIR   where the encrypted copies are kept
#   KEEP_DAYS    how long (default 14, as on the server: the data of a closed
#                organization must be gone from the copies as well)
#   RECIPIENT    file with the public GPG key the copies are encrypted for; the
#                private key is not on this host
#   SSH          ssh with its options (for the tests)
set -euo pipefail

CONFIG="${CONFIG:-/etc/setding-watch/config}"
# shellcheck source=/dev/null # on the host, not in the repository
. "$CONFIG"
: "${SOURCE:?SOURCE is missing in $CONFIG}"
BACKUP_DIR="${BACKUP_DIR:-/var/lib/setding-watch/backups}"
KEEP_DAYS="${KEEP_DAYS:-14}"
RECIPIENT="${RECIPIENT:-/etc/setding-watch/recipient.asc}"
SSH="${SSH:-ssh -i /etc/setding-watch/id_ed25519 -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=20}"
# A backup is written every night; an older one means that this has stopped.
MAX_AGE_HOURS="${MAX_AGE_HOURS:-26}"

umask 077
fail() { echo "setding-watch: $*" >&2; exit 1; }

# Asks setding-remote on the server; the forced command of the key decides.
remote() { $SSH "$SOURCE" "$1"; }

fetch() {
  local tmp zip name copy age
  mkdir -p "$BACKUP_DIR"
  tmp="$(mktemp -d "$BACKUP_DIR/.fetch.XXXXXX")"
  # shellcheck disable=SC2064 # the path of now
  trap "rm -rf '$tmp'" EXIT
  remote backup >"$tmp/copy.tar" || fail "no backup received from $SOURCE"
  mkdir "$tmp/new"
  tar -xf "$tmp/copy.tar" --no-same-owner -C "$tmp/new" || fail "the copy is damaged (tar)"
  zip="$(find "$tmp/new" -maxdepth 1 -type f -name '*.zip')"
  [ -n "$zip" ] && [ "$(printf '%s\n' "$zip" | wc -l)" -eq 1 ] || fail "the copy holds no backup"
  [ -s "$tmp/new/setding.env" ] || fail "the copy holds no settings file"
  # The copy is worth something only if it can be restored.
  unzip -tq "$zip" >/dev/null || fail "the backup $(basename "$zip") is damaged (zip)"
  unzip -q "$zip" 'data.db*' -d "$tmp/db" || fail "the backup $(basename "$zip") holds no database"
  [ "$(sqlite3 "$tmp/db/data.db" 'PRAGMA integrity_check;' 2>&1)" = ok ] ||
    fail "the database in $(basename "$zip") is damaged"
  age=$((($(date +%s) - $(stat -c %Y "$zip")) / 3600))
  name="$(basename "$zip" .zip)"
  copy="$BACKUP_DIR/$(date -d "@$(stat -c %Y "$zip")" +%Y%m%d-%H%M%S)-$name.tar.gpg"
  gpg --homedir "$tmp" --batch --yes --quiet --compress-algo none \
    --recipient-file "$RECIPIENT" --output "$tmp/copy.gpg" --encrypt "$tmp/copy.tar" ||
    fail "the copy cannot be encrypted for $RECIPIENT"
  mv "$tmp/copy.gpg" "$copy"
  echo "stored $copy ($(du -h "$copy" | cut -f1))"
  # After the new copy is there, and never the last one.
  find "$BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gpg' ! -path "$copy" \
    -mmin "+$((KEEP_DAYS * 1440))" -print -delete | sed 's/^/removed /'
  [ "$age" -lt "$MAX_AGE_HOURS" ] ||
    fail "the newest backup on $SOURCE is $age hours old; does the server still write one every night?"
}

case "${1:-}" in
  fetch) fetch ;;
  *) echo "usage: setding-watch fetch" >&2; exit 2 ;;
esac
