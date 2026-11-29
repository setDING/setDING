"""Tests that the dependency check skips an area it cannot query (#1347).

tool/check-deps.sh warns "could not query … (offline?), skipped" when a
registry is unreachable. During a short network problem `flutter pub
outdated --json` succeeded but printed no JSON, and the check failed with a
Python traceback instead of skipping the area.
"""

import os
import stat
import subprocess
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, 'check-deps.sh')


class OfflineTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.bin = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name, script):
        path = os.path.join(self.bin, name)
        with open(path, 'w', encoding='utf-8') as f:
            f.write('#!/bin/sh\n' + script + '\n')
        os.chmod(path, os.stat(path).st_mode | stat.S_IEXEC)

    def run_check(self, pub_output):
        # pub answers with exit code 0 but the given text; npm, curl and the
        # registries of deps_age.py are unreachable.
        self.fake('dart', f'printf %s {pub_output!r}')
        self.fake('flutter', f'printf %s {pub_output!r}')
        self.fake('npm', 'case "$1" in ping) exit 1;; esac; exit 0')
        self.fake('curl', 'exit 7')
        env = dict(os.environ, PATH=self.bin + os.pathsep + os.environ['PATH'])
        return subprocess.run(['bash', SCRIPT], env=env, capture_output=True,
                              text=True, check=False, timeout=120)

    def assert_skipped(self, result):
        self.assertNotIn('Traceback', result.stderr)
        self.assertEqual(result.returncode, 0, result.stderr)
        for area in ('packages/chordpro', 'server', 'tool/sbom', 'app'):
            self.assertIn(f'deps: {area}: could not query pub.dev (offline?), skipped',
                          result.stderr)
        self.assertIn('deps: website: could not query npm (offline?), skipped', result.stderr)

    def test_pub_answers_with_no_json(self):
        self.assert_skipped(self.run_check('\nFailed to connect to pub.dev\n'))

    def test_pub_answers_with_other_json(self):
        self.assert_skipped(self.run_check('{"error": "unavailable"}'))


if __name__ == '__main__':
    unittest.main()
