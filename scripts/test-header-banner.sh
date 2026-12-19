#!/bin/bash
# A pane card's header override banner (HeaderOverrideBannerView) off screen: no controls until a header override is first
# shown, then its text and three buttons, built once. No Chromium or visible window.
set -euo pipefail
cd "$(dirname "$0")/.."
TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cra-header-banner.XXXXXX")"
trap 'rm -rf "$TEST_DIR"' EXIT
source scripts/harness-cracore.sh
xcrun swiftc -swift-version 5 -parse-as-library ${CRA_TEST_SWIFTC_FLAGS:-} \
  "${CRACORE[@]}" Sources/Cra/UI/Windows/HeaderOverrideBanner.swift Sources/Cra/UI/ReduceTransparency.swift \
  Tests/HeaderOverrideBannerTests.swift -o "$TEST_DIR/header-banner-tests"
"$TEST_DIR/header-banner-tests"
[ -z "${CRA_TEST_KEEP:-}" ] || cp "$TEST_DIR/header-banner-tests" "$CRA_TEST_KEEP/"
