"""What the GitHub Release must not contain (#1686).

The publish job attaches every artifact it downloaded. The Google Play
bundle (AAB) goes to Google Play only, and the iOS build (IPA) to
TestFlight only: it is signed for the App Store and cannot be installed
from a download. Both are removed before the checksums are written and
the release is created.
"""

import pathlib
import re
import unittest

WORKFLOW = pathlib.Path(__file__).resolve().parent.parent / '.github/workflows/release.yml'


def publish_script(text):
    """The lines of the publish job, up to the next job."""
    lines = text.splitlines()
    start = lines.index('  publish:')
    end = next(
        i for i in range(start + 1, len(lines))
        if re.match(r'  [a-z-]+:$', lines[i])
    )
    return lines[start:end]


class ReleaseAssetsTest(unittest.TestCase):
    def setUp(self):
        self.lines = publish_script(WORKFLOW.read_text())

    def removed_before(self, marker):
        """The paths `rm -f` removes before the first line with [marker]."""
        index = next(i for i, l in enumerate(self.lines) if marker in l)
        removed = []
        for line in self.lines[:index]:
            if m := re.match(r'\s*rm -f (.+)$', line):
                removed += m.group(1).split()
        return removed

    def test_store_builds_are_not_release_assets(self):
        for marker in ('sha256sum', 'gh release create'):
            with self.subTest(before=marker):
                removed = self.removed_before(marker)
                self.assertIn('dist/*.aab', removed)
                self.assertIn('dist/*.ipa', removed)


if __name__ == '__main__':
    unittest.main()
