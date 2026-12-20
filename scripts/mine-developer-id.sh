#!/bin/bash
# Once per fork, run by its owner: their Developer ID and a notary key onto the fork, so .github/workflows/mine.yml
# signs every build with it and has Apple notarize it. Gatekeeper then opens the build on any Mac, and the Keychain
# asks once for "Cra Safe Storage", not after every update.
#   scripts/mine-developer-id.sh <DeveloperID.p12> --apple-id <you@example.com> [owner/repo]
#   scripts/mine-developer-id.sh <DeveloperID.p12> <AuthKey_XXXX.p8> <key id> <issuer id> [owner/repo]
# - <DeveloperID.p12>: the "Developer ID Application" identity, exported from Keychain Access (the certificate with
#   its private key under it ▸ Export…), under a password of your choosing. This script asks for that password.
# - The way to Apple's notary service, one of:
#   --apple-id: your Apple ID and an app-specific password made for this (account.apple.com ▸ Sign-In and Security ▸
#   App-Specific Passwords), which this script asks for. It needs nothing from App Store Connect.
#   <AuthKey_XXXX.p8>, its key id and the issuer id: an App Store Connect API key with the Developer role
#   (appstoreconnect.apple.com ▸ Users and Access ▸ Integrations ▸ App Store Connect API). Apple offers the file once.
#   It doesn't stop working when the Apple ID's password changes.
# Both are tried here first (the identity imported into a keychain made for it and thrown away, the key or the
# password shown to Apple's notary service), so a wrong one stops here and not in a build.
# The secrets it sets: MACOS_CERTIFICATE_P12, MACOS_CERTIFICATE_PASSWORD, MACOS_SIGN_IDENTITY, and APPLE_ID,
# APPLE_TEAM_ID, APPLE_APP_PASSWORD or APPLE_API_KEY_P8, APPLE_API_KEY_ID, APPLE_API_ISSUER. Nothing is printed but
# their names, and nothing is left on disk.
set -euo pipefail
usage() { sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
[ $# -ge 3 ] || usage
cd "$(dirname "$0")/.."
P12="$1"
[ -f "$P12" ] || { echo "No such file: $P12" >&2; exit 1; }
APPLE_ID=""; P8=""
if [ "$2" = --apple-id ]; then
  APPLE_ID="$3"; shift 3
else
  [ $# -ge 4 ] || usage
  P8="$2"; KEY_ID="$3"; ISSUER="$4"; shift 4
  [ -f "$P8" ] || { echo "No such file: $P8" >&2; exit 1; }
  grep -q "BEGIN PRIVATE KEY" "$P8" || { echo "$P8 is not an App Store Connect API key (.p8)" >&2; exit 1; }
fi
# Not gh's own default: in a fork's clone that can be upstream.
REPO="${1:-$(git remote get-url origin | sed -E 's#^(git@github\.com:|https://github\.com/)##; s#\.git$##')}"

read -r -s -p "Password of $(basename "$P12"): " PASSWORD
echo
TMP="$(mktemp -d)"
KEYCHAIN="$TMP/check.keychain-db"
trap 'security delete-keychain "$KEYCHAIN" >/dev/null 2>&1 || true; rm -rf "$TMP"' EXIT
security create-keychain -p check "$KEYCHAIN"
security import "$P12" -P "$PASSWORD" -t cert -f pkcs12 -k "$KEYCHAIN" >/dev/null ||
  { echo "That password doesn't open $(basename "$P12")." >&2; exit 1; }
IDENTITY="$(security find-identity -v -p codesigning "$KEYCHAIN" | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -1)"
[ -n "$IDENTITY" ] ||
  { echo "$(basename "$P12") holds no Developer ID Application identity (the certificate with its private key)." >&2; exit 1; }
echo "Identity: $IDENTITY"

if [ -n "$APPLE_ID" ]; then
  # The team is the one in the identity's name: "Developer ID Application: Name (TEAMID)".
  TEAM="$(sed -n 's/.*(\([A-Z0-9]\{10\}\))$/\1/p' <<<"$IDENTITY")"
  [ -n "$TEAM" ] || { echo "No team id in the identity's name: $IDENTITY" >&2; exit 1; }
  read -r -s -p "App-specific password for $APPLE_ID: " APP_PASSWORD
  echo
  xcrun notarytool history --apple-id "$APPLE_ID" --team-id "$TEAM" --password "$APP_PASSWORD" >/dev/null ||
    { echo "Apple's notary service didn't take that Apple ID and app-specific password for team $TEAM." >&2; exit 1; }
  echo "Apple ID: accepted by Apple's notary service for team $TEAM"
else
  xcrun notarytool history --key "$P8" --key-id "$KEY_ID" --issuer "$ISSUER" >/dev/null ||
    { echo "Apple's notary service didn't take that key, key id and issuer id." >&2; exit 1; }
  echo "Notary key: accepted by Apple"
fi

base64 -i "$P12" | gh secret set MACOS_CERTIFICATE_P12 --repo "$REPO"
printf '%s' "$PASSWORD" | gh secret set MACOS_CERTIFICATE_PASSWORD --repo "$REPO"
printf '%s' "$IDENTITY" | gh secret set MACOS_SIGN_IDENTITY --repo "$REPO"
if [ -n "$APPLE_ID" ]; then
  printf '%s' "$APPLE_ID" | gh secret set APPLE_ID --repo "$REPO"
  printf '%s' "$TEAM" | gh secret set APPLE_TEAM_ID --repo "$REPO"
  printf '%s' "$APP_PASSWORD" | gh secret set APPLE_APP_PASSWORD --repo "$REPO"
else
  gh secret set APPLE_API_KEY_P8 --repo "$REPO" < "$P8"
  printf '%s' "$KEY_ID" | gh secret set APPLE_API_KEY_ID --repo "$REPO"
  printf '%s' "$ISSUER" | gh secret set APPLE_API_ISSUER --repo "$REPO"
fi
echo "On $REPO: $(gh secret list --repo "$REPO" --json name -q 'map(.name) | join(", ")')"
echo "The next build is signed with it: gh workflow run mine.yml --repo $REPO"
