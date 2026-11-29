#!/usr/bin/env bash
# Generates the translations (ADR-0008) from app/lib/l10n/app_*.arb into the
# committed app/lib/l10n/generated/ (make l10n).
#
# The options live here instead of in app/l10n.yaml on purpose (#1329): while
# app/l10n.yaml exists, every flutter build, flutter test and flutter pub get
# rewrites the generated files in place, and builds running at the same time
# (make release-gate) compiled a file another one was rewriting. Without it
# the Flutter tool never touches them; only this script writes them.
#
# The Flutter tool still remembers the generated files as outputs of its
# former gen_localizations step (stamp and depfile per build configuration in
# app/.dart_tool/flutter_build/ and app/build/). In a checkout built before
# #1329, the next build or pub get would delete them as stale outputs, once
# per configuration, in the middle of another build; the same holds for the
# list of the last build's outputs (outputs.json, #1341). --forget-build-records
# deletes these records and takes the translations out of these lists; every
# mode does it first, and make check runs it before it starts any Flutter
# command.
#
# Usage: tool/l10n.sh           regenerate app/lib/l10n/generated/
#        tool/l10n.sh --check   fail when the committed files are not what the
#                               ARB files generate (make check, app-static)
#        tool/l10n.sh --forget-build-records
#                               only delete the records described above
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# L10N_APP: another app directory (the test, tool/test_l10n.py).
APP="${L10N_APP:-$ROOT/app}"
GENERATED="lib/l10n/generated"

if ! command -v flutter >/dev/null 2>&1 && [ -x "$HOME/development/flutter/bin/flutter" ]; then
  export PATH="$HOME/development/flutter/bin:$PATH"
fi

# gen_l10n OUTPUT_DIR (relative to app/): the former app/l10n.yaml, and
# formatted like the rest of lib/ (dart format in make check).
gen_l10n() {
  flutter gen-l10n \
    --arb-dir lib/l10n \
    --template-arb-file app_de.arb \
    --output-localization-file app_localizations.dart \
    --output-dir "$1" \
    --no-nullable-getter \
    --no-required-resource-attributes \
    --format
}

forget_build_records() {
  local dir
  for dir in .dart_tool/flutter_build build; do
    [ -d "$dir" ] || continue
    find "$dir" -mindepth 2 -maxdepth 2 \
      \( -name gen_localizations.stamp -o -name gen_localizations.d \) -delete
    # outputs.json lists what the configuration's last build wrote; Flutter
    # deletes every file in it that the next build does not write (#1341).
    find "$dir" -mindepth 2 -maxdepth 2 -name outputs.json -exec python3 -I -c '
import json, sys
for path in sys.argv[1:]:
    try:
        with open(path, encoding="utf-8") as f:
            outputs = json.load(f)
    except (OSError, ValueError):
        continue
    if not isinstance(outputs, list):
        continue
    kept = [o for o in outputs
            if not (isinstance(o, str) and "/lib/l10n/generated/" in o.replace("\\", "/"))]
    if len(kept) != len(outputs):
        with open(path, "w", encoding="utf-8") as f:
            json.dump(kept, f)
' {} +
  done
}

cd "$APP"
forget_build_records
case "${1:-}" in
  "")
    gen_l10n "$GENERATED"
    ;;
  --check)
    mkdir -p build
    tmp="$(mktemp -d build/l10n-check.XXXXXX)"
    trap 'rm -rf "$tmp"' EXIT
    # Same directory name: the generated doc comments name it.
    gen_l10n "$tmp/generated" >/dev/null
    if ! diff -r "$GENERATED" "$tmp/generated" >/dev/null; then
      diff -ru "$GENERATED" "$tmp/generated" | head -n 40 >&2 || true
      echo "l10n: $GENERATED is not what the ARB files generate; run make l10n and commit it" >&2
      exit 1
    fi
    echo "l10n: generated files up to date"
    ;;
  --forget-build-records) ;;
  *)
    echo "usage: tool/l10n.sh [--check | --forget-build-records]" >&2
    exit 2
    ;;
esac
