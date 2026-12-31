#!/usr/bin/env bash
# Measures performance on a connected Android device (make perf, issue #270,
# docs/development/performance.md): builds the app in profile mode, seeds a
# large library on the device and records timelines of the stage-relevant
# paths. Results: app/build/perf/.
#
# The app is built as its own application (app.setding.itest, "setDING Test"),
# as in make android-test: a release or beta installation on the device and its
# data are never touched. It is removed after the run.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v flutter >/dev/null 2>&1 && [ -x "$HOME/development/flutter/bin/flutter" ]; then
  export PATH="$HOME/development/flutter/bin:$PATH"
fi
ADB="${ADB:-${ANDROID_HOME:-$HOME/Android/Sdk}/platform-tools/adb}"
PACKAGE=app.setding.itest

device=(${DEVICE:+-s "$DEVICE"})
if ! "$ADB" "${device[@]}" get-state >/dev/null 2>&1; then
  echo "perf: no Android device connected (USB debugging on, set DEVICE=<id> for several)" >&2
  exit 1
fi
# The click scenarios listen with the microphone; the app gets the permission
# as soon as it is installed.
if [[ ",${ONLY:-}," == *,click_latency,* ]]; then
  (
    for _ in $(seq 300); do
      "$ADB" "${device[@]}" shell pm grant "$PACKAGE" android.permission.RECORD_AUDIO >/dev/null 2>&1 && exit
      sleep 1
    done
  ) &
  granter=$!
  trap 'kill "$granter" 2>/dev/null || true' EXIT
fi

cd "$ROOT/app"
rm -rf build/perf
# Built first and handed over: `flutter drive` uninstalls the app at the end.
# Without the finished APK it takes the ID from the project, app.setding, and
# removes the user's own installation with its data.
export SETDING_ANDROID_ITEST=1
APK=build/app/outputs/flutter-apk/app-profile.apk
rm -f "$APK"
flutter build apk --profile \
  --target=integration_test/performance_test.dart \
  ${ONLY:+--dart-define=PERF_ONLY="$ONLY"} \
  ${CLICK_VARIANTS:+--dart-define=CLICK_VARIANTS="$CLICK_VARIANTS"} \
  ${CLICK_SECONDS:+--dart-define=CLICK_SECONDS="$CLICK_SECONDS"}
flutter drive --profile --no-dds ${DEVICE:+-d "$DEVICE"} \
  --driver=test_driver/perf_driver.dart \
  --target=integration_test/performance_test.dart \
  --use-application-binary="$APK"
python3 "$ROOT/tool/perf-summary.py" build/perf
