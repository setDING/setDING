#!/usr/bin/env python3
"""Fails if a GitHub Action used by a workflow cannot be resolved (#1311).

GitHub resolves `uses: owner/repo[/path]@ref` only when it starts a job, so an
action without the referenced tag (sigstore/cosign-installer has no moving
`v4` tag, only `v4.1.4`) broke the release build of 0.24.0-beta.2 after every
build had passed. This check runs in the ops job of make check: every
reference must be a tag or branch of the action's repository (`git
ls-remote`), or a full commit SHA (pinned actions, ADR-0071).

    check_actions.py [workflow ...]   default: .github/workflows/*.yml

Without network the check is skipped with a warning (exit 0), like the
dependency check; a repository that answers without the reference fails.
"""

import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
USES = re.compile(r'^\s*(?:-\s*)?uses:\s*([^\s#]+)', re.M)
SHA = re.compile(r'^[0-9a-f]{40}$')


def references(text):
    """(repository, ref) of every remote action of a workflow."""
    found = []
    for use in USES.findall(text):
        if use.startswith(('./', 'docker://')) or '@' not in use:
            continue
        action, ref = use.rsplit('@', 1)
        found.append(('/'.join(action.split('/')[:2]), ref))
    return found


def remote_refs(repo):
    """Names of the tags and branches of a GitHub repository, or None when
    it cannot be reached."""
    try:
        out = subprocess.run(
            ['git', 'ls-remote', '--tags', '--heads', f'https://github.com/{repo}'],
            capture_output=True, text=True, timeout=60,
            env={'GIT_TERMINAL_PROMPT': '0', 'PATH': '/usr/bin:/bin:/usr/local/bin'})
    except (OSError, subprocess.TimeoutExpired):
        return None
    if out.returncode != 0:
        return None
    names = set()
    for line in out.stdout.splitlines():
        ref = line.split('\t', 1)[-1].removesuffix('^{}')
        for prefix in ('refs/tags/', 'refs/heads/'):
            if ref.startswith(prefix):
                names.add(ref[len(prefix):])
    return names


def check(workflows, lookup=remote_refs):
    """Returns (problems, skipped): unresolvable references and the
    repositories that could not be reached."""
    wanted = {}
    for path in workflows:
        for repo, ref in references(pathlib.Path(path).read_text(encoding='utf-8')):
            wanted.setdefault(repo, set()).add(ref)
    problems, skipped = [], []
    for repo in sorted(wanted):
        refs = sorted(r for r in wanted[repo] if not SHA.match(r))
        if not refs:
            continue
        names = lookup(repo)
        if names is None:
            skipped.append(repo)
            continue
        problems += [f'{repo}@{ref}' for ref in refs if ref not in names]
    return problems, skipped


def main(argv):
    workflows = argv or sorted(str(p) for p in (ROOT / '.github' / 'workflows').glob('*.yml'))
    problems, skipped = check(workflows)
    for repo in skipped:
        print(f'ops: actions: could not reach github.com/{repo} (offline?), skipped', file=sys.stderr)
    if problems:
        for p in problems:
            print(f'ops: actions: {p} does not exist (no such tag or branch; '
                  'use a full version such as v1.2.3 or a commit SHA)')
        return 1
    print('ops: actions: OK')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
