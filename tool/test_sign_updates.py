"""The updates of the Windows app and the AppImage are signed (ADR-0090):
tool/release/sign-updates.sh, tool/release/update-keygen.sh and their job in
release.yml. The keys are made by the tests; `gh` is a stand-in.
"""

import base64
import hashlib
import os
import pathlib
import re
import subprocess
import tempfile
import unittest

from test_release_environment import jobs

ROOT = pathlib.Path(__file__).resolve().parent.parent
WORKFLOW = ROOT / '.github/workflows/release.yml'
KEYS = ROOT / 'app/lib/update/update_keys.dart'

# Answers the calls of update-keygen.sh and notes them; ALLOWED is what the
# environment allows, FAIL a call that fails.
GH = r"""#!/bin/bash
echo "$*" >> "$LOG"
if [ -n "$FAIL" ] && [[ "$*" == *"$FAIL"* ]]; then exit 1; fi
case "$*" in
  "repo view"*) echo owner/repo ;;
  "secret set"*) cat > "$LOG.secret" ;;
  *"--input -"*) cat > "$LOG.environment" ;;
  *deployment-branch-policies" --jq"*) [ -z "$ALLOWED" ] || echo "$ALLOWED" ;;
esac
"""


def openssl(*args, data=None):
    return subprocess.run(['openssl', *map(str, args)], input=data, capture_output=True, check=True).stdout


