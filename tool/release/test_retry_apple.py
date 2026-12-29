"""Tests of retry_apple.py (#2005)."""

import datetime
import unittest
from pathlib import Path

from retry_apple import APPLE, handle, releases

NOW = datetime.datetime(2026, 12, 29, 14, tzinfo=datetime.timezone.utc)
WORKFLOWS = Path(__file__).resolve().parents[2] / ".github/workflows"


def run(tag, created="2026-12-29T12:28:08Z", **values):
    return {"id": 7, "head_branch": tag, "event": "push", "status": "completed",
            "conclusion": "failure", "created_at": created, "html_url": "URL", **values}


def job(name, conclusion, *, runner=True):
    return {"id": name, "name": name, "conclusion": conclusion, "runner": runner}


PUBLISHED = [job("android", "success"), job("publish", "success")]


class FakeGitHub:
    def __init__(self, jobs, issue=None):
        self._jobs, self._issue, self.done = jobs, issue, []

    def jobs(self, run):
        return self._jobs

    def no_runner(self, job):
        return not job["runner"]

    def issue(self, title):
        return self._issue

    def rerun_failed(self, run):
        self.done.append("rerun failed")

    def rerun_job(self, job):
        self.done.append(f"rerun {job['name']}")

    def open_issue(self, title, body):
        self.done.append(f"issue {title}")

    def close_issue(self, number, comment):
        self.done.append(f"close {number}")


class ReleasesTest(unittest.TestCase):
    def tags(self, *runs):
        return [r["head_branch"] for r in releases(list(runs))]

    def test_the_newest_pre_release_and_the_newest_final_release(self):
        self.assertEqual(self.tags(
            run("v0.32.0-beta.3", "2026-12-29T11:49:05Z"),
            run("v0.32.0-beta.4", "2026-12-29T12:28:08Z"),
            run("v0.31.0", "2026-12-21T06:41:29Z"),
            run("v0.30.0", "2026-12-01T06:41:29Z")), ["v0.32.0-beta.4", "v0.31.0"])

    def test_no_pre_release_older_than_the_final_release(self):
        self.assertEqual(self.tags(
            run("v0.32.0", "2026-12-30T00:00:00Z"), run("v0.32.0-beta.4")), ["v0.32.0"])

    def test_no_test_builds(self):
        self.assertEqual(self.tags(run("main", event="workflow_dispatch")), [])


class HandleTest(unittest.TestCase):
    def done(self, jobs, issue=None, **values):
        github = FakeGitHub(jobs, issue)
        handle(github, run("v1.0.0", **values), NOW)
        return github.done

    def test_starts_jobs_without_a_runner_again(self):
        self.assertEqual(self.done(PUBLISHED + [
            job("macos", "cancelled", runner=False), job("ios", "cancelled", runner=False),
            job("macos-files", "skipped"), job("testflight", "skipped")]), ["rerun failed"])

    def test_a_failed_build_is_reported_once_and_not_repeated(self):
        jobs = PUBLISHED + [job("macos", "failure"), job("ios", "success")]
        self.assertEqual(self.done(jobs), ["issue ci: the Apple build of v1.0.0 is missing"])
        for state in ("OPEN", "CLOSED"):
            self.assertEqual(self.done(jobs, {"number": 1, "state": state}), [])

    def test_a_failed_job_is_left_alone_when_another_got_no_runner(self):
        self.assertEqual(
            self.done(PUBLISHED + [job("macos", "failure"), job("ios", "cancelled", runner=False)]),
            ["issue ci: the Apple build of v1.0.0 is missing", "rerun ios"])
        self.assertEqual(
            self.done(PUBLISHED + [job("play", "failure"), job("ios", "cancelled", runner=False)]),
            ["rerun ios"])

    def test_a_job_cancelled_by_hand_stays_cancelled(self):
        self.assertEqual(self.done(PUBLISHED + [job("macos", "cancelled")]), [])

    def test_a_release_that_was_not_published_is_left_alone(self):
        # v0.32.0-beta.3: started again, it would be published after beta.4.
        self.assertEqual(self.done([
            job("publish", "skipped"), job("macos", "cancelled", runner=False)]), [])

    def test_waits_while_the_build_is_running(self):
        self.assertEqual(self.done(
            PUBLISHED + [job("macos", "cancelled", runner=False)], status="in_progress"), [])

    def test_gives_up_after_a_week(self):
        jobs = PUBLISHED + [job("macos", "cancelled", runner=False)]
        self.assertEqual(self.done(jobs, created="2026-12-22T15:00:00Z"), ["rerun failed"])
        self.assertEqual(self.done(jobs, created="2026-12-22T13:00:00Z"),
                         ["issue ci: the Apple build of v1.0.0 is missing"])

    def test_closes_the_issue_when_the_build_is_complete(self):
        self.assertEqual(self.done(
            PUBLISHED, {"number": 5, "state": "OPEN"}, conclusion="success"), ["close 5"])
        self.assertEqual(self.done(PUBLISHED, conclusion="success"), [])


class WorkflowTest(unittest.TestCase):
    def test_the_jobs_exist_in_the_release_workflow(self):
        lines = (WORKFLOWS / "release.yml").read_text().splitlines()
        for name in (*APPLE, "publish"):
            self.assertIn(f"  {name}:", lines)

    def test_the_schedule_runs_the_script(self):
        text = (WORKFLOWS / "apple-retry.yml").read_text()
        self.assertIn("run: tool/release/retry_apple.py", text)
        self.assertIn("actions: write", text)


if __name__ == "__main__":
    unittest.main()
