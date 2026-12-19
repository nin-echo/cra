#!/bin/bash
# A fork's daily-driver build by hand: upstream's newest release, the engine it pins, a build, one stable local
# signature, /Applications. The copies normally update themselves from the builds mine.yml publishes; this one has no
# feed, so a Mac it is installed on waits for the next build installed by hand.
# The signature is a self-signed identity in the login keychain ("Cra Local Signing", or CRA_LOCAL_IDENTITY). The
# Keychain item and macOS's privacy grants follow it; an ad-hoc signature changes with every build, and they ask again.
# Only the app itself is signed with it: the Keychain and the grants look at the app, not at its helpers.
#   scripts/update-mine.sh
set -euo pipefail
cd "$(dirname "$0")/.."
pgrep -xq Cra && { echo "Quit Cra first: this replaces /Applications/Cra.app." >&2; exit 1; }
# Upstream's newest release, as .github/workflows/mine.yml merges it: a release passed upstream's gates, main hasn't yet.
tag="$(gh release view -R VictorKildahl/cra --json tagName -q .tagName)"
git fetch upstream "refs/tags/$tag:refs/tags/$tag"
git merge --no-edit "$tag"
scripts/fetch-engine.sh
scripts/build.sh
codesign --force --sign "${CRA_LOCAL_IDENTITY:-Cra Local Signing}" build/Cra.app
scripts/install-app.sh build/Cra.app /Applications
