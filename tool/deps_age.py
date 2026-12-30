"""Release age of outdated libraries: the grace period of tool/check-deps.sh.

A new release must be taken over within DEPS_GRACE_DAYS days (owner decision
2026-11-28, ADR-0071): Renovate's weekly PR brings it, so an update whose
first newer release is younger only warns. DEPS_GRACE_DAYS=0 (the default)
fails on every outdated library, as a branch that changes a dependency file
must (docs/development/dependencies.md).

check-deps.sh writes one line per outdated library to a problems file,
tab-separated:

    area <TAB> description <TAB> since <TAB> unknown

`since` is the publication time (ISO 8601) of the first release newer than
the current version, or empty if it is not known; `unknown` says what an
unknown date means: `fail` (outdated) or `grace` (within the grace period,
e.g. the server image's digest, whose image has no date). `report` sorts the
lines into outdated and pending ones and fails on the outdated ones.

Usage:
    deps_age.py since github <owner/repo> <current> <target>
    deps_age.py since go <module> <current> <target>
    deps_age.py since gradle <metadata-base-url> <current> <target>
    deps_age.py since flutter stable <current> <target>
    deps_age.py flutter-latest
    deps_age.py report <problems-file>
"""

import datetime as dt
import email.utils
import json
import os
import re
import subprocess
import sys
import urllib.request

GRACE_ENV = 'DEPS_GRACE_DAYS'
TIMEOUT = 20


def _key(version):
    """Sort key of a version: numbers first, a pre-release before its release,
    then the build number, which pub orders too (1.0.0 < 1.0.0+1 < 1.0.0+2)."""
    version, _, build = version.partition('+')
    base, _, pre = version.partition('-')
    nums = tuple(int(n) for n in re.findall(r'\d+', base))
    builds = tuple(int(n) for n in re.findall(r'\d+', build))
    return nums, (0, pre) if pre else (1, ''), builds


def is_prerelease(version):
    return '-' in version.split('+', 1)[0]


def first_newer(dates, current, target):
    """The earliest publication time of a release after `current` up to `target`.

    `dates` maps versions to their publication time. Pre-releases count only
    when the target is one. None if no such release has a date.
    """
    low, high = _key(current), _key(target)
    pre = is_prerelease(target)
    times = [when for version, when in dates.items()
             if low < _key(version) <= high and (pre or not is_prerelease(version))]
    return min(times) if times else None


def parse_time(text):
    return dt.datetime.fromisoformat(text.replace('Z', '+00:00')).astimezone(dt.timezone.utc)


def _get(url, method='GET'):
    request = urllib.request.Request(url, method=method,
                                     headers={'User-Agent': 'setding-check-deps'})
    return urllib.request.urlopen(request, timeout=TIMEOUT)


def pub_dates(name):
    with _get(f'https://pub.dev/api/packages/{name}') as response:
        data = json.load(response)
    return {v['version']: parse_time(v['published']) for v in data['versions'] if v.get('published')}


def npm_dates(name):
    out = subprocess.run(['npm', 'view', name, 'time', '--json'], check=True,
                         capture_output=True, text=True, timeout=60).stdout
    data = json.loads(out)
    if isinstance(data, list):  # npm answers with one entry per workspace
        data = {k: v for entry in data for k, v in entry.items()}
    return {v: parse_time(t) for v, t in data.items() if v not in ('created', 'modified')}


def github_dates(repo):
    with _get(f'https://api.github.com/repos/{repo}/releases?per_page=100') as response:
        releases = json.load(response)
    return {r['tag_name'].removeprefix('v'): parse_time(r['published_at'])
            for r in releases if r.get('published_at') and not r.get('draft')}


FLUTTER_RELEASES = 'https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json'


def flutter_releases(data):
    """The stable releases of Flutter and their dates, from its release list."""
    return {r['version'].removeprefix('v'): parse_time(r['release_date'])
            for r in data['releases'] if r['channel'] == 'stable'}


def flutter_dates():
    with _get(FLUTTER_RELEASES) as response:
        return flutter_releases(json.load(response))


def go_dates(module, current, target):
    """The releases of a Go module after `current` up to `target`, from the
    module proxy, which dates each version in a file of its own."""
    base = f'https://proxy.golang.org/{module}/@v'
    with _get(f'{base}/list') as response:
        versions = [v.removeprefix('v') for v in response.read().decode().split()]
    low, high = _key(current), _key(target)
    dates = {}
    for version in versions:
        if low < _key(version) <= high and not is_prerelease(version):
            with _get(f'{base}/v{version}.info') as response:
                dates[version] = parse_time(json.load(response)['Time'])
    return dates


