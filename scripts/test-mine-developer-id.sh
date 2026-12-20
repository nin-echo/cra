#!/bin/bash
# scripts/mine-developer-id.sh with stand-ins for `gh` and `security`: what it refuses before it sets anything (no
# way to the notary service, a missing file, a profile that isn't a Developer ID profile of the owner's own App ID with
# an iCloud container), and what a good profile sets: the secret and the bundle identifier the build then takes.
set -euo pipefail
cd "$(dirname "$0")/.."
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
mkdir "$T/bin"
# gh: logs what it is asked to set, and answers the list at the end.
cat > "$T/bin/gh" <<'STUB'
#!/bin/bash
echo "gh $*" >> "$LOG"
cat > /dev/null < /dev/stdin 2>/dev/null || true
STUB
# security cms -D -i <file> -o <out>: a "profile" here is its plist as it is.
cat > "$T/bin/security" <<'STUB'
#!/bin/bash
if [ "$1" = cms ]; then grep -q "<plist" "$4" || exit 1; cp "$4" "$6"; exit 0; fi
exit 0
STUB
chmod +x "$T/bin/gh" "$T/bin/security"
export LOG="$T/calls"
: > "$LOG"
checks=0
run() { PATH="$T/bin:$PATH" scripts/mine-developer-id.sh "$@" < /dev/null 2>&1; }
refuses() {  # refuses <what> <text it says> <args…>
  local what="$1" text="$2" out; shift 2
  if out="$(run "$@")"; then echo "FAIL: $what: it went through" >&2; exit 1; fi
  grep -q "$text" <<<"$out" || { echo "FAIL: $what: said \"$out\", not \"$text\"" >&2; exit 1; }
  [ ! -s "$LOG" ] || { echo "FAIL: $what: set something first: $(cat "$LOG")" >&2; exit 1; }
  checks=$((checks + 1))
}
profile() {  # profile <file> <app id> <all devices: true|false|-> <container|->
  { echo '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'
    echo "<key>ExpirationDate</key><date>2044-01-01T00:00:00Z</date>"
    [ "$3" = - ] || echo "<key>ProvisionsAllDevices</key><$3/>"
    echo "<key>Entitlements</key><dict><key>com.apple.application-identifier</key><string>$2</string>"
    [ "$4" = - ] || echo "<key>com.apple.developer.ubiquity-container-identifiers</key><array><string>$4</string></array>"
    echo "</dict></dict></plist>"; } > "$1"
}
touch "$T/id.p12"
echo "not a profile" > "$T/text.provisionprofile"
profile "$T/wildcard.provisionprofile" 'AB12CD34EF.*' true iCloud.co.example.cra
profile "$T/upstream.provisionprofile" AB12CD34EF.dk.kildahl.cra true iCloud.dk.kildahl.cra
profile "$T/development.provisionprofile" AB12CD34EF.co.example.cra - iCloud.co.example.cra
profile "$T/no-icloud.provisionprofile" AB12CD34EF.co.example.cra true -
profile "$T/good.provisionprofile" AB12CD34EF.co.example.cra true iCloud.co.example.cra

refuses "no arguments" "Once per fork"
refuses "an identity with no way to the notary service" "Once per fork" "$T/id.p12"
refuses "a notary route with no identity" "Once per fork" --apple-id ada@example.com
refuses "a missing identity file" "No such file" "$T/none.p12" --apple-id ada@example.com
refuses "a file that is no profile" "is not a provisioning profile" --profile "$T/text.provisionprofile" me/cra
refuses "a wildcard App ID" "wildcard App ID" --profile "$T/wildcard.provisionprofile" me/cra
refuses "upstream's App ID" "which is upstream's" --profile "$T/upstream.provisionprofile" me/cra
refuses "a Development profile" "is not a Developer ID profile" --profile "$T/development.provisionprofile" me/cra
refuses "a profile with no iCloud container" "grants no iCloud container" --profile "$T/no-icloud.provisionprofile" me/cra

out="$(run --profile "$T/good.provisionprofile" me/cra)" || { echo "FAIL: a good profile was refused: $out" >&2; exit 1; }
grep -q "Profile: co.example.cra, iCloud container iCloud.co.example.cra" <<<"$out" || { echo "FAIL: a good profile: said \"$out\"" >&2; exit 1; }
grep -q "^gh secret set MACOS_PROVISIONING_PROFILE --repo me/cra$" "$LOG" || { echo "FAIL: the profile's secret wasn't set: $(cat "$LOG")" >&2; exit 1; }
grep -q "^gh variable set CRA_BUNDLE_ID --repo me/cra --body co.example.cra$" "$LOG" || { echo "FAIL: the bundle identifier wasn't set: $(cat "$LOG")" >&2; exit 1; }
grep -q "MACOS_CERTIFICATE_P12\|APPLE_" "$LOG" && { echo "FAIL: the profile alone set the identity's secrets" >&2; exit 1; }
checks=$((checks + 4))
echo "Fork's Developer ID setup: $checks checks passed"
