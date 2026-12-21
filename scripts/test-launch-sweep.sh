#!/bin/bash
# The band of light over a window a launch brings up (LaunchSweepOverlay) off screen: its own window over the browser
# window, the band from below the window to above it, and nothing left after. No Chromium or visible window.
set -euo pipefail
cd "$(dirname "$0")/.."
TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cra-launch-sweep.XXXXXX")"
trap 'rm -rf "$TEST_DIR"' EXIT
source scripts/harness-cracore.sh
xcrun swiftc -swift-version 5 -parse-as-library ${CRA_TEST_SWIFTC_FLAGS:-} \
  "${CRACORE[@]}" Sources/Cra/UI/Windows/LaunchSweepOverlay.swift Tests/LaunchSweepOverlayTests.swift -o "$TEST_DIR/launch-sweep-tests"
"$TEST_DIR/launch-sweep-tests"
[ -z "${CRA_TEST_KEEP:-}" ] || cp "$TEST_DIR/launch-sweep-tests" "$CRA_TEST_KEEP/"
