#!/usr/bin/env bash
# Labels a pull request size/S, size/M or size/L by lines changed against its
# base, and fails when over FAIL lines unless APPROVE_LABEL is on the PR.
# Env: BASE PR GH_REPO SMALL MEDIUM FAIL APPROVE_LABEL EXCLUDE GITHUB_OUTPUT

set -euo pipefail

for v in "$SMALL" "$MEDIUM" "$FAIL"; do
  [[ $v =~ ^[0-9]+$ ]] || { echo "::error::small, medium and fail must be whole numbers, got '$v'"; exit 1; }
done

pathspec=(.)
while read -r glob; do
  [ -n "$glob" ] && pathspec+=(":(exclude,glob)$glob")
done <<< "$EXCLUDE"

# numstat prints "-" for binary files; they count 0
lines=$(git diff --numstat "origin/$BASE...HEAD" -- "${pathspec[@]}" |
  awk '$1 != "-" { n += $1 + $2 } END { print n + 0 }')

if [ "$lines" -le "$SMALL" ]; then
  size=S
elif [ "$lines" -le "$MEDIUM" ]; then
  size=M
else
  size=L
fi
echo "lines=$lines" >> "$GITHUB_OUTPUT"
echo "size=$size" >> "$GITHUB_OUTPUT"
echo "$lines lines changed: size/$size"

# Read labels live, not from the event payload, so a re-run sees a label
# added after the run started.
labels=$(gh api --paginate "repos/$GH_REPO/issues/$PR/labels" --jq '.[].name')

for s in S M L; do
  if [ "$s" != "$size" ] && grep -qxF "size/$s" <<< "$labels"; then
    gh api -X DELETE "repos/$GH_REPO/issues/$PR/labels/size%2F$s" > /dev/null
  fi
done
if ! grep -qxF "size/$size" <<< "$labels"; then
  # Fails when the label exists already; a real error surfaces on the next call.
  gh label create "size/$size" --color ededed 2> /dev/null || true
  gh api "repos/$GH_REPO/issues/$PR/labels" -f "labels[]=size/$size" > /dev/null
fi

if [ "$FAIL" -gt 0 ] && [ "$lines" -gt "$FAIL" ] && ! grep -qxF "$APPROVE_LABEL" <<< "$labels"; then
  echo "::error::$lines lines changed, over the limit of $FAIL. Split the PR, or add the '$APPROVE_LABEL' label and re-run."
  exit 1
fi
