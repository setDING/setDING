#!/usr/bin/env bash
# Fails if an external Dart/Flutter or npm library is not the newest version
# (owner rule, see docs/development/dependencies.md):
# - direct dependencies and dev_dependencies must be the latest release,
#   unless the pubspec marks the line as a deliberate pin with a
#   "# Pinned ..." comment directly above it; pocketbase is pinned for
#   Renovate, but must be the latest release too (ADR-0004, #2053);
# - transitive dependencies must be the newest version the other packages
#   allow (`pub upgrade` gets them there).
# - npm packages of the website (website/package.json, ADR-0030) must be the
#   latest release; `make upgrade` runs `npm update`.
# - the CycloneDX Gradle plugin of the SBOM (tool/sbom/gradle, ADR-0037) must be
#   the latest release on the Gradle plugin portal (raised by hand).
# - the distroless base image of the server image (tool/server-dist/Dockerfile,
#   ADR-0063) must be pinned to the current digest of its tag, and no newer
#   Debian series of it may exist (raised by hand).
# - the check tools pinned in tool/fetch-tool.sh (ShellCheck, Caddy,
#   geckodriver, cyclonedx-cli) must be the latest GitHub release (raised by hand, with the
#   ShellCheck, geckodriver and cyclonedx-cli sums).
# - PocketBase itself (PB_VERSION in the Makefile, ADR-0004) must be the latest
#   release (raised by hand, with its sums in tool/server/pocketbase.sha256).
# - Flutter itself (FLUTTER_VERSION in the Makefile) must be the latest stable
#   release (raised by hand, #2142).
# Needs the pub.dev and npm registries; without network the check is skipped
# with a warning.
#
# DEPS_GRACE_DAYS=<n> (ADR-0071) fails only on an update whose first newer
# release is older than n days; younger ones are listed as pending (Renovate's
# weekly PR brings them). The default 0 fails on every outdated library. The
# outdated libraries are collected in a problems file and sorted by
# tool/deps_age.py.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
problems="$(mktemp)"
trap 'rm -f "$problems"' EXIT
export DEPS_PROBLEMS="$problems" DEPS_TOOL="$ROOT/tool"
# problem AREA DESCRIPTION SINCE UNKNOWN: one outdated library (deps_age.py).
problem() { printf '%s\t%s\t%s\t%s\n' "$@" >>"$problems"; }
# since KIND NAME CURRENT TARGET: the first newer release's date, or empty.
since() { python3 "$ROOT/tool/deps_age.py" since "$@" || true; }

if ! command -v flutter >/dev/null 2>&1 && [ -x "$HOME/development/flutter/bin/flutter" ]; then
  export PATH="$HOME/development/flutter/bin:$PATH"
fi

status=0
for dir in packages/chordpro server tool/sbom app; do
  cd "$ROOT/$dir"
  if [ "$dir" = app ]; then pub=(flutter pub); else pub=(dart pub); fi
  if ! json="$("${pub[@]}" outdated --json 2>/dev/null)"; then
    echo "deps: $dir: could not query pub.dev (offline?), skipped" >&2
    continue
  fi
  python3 - "$dir" "$json" <<'PY' || status=1
import os, re, sys
sys.path.insert(0, os.environ['DEPS_TOOL'])
import deps_age
dir = sys.argv[1]
data = deps_age.registry_answer(sys.argv[2], dir, 'pub.dev', 'packages')
if data is None:
    sys.exit(0)
lines = open('pubspec.yaml', encoding='utf-8').read().splitlines()
pinned = {
    m.group(1)
    for prev, line in zip(lines, lines[1:])
    if 'Pinned' in prev and (m := re.match(r'\s+([a-z0-9_]+):', line))
}
# Pinned so that Renovate does not raise it without the server, not to keep it
# old: raised by hand together with PB_VERSION (#2053).
by_hand = {'pocketbase': 'pinned; raise it with PB_VERSION, docs/development/dependencies.md'}
pinned -= by_hand.keys()
version = lambda p, k: (p.get(k) or {}).get('version')
problems = []
for p in data['packages']:
    name, kind = p['package'], p['kind']
    current, resolvable, latest = (version(p, k) for k in ('current', 'resolvable', 'latest'))
    if current is None:
        continue
    if kind in ('direct', 'dev'):
        if name not in pinned and current != latest:
            hint = by_hand.get(name, 'raise the constraint in pubspec.yaml')
            problems.append((name, current, latest, f'{kind}; {hint}'))
    elif current != resolvable:
        problems.append((name, current, resolvable, 'transitive; run pub upgrade'))
