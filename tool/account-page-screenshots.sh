#!/usr/bin/env bash
# Renders the server's page that sets a new password (ADR-0016) into
# docs/screenshots with a headless Chromium: the page runs in a browser, so
# it is not part of the Flutter screenshot tests (make screenshots).
# CHROMIUM=<path> picks the browser; chromium or google-chrome by default.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHROMIUM="${CHROMIUM:-$(command -v chromium || command -v google-chrome || true)}"
if [ -z "$CHROMIUM" ]; then
  echo "account-page-screenshots: no chromium or google-chrome found (set CHROMIUM)" >&2
  exit 1
fi
cd "$ROOT/server"
dart pub get >/dev/null
dart run bin/account_page_screenshots.dart "$ROOT/docs/screenshots" "$CHROMIUM"
