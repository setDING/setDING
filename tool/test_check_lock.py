"""Tests of tool/check-lock.sh: one test gate at a time per machine (#1763).

A small script takes the lock like tool/check.sh does, records its start and
end and waits for a file before it ends, so the tests prove the order without
depending on timing.
"""

import os
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
HELPER = HERE / "check-lock.sh"

GATE = """#!/usr/bin/env bash
set -euo pipefail
. "$HELPER"
check_lock "$@"
echo "start $1" >>"$EVENTS"
if [ "${LEAVE_BEHIND:-0}" = 1 ]; then
  # A process that outlives the gate, like a Gradle daemon.
  (sleep 30 &) >/dev/null 2>&1
fi
for _ in $(seq 400); do
  [ -e "$DIR/release-$1" ] && break
  sleep 0.05
done
echo "end $1" >>"$EVENTS"
exit "${STATUS:-0}"
"""


def wait_for(condition, what):
    for _ in range(400):
        if condition():
            return
        time.sleep(0.05)
    raise AssertionError(f"timed out waiting for {what}")


@unittest.skipUnless(
    subprocess.run(["sh", "-c", "command -v flock"], capture_output=True).returncode == 0,
    "flock is not installed: nothing is locked",
)
class CheckLockTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = Path(tmp.name)
        self.events = self.dir / "events"
        self.events.touch()
        self.gate = self.dir / "gate.sh"
        self.gate.write_text(GATE)
        self.running = []
        self.addCleanup(self.stop)

    def stop(self):
        for p in self.running:
            if p.poll() is None:
                p.kill()
            p.communicate()

    def start(self, name, **env):
        environment = dict(
            os.environ, HELPER=str(HELPER), EVENTS=str(self.events), DIR=str(self.dir),
            CHECK_LOCK_FILE=str(self.dir / "cache" / "check.lock"), **env,
        )
        # As a run of its own: not inside a gate that holds the lock already.
        if "SETDING_CHECK_LOCK_HELD" not in env:
            environment.pop("SETDING_CHECK_LOCK_HELD", None)
        if "CHECK_LOCK" not in env:
            environment.pop("CHECK_LOCK", None)
        p = subprocess.Popen(
            ["bash", str(self.gate), name], env=environment, cwd=self.dir,
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        self.running.append(p)
        return p

    def release(self, name):
        (self.dir / f"release-{name}").touch()

    def log(self):
        return self.events.read_text().split("\n")[:-1]

    def started(self, name):
        return lambda: f"start {name}" in self.log()

    def test_a_second_gate_waits_for_the_first(self):
        first = self.start("a")
        wait_for(self.started("a"), "the first gate")
        second = self.start("b")
        # The second gate says what it waits for, and does not start.
        wait_for(lambda: (self.dir / "cache" / "check.lock.holder").exists(), "the holder")
        time.sleep(0.3)
        self.assertEqual(self.log(), ["start a"])
        self.release("a")
        self.release("b")
        self.assertEqual(first.wait(timeout=30), 0)
        self.assertEqual(second.wait(timeout=30), 0)
        self.assertEqual(self.log(), ["start a", "end a", "start b", "end b"])
        message = second.stderr.read()
        self.assertIn("waiting for another test gate on this machine", message)
        self.assertIn(f"gate.sh in {self.dir}", message)
        self.assertEqual(first.stderr.read(), "")

    def test_the_status_of_the_gate_is_kept(self):
        self.release("a")
        gate = self.start("a", STATUS="7")
        self.assertEqual(gate.wait(timeout=30), 7)

    def test_a_killed_gate_frees_the_lock(self):
        first = self.start("a")
        wait_for(self.started("a"), "the first gate")
        first.kill()
        first.wait(timeout=30)
        self.release("b")
        self.assertEqual(self.start("b").wait(timeout=30), 0)
        self.assertEqual(self.log(), ["start a", "start b", "end b"])
        # Only the lock's process was killed: let the rest of the gate end.
        self.release("a")

    def test_a_process_left_behind_does_not_keep_the_lock(self):
        self.release("a")
        self.release("b")
        self.assertEqual(self.start("a", LEAVE_BEHIND="1").wait(timeout=30), 0)
        second = self.start("b")
        self.assertEqual(second.wait(timeout=10), 0)
        self.assertNotIn("waiting", second.stderr.read())

    def test_a_gate_inside_a_gate_does_not_wait(self):
        # The check step of make release-gate, and the tests of the gate
        # scripts in the tools job.
        outer = self.start("a")
        wait_for(self.started("a"), "the outer gate")
        self.release("b")
        inner = self.start("b", SETDING_CHECK_LOCK_HELD="1")
        self.assertEqual(inner.wait(timeout=30), 0)
        self.assertEqual(self.log(), ["start a", "start b", "end b"])
        self.release("a")
        self.assertEqual(outer.wait(timeout=30), 0)

    def test_check_lock_0_does_not_wait(self):
        first = self.start("a")
        wait_for(self.started("a"), "the first gate")
        self.release("b")
        self.assertEqual(self.start("b", CHECK_LOCK="0").wait(timeout=30), 0)
        self.release("a")
        self.assertEqual(first.wait(timeout=30), 0)


class GateScriptsTest(unittest.TestCase):
    def test_both_gates_take_the_lock_before_anything_else(self):
        for name in ("check.sh", "release-gate.sh"):
            with self.subTest(script=name):
                code = [
                    line for line in (HERE / name).read_text().splitlines()
                    if line.strip() and not line.startswith("#")
                ]
                self.assertEqual(code[:4], [
                    "set -euo pipefail",
                    'ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"',
                    '. "$ROOT/tool/check-lock.sh"',
                    'check_lock "$@"',
                ])


if __name__ == "__main__":
    unittest.main()
