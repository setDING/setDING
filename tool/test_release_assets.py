"""What the GitHub Release contains and must not contain (#1686, #1688).

The publish job attaches every artifact it downloaded. The Google Play
bundle (AAB) goes to Google Play only, and the iOS build (IPA) to
TestFlight only: it is signed for the App Store and cannot be installed
from a download. Both are removed before the checksums are written and
the release is created. The SBOMs are one archive, and the download table
of the release text names only files the workflow builds.
"""

import pathlib
import re
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / 'release'))
import changelog  # noqa: E402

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

    def index(self, marker):
        return next(i for i, l in enumerate(self.lines) if marker in l)

    def test_sboms_are_one_archive(self):
        archive = self.index('zip -q -X "setding-$VERSION-sbom.zip" -- *.cdx.json')
        removed = self.index('rm -f -- *.cdx.json')
        self.assertLess(archive, removed)
        self.assertLess(removed, self.index('sha256sum'))
        self.assertLess(removed, self.index('gh release create'))

    def test_release_text_has_the_download_table(self):
        self.index('changelog.py notes --downloads "$VERSION"')

    def test_download_table_names_files_the_workflow_builds(self):
        text = WORKFLOW.read_text()
        for _, suffix in changelog.APP_DOWNLOADS:
            with self.subTest(suffix=suffix):
                self.assertRegex(
                    text, re.escape('${{ needs.version.outputs.name }}' + suffix) + r'\s')
        names = [name for _, name in changelog.OTHER_DOWNLOADS]
        self.assertIn('setding-{v}-sbom.zip', names)
        self.assertIn('SHA256SUMS', names)
        for name in names:
            if name.startswith('setding-{v}-') and 'sbom' not in name:
                suffix = name.removeprefix('setding-{v}')
                with self.subTest(suffix=suffix):
                    self.assertRegex(
                        text, re.escape('${{ needs.version.outputs.name }}' + suffix) + r'\s')


if __name__ == '__main__':
    unittest.main()
