#!/bin/bash
# A fork's daily-driver build: upstream's fixes, the engine they pin, a build, one stable local signature, /Applications.
# The signature is a self-signed identity in the login keychain ("Cra Local Signing", or CRA_LOCAL_IDENTITY). The
# Keychain item and macOS's privacy grants follow it; an ad-hoc signature changes with every build, and they ask again.
# Only the app itself is signed with it: the Keychain and the grants look at the app, not at its helpers.
#   scripts/update-mine.sh
set -euo pipefail
cd "$(dirname "$0")/.."
pgrep -xq Cra && { echo "Quit Cra first: this replaces /Applications/Cra.app." >&2; exit 1; }
git fetch upstream main
git merge --no-edit upstream/main
scripts/fetch-engine.sh
scripts/build.sh
codesign --force --sign "${CRA_LOCAL_IDENTITY:-Cra Local Signing}" build/Cra.app
scripts/install-app.sh build/Cra.app /Applications
