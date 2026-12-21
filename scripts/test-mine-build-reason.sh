#!/bin/bash
# scripts/mine-build-reason.sh: a fork builds for its own commits, by hand and for a new Chrome version, and for
# nothing else upstream does.
set -euo pipefail
cd "$(dirname "$0")/.."
checks=0
says() {  # says <what> <expected> <event> <latest> <release>
  local got; got="$(scripts/mine-build-reason.sh "$3" "$4" "$5")"
  [ "$got" = "$2" ] || { echo "FAIL: $1: said \"$got\", not \"$2\"" >&2; exit 1; }
  checks=$((checks + 1))
}
L=mine-v1.0.2-159.0.8154.113-8eab6d4-2bc5eb993
says "nothing new"                  ""                   schedule "$L" "$L"
says "upstream's main only moved"   ""                   schedule "$L" mine-v1.0.2-159.0.8154.113-1fea89f-2bc5eb993
says "upstream released"            ""                   schedule "$L" mine-v1.0.3-159.0.8154.113-1fea89f-2bc5eb993
says "a release with a hyphen"      ""                   schedule mine-v1.1.0-beta-159.0.8154.113-8eab6d4-2bc5eb993 mine-v1.1.0-rc-159.0.8154.113-1fea89f-2bc5eb993
says "another Chrome"               "upstream's main pins another Chrome (159.0.8154.120)" schedule "$L" mine-v1.0.2-159.0.8154.120-1fea89f-2bc5eb993
says "the fork's branch moved"      "daily-driver moved" push     "$L" mine-v1.0.2-159.0.8154.113-8eab6d4-04f229224
says "the fork's first build"       "daily-driver moved" schedule ""   "$L"
says "by hand, with nothing new upstream" "started by hand" workflow_dispatch "$L" mine-v1.0.2-159.0.8154.113-1fea89f-2bc5eb993
says "by hand, the release there is" ""                  workflow_dispatch "$L" "$L"
echo "mine-build-reason: $checks checks passed"