if problems:
    with open(os.environ['DEPS_PROBLEMS'], 'a', encoding='utf-8') as out:
        for name, current, target, hint in problems:
            when = deps_age.since(lambda: deps_age.pub_dates(name), current, target)
            print(dir, f'{name} {current} -> {target} ({hint})', when.isoformat() if when else '', 'fail',
                  sep='\t', file=out)
    sys.exit(0)
print(f'deps: {dir}: OK' + (f' (pinned: {", ".join(sorted(pinned))})' if pinned else ''))
PY
done
if [ -f "$ROOT/website/package.json" ]; then
  cd "$ROOT/website"
  # npm outdated compares the installed packages: a fresh checkout has none
  # yet, and after a pull or a rebase they are older than the lock file (#1773).
  python3 "$ROOT/tool/npm_lock.py" . || npm ci --no-audit --no-fund --loglevel=error >/dev/null 2>&1 || true
  # npm outdated exits 1 when it finds something; empty output means up to date.
  json="$(npm outdated --json 2>/dev/null || true)"
  if [ -z "$json" ] && ! npm ping >/dev/null 2>&1; then
    echo "deps: website: could not query npm (offline?), skipped" >&2
  else
    python3 - "$json" <<'PY' || status=1
import os, sys
sys.path.insert(0, os.environ['DEPS_TOOL'])
import deps_age
data = deps_age.registry_answer(sys.argv[1] or '{}', 'website', 'npm')
if data is None:
    sys.exit(0)
problems = [(name, p.get('current'), p['latest'])
            for name, p in sorted(data.items()) if p.get('current') != p.get('latest')]
if not problems:
    print('deps: website: OK')
    sys.exit(0)
with open(os.environ['DEPS_PROBLEMS'], 'a', encoding='utf-8') as out:
    for name, current, latest in problems:
        # A missing package (no node_modules) is outdated whatever its date.
        when = current and deps_age.since(lambda: deps_age.npm_dates(name), current, latest)
        print('website', f'{name} {current or "missing"} -> {latest} (make upgrade; a new major version'
              ' needs the range in package.json raised)', when.isoformat() if when else '', 'fail',
              sep='\t', file=out)
PY
  fi
fi

