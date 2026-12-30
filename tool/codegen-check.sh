#!/usr/bin/env bash
# Fails when app/lib/data/database.g.dart is not what the tables generate
# (make check, app-static; #2047). `make codegen` writes it.
#
# The code is generated in a copy: build_runner rewrites the file in place,
# and the app tests that run at the same time would compile a half-written
# one.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v dart >/dev/null 2>&1 && [ -x "$HOME/development/flutter/bin/dart" ]; then
  export PATH="$HOME/development/flutter/bin:$PATH"
fi
GENERATED=lib/data/database.g.dart

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/app"
cp -R "$ROOT/app/lib" "$ROOT/app/pubspec.yaml" "$ROOT/app/pubspec.lock" \
  "$ROOT/app/build.yaml" "$work/app/"
# The path dependencies of the app.
ln -s "$ROOT/packages" "$work/packages"
ln -s "$ROOT/server" "$work/server"
cd "$work/app"
if ! { flutter pub get --offline || flutter pub get; } >"$work/log" 2>&1 ||
  ! dart run build_runner build >>"$work/log" 2>&1; then
  tail -n 40 "$work/log" >&2
  echo "codegen: generating the database code failed" >&2
  exit 1
fi
if ! diff -u "$ROOT/app/$GENERATED" "$GENERATED" | head -n 40; then
  echo "codegen: app/$GENERATED is stale; run make codegen and commit it" >&2
  exit 1
fi
echo "codegen: OK"
