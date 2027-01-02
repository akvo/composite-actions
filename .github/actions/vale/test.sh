#!/usr/bin/env bash
# Runs vale.sh against a throwaway git repo. Needs Docker and network (Vale's
# image and its comment grammars).

set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

repo="$work/repo"
git init -q -b main "$repo"
cd "$repo"
commit() { git add -A && git -c user.name=t -c user.email=t@t commit -q -m "$1"; }
printf 'def f():\n    """Return the zorbleflux."""\n    return 1\n' > old.py
printf 'First line of notes.\nSecond line of notes.\n' > old.md
commit base
git update-ref refs/remotes/origin/main HEAD

failures=0
check() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got '$2', want '$3'"; failures=$((failures + 1)); fi
}

# branch NAME: fresh branch off main
branch() { git checkout -q -B "$1" origin/main; }

# run BODY: vale.sh with BODY as the PR description
run() {
  set +e
  env BASE=main PR_BODY="$1" GITHUB_ACTION_PATH="$here" "$here/vale.sh" > "$work/out" 2>&1
  status=$?
  set -e
}

clean="Adds the health check."

branch body
run "Let's delve into this robust solution."
check "AI words in the PR body fail" "$status" 1
check "both words are named" "$(grep -c "AIWords" "$work/out")" 2

branch forms
run "We streamlined it, and it plays a key role."
check "other word forms and phrases fail" "$(grep -c '^::error .*AIWords' "$work/out")" 2

branch wordy
run "Run it in order to test the checks."
check "a wordy phrase only warns" "$status" 0
check "the swap is suggested" "$(grep -c '^::warning title=PR description::Akvo.Wordy' "$work/out")" 1

branch clean
run "$clean"
check "a plain PR body passes" "$status" 0

branch term
printf '\n\ndef g():\n    """Count the snarfblat."""\n    return 2\n' >> old.py
commit term; run "$clean"
check "a made-up term in a new docstring fails" "$status" 1
check "the error names the file and line" "$(grep -c '^::error file=old.py,line=7,' "$work/out")" 1
check "the rule is Vale.Spelling" "$(grep -c 'Vale.Spelling' "$work/out")" 1
check "the old line's term isn't reported" "$(grep -c 'zorbleflux' "$work/out")" 0

mkdir -p .vale/styles/config/vocabularies/Repo
echo snarfblat > .vale/styles/config/vocabularies/Repo/accept.txt
commit vocab; run "$clean"
check "the term passes once in the repo's accept.txt" "$status" 0

branch comment
printf '// Count the wibblequux.\nexport const n = 1;\n' > a.ts
commit comment; run "$clean"
check "a made-up term in a TS comment fails" "$status" 1

branch dash
printf 'One — two — three.\n' > notes.md
commit dash; run "$clean"
check "two em dashes in a paragraph only warn" "$status" 0
check "the warning is shown" "$(grep -c '^::warning file=notes.md,line=1,' "$work/out")" 1

branch olddash
sed -i 's/^Second line of notes.$/Second — line — of notes./' old.md
commit olddash; run "$clean"
check "em dashes added to an old paragraph warn" "$(grep -c '^::warning file=old.md,' "$work/out")" 1

branch rename
git mv old.py moved.py
printf '\n\ndef g():\n    """Count the snarfblat."""\n    return 2\n' >> moved.py
commit rename; run "$clean"
check "a renamed and edited file is checked" "$status" 1
check "a renamed file's old lines aren't reported" "$(grep -c 'zorbleflux' "$work/out")" 0

if [ "$failures" -gt 0 ]; then echo "$failures failed"; cat "$work/out"; exit 1; fi
echo "all passed"
