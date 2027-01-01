#!/usr/bin/env bash
# Runs diff-coverage.sh against a throwaway git repo, with coverage reports in
# the shapes the parts write: Cobertura from pytest-cov (paths relative to the
# container's /app) and lcov from Vitest (paths relative to the part).
# Needs diff-cover on PATH, or uv to fetch it.

set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if ! command -v diff-cover > /dev/null; then
  mkdir "$work/bin"
  printf '#!/bin/sh\nexec uvx diff-cover@12.1.3 "$@"\n' > "$work/bin/diff-cover"
  chmod +x "$work/bin/diff-cover"
  PATH="$work/bin:$PATH"
fi

repo="$work/repo"
git init -q -b main "$repo"
cd "$repo"
commit() { git add -A && git -c user.name=t -c user.email=t@t commit -q -m "$1"; }
mkdir -p backend/app frontend/src docs
seq 3 | sed 's/^/x = /' > backend/app/main.py
seq 3 | sed 's/^/let x = /' > frontend/src/a.ts
commit base
git update-ref refs/remotes/origin/main HEAD

failures=0
check() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got '$2', want '$3'"; failures=$((failures + 1)); fi
}

# cobertura HITS...: backend report, line N of app/main.py hit HITS[N] times
cobertura() {
  mkdir -p "$work/reports/coverage-backend"
  {
    echo '<?xml version="1.0" ?><coverage><sources><source>/app</source></sources><packages>'
    echo '<package name="app"><classes><class name="main.py" filename="app/main.py"><methods/><lines>'
    local n=0
    for h in "$@"; do n=$((n + 1)); echo "<line number=\"$n\" hits=\"$h\"/>"; done
    echo '</lines></class></classes></package></packages></coverage>'
  } > "$work/reports/coverage-backend/coverage.xml"
}

# lcov HITS...: frontend report, line N of src/a.ts hit HITS[N] times
lcov() {
  mkdir -p "$work/reports/coverage-frontend"
  {
    echo "SF:src/a.ts"
    local n=0
    for h in "$@"; do n=$((n + 1)); echo "DA:$n,$h"; done
    echo "end_of_record"
  } > "$work/reports/coverage-frontend/lcov.info"
}

# branch NAME FILE LINES: fresh branch off main appending LINES lines to FILE
branch() {
  rm -rf "$work/reports"
  git checkout -q -B "$1" origin/main
  seq "$3" | sed 's/^/y = /' >> "$2"
  commit "$1"
}

run() {
  : > "$work/summary"
  set +e
  env BASE=main REPORTS="$work/reports" THRESHOLD=80 GITHUB_STEP_SUMMARY="$work/summary" \
    "$here/diff-coverage.sh" > "$work/out" 2>&1
  status=$?
  set -e
}

branch covered backend/app/main.py 2
cobertura 1 1 1 1 1
lcov 1 1 1
run
check "covered backend lines pass" "$status" 0

branch uncovered backend/app/main.py 5
cobertura 1 1 1 1 0 0 0 0
lcov 1 1 1
run
check "backend patch coverage 20% fails" "$status" 1

branch front frontend/src/a.ts 2
cobertura 1 1 1
lcov 1 1 1 0 0
run
check "uncovered frontend lines fail" "$status" 1

branch frontok frontend/src/a.ts 2
cobertura 1 1 1
lcov 1 1 1 1 1
run
check "covered frontend lines pass" "$status" 0

# pytest --cov=app: source is the package folder, file names relative to it
branch subsource backend/app/main.py 5
cobertura 1 1 1 0 0 0 0 0
sed -i 's|<source>/app</source>|<source>/app/app</source>|; s|filename="app/main.py"|filename="main.py"|' \
  "$work/reports/coverage-backend/coverage.xml"
lcov 1 1 1
run
check "uncovered lines under a package source fail" "$status" 1

branch docsonly docs/notes.md 3
cobertura 1 1 1
lcov 1 1 1
run
check "changes outside the parts pass" "$status" 0

branch noreports backend/app/main.py 2
run
check "no reports at all passes" "$status" 0

branch summary backend/app/main.py 5
cobertura 1 1 1 1 0 0 0 0
lcov 1 1 1
run
check "summary names the file" "$(grep -c '^## backend/app/main' "$work/summary")" 1

if [ "$failures" -gt 0 ]; then echo "$failures failed"; cat "$work/out" "$work/summary"; exit 1; fi
echo "all passed"
