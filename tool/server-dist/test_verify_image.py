"""Tests of tool/server-dist/verify-image.sh (ADR-0063 §2b, #1301).

The script runs the cosign command of the self-hosting docs against an image;
a fake cosign records the arguments, so the identity the docs accept is
checked here: the release workflow on a version tag of setDING/setDING, and
nothing else.
"""

import os
import pathlib
import re
import stat
import subprocess
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
SCRIPT = HERE / 'verify-image.sh'
DIGEST = 'ghcr.io/setding/setding-server@sha256:' + 'ab' * 32
WORKFLOW = 'https://github.com/setDING/setDING/.github/workflows/release.yml'


class VerifyImageTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        tmp = pathlib.Path(self.tmp.name)
        self.args = tmp / 'args'
        self.cosign = tmp / 'cosign'
        self.cosign.write_text(f'#!/bin/sh\nprintf "%s\\n" "$@" > {self.args}\nexit "${{FAKE_EXIT:-0}}"\n')
        self.cosign.chmod(self.cosign.stat().st_mode | stat.S_IXUSR)

    def tearDown(self):
        self.tmp.cleanup()

    def run_script(self, *args, fake_exit=0):
        env = dict(os.environ, COSIGN=str(self.cosign), FAKE_EXIT=str(fake_exit))
        return subprocess.run(['bash', str(SCRIPT), *args], env=env,
                              capture_output=True, text=True)

    def recorded(self):
        out = self.run_script(DIGEST)
        self.assertEqual(out.returncode, 0, out.stderr)
        return self.args.read_text().splitlines()

    def option(self, args, name):
        return args[args.index(name) + 1]

    def test_verifies_the_given_image(self):
        args = self.recorded()
        self.assertEqual(args[:2], ['verify', DIGEST])
        self.assertEqual(self.option(args, '--certificate-oidc-issuer'),
                         'https://token.actions.githubusercontent.com')

    def test_identity_is_the_release_workflow_on_a_tag(self):
        # cosign matches the regexp (Go RE2) against the certificate's SAN;
        # this pattern means the same in Python.
        identity = re.compile(self.option(self.recorded(), '--certificate-identity-regexp'))
        for ok in ('v0.24.0', 'v0.24.0-beta.2', 'v1.0.0'):
            self.assertTrue(identity.search(f'{WORKFLOW}@refs/tags/{ok}'), ok)
        for bad in (f'{WORKFLOW}@refs/heads/main',
                    f'{WORKFLOW}@refs/tags/latest',
                    'https://github.com/someone/setDING/.github/workflows/release.yml@refs/tags/v1.0.0',
                    'https://github.com/setDING/setDING/.github/workflows/ci.yml@refs/tags/v1.0.0',
                    f'https://evil.example/?{WORKFLOW}@refs/tags/v1.0.0'):
            self.assertIsNone(identity.search(bad), bad)

    def test_failed_verification_fails(self):
        out = self.run_script(DIGEST, fake_exit=1)
        self.assertNotEqual(out.returncode, 0)

    def test_rejects_other_references(self):
        for bad in ('', 'image; rm -rf /', 'ghcr.io/x/y@sha256:short', 'a b'):
            out = self.run_script(bad)
            self.assertEqual(out.returncode, 2, bad)
            self.assertFalse(self.args.exists(), bad)


if __name__ == '__main__':
    unittest.main()
