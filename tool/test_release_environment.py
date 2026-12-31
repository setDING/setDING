"""The signing keys and store accounts of the release are secrets of the
environment `release` (#1765).

GitHub hands the secrets of an environment only to a job that names it, and
only on the branches and tags the environment allows (main, release/*, v*).
A job that reads a secret without naming the environment gets an empty
value: on a tag the build then fails or, worse, falls back (the macOS app
signed ad hoc). This test fails for such a job, and for a script that
stores a key as a repository secret, where every branch could read it.
"""

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORKFLOWS = sorted((ROOT / ".github/workflows").glob("*.yml"))


def jobs(text):
    """The lines of every job of a workflow, by job name."""
    lines = text.splitlines()
    lines = lines[lines.index("jobs:") + 1:]
    found, name = {}, None
    for line in lines:
        if m := re.match(r"  ([a-z-]+):$", line):
            name = m.group(1)
            found[name] = []
        elif name:
            found[name].append(line)
    return found


class ReleaseCheckTest(unittest.TestCase):
    """Nothing of a release is built or published before the full check of
    its commit passed (ADR-0010, #2040)."""

    def setUp(self):
        self.jobs = jobs((ROOT / ".github/workflows/release.yml").read_text())

    def needs(self, name):
        line = next((l for l in self.jobs[name] if l.startswith("    needs: ")), "")
        return re.findall(r"[a-z-]+", line.removeprefix("    needs: "))

    def test_every_job_waits_for_the_check(self):
        def waits(name):
            return "check" in self.needs(name) or any(waits(n) for n in self.needs(name))

        for name, lines in self.jobs.items():
            if name in ("version", "check"):
                continue
            with self.subTest(job=name):
                self.assertTrue(waits(name))
                # `always()` or `failure()` would run it after a failed check.
                condition = next((l for l in lines if l.startswith("    if: ")), "")
                for function in ("always()", "failure()", "cancelled()"):
                    if function in condition:
                        self.assertIn("needs.check.result == 'success'", condition)

    def test_a_tag_runs_the_full_check(self):
        text = "\n".join(self.jobs["check"])
        self.assertIn("RUN_CHECK: ${{ github.ref_type == 'tag' || inputs.testflight }}", text)
        self.assertIn("CHECK_FULL: '1'\n        run: tool/check.sh", text)
        self.assertNotIn("continue-on-error", text)


class ReleaseCacheTest(unittest.TestCase):
    """The release restores no cache: any workflow on main can write it."""

    def test_no_job_uses_a_cache(self):
        for name in ("release.yml", "appstore.yml", "testflight.yml"):
            text = (ROOT / ".github/workflows" / name).read_text()
            with self.subTest(workflow=name):
                self.assertNotIn("actions/cache", text)
                self.assertNotRegex(text, r"(?m)^\s+(pub-)?cache: (?!false)")
                self.assertNotRegex(text, r"(?m)^\s+cache-(from|to): ")
                gradle = re.findall(r"uses: gradle/actions/setup-gradle@.*\n(?:\s+with:\n)?(.*)", text)
                for line in gradle:
                    self.assertEqual(line.strip(), "cache-disabled: true")
                # Caches the SDK unless told not to (from 1.9.0 on).
                dart = re.findall(r"uses: dart-lang/setup-dart@.*\n(?:\s+with:\n)?(.*)", text)
                for line in dart:
                    self.assertEqual(line.strip(), "cache: false")


class ReleaseEnvironmentTest(unittest.TestCase):
    def test_a_job_that_reads_a_secret_names_the_environment(self):
        reading = []
        for workflow in WORKFLOWS:
            for name, lines in jobs(workflow.read_text()).items():
                if not any("secrets." in line for line in lines):
                    continue
                reading.append(f"{workflow.name}:{name}")
                with self.subTest(workflow=workflow.name, job=name):
                    # The key of the updates is in an environment of its own
                    # (ADR-0090), which no other job names.
                    environment = "update-signing" if name == "sign-updates" else "release"
                    self.assertIn(f"    environment: {environment}", lines)
                    self.assertEqual(
                        any("UPDATE_SIGNING_KEY" in line for line in lines),
                        name == "sign-updates")
        # The parsing finds the jobs: the ones known to hold keys are there.
        for job in ("release.yml:android", "release.yml:macos", "release.yml:ios",
                    "release.yml:play", "release.yml:testflight", "release.yml:sign-updates",
                    "release.yml:testflight-testers", "testflight.yml:testflight-testers",
                    "appstore.yml:appstore"):
            self.assertIn(job, reading)

    def test_no_secret_outside_a_job(self):
        # A workflow-level `env:` with a secret would reach every job.
        for workflow in WORKFLOWS:
            text = workflow.read_text()
            head = text[:text.index("\njobs:")]
            with self.subTest(workflow=workflow.name):
                self.assertNotIn("secrets.", head)

    def test_the_keystore_script_stores_the_keys_in_the_environment(self):
        script = (ROOT / "tool/release/android-keystore.sh").read_text()
        sets = [line for line in script.splitlines() if "gh secret set" in line]
        self.assertEqual(len(sets), 4)
        for line in sets:
            with self.subTest(line=line):
                self.assertTrue(line.endswith(" --env release"))


if __name__ == "__main__":
    unittest.main()
