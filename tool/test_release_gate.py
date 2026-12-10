"""Tests of the runner of make release-gate (tool/release-gate.sh, #1312).

Every step is a stub (RELEASE_GATE_STUBS) that records when it starts and
ends. Steps that must run at the same time wait for each other's start, so
the tests prove the overlap without depending on timing.
"""

import os
import stat
import subprocess
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, 'release-gate.sh')

STEPS = ['check', 'sbom', 'server-release-test', 'web-chrome', 'web-firefox',
         'e2e', 'android']

# The first step of each strand, and both web steps: running at the same time.
TOGETHER = ['sbom', 'web-chrome', 'web-firefox', 'e2e']

STUB = """#!/usr/bin/env bash
set -eu
echo "start {name}" >>"$EVENTS"
echo "{name}: some output"
if [ "${{WAIT_TOGETHER:-0}}" = 1 ] && [[ " {together} " == *" {name} "* ]]; then
  touch "$MARKS/{name}"
  for _ in $(seq 200); do
    all=1
    for other in {together}; do [ -e "$MARKS/$other" ] || all=0; done
    [ "$all" = 1 ] && break
    sleep 0.05
  done
  [ "$all" = 1 ] || {{ echo "{name}: the others did not start" >&2; exit 3; }}
fi
echo "end {name}" >>"$EVENTS"
if [[ " ${{FAIL:-}} " == *" {name} "* ]]; then echo "{name}: broken" >&2; exit 1; fi
"""


class ReleaseGateTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        base = self.dir.name
        self.stubs = os.path.join(base, 'stubs')
        self.marks = os.path.join(base, 'marks')
        self.events = os.path.join(base, 'events')
        for d in (self.stubs, self.marks):
            os.mkdir(d)
        for name in STEPS:
            path = os.path.join(self.stubs, name)
            with open(path, 'w') as f:
                f.write(STUB.format(name=name, together=' '.join(TOGETHER)))
            os.chmod(path, os.stat(path).st_mode | stat.S_IXUSR)

    def tearDown(self):
        self.dir.cleanup()

    def run_gate(self, parallel=True, fail=''):
        env = dict(os.environ,
                   RELEASE_GATE_STUBS=self.stubs,
                   # The runner is tested, not the lock (test_check_lock.py):
                   # no waiting for a real gate on this machine.
                   CHECK_LOCK='0',
                   RELEASE_GATE_LOGS=os.path.join(self.dir.name, 'logs'),
                   RELEASE_GATE_PARALLEL='1' if parallel else '0',
                   WAIT_TOGETHER='1' if parallel else '0',
                   EVENTS=self.events, MARKS=self.marks, FAIL=fail)
        result = subprocess.run(['bash', SCRIPT], env=env, capture_output=True,
                                text=True, timeout=60)
        events = []
        if os.path.exists(self.events):
            with open(self.events) as f:
                events = f.read().split('\n')[:-1]
        return result, events

    def assert_before(self, events, first, then):
        self.assertLess(events.index(first), events.index(then),
                        f'{first} before {then}: {events}')

    def test_strands_run_at_the_same_time_after_the_check(self):
        result, events = self.run_gate()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(sorted(e.split()[1] for e in events if e.startswith('start')),
                         sorted(STEPS))
        for name in STEPS[1:]:
            self.assert_before(events, 'end check', f'start {name}')
        # Within a strand, one after another.
        self.assert_before(events, 'end sbom', 'start server-release-test')
        self.assert_before(events, 'end e2e', 'start android')
        self.assertIn('Release gate passed', result.stdout)

    def test_a_failing_check_runs_nothing_else(self):
        result, events = self.run_gate(fail='check')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(events, ['start check', 'end check'])

    def test_a_failing_step_does_not_stop_the_others(self):
        result, events = self.run_gate(fail='e2e')
        self.assertNotEqual(result.returncode, 0)
        # Android still runs after the failed end-to-end tests, and so does
        # every other strand.
        for name in STEPS:
            self.assertIn(f'end {name}', events)
        self.assertRegex(result.stdout, r'--- devices +FAILED')
        self.assertRegex(result.stdout, r'--- docker +OK')
        self.assertRegex(result.stdout, r'--- web +OK')
        # The failed strand's log, with the step's own error output.
        self.assertIn('e2e: broken', result.stdout)
        self.assertIn('Release gate failed: devices', result.stdout)

    def test_both_web_runs_are_reported(self):
        result, _ = self.run_gate(fail='web-firefox')
        self.assertNotEqual(result.returncode, 0)
        self.assertRegex(result.stdout, r'--- web +FAILED')
        self.assertIn('web-chrome: OK', result.stdout)
        self.assertIn('web-firefox: FAILED', result.stdout)
        self.assertIn('web-firefox: broken', result.stdout)

    def test_sequential_keeps_the_order_and_stops_at_the_first_failure(self):
        result, events = self.run_gate(parallel=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(events, [f'{e} {name}' for name in STEPS for e in ('start', 'end')])

        os.remove(self.events)
        result, events = self.run_gate(parallel=False, fail='web-chrome')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(events[-1], 'end web-chrome')
        self.assertNotIn('start web-firefox', events)


if __name__ == '__main__':
    unittest.main()
