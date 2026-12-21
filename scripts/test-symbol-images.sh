#!/bin/bash
# SF Symbols made once per name, size and weight (SymbolImages): the same image when asked again, another for another
# size, weight or name, none for a name macOS lacks. No window.
set -euo pipefail
cd "$(dirname "$0")/.."
TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cra-symbol-images.XXXXXX")"
trap 'rm -rf "$TEST_DIR"' EXIT
xcrun swiftc -swift-version 5 -parse-as-library ${CRA_TEST_SWIFTC_FLAGS:-} \
  Sources/Cra/UI/SymbolImages.swift Tests/SymbolImagesTests.swift -o "$TEST_DIR/symbol-images-tests"
"$TEST_DIR/symbol-images-tests"
[ -z "${CRA_TEST_KEEP:-}" ] || cp "$TEST_DIR/symbol-images-tests" "$CRA_TEST_KEEP/"
