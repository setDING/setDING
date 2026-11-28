"""Tests of tool/server-dist/verify-sums.sh (ADR-0063 §1, #1305).

The script runs the commands of the self-hosting docs (*Without Docker*) in a
release directory; a fake cosign records its arguments, so the identity the
docs accept is checked here, and sha256sum runs for real.
"""

import hashlib
import os
import pathlib
import re
import stat
import subprocess
import sys
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
SCRIPT = HERE / 'verify-sums.sh'
DOC_EXAMPLE = HERE / 'doc-example.py'
WORKFLOW = 'https://github.com/setDING/setDING/.github/workflows/release.yml'


def doc_block(page, title):
    return subprocess.run([sys.executable, str(DOC_EXAMPLE), page, title],
                          capture_output=True, text=True, check=True).stdout


def identity_flags(command):
    return re.findall(r"--certificate-[a-z-]+ \S+", command)


class VerifySumsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        tmp = pathlib.Path(self.tmp.name)
        self.release = tmp / 'release'
        self.release.mkdir()
        bundle = self.release / 'setding-server-1.0.0-linux-amd64.tar.gz'
        bundle.write_bytes(b'bundle')
        digest = hashlib.sha256(b'bundle').hexdigest()
        (self.release / 'SHA256SUMS').write_text(
            f'{digest}  {bundle.name}\n{"0" * 64}  setding-1.0.0-android.apk\n')
        (self.release / 'SHA256SUMS.sigstore.json').write_text('{}')
        self.args = tmp / 'args'
        self.cosign = tmp / 'cosign'
        self.cosign.write_text(
            f'#!/bin/sh\nprintf "%s\\n" "$@" > {self.args}\nexit "${{FAKE_EXIT:-0}}"\n')
        self.cosign.chmod(self.cosign.stat().st_mode | stat.S_IXUSR)

    def tearDown(self):
        self.tmp.cleanup()

    def run_script(self, fake_exit=0):
        env = dict(os.environ, COSIGN=str(self.cosign), FAKE_EXIT=str(fake_exit))
        return subprocess.run(['bash', str(SCRIPT), str(self.release)], env=env,
                              capture_output=True, text=True)

    def test_verifies_the_signature_then_the_files(self):
        out = self.run_script()
        self.assertEqual(out.returncode, 0, out.stderr)
        args = self.args.read_text().splitlines()
        self.assertEqual(args[:4], ['verify-blob', 'SHA256SUMS', '--bundle',
                                    'SHA256SUMS.sigstore.json'])
        self.assertIn('setding-server-1.0.0-linux-amd64.tar.gz: OK', out.stdout)

    def test_identity_is_the_release_workflow_on_a_tag(self):
        self.run_script()
        args = self.args.read_text().splitlines()
        self.assertEqual(args[args.index('--certificate-oidc-issuer') + 1],
                         'https://token.actions.githubusercontent.com')
        identity = re.compile(args[args.index('--certificate-identity-regexp') + 1])
        self.assertTrue(identity.search(f'{WORKFLOW}@refs/tags/v0.24.0'))
        self.assertIsNone(identity.search(f'{WORKFLOW}@refs/heads/main'))

    def test_same_identity_as_the_image(self):
        blob = identity_flags(doc_block('native', 'cosign verify-blob'))
        image = identity_flags(doc_block('docker', 'cosign verify'))
        self.assertEqual(len(blob), 2)
        self.assertEqual(blob, image)

    def test_bad_signature_fails(self):
        self.assertNotEqual(self.run_script(fake_exit=1).returncode, 0)

    def test_changed_file_fails(self):
        (self.release / 'setding-server-1.0.0-linux-amd64.tar.gz').write_bytes(b'other')
        out = self.run_script()
        self.assertNotEqual(out.returncode, 0)

    def test_needs_a_directory(self):
        out = subprocess.run(['bash', str(SCRIPT), str(self.release / 'missing')],
                             capture_output=True, text=True)
        self.assertEqual(out.returncode, 2)


if __name__ == '__main__':
    unittest.main()
