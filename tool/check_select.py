#!/usr/bin/env python3
"""Selects the jobs of `make check` that a change affects (issue #684).

Reads the changed files (one path per line, relative to the repository root)
from stdin and prints two lines:

    jobs: <job> <job> ...     the jobs to run, in the order of tool/check.sh
    deps: strict|warn         whether outdated libraries fail the check

Every job runs ("full") when
- the change set is empty (nothing to compare, e.g. on main),
- a file belongs to the check itself or to the whole build (FULL),
- a file matches no rule (unknown files are never skipped silently),
- more than the threshold of files changed (a larger change).

The dependency check is strict in a full run and when a file that pins
libraries changed; otherwise it only warns (docs/development/git-workflow.md).
"""

import argparse
import sys

# All jobs of tool/check.sh, in its order.
JOBS = [
    'chordpro', 'server', 'ops', 'sbom', 'changelog', 'tools',
    'website', 'app-static', 'app-tests', 'app-web',
]

APP = ['app-static', 'app-tests', 'app-web']

# Files that shape every job: a change runs the full check.
FULL = (
    'Makefile',
    'tool/check.sh',
    'tool/check_select.py',
    'tool/test_check_select.py',
    'tool/check-deps.sh',
    'tool/deps_age.py',
    'tool/test_deps_age.py',
    'tool/test_check_deps.py',
    'tool/fetch-tool.sh',
    '.github/',
)

# Path prefix -> jobs. A file gets the jobs of every rule it matches; the
# first matching rule of a prefix group is enough, so longer prefixes come
# first where it matters.
RULES = [
    # The app depends on the ChordPro package; the showcase is a regression
    # test of both (AGENTS.md).
    ('packages/chordpro/', ['chordpro'] + APP),
    ('docs/examples/', ['chordpro', 'app-tests']),
    # The app's tests use the server's PocketBase harness and schema.
    ('server/', ['server', 'app-static', 'app-tests']),
    # Website server, backup and deploy files: ops checks, server tests.
    # The PocketBase download and its pinned sums (#1761).
    ('tool/server/fetch-pocketbase.sh', ['ops', 'server', 'tools']),
    ('tool/server/pocketbase.sha256', ['server', 'tools']),
    ('tool/test_fetch_pocketbase.py', ['tools']),
    ('tool/server/', ['ops', 'server']),
    # Server bundle (ADR-0063): build script and example unit, tested by
    # server/test/bundle_test.dart.
    ('tool/server-dist/test_doc_example.py', ['tools']),
    ('tool/server-dist/test_previous_bundle.py', ['tools']),
    ('tool/server-dist/previous-bundle.sh', ['ops', 'server', 'tools']),
    ('tool/server-dist/doc-example.py', ['ops', 'server', 'tools']),
    ('tool/server-dist/Dockerfile', ['ops', 'server', 'tools']),
    ('tool/server-dist/', ['ops', 'server']),
    # Website server (ADR-0030): Caddyfile check, site_server_test.
    ('tool/site/', ['ops', 'server']),
    # The self-hosting docs hold the examples the server tests and the ops
    # checks run (ADR-0063 §5).
    ('website/src/content/docs/self-hosting/', ['website', 'ops', 'server']),
    ('website/src/content/docs/en/self-hosting/', ['website', 'ops', 'server']),
    ('tool/sbom', ['sbom']),
    # Release tags on main or a maintenance branch (#1532).
    ('tool/release/tag-on-release-branch.sh', ['ops', 'changelog', 'tools']),
    ('tool/test_tag_on_release_branch.py', ['tools']),
    # The keys go to the environment release (#1765).
    ('tool/release/android-keystore.sh', ['ops', 'tools']),
    ('tool/test_release_environment.py', ['tools']),
    # The release build pulls no image from Docker Hub (#1832).
    ('tool/release/linux.Dockerfile', ['changelog', 'tools']),
    ('tool/test_release_images.py', ['tools']),
    ('tool/release/', ['changelog']),
    ('CHANGELOG.md', ['changelog']),
    # Coverage summary and ratchet (ratchet.json is read by test_ratchet, #1247).
    ('tool/coverage/', ['tools']),
    ('tool/ci/', ['tools']),  # nightly CI test summary (#1249)
    ('tool/build-web.sh', ['app-web']),
    ('tool/l10n.sh', ['ops', 'tools', 'app-static']),
    ('tool/test_l10n.py', ['tools']),
    ('tool/build-site.sh', ['website']),
    ('tool/check-ops.sh', ['ops']),
    ('tool/triage.py', ['tools']),
    ('tool/test_triage.py', ['tools']),
    ('tool/perf.sh', ['ops', 'tools']),
    ('tool/android-test.sh', ['ops', 'tools']),
    ('tool/upgrade_guard.py', ['tools']),
    ('tool/test_upgrade_guard.py', ['tools']),
    ('tool/test_server_targets.py', ['tools']),
    ('tool/check_actions.py', ['ops', 'tools']),
    ('tool/start-server.sh', ['ops', 'tools']),
    ('tool/test_start_server.py', ['tools']),
    ('tool/test_check_actions.py', ['tools']),
    ('tool/test_release_support_link.py', ['tools']),
    ('tool/test_release_play_tracks.py', ['tools']),
    ('tool/systemd_verify_filter.py', ['ops', 'tools']),
    ('tool/test_systemd_verify_filter.py', ['tools']),
    # Renovate (ADR-0071): its ignoreDeps must equal the pubspecs' pins.
    ('tool/test_renovate_config.py', ['tools']),
    ('renovate.json', ['tools']),
    # make release-gate (#1312): shellcheck and the test of its runner.
    ('tool/release-gate.sh', ['ops', 'tools']),
    ('tool/test_release_gate.py', ['tools']),
    # Other tools (perf, branding, integration test runners): select() adds
    # ops for every shell script and tools for every Python script (#2041).
    ('tool/', []),
    ('website/', ['website']),
    ('docs/screenshots/', ['website']),
    # The website shows the app's logo and its what's-new notes.
    ('app/branding/', ['website', 'app-tests']),
    ('app/assets/', APP + ['website']),
    # The version in the pubspec needs its CHANGELOG.md section.
    ('app/pubspec.yaml', APP + ['changelog']),
    # The website tests that the app's help links have their pages (#993).
    ('app/lib/ui/widgets/docs_link.dart', APP + ['website']),
    ('app/lib/', APP),
    ('app/web/', APP),
    ('app/pubspec.lock', APP),
    ('app/analysis_options.yaml', APP),
    ('app/build.yaml', APP),
    ('app/', ['app-static', 'app-tests']),
    # The codemap of ARCHITECTURE.md is checked by app/test/architecture_test.dart.
    ('ARCHITECTURE.md', ['app-tests']),
    # Documentation that no job builds or tests.
    ('docs/', []),
    ('.claude/', []),
    ('.gitignore', []),
    ('LICENSE', []),
]