def gradle_since(base, current, target):
    """First newer release of a Gradle plugin: its POM's Last-Modified time."""
    with _get(f'{base}/maven-metadata.xml') as response:
        versions = re.findall(r'<version>([^<]+)</version>', response.read().decode())
    low, high = _key(current), _key(target)
    newer = sorted((v for v in versions if low < _key(v) <= high and not is_prerelease(v)), key=_key)
    if not newer:
        return None
    artifact = base.rstrip('/').rsplit('/', 1)[-1]
    with _get(f'{base}/{newer[0]}/{artifact}-{newer[0]}.pom', method='HEAD') as response:
        modified = response.headers.get('Last-Modified')
    return email.utils.parsedate_to_datetime(modified).astimezone(dt.timezone.utc) if modified else None


def registry_answer(text, area, registry, key=None):
    """The JSON object a registry query printed (pub outdated --json, npm
    outdated --json), or None after the usual "skipped" warning when it is
    not one, e.g. during a network problem (#1347). With key, the object
    must have that field."""
    try:
        data = json.loads(text)
    except ValueError:
        data = None
    if not isinstance(data, dict) or (key is not None and key not in data):
        print(f'deps: {area}: could not query {registry} (offline?), skipped', file=sys.stderr)
        return None
    return data


def since(fetch, current, target):
    """first_newer over fetch(); None (with a warning) if the registry fails."""
    try:
        return first_newer(fetch(), current, target)
    except Exception as error:  # network, rate limit, unexpected answer
        print(f'deps: could not get the release date ({error}); counted as outdated', file=sys.stderr)
        return None


def grace_days():
    return int(os.environ.get(GRACE_ENV) or 0)


def report(entries, grace, now):
    """Sorts (area, description, since, unknown) entries.

    Returns (outdated, pending): lists of (area, text). An entry is outdated
    when there is no grace period, its first newer release is older than the
    grace period, or its date is unknown and `unknown` is `fail`.
    """
    outdated, pending = [], []
    for area, description, when, unknown in entries:
        if when is None:
            if grace > 0 and unknown == 'grace':
                pending.append((area, f'{description} [release date unknown]'))
            else:
                outdated.append((area, description))
            continue
        age = (now - when).days
        note = f'{description} [first newer release {when:%Y-%m-%d}, {age} days ago]'
        if grace > 0 and now - when <= dt.timedelta(days=grace):
            due = when + dt.timedelta(days=grace)
            pending.append((area, f'{note[:-1]}; due {due:%Y-%m-%d}]'))
        else:
            outdated.append((area, note))
    return outdated, pending


def read_problems(path):
    entries = []
    with open(path, encoding='utf-8') as file:
        for line in file:
            if not line.strip():
                continue
            area, description, when, unknown = line.rstrip('\n').split('\t')
            entries.append((area, description, parse_time(when) if when else None, unknown))
    return entries


def _print(groups, heading):
    for area in dict.fromkeys(a for a, _ in groups):
        print(f'deps: {area}: {heading}:', *(t for a, t in groups if a == area), sep='\n  ')


def main(argv):
    if argv == ['flutter-latest']:
        print(max(flutter_dates(), key=_key))
        return 0
    if argv[:1] == ['since'] and len(argv) == 5:
        kind, name, current, target = argv[1:]
        if kind == 'github':
            when = since(lambda: github_dates(name), current, target)
        elif kind == 'go':
            when = since(lambda: go_dates(name, current, target), current, target)
        elif kind == 'flutter':
            when = since(flutter_dates, current, target)
        elif kind == 'gradle':
            try:
                when = gradle_since(name, current, target)
            except Exception as error:
                print(f'deps: could not get the release date ({error}); counted as outdated', file=sys.stderr)
                when = None
        else:
            raise SystemExit(f'unknown kind: {kind}')
        print(when.isoformat() if when else '')
        return 0
    if argv[:1] == ['report'] and len(argv) == 2:
        grace = grace_days()
        outdated, pending = report(read_problems(argv[1]), grace, dt.datetime.now(dt.timezone.utc))
        _print(outdated, 'outdated')
        _print(pending, f'new releases within the {grace}-day grace period (Renovate\'s next PR; not fatal yet)')
        return 1 if outdated else 0
    raise SystemExit(__doc__)


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
