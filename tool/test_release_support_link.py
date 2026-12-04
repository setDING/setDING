"""The support link only in the builds published on GitHub (ADR-0075).

The stores forbid a link to a payment outside their in-app purchases (App
Review guideline 3.1.1, Google Play's Payments policy): the Google Play
bundle and the iOS build must never set SETDING_SUPPORT_LINK, the Linux,
APK, Windows and macOS builds of the GitHub release always do.
"""

import pathlib
import re
import unittest

WORKFLOW = pathlib.Path(__file__).resolve().parent.parent / '.github/workflows/release.yml'
FLAG = '--dart-define=SETDING_SUPPORT_LINK=true'


def build_commands(text):
    """The build commands of the workflow by target, each with its
    continuation lines."""
    lines = text.replace('\\\n', ' ').splitlines()
    commands = {}
    for line in lines:
        if line.lstrip().startswith('#'):
            continue
        if m := re.search(r'flutter build (\w+)', line):
            commands.setdefault(m.group(1), []).append(line)
        elif 'make release-linux' in line:
            commands.setdefault('linux', []).append(line)
    return commands


class ReleaseSupportLinkTest(unittest.TestCase):
    def setUp(self):
        self.commands = build_commands(WORKFLOW.read_text())

    def test_github_builds_set_the_flag(self):
        for target in ('linux', 'apk', 'windows', 'macos'):
            with self.subTest(target=target):
                self.assertIn(target, self.commands)
                for command in self.commands[target]:
                    self.assertIn(FLAG, command)

    def test_store_builds_never_set_the_flag(self):
        for target in ('appbundle', 'ios'):
            with self.subTest(target=target):
                self.assertIn(target, self.commands)
                for command in self.commands[target]:
                    self.assertNotIn('SETDING_SUPPORT_LINK', command)

    def test_the_flag_is_not_shared_by_all_builds(self):
        # The common defines reach the store builds too.
        text = WORKFLOW.read_text()
        for line in text.splitlines():
            if 'echo "defines=' in line:
                self.assertNotIn('SETDING_SUPPORT_LINK', line)


if __name__ == '__main__':
    unittest.main()
