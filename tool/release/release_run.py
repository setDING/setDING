#!/usr/bin/env python3
"""Finds the Release workflow run of a tag for make server-release (#1432).

    gh run list --workflow release.yml --limit 100 \\
      --json databaseId,event,headBranch,headSha,status,conclusion \\
      | tool/release/release_run.py <tag> <commit>

Prints "<id> <status> <conclusion>" of the newest push run of the tag (its
name and its commit must both match), or nothing when there is none yet.

GitHub's server-side filters of the run list (--branch, --event) are not
reliable for tag runs: they missed the run of v0.25.0-beta.4 while the
unfiltered list had it, and the script then watched the run "null". So the
list is fetched unfiltered and filtered here.

    gh run view <id> --json status,jobs | tool/release/release_run.py --published

Prints how far the job that publishes the GitHub Release is: "waiting", or its
conclusion ("success", "failure", "skipped", …; "missing" when the run ended
without it). The Apple jobs of the run may still wait for a runner (#2001).
"""

from __future__ import annotations

import json
import sys


def find(runs: list[dict], tag: str, commit: str) -> str:
    for run in runs:  # gh lists the newest run first
        if (run.get("event") == "push" and run.get("headBranch") == tag
                and run.get("headSha") == commit and run.get("databaseId")):
            conclusion = run.get("conclusion") or "none"
            return f"{run['databaseId']} {run.get('status') or 'unknown'} {conclusion}"
    return ""


def published(run: dict) -> str:
    for job in run.get("jobs") or []:
        # GitHub lists a job only once the jobs it needs are done.
        if job.get("name") == "publish" and job.get("status") == "completed":
            return job.get("conclusion") or "none"
    return "missing" if run.get("status") == "completed" else "waiting"


def main(argv: list[str]) -> int:
    if argv[1:] == ["--published"]:
        print(published(json.load(sys.stdin)))
        return 0
    if len(argv) != 3:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    result = find(json.load(sys.stdin), argv[1], argv[2])
    if result:
        print(result)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
