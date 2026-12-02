"""Tests of tree_state.py: the test gate notices a checkout that changed
during the run (issue #1423)."""

import subprocess
import tempfile
import unittest
from pathlib import Path

from tree_state import fingerprint


class TreeStateTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.git("init", "-q")
        (self.root / ".gitignore").write_text("build/\n")
        (self.root / "a.txt").write_text("one\n")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "first")

    def tearDown(self):
        self._tmp.cleanup()

    def git(self, *args):
        subprocess.run(
            [
                "git",
                "-C",
                str(self.root),
                "-c",
                "user.name=Test",
                "-c",
                "user.email=test@example.invalid",
                "-c",
                "commit.gpgsign=false",
                *args,
            ],
            check=True,
        )

    def test_an_unchanged_checkout_keeps_its_fingerprint(self):
        self.assertEqual(fingerprint(self.root), fingerprint(self.root))

    def test_a_new_commit_changes_it(self):
        # Another session fast-forwarded the shared folder (the #1423 case).
        before = fingerprint(self.root)
        (self.root / "b.txt").write_text("two\n")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "second")
        self.assertNotEqual(before, fingerprint(self.root))

    def test_an_edited_tracked_file_changes_it(self):
        before = fingerprint(self.root)
        (self.root / "a.txt").write_text("changed\n")
        self.assertNotEqual(before, fingerprint(self.root))

    def test_a_new_or_edited_untracked_file_changes_it(self):
        before = fingerprint(self.root)
        new = self.root / "new_test.dart"
        new.write_text("x\n")
        added = fingerprint(self.root)
        self.assertNotEqual(before, added)
        new.write_text("y\n")
        self.assertNotEqual(added, fingerprint(self.root))

    def test_ignored_build_outputs_do_not_count(self):
        before = fingerprint(self.root)
        (self.root / "build").mkdir()
        (self.root / "build" / "out.bin").write_bytes(b"\0\1")
        self.assertEqual(before, fingerprint(self.root))


if __name__ == "__main__":
    unittest.main()