class KeyTestCase(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = pathlib.Path(tmp.name)
        self.dist = self.tmp / 'dist'
        self.dist.mkdir()
        self.keys = self.tmp / 'update_keys.dart'

    def key(self, name='key.pem'):
        """A new private key (PEM) and its public key in Base64."""
        path = self.tmp / name
        openssl('genpkey', '-algorithm', 'ed25519', '-out', path)
        der = openssl('pkey', '-in', path, '-pubout', '-outform', 'DER')
        return path.read_text(), base64.b64encode(der[-32:]).decode()

    def accept(self, *public):
        # As dart format writes a longer list.
        self.keys.write_text(
            'const updateKeys = <String>[\n' + ''.join(f"  '{k}',\n" for k in public) + '];\n')

    def build(self, version='1.2.0'):
        for suffix in ('-windows-x64-setup.exe', '-linux-x64.AppImage'):
            (self.dist / f'setding-{version}{suffix}').write_bytes(suffix.encode())

    def sign(self, private, version='1.2.0'):
        env = {**os.environ, 'UPDATE_KEYS_FILE': str(self.keys), 'UPDATE_SIGNING_KEY': private}
        return subprocess.run([ROOT / 'tool/release/sign-updates.sh', version, self.dist],
                              capture_output=True, text=True, env=env)

    def assert_refused(self, result, message):
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(message, result.stderr)
        self.assertFalse((self.dist / 'UPDATES').exists())
        self.assertFalse((self.dist / 'UPDATES.sig').exists())


class SigningTest(KeyTestCase):
    def test_signs_the_version_and_both_checksums(self):
        private, public = self.key()
        self.accept(public)
        self.build('1.2.0-beta.1')
        result = self.sign(private, '1.2.0-beta.1')
        self.assertEqual(result.returncode, 0, result.stderr)
        text = (self.dist / 'UPDATES').read_text()
        self.assertEqual(text, 'setding-update 1\nversion 1.2.0-beta.1\n' + ''.join(
            f'{hashlib.sha256(s.encode()).hexdigest()}  setding-1.2.0-beta.1{s}\n'
            for s in ('-windows-x64-setup.exe', '-linux-x64.AppImage')))
        signature = base64.b64decode((self.dist / 'UPDATES.sig').read_text(), validate=True)
        self.assertEqual(len(signature), 64)
        (self.tmp / 'sig').write_bytes(signature)
        openssl('pkeyutl', '-verify', '-rawin', '-inkey', self.tmp / 'key.pem',
                '-in', self.dist / 'UPDATES', '-sigfile', self.tmp / 'sig')
        self.assertNotIn('PRIVATE', result.stdout + result.stderr)

    def test_signs_with_any_key_the_app_accepts(self):
        old, new = self.key('old.pem'), self.key('new.pem')
        self.accept(old[1], new[1])
        self.build()
        for private in (old[0], new[0]):
            self.assertEqual(self.sign(private).returncode, 0)

    def test_refuses_a_key_the_app_does_not_accept(self):
        private, _ = self.key()
        self.build()
        self.accept(self.key('other.pem')[1])
        self.assert_refused(self.sign(private), 'the app does not accept this key')
        self.keys.write_text('const updateKeys = <String>[];\n')
        self.assert_refused(self.sign(private), 'the app does not accept this key')

    def test_refuses_without_a_key_or_a_file(self):
        private, public = self.key()
        self.accept(public)
        self.assert_refused(self.sign(private), 'windows-x64-setup.exe is missing')
        self.build()
        self.assert_refused(self.sign(''), 'UPDATE_SIGNING_KEY is missing')
        self.assert_refused(self.sign('nonsense'), 'does not sign')


class KeygenTest(KeyTestCase):
    def generate(self, key='new/key.pem', **env):
        bin_dir = self.tmp / 'bin'
        bin_dir.mkdir(exist_ok=True)
        (bin_dir / 'gh').write_text(GH)
        (bin_dir / 'gh').chmod(0o755)
        self.log = self.tmp / 'log'
        self.log.write_text('')
        return subprocess.run(
            [ROOT / 'tool/release/update-keygen.sh', self.tmp / key], capture_output=True, text=True,
            env={**os.environ, 'PATH': f"{bin_dir}:{os.environ['PATH']}", 'LOG': str(self.log),
                 'FAIL': '', 'ALLOWED': '', 'UPDATE_KEYS_FILE': str(self.keys), **env})

    def test_the_new_key_signs_what_the_app_accepts(self):
        # The real file without its keys, so the script knows its form.
        self.keys.write_text(re.sub(r'<String>\[[^\]]*\]', '<String>[]', KEYS.read_text()))
        result = self.generate()
        self.assertEqual(result.returncode, 0, result.stderr)
        path = self.tmp / 'new/key.pem'
        self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        self.assertNotIn(path.read_text().splitlines()[1], result.stdout + result.stderr)
        self.assertEqual(pathlib.Path(f'{self.log}.secret').read_text(), path.read_text())
        calls = self.log.read_text()
        self.assertIn('secret set UPDATE_SIGNING_KEY --env update-signing', calls)
        self.assertIn('-f name=v* -f type=tag', calls)
        self.assertIn('"custom_branch_policies":true', pathlib.Path(f'{self.log}.environment').read_text())
        self.build()
        self.assertEqual(self.sign(path.read_text()).returncode, 0)

        # Changing the key: both are accepted, however the list is wrapped.
        for number, wrapped in enumerate((False, True)):
            if wrapped:
                self.accept(*re.findall(r"'([^']+)'", self.keys.read_text()))
            result = self.generate(f'next{number}.pem', ALLOWED='tag v*')
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertNotIn('-f type=tag', self.log.read_text())
            for name in ('new/key.pem', f'next{number}.pem'):
                self.assertEqual(self.sign((self.tmp / name).read_text()).returncode, 0, self.keys.read_text())

    def test_never_replaces_a_key(self):
        self.key()
        before = (self.tmp / 'key.pem').read_text()
        result = self.generate('key.pem')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual((self.tmp / 'key.pem').read_text(), before)
        self.assertEqual(self.log.read_text(), '')

    def test_keeps_no_key_when_a_step_fails(self):
        empty = 'const updateKeys = <String>[];\n'
        for env in ({'FAIL': 'secret set'}, {'FAIL': '--method PUT'}, {'ALLOWED': 'branch main'}):
            with self.subTest(env=env):
                self.keys.write_text(empty)
                result = self.generate(**env)
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse((self.tmp / 'new/key.pem').exists())
                self.assertEqual(self.keys.read_text(), empty)


class WorkflowTest(unittest.TestCase):
    def setUp(self):
        self.jobs = jobs(WORKFLOW.read_text())

    def test_nothing_is_published_unsigned(self):
        needs = next(l for l in self.jobs['publish'] if l.startswith('    needs: '))
        self.assertIn('sign-updates', needs)
        self.assertIn("    if: github.ref_type == 'tag'", self.jobs['publish'])

    def test_the_job_runs_only_the_script(self):
        lines = self.jobs['sign-updates']
        uses = [m.group(1) for l in lines if (m := re.match(r'\s+uses: ([^@]+)@', l))]
        self.assertEqual(set(uses), {
            'actions/checkout', 'actions/download-artifact', 'actions/upload-artifact'})
        runs = [l.strip() for l in lines if l.strip().startswith('run:')]
        self.assertEqual(runs, ['run: tool/release/sign-updates.sh "$VERSION" dist'])


if __name__ == '__main__':
    unittest.main()
