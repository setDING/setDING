"""Tests of tool/release/tag-on-release-branch.sh: release tags are deployed
from main and from maintenance branches only (#1532)."""

import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parent / "release" / "tag-on-release-branch.sh"


class TagOnReleaseBranchTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.origin = Path(tmp.name) / "origin"
        self.repo = Path(tmp.name) / "repo"
        self.origin.mkdir()
        self.git(self.origin, "init", "-q", "-b", "main")
        self.commit("first")
        self.git(self.origin, "tag", "v1.0.0")
        self.commit("feature")
        self.git(self.origin, "tag", "v1.1.0-beta.1")
        # A maintenance branch from the last final tag, and a branch that is
        # neither main nor a maintenance branch.
        self.git(self.origin, "checkout", "-q", "-b", "release/1.0.x", "v1.0.0")
        self.commit("fix")
        self.git(self.origin, "tag", "v1.0.1")
        self.git(self.origin, "checkout", "-q", "-b", "fix/other", "v1.0.0")
        self.commit("elsewhere")
        self.git(self.origin, "tag", "v1.0.2")
        self.git(self.origin, "checkout", "-q", "main")
        subprocess.run(
            ["git", "clone", "-q", str(self.origin), str(self.repo)], check=True
        )

    def git(self, cwd, *args):
        subprocess.run(
            ["git", "-c", "user.name=t", "-c", "user.email=t@example.com",
             "-c", "commit.gpgsign=false", "-c", "tag.gpgsign=false", *args],
            cwd=cwd, check=True, capture_output=True,
        )

    def commit(self, message):
        self.git(self.origin, "commit", "-q", "--allow-empty", "-m", message)

    def on_release_branch(self, tag):
        return subprocess.run(
            [str(SCRIPT), tag, str(self.repo)], capture_output=True
        ).returncode == 0

    def test_tags_on_main(self):
        self.assertTrue(self.on_release_branch("v1.0.0"))
        self.assertTrue(self.on_release_branch("v1.1.0-beta.1"))

    def test_tag_on_a_maintenance_branch(self):
        self.assertTrue(self.on_release_branch("v1.0.1"))

    def test_tag_on_another_branch_is_refused(self):
        self.assertFalse(self.on_release_branch("v1.0.2"))

    def test_unknown_tag_is_refused(self):
        self.assertFalse(self.on_release_branch("v9.9.9"))


if __name__ == "__main__":
    unittest.main()
