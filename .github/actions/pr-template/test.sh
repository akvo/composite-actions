#!/usr/bin/env bash
# Runs pr-template.sh on sample PR bodies.

set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
failures=0

# expect PASS|FAIL NAME BODY: pr-template.sh exits 0 (PASS) or non-zero (FAIL)
expect() {
  local got=PASS
  PR_BODY="$3" "$here/pr-template.sh" > /dev/null 2>&1 || got=FAIL
  if [ "$got" = "$1" ]; then echo "ok   $2"; else echo "FAIL $2: got $got, want $1"; failures=$((failures + 1)); fi
}

# body WHY CHANGED VERIFIED RISK: a PR body with the four sections
body() {
  printf '## Why\n%s\n\n## What changed\n%s\n\n## How verified\n%s\n\n## Risk / rollback\n%s\n' "$@"
}

expect PASS "all sections filled" "$(body "Users asked" "Added X" "Ran tests" "Revert")"
expect FAIL "empty How verified" "$(body "Users asked" "Added X" "" "Revert")"
expect FAIL "only the template comment" \
  "$(body "Users asked" "Added X" "<!-- How did you check it works? -->" "Revert")"
expect FAIL "multi-line comment only" \
  "$(body "Users asked" "Added X" $'<!--\nline one\nline two\n-->' "Revert")"
expect PASS "comment plus text" \
  "$(body "Users asked" "Added X" "<!-- hint --> Ran make test" "Revert")"
expect FAIL "TODO" "$(body "Users asked" "Added X" "TODO" "Revert")"
expect FAIL "todo, any case" "$(body "Users asked" "Added X" "todo" "Revert")"
expect FAIL "N/A" "$(body "Users asked" "Added X" "Ran tests" "N/A")"
expect FAIL "dash" "$(body "-" "Added X" "Ran tests" "Revert")"
expect PASS "TODO inside real text" "$(body "Users asked" "Added X" "Ran tests; TODO list updated" "Revert")"
expect FAIL "missing Risk section" \
  "$(printf '## Why\nA\n## What changed\nB\n## How verified\nC\n')"
expect FAIL "empty body" ""
expect PASS "CRLF line endings" "$(body "Users asked" "Added X" "Ran tests" "Revert" | sed 's/$/\r/')"
expect PASS "sub-heading inside a section" \
  "$(body "Users asked" $'### API\nAdded X' "Ran tests" "Revert")"
expect FAIL "section holds only a sub-heading" \
  "$(body "Users asked" "Added X" "### Nothing" "Revert")"

if [ "$failures" -gt 0 ]; then echo "$failures failed"; exit 1; fi
echo "all passed"
