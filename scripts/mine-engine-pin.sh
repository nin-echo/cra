#!/bin/bash
# mine-engine-pin.sh <pins-file> <engine-dir>...: is each engine the archive this fork first built with?
#
# A fork's build (.github/workflows/mine.yml) signs upstream's engine with its owner's Developer ID, and the owner of
# a GitHub release can replace its files. So the first build with an engine release writes the archive's SHA-256
# (scripts/fetch-engine.sh leaves it in <engine-dir>/.cra-sha256) into <pins-file>, one "<sha256> <url>" a line, and
# every later build with that release must find the same. The workflow keeps the file on the fork's newest release.
# Exits 1, and adds nothing, when an archive differs: docs/release.md, "A fork's engine", says what to do then.
set -euo pipefail
[ $# -ge 2 ] || { echo "usage: $0 <pins-file> <engine-dir>..." >&2; exit 2; }
PINS="$1"; shift
touch "$PINS"
for dir in "$@"; do
  url="$(cat "$dir/.cra-source")"
  sum="$(cat "$dir/.cra-sha256" 2>/dev/null || true)"
  [[ "$sum" =~ ^[0-9a-f]{64}$ ]] || {
    echo "$dir has no SHA-256 of its archive: delete it and run scripts/fetch-engine.sh again." >&2; exit 1; }
  known="$(awk -v url="$url" '$2 == url { print $1 }' "$PINS")"
  if [ -z "$known" ]; then
    echo "$sum $url" >> "$PINS"
    echo "First build with $url: $sum"
  elif [ "$known" = "$sum" ]; then
    echo "The archive first built with: $url"
  else
    { echo "The engine archive changed since this fork first built with it:"
      echo "  $url"
      echo "  first: $known"
      echo "  now:   $sum"; } >&2
    exit 1
  fi
done
