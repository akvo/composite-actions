#!/usr/bin/env bash
# Counts escape hatches (lint/type/coverage suppressions) in the part paths
# (PATHS, one per line) where the branch left origin/BASE and at HEAD; fails
# when any pattern's count grew. Writes the table to the job summary.
# Env: BASE PATHS GITHUB_STEP_SUMMARY

set -euo pipefail

patterns=(
  "# type: ignore" "# pyrefly: ignore" "# noqa" "# pragma: no cover"
  "eslint-disable" "@ts-expect-error" "@ts-ignore"
  "istanbul ignore" "c8 ignore" "v8 ignore"
)
mapfile -t part_paths <<< "$PATHS"
branch_point=$(git merge-base "origin/$BASE" HEAD)

# count REV PATTERN: occurrences in the part paths at REV
count() {
  { git grep -c -F -e "$2" "$1" -- "${part_paths[@]}" || true; } | awk -F: '{ n += $NF } END { print n + 0 }'
}

table="| Pattern | Base | Head | Change |"$'\n'"|---|---|---|---|"
grew=0
for p in "${patterns[@]}"; do
  b=$(count "$branch_point" "$p")
  h=$(count HEAD "$p")
  [ "$b" -eq 0 ] && [ "$h" -eq 0 ] && continue
  d=$((h - b))
  [ "$d" -gt 0 ] && { grew=1; d="+$d"; }
  table+=$'\n'"| \`$p\` | $b | $h | $d |"
done

echo "$table"
{ echo "### Escape hatches"; echo; echo "$table"; } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
if [ "$grew" -eq 1 ]; then
  echo "::error::More escape hatches than on the base branch; fix the finding instead, or remove one elsewhere"
fi
exit "$grew"
