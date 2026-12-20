#!/bin/bash
# A fork's daily-driver build by hand: the branch rebased onto upstream's latest main, the engine it pins, a build, one stable local
# signature, /Applications. The copies normally update themselves from the builds mine.yml publishes; this one has no
# feed, so a Mac it is installed on waits for the next build installed by hand.
# The signature is a self-signed identity in the login keychain ("Cra Local Signing", or CRA_LOCAL_IDENTITY). The
# Keychain item and macOS's privacy grants follow it; an ad-hoc signature changes with every build, and they ask again.
# Only the app itself is signed with it: the Keychain and the grants look at the app, not at its helpers.
#   scripts/update-mine.sh
set -euo pipefail
cd "$(dirname "$0")/.."
pgrep -xq Cra && { echo "Quit Cra first: this replaces /Applications/Cra.app." >&2; exit 1; }
# Upstream's latest main, as .github/workflows/mine.yml rebases onto it. The branch here then differs from the fork's:
# push it with --force-with-lease.
git fetch upstream main
git rebase upstream/main
scripts/fetch-engine.sh
scripts/build.sh
codesign --force --sign "${CRA_LOCAL_IDENTITY:-Cra Local Signing}" build/Cra.app
scripts/install-app.sh build/Cra.app /Applications
