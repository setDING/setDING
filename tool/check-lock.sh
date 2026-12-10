#!/usr/bin/env bash
# One test gate at a time per machine (#1763). Sourced by tool/check.sh and
# tool/release-gate.sh, which call `check_lock "$@"` before anything else.
#
# Several sessions work on one machine, each in its own worktree. Their gates
# would compete for the CPU: the app tests alone keep every core busy, so two
# gates at once take longer each, and timing-sensitive tests fail in ways that
# look like flaky tests. A gate therefore waits until the one before it ended.
#
# check_lock runs the calling script again under `flock` on
# ${SETDING_CACHE:-${XDG_CACHE_HOME:-~/.cache}/setding}/check.lock and does not
# return; in that second run it returns at once. The lock belongs to the flock
# process alone (--close): it ends with the run, also when the run is killed,
# and a process the run leaves behind (a Gradle daemon, the emulator) does not
# keep it. A script started by a run that holds the lock (the check step of
# make release-gate, the tests of these scripts) does not take it again.
#
# CHECK_LOCK=0 runs without the lock. CHECK_LOCK_FILE is another lock file
# (the test, tool/test_check_lock.py). Without flock (macOS) nothing is locked.

check_lock() {
  [ "${CHECK_LOCK:-1}" != 0 ] || return 0
  [ -z "${SETDING_CHECK_LOCK_HELD:-}" ] || return 0
  command -v flock >/dev/null 2>&1 || return 0
  local lock="${CHECK_LOCK_FILE:-${SETDING_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/setding}/check.lock}"
  mkdir -p "$(dirname "$lock")"
  if ! flock --nonblock "$lock" true; then
    printf '\n==> waiting for another test gate on this machine to end (%s); CHECK_LOCK=0 does not wait\n' \
      "$(cat "$lock.holder" 2>/dev/null || echo 'unknown run')" >&2
  fi
  export SETDING_CHECK_LOCK_HELD=1
  # The holder is written under the lock, for the message above.
  # shellcheck disable=SC2016
  exec flock --close "$lock" bash -c \
    'printf "%s in %s, since %s" "$(basename "$1")" "$PWD" "$(date +%H:%M)" >"$0.holder"; exec bash "$@"' \
    "$lock" "$0" "$@"
}
