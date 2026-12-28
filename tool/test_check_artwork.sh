#!/usr/bin/env bash
# Self-tests for check_artwork.sh: valid, oversized, over budget, missing
# provenance and wrong checksum cases.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
check="$here/check_artwork.sh"
pass=0
failed=0

make_repo() {
  local dir
  dir=$(mktemp -d)
  mkdir -p "$dir/app/assets/artwork/test" "$dir/artwork/provenance"
  head -c "$1" /dev/urandom > "$dir/app/assets/artwork/test/pic-a.webp"
  sha=$(sha256sum "$dir/app/assets/artwork/test/pic-a.webp" | cut -d' ' -f1)
  echo "webp_sha256 \`$sha\`" > "$dir/artwork/provenance/pic-a.md"
  echo "$dir"
}

expect() {
  local name="$1" want="$2"
  shift 2
  if "$@" > /dev/null 2>&1; then got=0; else got=1; fi
  if [[ "$got" == "$want" ]]; then
    pass=$((pass + 1))
  else
    failed=$((failed + 1))
    echo "FAILED: $name (exit $got, wanted $want)"
  fi
}

d=$(make_repo 1000)
expect "valid picture passes" 0 "$check" "$d"
rm -rf "$d"

d=$(make_repo 2000)
expect "oversized picture fails" 1 env ARTWORK_MAX_FILE_BYTES=1500 "$check" "$d"
rm -rf "$d"

d=$(make_repo 1000)
head -c 900 /dev/urandom > "$d/app/assets/artwork/test/notes.bin"
expect "over budget fails" 1 env ARTWORK_MAX_TOTAL_BYTES=1500 "$check" "$d"
rm -rf "$d"

d=$(make_repo 1000)
rm "$d/artwork/provenance/pic-a.md"
expect "missing provenance fails" 1 "$check" "$d"
rm -rf "$d"

d=$(make_repo 1000)
echo "webp_sha256 \`0000\`" > "$d/artwork/provenance/pic-a.md"
expect "wrong checksum fails" 1 "$check" "$d"
rm -rf "$d"

d=$(mktemp -d)
expect "no artwork passes" 0 "$check" "$d"
rm -rf "$d"

echo "artwork check tests: $pass passed, $failed failed"
(( failed == 0 ))
