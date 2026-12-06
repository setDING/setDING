#!/usr/bin/env python3
"""Fails if a workflow uses a GitHub Action that is not pinned to a commit
(#1623, before: #1311).

A tag of an action can be moved: `actions/checkout@v7` runs whatever its
owner, or somebody who took over the repository, points `v7` to, in jobs
that hold the signing keys and store accounts of the release. Every remote
action is therefore referenced by a full commit SHA with its version as a
comment, which Renovate keeps up to date (ADR-0071):

    uses: owner/repo[/path]@<40 hex digits> # v1.2.3

A commit always resolves, so a pinned action also cannot break a release
build the way the missing moving tag `sigstore/cosign-installer@v4` did
(0.24.0-beta.2, #1311). This check runs in the ops job of make check and
needs no network.

    check_actions.py [workflow ...]   default: .github/workflows/*.yml
"""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
USES = re.compile(r'^\s*(?:-\s*)?uses:\s*([^\s#]+)[ \t]*(#.*)?$', re.M)
SHA = re.compile(r'^[0-9a-f]{40}$')
VERSION = re.compile(r'^#\s*v\d+\.\d+\.\d+\S*\s*$')


def uses(text):
    """(action, ref, comment) of every remote action of a workflow; local
    actions (`./…`) and container images (`docker://…`) are left out."""
    found = []
    for use, comment in USES.findall(text):
        if use.startswith(('./', 'docker://')):
            continue
        action, _, ref = use.rpartition('@')
        found.append((action or use, ref if action else '', comment))
    return found


def references(text):
    """(repository, ref) of every remote action of a workflow."""
    return [('/'.join(action.split('/')[:2]), ref) for action, ref, _ in uses(text)]


def check(workflows):
    """The references that are not pinned to a commit with its version as a
    comment, as messages."""
    problems = []
    for path in workflows:
        name = pathlib.Path(path).name
        for action, ref, comment in uses(pathlib.Path(path).read_text(encoding='utf-8')):
            if not SHA.match(ref):
                problems.append(f'{name}: {action}@{ref} is not pinned to a commit')
            elif not VERSION.match(comment):
                problems.append(f'{name}: {action}@{ref} lacks its version as a comment')
    return problems


def main(argv):
    workflows = argv or sorted(str(p) for p in (ROOT / '.github' / 'workflows').glob('*.yml'))
    problems = check(workflows)
    if problems:
        for p in problems:
            print(f'ops: actions: {p} (use: owner/repo@<commit SHA> # v1.2.3)')
        return 1
    print('ops: actions: OK')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
