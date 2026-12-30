"""Tests of release_run.py (run by make check: python3 -m unittest in tool/release)."""

import json
import pathlib
import subprocess
import unittest

from release_run import find, published

HERE = pathlib.Path(__file__).resolve().parent
TAG = "v0.25.0-beta.4"
SHA = "1018aecbeeaf31a2f2f508dcbfea33ce6e301b33"

# The unfiltered list as gh returned it for v0.25.0-beta.4 (#1432), newest first.
RUNS = [
    {"databaseId": 46935779110, "event": "push", "headBranch": TAG,
     "headSha": SHA, "status": "in_progress", "conclusion": ""},
    {"databaseId": 46729889228, "event": "workflow_dispatch",
     "headBranch": "ci/1351-testflight", "headSha": "83c972ab",
     "status": "completed", "conclusion": "success"},
    {"databaseId": 46505919946, "event": "push", "headBranch": "v0.25.0-beta.3",
     "headSha": "c0c5c4061d5985e4d70b22812f90a69b4cac3f03",
     "status": "completed", "conclusion": "success"},
]


class FindTest(unittest.TestCase):
    def test_finds_the_running_build_of_the_tag(self):
        # #1432: the filtered list was empty and the script watched run "null".
        self.assertEqual(find(RUNS, TAG, SHA), "46935779110 in_progress none")

    def test_finds_a_completed_build(self):
        self.assertEqual(
            find(RUNS, "v0.25.0-beta.3", "c0c5c4061d5985e4d70b22812f90a69b4cac3f03"),
            "46505919946 completed success")

    def test_no_run_yet_gives_nothing_instead_of_null(self):
        self.assertEqual(find([], TAG, SHA), "")
        self.assertEqual(find(RUNS[1:], TAG, SHA), "")

    def test_the_commit_and_the_event_must_match(self):
        self.assertEqual(find(RUNS, TAG, "0" * 40), "")
        dispatch = [{**RUNS[0], "event": "workflow_dispatch"}]
        self.assertEqual(find(dispatch, TAG, SHA), "")

    def test_the_newest_matching_run_wins(self):
        rerun = {**RUNS[0], "databaseId": 46935779999, "status": "completed",
                 "conclusion": "success"}
        self.assertEqual(find([rerun, *RUNS], TAG, SHA),
                         "46935779999 completed success")

    def test_command_line(self):
        out = subprocess.run([str(HERE / "release_run.py"), TAG, SHA],
                             input=json.dumps(RUNS), capture_output=True,
                             text=True, check=True)
        self.assertEqual(out.stdout, "46935779110 in_progress none\n")
        out = subprocess.run([str(HERE / "release_run.py"), TAG, SHA],
                             input="[]", capture_output=True, text=True, check=True)
        self.assertEqual(out.stdout, "")


class PublishedTest(unittest.TestCase):
    """#2001: the server deploy waits for the publish job only."""

    @staticmethod
    def run_with(status, *jobs):
        return {"status": status, "jobs": [
            {"name": n, "status": s, "conclusion": c} for n, s, c in jobs]}

    def test_published_while_the_apple_jobs_wait_for_a_runner(self):
        self.assertEqual(published(self.run_with(
            "in_progress", ("macos", "queued", ""), ("ios", "queued", ""),
            ("publish", "completed", "success"))), "success")

    def test_waits_until_the_publish_job_is_done(self):
        self.assertEqual(published(self.run_with(
            "in_progress", ("linux", "in_progress", ""))), "waiting")
        self.assertEqual(published(self.run_with(
            "in_progress", ("publish", "in_progress", ""))), "waiting")

    def test_a_failed_build_publishes_nothing(self):
        self.assertEqual(published(self.run_with(
            "in_progress", ("windows", "completed", "failure"),
            ("publish", "completed", "skipped"))), "skipped")
        self.assertEqual(published(self.run_with(
            "completed", ("version", "completed", "failure"))), "missing")

    def test_command_line(self):
        out = subprocess.run([str(HERE / "release_run.py"), "--published"],
                             input=json.dumps(self.run_with("queued")),
                             capture_output=True, text=True, check=True)
        self.assertEqual(out.stdout, "waiting\n")

    # Regression test for #2144: the App Store step of 0.32.0 was refused
    # while only macOS waited for a runner.
    def jobs(self, run):
        out = subprocess.run([str(HERE / "release_run.py"), "--jobs", "publish", "ios", "testflight"],
                             input=json.dumps(run), capture_output=True, text=True)
        return out.returncode, out.stdout

    def test_the_app_store_does_not_wait_for_macos(self):
        done = [(n, "completed", "success") for n in ("publish", "ios", "testflight")]
        for macos in (("macos", "queued", ""), ("macos", "completed", "cancelled")):
            self.assertEqual(self.jobs(self.run_with("queued", *done, macos)), (0, ""))

    def test_the_app_store_waits_for_testflight(self):
        self.assertEqual(self.jobs(self.run_with(
            "queued", ("publish", "completed", "success"), ("ios", "completed", "success"),
            ("testflight", "queued", ""))), (1, "testflight: waiting\n"))
        self.assertEqual(self.jobs(self.run_with(
            "completed", ("publish", "completed", "success"), ("ios", "completed", "cancelled"))),
            (1, "ios: cancelled\ntestflight: missing\n"))


if __name__ == "__main__":
    unittest.main()
