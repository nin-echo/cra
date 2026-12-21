#!/bin/bash
# scripts/mine-engine-pin.sh, and the SHA-256 scripts/fetch-engine.sh leaves for it: the first build with an engine
# archive records it, the same archive passes, and an archive that changed under the same address stops the build.
set -euo pipefail
cd "$(dirname "$0")/.."
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }

# fetch-engine.sh with a stand-in for the download: a small archive of the right shape.
mkdir -p "$T/bin" "$T/src/Cra Framework.framework"
echo engine > "$T/src/Cra Framework.framework/Cra Framework"
tar -cJf "$T/engine.tar.xz" -C "$T/src" "Cra Framework.framework"
printf '#!/bin/bash\ncp "%s" "$3"\n' "$T/engine.tar.xz" > "$T/bin/python3"
chmod +x "$T/bin/python3"
URL=https://example.test/engine-1/cra_framework_arm64.tar.xz
PATH="$T/bin:$PATH" ENGINE_DIR="$T/engine" ENGINE_URL="$URL" scripts/fetch-engine.sh > /dev/null
want="$(shasum -a 256 < "$T/engine.tar.xz" | cut -d' ' -f1)"
[ "$(cat "$T/engine/.cra-sha256")" = "$want" ] || fail "fetch-engine.sh left \"$(cat "$T/engine/.cra-sha256" 2>&1)\", not the archive's SHA-256"

PINS="$T/pins.txt"
scripts/mine-engine-pin.sh "$PINS" "$T/engine" > /dev/null || fail "the first build with an archive was refused"
[ "$(cat "$PINS")" = "$want $URL" ] || fail "the first build recorded \"$(cat "$PINS")\""
scripts/mine-engine-pin.sh "$PINS" "$T/engine" > /dev/null || fail "the same archive was refused"
[ "$(wc -l < "$PINS" | tr -d ' ')" = 1 ] || fail "the same archive was recorded twice"

# The same address, another file: refused, and the record stays as it was.
echo "$(printf 'f%.0s' {1..64})" > "$T/engine/.cra-sha256"
if out="$(scripts/mine-engine-pin.sh "$PINS" "$T/engine" 2>&1)"; then fail "a changed archive went through"; fi
grep -q "changed since" <<<"$out" || fail "a changed archive said \"$out\""
[ "$(cat "$PINS")" = "$want $URL" ] || fail "a changed archive rewrote the record"

# Another release is a first build of its own, beside the first.
mkdir "$T/next"
echo https://example.test/engine-2/cra_framework_arm64.tar.xz > "$T/next/.cra-source"
/bin/cp "$T/engine/.cra-sha256" "$T/next/.cra-sha256"
scripts/mine-engine-pin.sh "$PINS" "$T/next" > /dev/null || fail "a new release was refused"
[ "$(wc -l < "$PINS" | tr -d ' ')" = 2 ] || fail "a new release was not added"

# An engine fetched before the SHA-256 was kept has nothing to compare: refused, not waved through.
rm "$T/next/.cra-sha256"
if scripts/mine-engine-pin.sh "$PINS" "$T/next" > /dev/null 2>&1; then fail "an engine without a SHA-256 went through"; fi
echo "mine-engine-pin: 8 checks passed"
