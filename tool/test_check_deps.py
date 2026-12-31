"""Tests that the dependency check skips an area it cannot query (#1347) and
reports PocketBase (#2053).

tool/check-deps.sh warns "could not query … (offline?), skipped" when a
registry is unreachable. During a short network problem `flutter pub
outdated --json` succeeded but printed no JSON, and the check failed with a
Python traceback instead of skipping the area.
"""

import json
import os
import re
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

    def run_check(self, pub_output, curl='exit 7'):
        # pub answers with exit code 0 but the given text; npm, curl and the
        # registries of deps_age.py are unreachable.
        self.fake('dart', f'printf %s {pub_output!r}')
        self.fake('flutter', f'printf %s {pub_output!r}')
        self.fake('npm', 'case "$1" in ping) exit 1;; esac; exit 0')
        self.fake('curl', curl)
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
        self.assertIn('deps: PB_VERSION: could not query the Go module proxy (offline?), skipped',
                      result.stderr)

    def test_pub_answers_with_no_json(self):
        self.assert_skipped(self.run_check('\nFailed to connect to pub.dev\n'))

    def test_pub_answers_with_other_json(self):
        self.assert_skipped(self.run_check('{"error": "unavailable"}'))

    # The server: only the module proxy answers, with a version of no release.
    def proxy(self, version):
        return ('case "$*" in *proxy.golang.org*/@latest) '
                f"echo '{{\"Version\":\"v{version}\",\"Time\":\"2026-12-29T11:11:04Z\"}}';; "
                '*) exit 7;; esac')

    def test_a_newer_pocketbase_is_outdated(self):
        result = self.run_check('', self.proxy('999.0.0'))
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn('deps: PB_VERSION: outdated:', result.stdout)
        self.assertRegex(result.stdout, r'PocketBase \S+ -> 999\.0\.0 ')
        self.assertIn('CHANGELOG.md', result.stdout)

    def test_the_newest_pocketbase_is_ok(self):
        with open(os.path.join(HERE, '..', 'Makefile'), encoding='utf-8') as f:
            pinned = re.search(r'^PB_VERSION *\?= *(\S+)', f.read(), re.M).group(1)
        result = self.run_check('', self.proxy(pinned))
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn(f'deps: PB_VERSION: PocketBase {pinned} OK', result.stdout)

    # The Dart SDK is pinned for Renovate, but not exempt from the check.
    def test_a_newer_pocketbase_sdk_is_outdated(self):
        version = {'version': '0.1.0'}
        package = {'package': 'pocketbase', 'kind': 'direct', 'current': version,
                   'resolvable': version, 'latest': {'version': '0.2.0'}}
        result = self.run_check(json.dumps({'packages': [package]}))
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertRegex(result.stdout, r'pocketbase 0\.1\.0 -> 0\.2\.0 \(direct; .*PB_VERSION')

    # Regression test for #2160: GitHub sends some releases as JSON on one
    # line instead of indented, and the check skipped them as unreachable.
    def test_a_github_release_in_any_json_layout(self):
        release = {'url': 'https://api.github.com/x', 'tag_name': 'v999.0.0', 'name': 'x'}
        for indent in (None, 2):
            with self.subTest(indent=indent):
                body = json.dumps(release, indent=indent)
                result = self.run_check('', 'case "$*" in *api.github.com*/releases/latest) '
                                        f"printf %s '{body}';; *) exit 7;; esac")
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertNotIn('could not query GitHub', result.stderr)
                self.assertRegex(result.stdout, r'mozilla/geckodriver \S+ -> 999\.0\.0 ')

    def test_github_answers_with_no_json(self):
        result = self.run_check('', 'case "$*" in *api.github.com*) echo unavailable;; '
                                '*) exit 7;; esac')
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertNotIn('Traceback', result.stderr)
        self.assertIn('could not query GitHub for mozilla/geckodriver', result.stderr)


if __name__ == '__main__':
    unittest.main()
