"""Tests of tool/start-server.sh (#1321).

The web, e2e and WebDriver starts pick a free port and only then start a
server on it; a strand of make release-gate running in parallel can take the
port in between. A real server (python3 -m http.server) is started through
start_on_free_port while free_port first returns a port that is taken.
"""

import os
import pathlib
import socket
import subprocess
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
HELPER = HERE / 'start-server.sh'

SCRIPT = r'''
set -euo pipefail
die() { echo "die: $*" >&2; exit 3; }
echo 0 >"$PICKS_FILE"
# The first TAKEN_PICKS picks return the taken port, then free ones. It runs
# in a subshell ($(free_port)), so it counts in a file.
free_port() {
  local picks
  picks=$(($(cat "$PICKS_FILE") + 1))
  echo "$picks" >"$PICKS_FILE"
  if [ "$picks" -le "$TAKEN_PICKS" ]; then echo "$TAKEN_PORT"; return; fi
  python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])'
}
. "$HELPER"
port=''
start_on_free_port port "the test server" / "$LOG" "$@"
echo "port=$port pid=$started_pid"
curl -s -o /dev/null -w '%{http_code}\n' "http://127.0.0.1:$port/"
kill "$started_pid"
'''

SERVER = ['python3', '-m', 'http.server', '{port}', '--bind', '127.0.0.1']


class StartServerTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        tmp = pathlib.Path(self.tmp.name)
        self.picks = tmp / 'picks'
        self.log = tmp / 'log'
        # Taken like by another process: bound and listening, never answering.
        self.taken = socket.socket()
        self.taken.bind(('127.0.0.1', 0))
        self.taken.listen()
        self.taken_port = self.taken.getsockname()[1]

    def tearDown(self):
        self.taken.close()
        self.tmp.cleanup()

    def run_script(self, command, taken_picks, attempts=None):
        env = dict(os.environ, HELPER=str(HELPER), PICKS_FILE=str(self.picks),
                   LOG=str(self.log), TAKEN_PORT=str(self.taken_port),
                   TAKEN_PICKS=str(taken_picks))
        if attempts is not None:
            env['START_ATTEMPTS'] = str(attempts)
        out = subprocess.run(['bash', '-c', SCRIPT, 'test', *command], env=env,
                             capture_output=True, text=True, timeout=60)
        return out, int(self.picks.read_text())

    def test_starts_again_on_another_port(self):
        out, picks = self.run_script(SERVER, taken_picks=1)
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertEqual(picks, 2)
        port = int(out.stdout.split('port=')[1].split()[0])
        self.assertNotEqual(port, self.taken_port)
        self.assertTrue(out.stdout.strip().endswith('200'), out.stdout)

    def test_without_retries_the_taken_port_fails(self):
        # The race of #1321 as it was: one attempt, the port taken.
        out, picks = self.run_script(SERVER, taken_picks=1, attempts=1)
        self.assertEqual(out.returncode, 3)
        self.assertIn('Address already in use', out.stderr)
        self.assertIn('die: the test server did not start', out.stderr)
        self.assertEqual(picks, 1)

    def test_gives_up_after_five_taken_ports(self):
        out, picks = self.run_script(SERVER, taken_picks=99)
        self.assertEqual(out.returncode, 3)
        self.assertEqual(picks, 5)

    def test_another_start_error_fails_at_once(self):
        out, picks = self.run_script(['sh', '-c', 'echo boom >&2; exit 2', '{port}'],
                                     taken_picks=0)
        self.assertEqual(out.returncode, 3)
        self.assertIn('boom', out.stderr)
        self.assertEqual(picks, 1)


if __name__ == '__main__':
    unittest.main()
