#!/usr/bin/env bash
# Validate bundled puzzle artwork (PRD VI-10, VI-11; W4-R3 decision D4).
#
# Usage: check_artwork.sh [REPO_ROOT]
#   REPO_ROOT defaults to the repository containing this script.
#
# Fails (exit 1) when:
# 1. any bundled picture (app/assets/artwork/**/*.webp) exceeds the
#    per-image limit (default 800,000 bytes), or
# 2. all bundled artwork files together exceed the budget for 50 pictures
#    (default 40,000,000 bytes), or
# 3. a picture has no provenance record artwork/provenance/<asset-id>.md
#    (outside the app bundle), or the record does not contain the
#    picture's SHA-256.
#
# The limits can be overridden for this script's own tests with
# ARTWORK_MAX_FILE_BYTES and ARTWORK_MAX_TOTAL_BYTES.
set -euo pipefail

root="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
max_file="${ARTWORK_MAX_FILE_BYTES:-800000}"
max_total="${ARTWORK_MAX_TOTAL_BYTES:-40000000}"
assets="$root/app/assets/artwork"
records="$root/artwork/provenance"

fail=0
total=0
count=0

if [[ ! -d "$assets" ]]; then
  echo "OK: no bundled artwork ($assets does not exist)"
  exit 0
fi

while IFS= read -r -d '' f; do
  size=$(stat -c %s "$f")
  total=$((total + size))
  case "$f" in
    *.webp) ;;
    *) continue ;;
  esac
  count=$((count + 1))
  id=$(basename "$f" .webp)
  rel="${f#"$root"/}"
  if (( size > max_file )); then
    echo "FAIL: $rel is $size bytes (limit $max_file)"
    fail=1
  fi
  record="$records/$id.md"
  if [[ ! -f "$record" ]]; then
    echo "FAIL: $rel has no provenance record (${record#"$root"/})"
    fail=1
  else
    sha=$(sha256sum "$f" | cut -d' ' -f1)
    if ! grep -q "$sha" "$record"; then
      echo "FAIL: ${record#"$root"/} does not contain the SHA-256 of $rel"
      fail=1
    fi
  fi
done < <(find "$assets" -type f -print0 | sort -z)

if (( total > max_total )); then
  echo "FAIL: bundled artwork totals $total bytes (budget $max_total)"
  fail=1
fi

if (( fail )); then
  exit 1
fi
echo "OK: $count bundled picture(s), $total bytes in total" \
  "(per-image limit $max_file, budget $max_total)"
