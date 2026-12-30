#!/usr/bin/env bash
# Puts the previous version of the setDING server back after an update that
# does not answer (#2039). Started by install.sh, as root on the server:
#
#   rollback.sh <previous-bundle-dir> [backup.zip] [previous-unit-file]
#
# Links the previous bundle, restores the backup written before the update if
# the new version has migrated the data, restarts the service and checks it.
# Exits with 0 when the previous version answers.
#
# Data that was not migrated stays as it is, so nothing written since the
# backup is lost. The backup is unpacked and checked before anything is
# replaced; the replaced data is deleted only when the server answers.
#
# Environment (for the tests): OPT, PB_DATA, OWNER, SYSTEMCTL, SETDING, UNIT,
# WAIT (seconds the server has to answer).
set -euo pipefail

previous="${1:?usage: rollback.sh <previous-bundle-dir> [backup.zip] [previous-unit-file]}"
backup="${2:-}"
unit="${3:-}"
OPT="${OPT:-/opt/setding}"
PB_DATA="${PB_DATA:-/var/lib/setding/pb_data}"
OWNER="${OWNER:-setding}"
SYSTEMCTL="${SYSTEMCTL:-systemctl}"
SETDING="${SETDING:-/usr/local/bin/setding}"
UNIT="${UNIT:-/etc/systemd/system/setding.service}"
WAIT="${WAIT:-30}"

fail() { echo "rollback.sh: $*" >&2; exit 1; }
migrations() { sqlite3 "$1" 'SELECT file FROM _migrations ORDER BY file;'; }

[ -x "$previous/pocketbase" ] || fail "no server bundle in $previous"
new="$PB_DATA/.restore"
replaced="$PB_DATA/.replaced"
rm -rf "$new"
[ ! -e "$replaced" ] || fail "$replaced is left from an earlier rollback; look at it first"

"$SYSTEMCTL" stop setding.service || true
if [ -n "$backup" ]; then
  mkdir "$new"
  unzip -q "$backup" -d "$new" || fail "cannot unpack $backup; the data was not changed"
  [ "$(sqlite3 "$new/data.db" 'PRAGMA integrity_check;')" = ok ] ||
    fail "$backup is damaged; the data was not changed"
  if [ "$(migrations "$new/data.db")" = "$(migrations "$PB_DATA/data.db")" ]; then
    echo "the data was not migrated and stays as it is"
  else
    mkdir "$replaced"
    find "$PB_DATA" -mindepth 1 -maxdepth 1 \
      ! -name backups ! -name .restore ! -name .replaced -exec mv -t "$replaced" {} +
    find "$new" -mindepth 1 -maxdepth 1 -exec mv -t "$PB_DATA" {} +
    if id "$OWNER" >/dev/null 2>&1; then
      find "$PB_DATA" -mindepth 1 -maxdepth 1 ! -name backups ! -name .replaced \
        -exec chown -h -R "$OWNER:" {} +
    fi
    echo "data restored from $(basename "$backup")"
  fi
  rm -rf "$new"
fi

ln -sfn "$previous" "$OPT/current"
echo "current -> $(basename "$previous")"
if [ -n "$unit" ]; then
  install -m 644 "$unit" "$UNIT"
  "$SYSTEMCTL" daemon-reload
  echo "previous setding.service put back"
fi
"$SYSTEMCTL" restart setding.service || true

for _ in $(seq 1 "$WAIT"); do
  if "$SETDING" healthcheck >/dev/null 2>&1; then
    rm -rf "$replaced"
    exit 0
  fi
  sleep 1
done
[ ! -e "$replaced" ] || echo "the data of the new version is kept in $replaced" >&2
fail "the previous version does not answer either; see: journalctl -u setding"
