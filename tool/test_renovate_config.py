"""Tests of the Renovate configuration (renovate.json, ADR-0071).

Renovate does not read the "# Pinned ..." comments of the pubspecs, so its
ignoreDeps list must name exactly the pinned packages: a new pin must not be
raised by the bot, and a released pin must not stay ignored.
"""

import json
import os
import re
import unittest

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
PUBSPECS = ('app', 'server', 'packages/chordpro', 'tool/sbom')


def pinned(text):
    """The packages of a pubspec with a "# Pinned" comment directly above
    their line (the rule of tool/check-deps.sh)."""
    lines = text.splitlines()
    return {
        m.group(1)
        for prev, line in zip(lines, lines[1:])
        if 'Pinned' in prev and (m := re.match(r'\s+([a-z0-9_]+):', line))
    }


def load_config():
    with open(os.path.join(ROOT, 'renovate.json'), encoding='utf-8') as f:
        return json.load(f)


class PinnedTest(unittest.TestCase):
    def test_comment_directly_above(self):
        text = ('dependencies:\n'
                '  # jni 1.2.0 breaks the app. Pinned until it works.\n'
                '  jni: 1.1.2\n'
                '  http: ^1.6.0\n'
                '  # Pinned like the server.\n'
                '  pocketbase: 0.26.0\n')
        self.assertEqual(pinned(text), {'jni', 'pocketbase'})

    def test_other_comment_is_no_pin(self):
        self.assertEqual(pinned('  # Raised for #1.\n  http: ^1.6.0\n'), set())


class RenovateConfigTest(unittest.TestCase):
    def test_ignore_deps_equal_the_pins(self):
        pins = set()
        for d in PUBSPECS:
            with open(os.path.join(ROOT, d, 'pubspec.yaml'), encoding='utf-8') as f:
                pins |= pinned(f.read())
        self.assertTrue(pins, 'no "# Pinned" line found')
        self.assertEqual(set(load_config()['ignoreDeps']), pins)

    def test_weekly_and_no_automerge(self):
        config = load_config()
        self.assertFalse(config['automerge'])
        self.assertIn('group:allNonMajor', config['extends'])
        self.assertEqual(config['schedule'], ['before 6am on monday'])

    def rules(self, **match):
        return [r for r in load_config()['packageRules']
                if all(r.get(k) == v for k, v in match.items())]

    def test_every_update_is_a_chore(self):
        # config:recommended types some updates as fix(deps) (#1297).
        rule, = self.rules(matchPackageNames=['*'])
        self.assertEqual((rule['semanticCommitType'], rule['semanticCommitScope']),
                         ('chore', 'deps'))

    def test_android_build_files_and_sdk_constraints_stay_out(self):
        # managerFilePatterns add to Renovate's defaults, so the Android build
        # files are excluded by a rule (#1297).
        self.assertEqual(len(self.rules(matchFileNames=['app/android/**'],
                                        enabled=False)), 1)
        rule, = self.rules(matchManagers=['pub'], enabled=False)
        self.assertEqual(set(rule['matchPackageNames']), {'dart', 'flutter'})

    def test_custom_managers_match(self):
        """The regex managers still find FLUTTER_VERSION, CADDY_VERSION and
        the images of the release workflow (#1832)."""
        for manager in load_config()['customManagers']:
            path = manager['managerFilePatterns'][0].strip('/').strip('^$').replace('\\.', '.')
            with open(os.path.join(ROOT, path), encoding='utf-8') as f:
                text = f.read()
            pattern = manager['matchStrings'][0].replace('(?<', '(?P<')
            m = re.search(pattern, text)
            self.assertIsNotNone(m, path)
            if 'currentDigest' in m.groupdict():
                self.assertEqual(
                    {i.group('depName', 'currentValue') for i in re.finditer(pattern, text)},
                    {('mirror.gcr.io/tonistiigi/binfmt', 'latest'),
                     ('mirror.gcr.io/moby/buildkit', 'buildx-stable-1')})
                continue
            self.assertRegex(m.group('currentValue'), r'^\d+\.\d+\.\d+$')


if __name__ == '__main__':
    unittest.main()
