#!/usr/bin/env bash
# Looks after the owner's production server from another host, the Proxmox at
# home (#2037, #2038). Installed by setup.sh in this folder; run by systemd timers as
# the user setding-watch:
#
#   setding-watch fetch    copy the newest backup and the settings file here,
#                          check it and store it encrypted
#   setding-watch check    check the server, its disk, its backups and the copies
#                          here; mail when something is wrong or right again
#   setding-watch test     send a test mail
#
# Settings come from /etc/setding-watch/config (CONFIG for the tests):
#
#   SOURCE       SSH target of the server, e.g. debian@<vps>
#   BACKUP_DIR   where the encrypted copies are kept
#   KEEP_DAYS    how long (default 14, as on the server: the data of a closed
#                organization must be gone from the copies as well)
#   RECIPIENT    file with the public GPG key the copies are encrypted for; the
#                private key is not on this host
#   URL          health address as users reach it, through the tunnel
#   MAIL_TO      who gets the mails
#   DISK_MAX     percent of the server's disk in use that is still fine (80)
#   SSH, SENDMAIL, STATE, TRIES, PAUSE   for the tests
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
URL="${URL:-https://api.setding.app/api/health}"
MAIL_TO="${MAIL_TO:-root}"
DISK_MAX="${DISK_MAX:-80}"
SENDMAIL="${SENDMAIL:-/usr/sbin/sendmail -t}"
STATE="${STATE:-/var/lib/setding-watch/state}"
# A single failed request is no outage.
TRIES="${TRIES:-3}"
PAUSE="${PAUSE:-20}"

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

mail() { # subject, text
  printf 'To: %s\nSubject: %s\nContent-Type: text/plain; charset=utf-8\n\n%s\n' \
    "$MAIL_TO" "$1" "$2" | $SENDMAIL
}

# Tries a command TRIES times.
try() {
  local n
  for n in $(seq 1 "$TRIES"); do
    "$@" && return 0
    [ "$n" -eq "$TRIES" ] || sleep "$PAUSE"
  done
  return 1
}

healthy() { curl -fsS -o /dev/null --max-time 20 "$URL" 2>/dev/null; }

# Prints one line per problem: a fixed name, a tab and the text of the mail.
problems() {
  local status disk age failures copy
  try healthy || printf 'server\tThe server does not answer at %s.\n' "$URL"
  if status="$(try remote status 2>/dev/null)"; then
    disk="$(sed -n 's/^disk=\([0-9]*\)$/\1/p' <<<"$status")"
    age="$(sed -n 's/^backup_age=\(-\{0,1\}[0-9]*\)$/\1/p' <<<"$status")"
    failures="$(sed -n 's/^purge_failures=\([0-9]*\)$/\1/p' <<<"$status")"
    if [ -z "$disk" ] || [ -z "$age" ] || [ -z "$failures" ]; then
      printf 'status\tThe status of %s is incomplete.\n' "$SOURCE"
    else
      [ "$disk" -le "$DISK_MAX" ] ||
        printf 'disk\tThe disk of the server is %s %% full (limit %s %%).\n' "$disk" "$DISK_MAX"
      if [ "$age" -lt 0 ]; then
        printf 'backup\tThere is no backup on the server.\n'
      elif [ "$age" -ge "$MAX_AGE_HOURS" ]; then
        printf 'backup\tThe newest backup on the server is %s hours old.\n' "$age"
      fi
      [ "$failures" -eq 0 ] ||
        printf 'purge\tThe nightly purge of the trash had errors (admin UI, Logs).\n'
    fi
  else
    printf 'status\tThe status of %s cannot be read over SSH.\n' "$SOURCE"
  fi
  # Fetched once a night, so a copy may be a few hours older than a backup.
  copy="$(find "$BACKUP_DIR" -maxdepth 1 -type f -name '*.tar.gpg' \
    -mmin "-$(((MAX_AGE_HOURS + 4) * 60))" 2>/dev/null | head -n 1)"
  [ -n "$copy" ] ||
    printf 'copy\tNo off-site copy was stored in the last %s hours (journalctl -u setding-watch-fetch).\n' \
      "$((MAX_AGE_HOURS + 4))"
}

# Mails when the set of problems changes, and once a day while one lasts.
check() {
  local found names before="" text
  found="$(problems)"
  names="$(cut -f1 <<<"$found" | sort | paste -sd ' ')"
  text="$(cut -f2- <<<"$found")"
  [ ! -f "$STATE" ] || before="$(cat "$STATE")"
  [ -z "$found" ] || echo "$text"
  if [ "$names" = "$before" ]; then
    [ -n "$names" ] && [ -n "$(find "$STATE" -mmin +1440)" ] || return 0
  fi
  if [ -n "$names" ]; then
    mail "setDING: problem ($names)" "$text"
  else
    mail "setDING: all fine again" "Solved: $before"
  fi
  # Only after the mail went out: otherwise the next check tries again.
  printf '%s\n' "$names" >"$STATE"
}

case "${1:-}" in
  fetch) fetch ;;
  check) check ;;
  test) mail "setDING: test" "Mails of setding-watch on $(hostname) arrive." ;;
  *) echo "usage: setding-watch fetch|check|test" >&2; exit 2 ;;
esac
