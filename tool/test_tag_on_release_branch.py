"""Tests of tool/release/tag-on-release-branch.sh: release tags are deployed
from main and from maintenance branches only (#1532), and the release
workflow builds no other tag (#1761)."""

import re
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parent / "release" / "tag-on-release-branch.sh"
WORKFLOW = Path(__file__).parent.parent / ".github/workflows/release.yml"


def workflow_jobs(text):
    """The lines of every job of a workflow, by job name."""
    lines = text.splitlines()
    lines = lines[lines.index("jobs:") + 1:]
    jobs, name = {}, None
    for line in lines:
        if m := re.match(r"  ([a-z-]+):$", line):
            name = m.group(1)
            jobs[name] = []
        elif name:
            jobs[name].append(line)
    return jobs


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


class ReleaseWorkflowTest(unittest.TestCase):
    """The workflow holds the signing keys: it checks the tag before any
    build job starts (#1761)."""

    def setUp(self):
        self.jobs = workflow_jobs(WORKFLOW.read_text())

    def test_version_job_checks_the_tag(self):
        version = self.jobs["version"]
        check = next(
            i for i, line in enumerate(version)
            if 'tool/release/tag-on-release-branch.sh "$GITHUB_REF_NAME"' in line
        )
        # Failing, not only warning: the script's result ends the step.
        self.assertIn("if ! tool/release/tag-on-release-branch.sh", version[check])
        self.assertIn("exit 1", version[check + 2])
        # For every tag, and nothing else in the job comes first.
        step = max(i for i in range(check) if version[i].startswith("      - name:"))
        self.assertIn("if: github.ref_type == 'tag'", version[step + 1])
        first_run = next(i for i, line in enumerate(version) if "run:" in line)
        self.assertEqual(first_run, step + 2)

    def test_version_job_fetches_the_branches(self):
        # A shallow checkout of the tag has no origin/main to compare with.
        version = self.jobs["version"]
        checkout = next(i for i, l in enumerate(version) if "actions/checkout@" in l)
        self.assertIn("fetch-depth: 0", [l.strip() for l in version[checkout:checkout + 4]])

    def test_every_job_waits_for_the_version_job(self):
        needs = {}
        for name, lines in self.jobs.items():
            found = [l for l in lines if l.startswith("    needs:")]
            needs[name] = re.findall(r"[a-z-]+", found[0].split(":", 1)[1]) if found else []

        def reaches_version(name, seen=()):
            return name == "version" or any(
                reaches_version(n, seen + (name,)) for n in needs[name] if n not in seen
            )

        for name in self.jobs:
            with self.subTest(job=name):
                self.assertTrue(reaches_version(name))


if __name__ == "__main__":
    unittest.main()
