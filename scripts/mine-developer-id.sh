#!/bin/bash
# Once per fork, run by its owner: their Developer ID, a way to Apple's notary service and, for iCloud sync, a
# provisioning profile onto the fork, so .github/workflows/mine.yml signs every build with it and has Apple notarize
# it. Gatekeeper then opens the build on any Mac, and the Keychain asks once for "Cra Safe Storage", not after every
# update. docs/release.md, "A fork's own Developer ID", has the steps at Apple that come before this.
#   scripts/mine-developer-id.sh <DeveloperID.p12> --apple-id <you@example.com> [--profile <file>] [owner/repo]
#   scripts/mine-developer-id.sh <DeveloperID.p12> --api-key <AuthKey_XXXX.p8> <key id> <issuer id> [--profile <file>] [owner/repo]
#   scripts/mine-developer-id.sh --profile <Cra.provisionprofile> [owner/repo]       the profile alone, later
# - <DeveloperID.p12>: the "Developer ID Application" identity, exported from Keychain Access (the certificate with
#   its private key under it ▸ Export…), under a password of your choosing. This script asks for that password.
# - The way to Apple's notary service, one of:
#   --apple-id: your Apple ID and an app-specific password made for this (account.apple.com ▸ Sign-In and Security ▸
#   App-Specific Passwords), which this script asks for. It needs nothing from App Store Connect.
#   --api-key: an App Store Connect API key with the Developer role (appstoreconnect.apple.com ▸ Users and Access ▸
#   Integrations ▸ App Store Connect API), its key id and the issuer id. Apple offers the file once. It doesn't stop
#   working when the Apple ID's password changes.
# - --profile: a Developer ID provisioning profile for an App ID of your own with iCloud on. The build then takes that
#   App ID's bundle identifier (the variable CRA_BUNDLE_ID) and claims the iCloud container the profile grants, so
#   Settings ▸ Sync with iCloud works between your Macs.
# Each is tried here first (the identity imported into a keychain made for it and thrown away, the key or the
# password shown to Apple's notary service, the profile read), so a wrong one stops here and not in a build.
# The secrets it sets: MACOS_CERTIFICATE_P12, MACOS_CERTIFICATE_PASSWORD, MACOS_SIGN_IDENTITY; APPLE_ID, APPLE_TEAM_ID,
# APPLE_APP_PASSWORD or APPLE_API_KEY_P8, APPLE_API_KEY_ID, APPLE_API_ISSUER; MACOS_PROVISIONING_PROFILE. Nothing is
# printed but their names, and nothing is left on disk.
set -euo pipefail
usage() { sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
cd "$(dirname "$0")/.."
P12=""; APPLE_ID=""; P8=""; KEY_ID=""; ISSUER=""; PROFILE=""; REPO=""
while [ $# -gt 0 ]; do
  case "$1" in
    --apple-id) [ $# -ge 2 ] || usage; APPLE_ID="$2"; shift 2 ;;
    --api-key) [ $# -ge 4 ] || usage; P8="$2"; KEY_ID="$3"; ISSUER="$4"; shift 4 ;;
    --profile) [ $# -ge 2 ] || usage; PROFILE="$2"; shift 2 ;;
    -*) usage ;;
    *.p12) P12="$1"; shift ;;
    */*) REPO="$1"; shift ;;
    *) usage ;;
  esac
done
[ -n "$P12" ] || [ -n "$PROFILE" ] || usage
# An identity comes with a way to the notary service: a Developer ID build that isn't notarized opens nowhere.
if [ -n "$P12" ] && [ -z "$APPLE_ID" ] && [ -z "$P8" ]; then usage; fi
if [ -z "$P12" ] && { [ -n "$APPLE_ID" ] || [ -n "$P8" ]; }; then usage; fi
for file in "$P12" "$P8" "$PROFILE"; do
  [ -z "$file" ] || [ -f "$file" ] || { echo "No such file: $file" >&2; exit 1; }
done
[ -z "$P8" ] || grep -q "BEGIN PRIVATE KEY" "$P8" || { echo "$P8 is not an App Store Connect API key (.p8)" >&2; exit 1; }
# Not gh's own default: in a fork's clone that can be upstream.
[ -n "$REPO" ] || REPO="$(git remote get-url origin | sed -E 's#^(git@github\.com:|https://github\.com/)##; s#\.git$##')"

TMP="$(mktemp -d)"
KEYCHAIN="$TMP/check.keychain-db"
trap 'security delete-keychain "$KEYCHAIN" >/dev/null 2>&1 || true; rm -rf "$TMP"' EXIT
PB=/usr/libexec/PlistBuddy
TEAM=""

if [ -n "$P12" ]; then
  read -r -s -p "Password of $(basename "$P12"): " PASSWORD
  echo
  security create-keychain -p check "$KEYCHAIN"
  security import "$P12" -P "$PASSWORD" -t cert -f pkcs12 -k "$KEYCHAIN" >/dev/null ||
    { echo "That password doesn't open $(basename "$P12")." >&2; exit 1; }
  # Not only the valid ones: the temporary keychain is outside the search list, where trust is worked out.
  FOUND="$(security find-identity -p codesigning "$KEYCHAIN")"
  IDENTITY="$(sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' <<<"$FOUND" | head -1)"
  if [ -z "$IDENTITY" ]; then
    echo "$(basename "$P12") holds no Developer ID Application identity (the certificate with its private key)." >&2
    OTHER="$(sed -n 's/.*"\([^"]*\)".*/\1/p' <<<"$FOUND" | sed -E 's/ \([A-Z0-9]{10}\)$//' | sort -u | paste -sd, - | sed 's/,/, /g')"
    [ -z "$OTHER" ] || echo "It holds: $OTHER. An Apple Development identity signs for your own Macs only; make a Developer ID Application certificate (Xcode ▸ Settings ▸ Accounts ▸ Manage Certificates ▸ +) and export that." >&2
    exit 1
  fi
  echo "Identity: $IDENTITY"
  # The team is the one in the identity's name: "Developer ID Application: Name (TEAMID)".
  TEAM="$(sed -n 's/.*(\([A-Z0-9]\{10\}\))$/\1/p' <<<"$IDENTITY")"
  [ -n "$TEAM" ] || { echo "No team id in the identity's name: $IDENTITY" >&2; exit 1; }

  if [ -n "$APPLE_ID" ]; then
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
fi

