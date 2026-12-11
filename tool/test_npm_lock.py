"""Tests that stale node_modules are noticed (regression test for #1773).

The release gate of v0.29.0 reported `astro 7.4.14 -> 7.5.0` although the
lock file already held 7.5.0: node_modules came from before the rebase.
"""

import json
import os
import re
import tempfile
import unittest

import npm_lock

HERE = os.path.dirname(os.path.abspath(__file__))


class NpmLockTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, locked, installed=None):
        packages = {'': {'name': 'site'}}
        packages.update({f'node_modules/{n}': {'version': v} for n, v in locked.items()})
        with open(os.path.join(self.dir, 'package-lock.json'), 'w', encoding='utf-8') as f:
            json.dump({'packages': packages}, f)
        if installed is None:
            return
        os.mkdir(os.path.join(self.dir, 'node_modules'))
        with open(os.path.join(self.dir, 'node_modules', '.package-lock.json'), 'w',
                  encoding='utf-8') as f:
            json.dump({'packages': {f'node_modules/{n}': {'version': v}
                                    for n, v in installed.items()}}, f)

    def test_installed_as_locked(self):
        self.write({'astro': '7.5.0', 'sharp': '1.0.0'}, {'astro': '7.5.0', 'sharp': '1.0.0'})
        self.assertTrue(npm_lock.in_sync(self.dir))

    def test_installed_older_than_the_lock_file(self):
        self.write({'astro': '7.5.0'}, {'astro': '7.4.14'})
        self.assertFalse(npm_lock.in_sync(self.dir))

    def test_installed_package_the_lock_file_dropped(self):
        self.write({'astro': '7.5.0'}, {'astro': '7.5.0', 'std-env': '3.0.0'})
        self.assertFalse(npm_lock.in_sync(self.dir))

    def test_optional_package_of_another_platform_is_not_installed(self):
        self.write({'astro': '7.5.0', '@rolldown/binding-darwin-arm64': '1.0.0'},
                   {'astro': '7.5.0'})
        self.assertTrue(npm_lock.in_sync(self.dir))

    def test_nothing_installed(self):
        self.write({'astro': '7.5.0'})
        self.assertFalse(npm_lock.in_sync(self.dir))

    def test_the_dependency_check_asks_before_npm_outdated(self):
        with open(os.path.join(HERE, 'check-deps.sh'), encoding='utf-8') as f:
            script = f.read()
        found = re.search(r'npm_lock\.py.*\|\|\s*npm ci.*\n(.*\n)*?.*npm outdated', script)
        self.assertIsNotNone(found, 'check-deps.sh does not install from the lock file first')


if __name__ == '__main__':
    unittest.main()
