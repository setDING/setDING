#!/usr/bin/env python3
"""Lists open issues and pull requests that nobody has looked at yet.

An issue is triaged once it has a label (docs/development/git-workflow.md
section 2); people from outside cannot set one, so their issues show up here
until somebody does. Issues of bots (Renovate's dashboard) do not count.

`make triage` prints the list; `make check` runs it with --warn, which prints
only when there is something. It never fails a check: exit code 0 also when
GitHub cannot be reached, which is then said.
"""

import json
import subprocess
import sys

TEAM = ('OWNER', 'MEMBER', 'COLLABORATOR')


def untriaged(items):
    """Items without a label that are not from a bot: those from outside
    first, then the oldest first."""
    found = [i for i in items
             if not i['labels'] and (i.get('user') or {}).get('type') != 'Bot']
    return sorted(found, key=lambda i: (not is_external(i), i['number']))


def is_external(item):
    return item['author_association'] not in TEAM


def describe(item):
    kind = 'PR' if item.get('pull_request') else 'issue'
    # The title is text of a stranger: no control characters (terminal
    # escapes, line breaks) in the output.
    title = ''.join(c if c.isprintable() else ' ' for c in item['title'])
    login = (item.get('user') or {}).get('login', 'ghost')
    origin = 'from outside, ' if is_external(item) else ''
    return (f'{kind} #{item["number"]} "{title}" ({origin}{login}, '
            f'{item["created_at"][:10]}) {item["html_url"]}')


def fetch():
    out = subprocess.run(
        ['gh', 'api', '--paginate', '--slurp',
         'repos/{owner}/{repo}/issues?state=open&per_page=100'],
        check=True, capture_output=True, text=True, timeout=20).stdout
    return [item for page in json.loads(out) for item in page]


def main(args, fetch=fetch):
    try:
        found = untriaged(fetch())
    except (OSError, subprocess.SubprocessError, ValueError) as e:
        print(f'triage: open issues not checked ({type(e).__name__}; '
              'offline or gh not signed in?)')
        return 0
    if found:
        print(f'WARNING: {len(found)} open without triage; tell the owner '
              '(docs/development/git-workflow.md section 2):')
        for item in found:
            print(f'  - {describe(item)}')
    elif '--warn' not in args:
        print('triage: every open issue and pull request has a label')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
