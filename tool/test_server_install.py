"""Tests of tool/server/install.sh that need no server (#1643).

The script runs as root on the owner's hosts and is otherwise only linted.
These tests read it: every apt-get call waits for the dpkg lock (another
apt-get, e.g. unattended-upgrades, may hold it), and all package work is done
before the bundle is switched, so a failing apt step leaves the running
version untouched.
"""

import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SCRIPT = ROOT / 'tool' / 'server' / 'install.sh'


def code_lines():
    """The script's lines without comments, with their line numbers."""
    for number, line in enumerate(SCRIPT.read_text().splitlines(), 1):
        code = line.split('#', 1)[0] if line.lstrip().startswith('#') else line
        if code.strip():
            yield number, code


class ServerInstallTest(unittest.TestCase):
    def test_every_apt_get_call_waits_for_the_dpkg_lock(self):
        helper = re.compile(r'^apt\(\) \{ apt-get -o DPkg::Lock::Timeout=\d+ "\$@"; \}$')
        raw = [(n, line) for n, line in code_lines()
               if re.search(r'\bapt-get\b', line) and not helper.match(line)]
        self.assertEqual(raw, [], 'apt-get is called without the lock timeout; use apt')
        helpers = [line for _, line in code_lines() if helper.match(line)]
        self.assertEqual(len(helpers), 1, 'the apt helper with DPkg::Lock::Timeout is missing')

    def test_package_work_is_done_before_the_bundle_is_switched(self):
        lines = list(code_lines())
        apt_calls = [n for n, line in lines if re.match(r'\s*apt (update|install)\b', line)]
        switch = [n for n, line in lines if 'ln -sfn "$dir" "$OPT/current"' in line]
        restart = [n for n, line in lines if 'systemctl restart setding.service' in line]
        self.assertGreaterEqual(len(apt_calls), 4, 'system packages and cloudflared use apt')
        self.assertEqual(len(switch), 1)
        self.assertEqual(len(restart), 1)
        self.assertLess(max(apt_calls), switch[0], 'an apt call follows the switch of the bundle')
        self.assertLess(switch[0], restart[0])

    def test_a_version_that_does_not_answer_is_rolled_back(self):
        # Regression test for #2039 (rollback.sh itself: rollback_test.dart).
        lines = list(code_lines())

        def line_of(text):
            found = [n for n, line in lines if text in line]
            self.assertEqual(len(found), 1, text)
            return found[0]

        rollback = line_of('bash "$SETUP/rollback.sh" "$previous" "$backup" "$previous_unit"')
        self.assertLess(line_of('previous="$current"'), line_of('ln -sfn "$dir" "$OPT/current"'))
        self.assertLess(line_of('if ! /usr/local/bin/setding healthcheck'), rollback)
        # The previous bundle is still there when it is needed.
        self.assertLess(rollback, line_of("-name 'setding-server-*'"))
        # A restart that fails must not end the script before the check.
        self.assertIn('|| true', dict(lines)[line_of('systemctl restart setding.service')])
        deploy = (SCRIPT.parent / 'deploy.sh').read_text()
        self.assertIn('tool/server/rollback.sh', deploy)


if __name__ == '__main__':
    unittest.main()
