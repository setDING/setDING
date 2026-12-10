"""Tests of tool/server/fetch-pocketbase.sh: the PocketBase binary of the
server tests, bundles and images is checked against the SHA-256 sums pinned
in tool/server/pocketbase.sha256 (#1761)."""

import os
import re
import subprocess
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "tool/server/fetch-pocketbase.sh"
SUMS = ROOT / "tool/server/pocketbase.sha256"
PLATFORMS = ("linux_amd64", "linux_arm64", "darwin_amd64", "darwin_arm64")


def pb_version():
    return re.search(r"^PB_VERSION\s*\?=\s*(\S+)", (ROOT / "Makefile").read_text(), re.M).group(1)


class FetchPocketBaseTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.cache = Path(tmp.name) / "cache"
        self.release = Path(tmp.name) / "release"
        self.release.mkdir()

    def fetch(self, version, platform):
        env = dict(os.environ, SETDING_CACHE=str(self.cache),
                   POCKETBASE_DOWNLOAD_URL=self.release.as_uri())
        return subprocess.run(
            [str(SCRIPT), version, platform], env=env, capture_output=True, text=True
        )

    def test_every_platform_of_the_pinned_version_has_a_sum(self):
        # Raising PB_VERSION without its sums fails here, not at a download.
        sums = dict(reversed(line.split()) for line in SUMS.read_text().splitlines())
        for platform in PLATFORMS:
            with self.subTest(platform=platform):
                sum_ = sums.get(f"pocketbase_{pb_version()}_{platform}.zip", "")
                self.assertRegex(sum_, r"^[0-9a-f]{64}$")

    def test_another_file_under_the_release_name_is_refused(self):
        # What a changed file on the download host looks like: the right
        # name, a binary and a licence inside, another content.
        name = f"pocketbase_{pb_version()}_linux_amd64.zip"
        with zipfile.ZipFile(self.release / name, "w") as z:
            z.writestr("pocketbase", "#!/bin/sh\necho changed\n")
            z.writestr("LICENSE.md", "MIT")
        result = self.fetch(pb_version(), "linux_amd64")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("does not match the SHA-256 pinned", result.stderr)
        self.assertEqual(result.stdout, "")
        # Nothing of it reaches the cache, where the next call would trust it.
        self.assertEqual(list(self.cache.rglob("pocketbase")), [])

    def test_a_version_without_a_pinned_sum_is_refused(self):
        result = self.fetch("0.0.1", "linux_amd64")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("no pinned SHA-256 for pocketbase_0.0.1_linux_amd64.zip", result.stderr)
        self.assertEqual(list(self.cache.rglob("pocketbase")), [])


if __name__ == "__main__":
    unittest.main()