# Files that pin external libraries (docs/development/dependencies.md).
DEPS = (
    'pubspec.yaml', 'pubspec.lock', 'package.json', 'package-lock.json',
    'cyclonedx.init.gradle', 'Dockerfile',
    'pocketbase.sha256',  # changes with PB_VERSION in the Makefile
)

DEFAULT_THRESHOLD = 40


def select(files, threshold=DEFAULT_THRESHOLD):
    """Returns (jobs, deps, reason); reason explains a full run.

    deps is the mode of the dependency check (ADR-0071): `strict` when the
    branch changes a dependency file (an upgrade must take everything there
    is), `grace` for a full run (outdated only after the grace period) and
    `warn` otherwise (a new upstream release does not block an unrelated
    change, #684).
    """
    files = [f.strip() for f in files if f.strip()]
    if any(f.rsplit('/', 1)[-1] in DEPS for f in files):
        full = 'strict'
    else:
        full = 'grace'
    if not files:
        return JOBS, full, 'no changes against main'
    if len(files) > threshold:
        return JOBS, full, f'{len(files)} files changed (more than {threshold})'
    jobs = set()
    for f in files:
        if any(f == p or (p.endswith('/') and f.startswith(p)) for p in FULL):
            return JOBS, full, f'{f} affects every job'
        matched = False
        for prefix, rule_jobs in RULES:
            if f == prefix or (f.startswith(prefix) and (
                    prefix.endswith('/') or f[len(prefix):len(prefix) + 1] in ('/', '.', '-', '_'))):
                jobs.update(rule_jobs)
                matched = True
                break
        if not matched and f.endswith('.md') and '/' not in f:
            matched = True  # README.md, AGENTS.md, CLAUDE.md
        if not matched:
            return JOBS, full, f'{f} matches no rule'
        if f.endswith('.sh'):
            jobs.add('ops')
        if f.startswith('tool/') and f.endswith('.py'):
            jobs.add('tools')
        if f.endswith('pubspec.yaml'):
            jobs.add('tools')  # a new or released pin (test_renovate_config)
    return [j for j in JOBS if j in jobs], 'strict' if full == 'strict' else 'warn', None


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--threshold', type=int, default=DEFAULT_THRESHOLD)
    args = parser.parse_args()
    jobs, deps, reason = select(sys.stdin.read().splitlines(), args.threshold)
    if reason:
        print(f'full check: {reason}', file=sys.stderr)
    print('jobs: ' + ' '.join(jobs))
    print('deps: ' + deps)


if __name__ == '__main__':
    main()
