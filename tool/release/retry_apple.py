#!/usr/bin/env python3
"""Starts the Apple jobs of a release again that got no runner (#2005).

    GH_REPO=<owner/name> tool/release/retry_apple.py [--dry-run]

GitHub cancels a job for which it finds no macOS runner within 15 minutes.
The release is published without them (#2001); .github/workflows/apple-retry.yml
runs this script every hour until they are done.

It looks at the newest final release and at a pre-release newer than that:
an older build must not reach TestFlight after a newer one. It starts only
jobs again that never had a runner. A job that ran and failed needs a person:
it opens an issue, once per release, as does a release still without a runner
after MAX_AGE. A job that someone cancelled stays cancelled.
"""

from __future__ import annotations

import datetime
import json
import os
import subprocess
import sys

APPLE = ("macos", "ios", "macos-files", "testflight", "testflight-testers")
NO_RUNNER = "not acquired by Runner"
MAX_AGE = datetime.timedelta(days=7)


def releases(runs: list[dict]) -> list[dict]:
    """The runs of the newest final release and of a newer pre-release."""
    tags = sorted(
        (r for r in runs if r["event"] == "push" and r["head_branch"].startswith("v")),
        key=lambda r: r["created_at"], reverse=True)
    result = []
    for run in tags:
        pre = "-" in run["head_branch"]
        if not pre:
            return result + [run]
        if not result:
            result.append(run)
    return result


def decide(jobs: list[dict], no_runner) -> tuple[list[dict], list[dict]]:
    """The jobs to start again and the failed Apple jobs. [no_runner] tells
    whether a cancelled job never got a runner."""
    if not any(j["name"] == "publish" and j["conclusion"] == "success" for j in jobs):
        return [], []
    apple = [j for j in jobs if j["name"] in APPLE]
    again = [j for j in apple if j["conclusion"] == "cancelled" and no_runner(j)]
    failed = [j for j in apple if j["conclusion"] in ("failure", "timed_out")]
    return again, failed


class GitHub:
    def __init__(self, repo: str, dry_run: bool = False):
        self.repo = repo
        self.dry_run = dry_run

    def _gh(self, *args: str) -> str:
        return subprocess.run(["gh", *args], check=True, stdout=subprocess.PIPE, text=True).stdout

    def _change(self, *args: str) -> None:
        if self.dry_run:
            print("would run: gh " + " ".join(args[:4]))
        else:
            self._gh(*args)

    def _get(self, path: str):
        return json.loads(self._gh("api", f"repos/{self.repo}/{path}"))

    def runs(self) -> list[dict]:
        # Unfiltered: GitHub's filters miss tag runs (#1432).
        return self._get("actions/workflows/release.yml/runs?per_page=100")["workflow_runs"]

    def jobs(self, run: dict) -> list[dict]:
        return self._get(f"actions/runs/{run['id']}/jobs?per_page=100")["jobs"]

    def no_runner(self, job: dict) -> bool:
        notes = self._get(f"check-runs/{job['id']}/annotations")
        return not job.get("runner_name") and any(NO_RUNNER in n["message"] for n in notes)

    def rerun_failed(self, run: dict) -> None:
        self._change("api", "-X", "POST", f"repos/{self.repo}/actions/runs/{run['id']}/rerun-failed-jobs")

    def rerun_job(self, job: dict) -> None:
        self._change("api", "-X", "POST", f"repos/{self.repo}/actions/jobs/{job['id']}/rerun")

    def issue(self, title: str) -> dict | None:
        found = json.loads(self._gh(
            "issue", "list", "--repo", self.repo, "--state", "all", "--search", f'"{title}" in:title',
            "--json", "number,title,state"))
        return next((i for i in found if i["title"] == title), None)

    def open_issue(self, title: str, body: str) -> None:
        self._change("issue", "create", "--repo", self.repo, "--title", title,
                     "--label", "type:fix", "--body", body)

    def close_issue(self, number: int, comment: str) -> None:
        self._change("issue", "close", str(number), "--repo", self.repo, "--comment", comment)


def handle(github, run: dict, now: datetime.datetime) -> str:
    """Handles one release and returns what it did."""
    tag = run["head_branch"]
    title = f"ci: the Apple build of {tag} is missing"
    if run["status"] != "completed":
        return f"{tag}: the build is running"
    jobs = github.jobs(run)
    if run["conclusion"] == "success":
        issue = github.issue(title)
        if issue and issue["state"] == "OPEN":
            github.close_issue(issue["number"], f"The Apple jobs of {tag} are done: {run['html_url']}")
        return f"{tag}: complete"
    again, failed = decide(jobs, github.no_runner)
    names = ", ".join(j["name"] for j in again)
    created = datetime.datetime.fromisoformat(run["created_at"].replace("Z", "+00:00"))
    expired = bool(again) and now - created > MAX_AGE

    if (failed or expired) and github.issue(title) is None:
        reason = "failed: " + ", ".join(j["name"] for j in failed) if failed else (
            f"got no macOS runner for {MAX_AGE.days} days: {names}")
        github.open_issue(title, (
            f"The Apple jobs of {tag} {reason}. Run: {run['html_url']}\n\n"
            "The other platforms are published. Read the log, then start the jobs again with "
            f"`gh run rerun {run['id']} --failed`, or fix the cause for the next version "
            "(docs/development/releases.md)."))
    if expired:
        return f"{tag}: gave up on {names}"
    if again:
        others = [j for j in jobs if j["conclusion"] in ("failure", "timed_out", "cancelled")
                  and j not in again]
        if others:
            # Leaves the others alone. One at a time: the run is busy then.
            github.rerun_job(again[0])
            names = again[0]["name"]
        else:
            github.rerun_failed(run)
        return f"{tag}: started {names} again"
    return f"{tag}: nothing to start again"


def main(argv: list[str]) -> int:
    if argv[1:] not in ([], ["--dry-run"]):
        print(__doc__.strip(), file=sys.stderr)
        return 2
    github = GitHub(os.environ["GH_REPO"], dry_run=len(argv) > 1)
    now = datetime.datetime.now(datetime.timezone.utc)
    for run in releases(github.runs()):
        print(handle(github, run, now))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
