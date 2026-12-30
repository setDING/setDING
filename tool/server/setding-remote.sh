#!/usr/bin/env bash
# What the owner's watch host (tool/server/watch/) may do on a setDING server,
# and nothing else (#2038). Installed by install.sh as
# /usr/local/bin/setding-remote and run by the forced command of its SSH key
# in ~/.ssh/authorized_keys (docs/operations/server.md, Off-site copy):
#
#   command="sudo -n /usr/local/bin/setding-remote \"$SSH_ORIGINAL_COMMAND\"",restrict ssh-ed25519 …
#
# The request is what the client asked ssh to run:
#
#   backup    the newest backup and the settings file, as a tar stream
#   status    facts for the monitoring (#2037), one name=number per line:
#             disk (percent used), backup_age (hours, -1 without a backup),
#             purge_failures (nightly purges with errors in the last 24 hours)
#
# Environment (for the tests): PB_DATA, ENV_FILE. sudo drops the environment,
# so the request comes as the first argument.
set -euo pipefail

PB_DATA="${PB_DATA:-/var/lib/setding/pb_data}"
ENV_FILE="${ENV_FILE:-/etc/setding/setding.env}"

fail() { echo "setding-remote: $*" >&2; exit 1; }

backup() {
  local newest
  # -type f: a link in the data of the service is never followed.
  newest="$(find "$PB_DATA/backups" -maxdepth 1 -type f -name '*.zip' -printf '%T@ %f\n' 2>/dev/null |
    sort -rn | head -n 1 | cut -d' ' -f2-)"
  [ -n "$newest" ] || fail "no backup on this server yet"
  tar -cf - -C "$PB_DATA/backups" "./$newest" -C "$(dirname "$ENV_FILE")" "./$(basename "$ENV_FILE")"
}

status() {
  local newest age=-1 failures=0 logs="$PB_DATA/auxiliary.db"
  newest="$(find "$PB_DATA/backups" -maxdepth 1 -type f -name '*.zip' -printf '%T@\n' 2>/dev/null |
    sort -rn | head -n 1 | cut -d. -f1)"
  [ -z "$newest" ] || age=$((($(date +%s) - newest) / 3600))
  if [ -f "$logs" ]; then
    # trash.pb.js logs this when the nightly purge could not delete all.
    failures="$(sqlite3 -readonly "$logs" "SELECT count(*) FROM _logs
      WHERE message = 'Trash not purged completely' AND created > datetime('now', '-1 day');")"
  fi
  echo "disk=$(df --output=pcent "$PB_DATA" | tail -n 1 | tr -dc '0-9')"
  echo "backup_age=$age"
  echo "purge_failures=$failures"
}

case "${1:-${SSH_ORIGINAL_COMMAND:-}}" in
  backup) backup ;;
  status) status ;;
  *) fail "not allowed (backup, status)" ;;
esac