BUNDLE_ID=""
if [ -n "$PROFILE" ]; then
  security cms -D -i "$PROFILE" -o "$TMP/profile.plist" 2>/dev/null ||
    { echo "$(basename "$PROFILE") is not a provisioning profile." >&2; exit 1; }
  APP_ID="$($PB -c "Print :Entitlements:com.apple.application-identifier" "$TMP/profile.plist")"
  BUNDLE_ID="${APP_ID#*.}"
  case "$BUNDLE_ID" in
    *'*'*) echo "The profile is for a wildcard App ID ($APP_ID); iCloud needs an App ID with a bundle identifier of its own." >&2; exit 1 ;;
    dk.kildahl.cra*) echo "The profile is for $BUNDLE_ID, which is upstream's; register an App ID in your own name." >&2; exit 1 ;;
  esac
  [ -z "$TEAM" ] || [ "${APP_ID%%.*}" = "$TEAM" ] ||
    { echo "The profile is team ${APP_ID%%.*}'s, the identity team $TEAM's." >&2; exit 1; }
  # A Developer ID profile runs on every Mac; a Development one only on the Macs registered for it.
  [ "$($PB -c "Print :ProvisionsAllDevices" "$TMP/profile.plist" 2>/dev/null)" = true ] ||
    { echo "$(basename "$PROFILE") is not a Developer ID profile (Profiles ▸ + ▸ Distribution ▸ Developer ID)." >&2; exit 1; }
  CONTAINER="$($PB -c "Print :Entitlements:com.apple.developer.ubiquity-container-identifiers:0" "$TMP/profile.plist" 2>/dev/null)" ||
    { echo "The profile grants no iCloud container: tick iCloud on the App ID, give it a container, then make the profile again." >&2; exit 1; }
  echo "Profile: $BUNDLE_ID, iCloud container $CONTAINER, until $($PB -c "Print :ExpirationDate" "$TMP/profile.plist")"
fi

if [ -n "$P12" ]; then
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
fi
if [ -n "$PROFILE" ]; then
  base64 -i "$PROFILE" | gh secret set MACOS_PROVISIONING_PROFILE --repo "$REPO"
  gh variable set CRA_BUNDLE_ID --repo "$REPO" --body "$BUNDLE_ID"
fi
echo "On $REPO: $(gh secret list --repo "$REPO" --json name -q 'map(.name) | join(", ")')"
echo "The next build is signed with it: gh workflow run mine.yml --repo $REPO"
