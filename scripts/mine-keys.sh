#!/bin/bash
# Once per fork, run by its owner: the keys .github/workflows/mine.yml needs, made on this Mac and put on the fork.
#   scripts/mine-keys.sh [owner/repo]     default: the origin remote's repository
# - A new self-signed "Cra Local Signing" identity: into the login keychain (scripts/update-mine.sh signs with it)
#   and, as a .p12 under a random password, into the secrets MINE_CERTIFICATE_P12 and MINE_CERTIFICATE_PASSWORD.
#   It replaces an identity of that name: the keychain exports every identity it holds or none, never just this one.
# - Sparkle's update key, account "cra-mine" in the login keychain: the private half into the secret
#   SPARKLE_PRIVATE_KEY, the public half into the variable SPARKLE_PUBLIC_KEY. The keychain holds the only copy;
#   without it installed copies can never be updated again.
# No key is printed or left on disk.
set -euo pipefail
cd "$(dirname "$0")/.."
# Not gh's own default: in a fork's clone that can be upstream.
REPO="${1:-$(git remote get-url origin | sed -E 's#^(git@github\.com:|https://github\.com/)##; s#\.git$##')}"
NAME="Cra Local Signing"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
[ -x vendor/sparkle/bin/generate_keys ] || scripts/fetch-sparkle.sh

openssl req -x509 -newkey rsa:2048 -nodes -keyout "$TMP/key.pem" -out "$TMP/cert.pem" -days 3650 -subj "/CN=$NAME" \
  -addext "basicConstraints=critical,CA:false" -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning" 2>/dev/null
PASSWORD="$(openssl rand -hex 16)"
openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -name "$NAME" -passout "pass:$PASSWORD" -out "$TMP/cert.p12"
base64 -i "$TMP/cert.p12" | gh secret set MINE_CERTIFICATE_P12 --repo "$REPO"
printf '%s' "$PASSWORD" | gh secret set MINE_CERTIFICATE_PASSWORD --repo "$REPO"
security delete-identity -c "$NAME" "$KEYCHAIN" >/dev/null 2>&1 || true
security import "$TMP/key.pem" -k "$KEYCHAIN" -t priv -T /usr/bin/codesign >/dev/null
security import "$TMP/cert.pem" -k "$KEYCHAIN" >/dev/null

vendor/sparkle/bin/generate_keys --account cra-mine >/dev/null
vendor/sparkle/bin/generate_keys --account cra-mine -x "$TMP/sparkle.key" >/dev/null
tr -d '\n' < "$TMP/sparkle.key" | gh secret set SPARKLE_PRIVATE_KEY --repo "$REPO"
gh variable set SPARKLE_PUBLIC_KEY --repo "$REPO" --body "$(vendor/sparkle/bin/generate_keys --account cra-mine -p)"
echo "On $REPO: $(gh secret list --repo "$REPO" --json name -q 'map(.name) | join(", ")')"
