#!/usr/bin/env bash
# Runs make release-gate (docs/development/releases.md, issue #1312): every
# check before a release.
#
# First the full check (CHECK_FULL=1 tool/check.sh, itself parallel): when it
# fails, nothing else runs. Then three strands at the same time, each with its
# own log in build/release-gate/ (RELEASE_GATE_LOGS):
#
#   docker    make sbom (the Linux release build), then the server release test
#   web       the web integration tests in Chrome and in Firefox, side by side
#             (web-chrome, web-firefox; each builds into its own directory)
#   devices   the end-to-end tests, then the Android integration tests, one
#             after the other so their timing-sensitive tests do not compete
#
# A failing step does not stop the others; at the end the gate prints each
# strand's result and duration, the tail of every failed strand's log, and
# fails. Ctrl-C stops every strand (their own cleanup stops the emulator).
#
# RELEASE_GATE_PARALLEL=0 runs every step one after another in the order
# above, with the output on the terminal, and stops at the first failure.
# RELEASE_GATE_STUBS=<dir> runs <dir>/<step> instead of each step (the test,
# tool/test_release_gate.py).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# One gate at a time per machine, held for the whole release gate; its check
# step does not take the lock again (tool/check-lock.sh, #1763).
# shellcheck source=tool/check-lock.sh
. "$ROOT/tool/check-lock.sh"
check_lock "$@"
MAKE="${MAKE:-make}"
parallel="${RELEASE_GATE_PARALLEL:-1}"
logs="${RELEASE_GATE_LOGS:-$ROOT/build/release-gate}"

step() { printf '\n=== release-gate: %s\n' "$*"; }

# --- Steps ------------------------------------------------------------------

step_check() { CHECK_FULL=1 "$ROOT/tool/check.sh"; }
step_sbom() { "$MAKE" -C "$ROOT" sbom; }
step_server_release_test() { "$ROOT/tool/server-dist/release-test.sh"; }
step_web_chrome() { BROWSER=chrome "$ROOT/tool/web-test.sh"; }
step_web_firefox() { BROWSER=firefox "$ROOT/tool/web-test.sh"; }
step_e2e() { "$ROOT/tool/e2e-test.sh"; }
step_android() { "$ROOT/tool/android-test.sh"; }

# The strands and their steps, in the order of RELEASE_GATE_PARALLEL=0.
strands=(docker web devices)
declare -A strand_steps=(
  [docker]="sbom server-release-test"
  [web]="web-chrome web-firefox"
  [devices]="e2e android"
)
# Steps of a strand that run at the same time instead of one after another.
declare -A strand_parallel=([web]=1)

# run_step NAME: runs one step (or its stub).
run_step() {
  if [ -n "${RELEASE_GATE_STUBS:-}" ]; then
    "$RELEASE_GATE_STUBS/$1"
  else
    "step_${1//-/_}"
  fi
}

# timed_step NAME: runs one step and prints its result and duration.
timed_step() {
  local start=$SECONDS
  printf -- '--- %s\n' "$1"
  if run_step "$1"; then
    printf -- '--- %s: OK (%ds)\n' "$1" $((SECONDS - start))
  else
    printf -- '--- %s: FAILED (%ds)\n' "$1" $((SECONDS - start))
    return 1
  fi
}

# run_strand NAME: runs the strand's steps; a failing step does not stop the
# others. Returns non-zero when one failed.
run_strand() {
  local name="$1" status=0 s pids=()
  local -a names
  read -r -a names <<<"${strand_steps[$name]}"
  if [ "${strand_parallel[$name]:-0}" = 1 ]; then
    for s in "${names[@]}"; do
      # Each step's output stays together: its own log, appended when it ends.
      timed_step "$s" >"$logs/$name.$s.log" 2>&1 &
      pids+=("$!")
    done
    for s in "${!pids[@]}"; do
      wait "${pids[$s]}" || status=1
      cat "$logs/$name.${names[$s]}.log"
    done
  else
    for s in "${names[@]}"; do timed_step "$s" || status=1; done
  fi
  return "$status"
}

# --- Sequential -------------------------------------------------------------

if [ "$parallel" = 0 ]; then
  step "check"
  run_step check
  for name in "${strands[@]}"; do
    for s in ${strand_steps[$name]}; do
      step "$s"
      run_step "$s"
    done
  done
  step "Release gate passed (${SECONDS}s)"
  exit 0
fi

# --- Parallel ---------------------------------------------------------------

step "check"
run_step check

rm -rf "$logs"
mkdir -p "$logs"
pids=()
# Ctrl-C reaches only this script: background jobs of a script ignore SIGINT.
# Terminate the whole process group; each test script's EXIT trap cleans up.
stop_strands() {
  trap '' INT TERM
  step "interrupted: stopping the strands"
  kill -TERM 0 2>/dev/null || true
  wait || true
  exit 130
}
trap stop_strands INT TERM

step "running in parallel: ${strands[*]} (logs: $logs/<strand>.log)"
start=$SECONDS
for name in "${strands[@]}"; do
  # The strand records its own end: the strands end in any order.
  ( status=0; run_strand "$name" || status=$?; echo "$SECONDS" >"$logs/$name.end"; exit "$status" ) \
    >"$logs/$name.log" 2>&1 &
  pids+=("$!")
done

failed=()
for i in "${!pids[@]}"; do
  name="${strands[$i]}"
  if wait "${pids[$i]}"; then result=OK; else result=FAILED; failed+=("$name"); fi
  end="$(cat "$logs/$name.end" 2>/dev/null || echo "$SECONDS")"
  printf -- '--- %-8s %-7s (%ds: %s)\n' "$name" "$result" $((end - start)) \
    "$(grep -E '^--- [^ ]+: (OK|FAILED)' "$logs/$name.log" | sed 's/^--- //' | paste -sd ',' - | sed 's/,/, /g')"
done
trap - INT TERM

if [ ${#failed[@]} -gt 0 ]; then
  for name in "${failed[@]}"; do
    step "$name failed – last 200 lines of $logs/$name.log:"
    tail -n 200 "$logs/$name.log"
  done
  step "Release gate failed: ${failed[*]}"
  exit 1
fi

step "Release gate passed (${SECONDS}s)"
