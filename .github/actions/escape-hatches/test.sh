#!/usr/bin/env bash
# Runs escape-hatches.sh against a throwaway git repo.

set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

repo="$work/repo"
git init -q -b main "$repo"
cd "$repo"
commit() { git add -A && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m "$1"; }
mkdir -p backend frontend docs
printf 'x = 1  # type: ignore\ny = 2  # noqa\n' > backend/a.py
printf '// eslint-disable-next-line\nconst a = 1;\n' > frontend/a.ts
printf '# type: ignore in docs does not count\n' > docs/notes.md
commit base
git update-ref refs/remotes/origin/main HEAD

failures=0
check() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got '$2', want '$3'"; failures=$((failures + 1)); fi
}

# run: escape-hatches.sh on the current branch, leaving status and output behind
run() {
  set +e
  env BASE=main PATHS=$'backend\nfrontend' GITHUB_STEP_SUMMARY="$work/summary" \
    "$here/escape-hatches.sh" > "$work/out" 2>&1
  status=$?
  set -e
}

git checkout -q -b same origin/main
printf 'z = 3\n' >> backend/a.py
commit same
run
check "no new hatch passes" "$status" 0

git checkout -q -B grow origin/main
printf 'z = 3  # type: ignore\n' >> backend/a.py
commit grow
run
check "new type: ignore fails" "$status" 1
check "table shows +1" "$(grep -cF "| \`# type: ignore\` | 1 | 2 | +1 |" "$work/summary")" 1

git checkout -q -B moved origin/main
sed -i 's/  # noqa//' backend/a.py
printf 'w = 4  # noqa\n' > backend/b.py
commit moved
run
check "hatch moved to another file passes" "$status" 0

git checkout -q -B swap origin/main
sed -i 's/  # noqa//' backend/a.py
printf '// @ts-ignore\n' >> frontend/a.ts
commit swap
run
check "one pattern up, another down, fails" "$status" 1

git checkout -q -B outside origin/main
printf '# type: ignore\n' >> docs/notes.md
commit outside
run
check "hatch outside the part paths passes" "$status" 0

git checkout -q -B fewer origin/main
sed -i 's/  # type: ignore//' backend/a.py
commit fewer
run
check "fewer hatches passes" "$status" 0
check "table shows -1" "$(grep -cF "| \`# type: ignore\` | 1 | 0 | -1 |" "$work/summary")" 1

git checkout -q -B newbase origin/main
printf 'v = 5  # noqa\n' > backend/c.py
commit "moved on"
git update-ref refs/remotes/origin/main HEAD
git checkout -q same
run
check "hatches added on base since the branch point don't count" "$status" 0

if [ "$failures" -gt 0 ]; then echo "$failures failed"; cat "$work/out"; exit 1; fi
echo "all passed"
