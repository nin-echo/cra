#!/bin/bash
# mine-build-reason.sh <event> <latest> <release>: why .github/workflows/mine.yml builds <release>, or nothing when it
# doesn't. <latest> is the fork's newest release (empty when it has none); both are named
# mine-<upstream's release>-<Chrome version>-<upstream commit>-<daily-driver commit>.
#
# A fork follows upstream at the pace of Chrome's security releases: it builds when its own branch moved, when it is
# started by hand, and when upstream's main pins another Chrome version. A new release of upstream's, a rebuilt
# engine of the same Chrome (the -<n> suffix) and a main that only moved are not reasons.
set -euo pipefail
event="$1" latest="$2" release="$3"
commit() { echo "${1##*-}"; }
chrome() { local rest="${1%-*-*}"; echo "${rest##*-}"; }
if [ "$latest" = "$release" ]; then :
elif [ "$event" = workflow_dispatch ]; then echo "started by hand"
elif [ "$(commit "$latest")" != "$(commit "$release")" ]; then echo "daily-driver moved"
elif [ "$(chrome "$latest")" != "$(chrome "$release")" ]; then echo "upstream's main pins another Chrome ($(chrome "$release"))"
fi
