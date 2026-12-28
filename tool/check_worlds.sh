#!/usr/bin/env bash
# Validate the world definitions (W6-P1): app/lib/worlds/*.dart.
#
# Usage: tool/check_worlds.sh
#
# Runs the validation in app/test/w6p1_world_definitions_test.dart
# ("the shipped world definitions are valid") against this repository:
# unique world and level keys, level keys matching their world and
# position (saved progress refers to them), exactly 10 levels per world,
# every picture present, a WebP of the declared pixel size within the size
# limit, listed with the same SHA-256 in artwork/MANIFEST.sha256, with a
# provenance record containing that hash, its folder bundled by
# app/pubspec.yaml, valid and unique first-play seeds, world orders 1, 2,
# 3, … with coming-soon worlds last, card rarity unset (Q-002).
#
# Prints every problem and exits 1 if there is any. Needs flutter on PATH.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root/app"

if ! command -v flutter >/dev/null 2>&1; then
  echo "FAIL: flutter is not on PATH" >&2
  exit 1
fi

out=$(flutter test test/w6p1_world_definitions_test.dart \
  --plain-name 'the shipped world definitions are valid' 2>&1) && ok=1 || ok=0

if (( ok )); then
  count=$(grep -c "^const .*World = WorldDefinition" lib/worlds/*.dart \
    | awk -F: '{s += $2} END {print s}')
  echo "OK: $count world definition(s) valid"
  exit 0
fi

# Show only the validation report (or, if it did not get that far, the
# compiler's errors).
report=$(printf '%s\n' "$out" | sed -n '/World definitions are invalid/,/ADDING_A_WORLD/p')
if [[ -n "$report" ]]; then
  echo "FAIL: ${report#*World definitions are invalid }"
else
  echo "FAIL: the world definitions do not compile or the check did not run:"
  printf '%s\n' "$out" | grep -E "Error|error" | head -20
fi
exit 1
