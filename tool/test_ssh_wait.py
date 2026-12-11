"""Tests that a deploy tries a reset SSH connection again (regression test for #1774).

`make server-release` of v0.29.0 failed twice with "Connection reset by … port
22" on its first ssh command, before anything was changed on the server. ssh is
a stub here that fails like a reset connection (exit code 255) a number of
times; nothing reaches a server.
"""

import os
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
WAIT = ROOT / 'tool' / 'server' / 'ssh-wait.sh'


class SshWaitTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.calls = pathlib.Path(self.tmp.name) / 'calls'
        self.ssh = pathlib.Path(self.tmp.name) / 'ssh'

    def tearDown(self):
        self.tmp.cleanup()

    def stub(self, resets, then='exit 0'):
        # Fails with 255 for the first `resets` calls, then runs `then`.
        self.ssh.write_text(f'''#!/bin/sh
echo "$*" >>"{self.calls}"
[ "$(wc -l <"{self.calls}")" -le {resets} ] && {{ echo "Connection reset by 192.0.2.1 port 22" >&2; exit 255; }}
{then}
''')
        self.ssh.chmod(0o755)

    def run_script(self, *cmd, **env):
        values = {**os.environ, 'SSH': str(self.ssh), 'SSH_CONNECT_PAUSE': '0', **env}
        return subprocess.run([str(c) for c in cmd], capture_output=True, text=True,
                              env=values, check=False, timeout=60)

    def count(self):
        return len(self.calls.read_text().splitlines())

    def test_a_reset_connection_is_tried_again(self):
        self.stub(resets=2)
        result = self.run_script(WAIT, 'debian@prod')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.count(), 3)
        self.assertIn('attempt 1 of 5', result.stderr)

    def test_it_gives_up_after_the_attempts(self):
        self.stub(resets=99)
        result = self.run_script(WAIT, 'debian@prod', SSH_CONNECT_TRIES='3')
        self.assertEqual(result.returncode, 255)
        self.assertEqual(self.count(), 3)
        self.assertIn('no SSH connection to debian@prod after 3 attempts', result.stderr)

    def test_a_failure_on_the_server_is_not_tried_again(self):
        self.stub(resets=0, then='exit 1')
        result = self.run_script(WAIT, 'debian@prod')
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.count(), 1)

    def test_the_server_deploy_survives_a_reset_first_connection(self):
        # The stub answers an architecture the deploy refuses, so it stops
        # right after the connection, before it builds or sends anything.
        self.stub(resets=2, then='case "$*" in *dpkg*) echo riscv64;; esac')
        result = self.run_script(ROOT / 'tool' / 'server' / 'deploy.sh', SERVER='debian@prod')
        self.assertIn('unsupported architecture on debian@prod: riscv64', result.stderr)

    def test_the_site_deploy_opens_the_connection_before_it_sends(self):
        script = (ROOT / 'tool' / 'site' / 'deploy-site.sh').read_text()
        self.assertLess(script.index('ssh-wait.sh" "$SERVER_SITE"'),
                        script.index('$SSH "$SERVER_SITE" "$remote"'))


if __name__ == '__main__':
    unittest.main()
