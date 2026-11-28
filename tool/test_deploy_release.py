"""Tests of `tool/server/deploy.sh --release` (make server-release, #1305).

ssh, gh and cosign are replaced by stubs: gh serves the files of a fake
GitHub Release, ssh answers the architecture and keeps what would be sent to
the server, cosign passes or fails on demand. sha256sum runs for real.
"""

import hashlib
import os
import pathlib
import stat
import subprocess
import tarfile
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
DEPLOY = ROOT / 'tool' / 'server' / 'deploy.sh'

GH = r'''#!/usr/bin/env bash
# gh release download <tag> --repo R --pattern P... --dir D
set -euo pipefail
[ "$1 $2" = "release download" ] || exit 64
patterns=(); dir=.
shift 3
while [ $# -gt 0 ]; do
  case "$1" in
    --pattern) patterns+=("$2"); shift 2 ;;
    --dir) dir="$2"; shift 2 ;;
    *) shift ;;
  esac
done
found=0
for p in "${patterns[@]}"; do
  if [ -f "$FAKE_RELEASE/$p" ]; then cp "$FAKE_RELEASE/$p" "$dir/"; found=1; fi
done
[ "$found" = 1 ]
'''

SSH = r'''#!/usr/bin/env bash
shift
if [ "$1" = dpkg ]; then echo amd64; exit 0; fi
cat > "$FAKE_SENT"
'''

COSIGN = r'''#!/bin/sh
echo "$@" > "$FAKE_COSIGN_ARGS"
exit "${FAKE_COSIGN_EXIT:-0}"
'''


def executable(path, text):
    path.write_text(text)
    path.chmod(path.stat().st_mode | stat.S_IXUSR)


class DeployReleaseTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        tmp = pathlib.Path(self.tmp.name)
        self.bin = tmp / 'bin'
        self.bin.mkdir()
        executable(self.bin / 'gh', GH)
        executable(self.bin / 'ssh', SSH)
        self.cosign = self.bin / 'cosign'
        executable(self.cosign, COSIGN)
        self.release = tmp / 'release'
        self.release.mkdir()
        self.sent = tmp / 'sent.tar.gz'
        self.cosign_args = tmp / 'cosign-args'

    def tearDown(self):
        self.tmp.cleanup()

    def publish(self, version, signed=True, content=b'bundle'):
        name = f'setding-server-{version}-linux-amd64.tar.gz'
        (self.release / name).write_bytes(content)
        (self.release / 'SHA256SUMS').write_text(
            f'{hashlib.sha256(b"bundle").hexdigest()}  {name}\n')
        if signed:
            (self.release / 'SHA256SUMS.sigstore.json').write_text('{}')

    def deploy(self, version, cosign=True, cosign_exit=0):
        path = f'{self.bin}:{os.environ["PATH"]}'
        env = dict(os.environ, PATH=path, SERVER='host', FAKE_RELEASE=str(self.release),
                   FAKE_SENT=str(self.sent), FAKE_COSIGN_ARGS=str(self.cosign_args),
                   FAKE_COSIGN_EXIT=str(cosign_exit),
                   COSIGN=str(self.cosign) if cosign else 'cosign-not-installed')
        return subprocess.run(['bash', str(DEPLOY), '--release', version], env=env,
                              capture_output=True, text=True)

    def sent_files(self):
        with tarfile.open(self.sent) as tar:
            return {pathlib.PurePath(n).name for n in tar.getnames()}

    def test_signed_release_is_verified_and_sent(self):
        self.publish('0.24.0')
        out = self.deploy('0.24.0')
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertIn('Signature: verified', out.stdout)
        self.assertTrue(self.cosign_args.read_text().startswith(
            'verify-blob SHA256SUMS --bundle SHA256SUMS.sigstore.json'))
        files = self.sent_files()
        self.assertIn('bundle.tar.gz', files)
        self.assertNotIn('SHA256SUMS.sigstore.json', files)

    def test_pre_release_of_the_first_signed_version_is_verified(self):
        self.publish('0.24.0-beta.2')
        out = self.deploy('v0.24.0-beta.2')
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertIn('Signature: verified', out.stdout)

    def test_bad_signature_stops(self):
        self.publish('0.24.0')
        out = self.deploy('0.24.0', cosign_exit=1)
        self.assertNotEqual(out.returncode, 0)
        self.assertIn('does not verify', out.stderr)
        self.assertFalse(self.sent.exists())

    def test_changed_bundle_stops(self):
        self.publish('0.24.0', content=b'changed')
        out = self.deploy('0.24.0')
        self.assertNotEqual(out.returncode, 0)
        self.assertFalse(self.sent.exists())

    def test_missing_signature_stops(self):
        self.publish('0.25.0', signed=False)
        out = self.deploy('0.25.0')
        self.assertNotEqual(out.returncode, 0)
        self.assertIn('no signature', out.stderr)
        self.assertFalse(self.sent.exists())

    def test_cosign_is_required(self):
        self.publish('0.24.0')
        out = self.deploy('0.24.0', cosign=False)
        self.assertNotEqual(out.returncode, 0)
        self.assertIn('cosign is required', out.stderr)
        self.assertFalse(self.sent.exists())

    def test_older_release_has_checksums_only(self):
        self.publish('0.23.1', signed=False)
        out = self.deploy('0.23.1', cosign=False)
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertIn('Signature: none', out.stdout)
        self.assertFalse(self.cosign_args.exists())
        self.assertIn('bundle.tar.gz', self.sent_files())

    def test_older_release_with_a_changed_bundle_stops(self):
        self.publish('0.23.1', signed=False, content=b'changed')
        out = self.deploy('0.23.1', cosign=False)
        self.assertNotEqual(out.returncode, 0)
        self.assertFalse(self.sent.exists())


if __name__ == '__main__':
    unittest.main()