# CycloneDX Gradle plugin of the SBOM (ADR-0037).
init="$ROOT/tool/sbom/gradle/cyclonedx.init.gradle"
current="$(sed -n "s/.*org.cyclonedx.bom.gradle.plugin:\([^']*\)'.*/\1/p" "$init")"
metadata=https://plugins.gradle.org/m2/org/cyclonedx/bom/org.cyclonedx.bom.gradle.plugin/maven-metadata.xml
if ! latest="$(curl -fsS "$metadata" 2>/dev/null | sed -n 's:.*<release>\(.*\)</release>.*:\1:p')" || [ -z "$latest" ]; then
  echo "deps: tool/sbom/gradle: could not query the Gradle plugin portal (offline?), skipped" >&2
elif [ "$current" != "$latest" ]; then
  problem tool/sbom/gradle "org.cyclonedx.bom $current -> $latest (raise it in $init)" \
    "$(since gradle "${metadata%/maven-metadata.xml}" "$current" "$latest")" fail
else
  echo "deps: tool/sbom/gradle: OK"
fi

# PocketBase (ADR-0004, #2053). Its releases left GitHub and its site is only
# readable with JavaScript; the Go module proxy lists the same releases.
module=ganigeorgiev.com/pocketbase/pocketbase
current="$(sed -n 's/^PB_VERSION *?= *//p' "$ROOT/Makefile")"
if ! latest="$(curl -fsS "https://proxy.golang.org/$module/@latest" 2>/dev/null |
  sed -n 's/.*"Version": *"v\([^"]*\)".*/\1/p')" || [ -z "$latest" ]; then
  echo "deps: PB_VERSION: could not query the Go module proxy (offline?), skipped" >&2
elif [ "$current" != "$latest" ]; then
  problem PB_VERSION "PocketBase $current -> $latest (raise PB_VERSION in $ROOT/Makefile and its sums; a security fix at once: read https://$module/files/CHANGELOG.md)" \
    "$(since go "$module" "$current" "$latest")" fail
else
  echo "deps: PB_VERSION: PocketBase $current OK"
fi

# Flutter (#2142).
current="$(sed -n 's/^FLUTTER_VERSION *?= *//p' "$ROOT/Makefile")"
if ! latest="$(python3 "$ROOT/tool/deps_age.py" flutter-latest 2>/dev/null)" || [ -z "$latest" ]; then
  echo "deps: FLUTTER_VERSION: could not query Flutter's releases (offline?), skipped" >&2
elif [ "$current" != "$latest" ]; then
  problem FLUTTER_VERSION "Flutter $current -> $latest (flutter upgrade, and raise FLUTTER_VERSION in $ROOT/Makefile)" \
    "$(since flutter stable "$current" "$latest")" fail
else
  echo "deps: FLUTTER_VERSION: Flutter $current OK"
fi

# Base image of the server image (ADR-0063): the pinned digest must be the
# tag's current one, and there must be no newer Debian series.
dockerfile="$ROOT/tool/server-dist/Dockerfile"
if [ -f "$dockerfile" ]; then
  ref="$(sed -n 's/^FROM gcr\.io\/\([^ ]*\).*/\1/p' "$dockerfile")"
  repo="${ref%%:*}"            # distroless/static-debian13
  tag="${ref#*:}" tag="${tag%%@*}"
  pinned="${ref##*@}"
  # Current digest of a tag (empty if it does not exist).
  digest() {
    local token
    token="$(curl -fsS "https://gcr.io/v2/token?scope=repository:$1:pull" 2>/dev/null |
      sed -n 's/.*"token": *"\([^"]*\)".*/\1/p')" || return 1
    [ -n "$token" ] || return 1
    curl -fsSI -H "Authorization: Bearer $token" \
      -H 'Accept: application/vnd.oci.image.index.v1+json' \
      -H 'Accept: application/vnd.docker.distribution.manifest.list.v2+json' \
      "https://gcr.io/v2/$1/manifests/$2" 2>/dev/null |
      tr -d '\r' | sed -n 's/^docker-content-digest: *//Ip'
  }
  series="${repo##*-debian}"
  next="${repo%-debian*}-debian$((series + 1))"
  if ! current="$(digest "$repo" "$tag")" || [ -z "$current" ]; then
    echo "deps: tool/server-dist/Dockerfile: could not query gcr.io (offline?), skipped" >&2
  elif [ "$current" != "$pinned" ]; then
    # The image has no usable date (distroless builds are reproducible), so a
    # new digest counts as within the grace period (Renovate raises it).
    problem tool/server-dist/Dockerfile "$repo:$tag $pinned -> $current (raise the digest in $dockerfile)" "" grace
  elif [ -n "$(digest "$next" "$tag" || true)" ]; then
    problem tool/server-dist/Dockerfile "$repo -> $next (a newer Debian series; raise it in $dockerfile)" "" fail
  else
    echo "deps: tool/server-dist/Dockerfile: $repo:$tag OK"
  fi
fi

# Check tools of the test gate (tool/fetch-tool.sh, issue #644).
fetch="$ROOT/tool/fetch-tool.sh"
for entry in SHELLCHECK_VERSION:koalaman/shellcheck CADDY_VERSION:caddyserver/caddy GECKODRIVER_VERSION:mozilla/geckodriver CYCLONEDX_VERSION:CycloneDX/cyclonedx-cli; do
  var="${entry%%:*}" repo="${entry#*:}"
  current="$(sed -n "s/^$var=//p" "$fetch")"
  if ! latest="$(curl -fsS "https://api.github.com/repos/$repo/releases/latest" 2>/dev/null |
    python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"].removeprefix("v"))' 2>/dev/null)" ||
    [ -z "$latest" ]; then
    echo "deps: tool/fetch-tool.sh: could not query GitHub for $repo (offline or rate limit?), skipped" >&2
  elif [ "$current" != "$latest" ]; then
    problem tool/fetch-tool.sh "$repo $current -> $latest (raise $var in $fetch)" \
      "$(since github "$repo" "$current" "$latest")" fail
  else
    echo "deps: tool/fetch-tool.sh: ${repo#*/} $current OK"
  fi
done

python3 "$ROOT/tool/deps_age.py" report "$problems" || status=1
exit $status
