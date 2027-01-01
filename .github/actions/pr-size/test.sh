#!/usr/bin/env bash
# Runs pr-size.sh against a throwaway git repo, with a fake gh that logs calls.

set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir "$work/bin"
cat > "$work/bin/gh" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "$GH_LOG"
case "$*" in *--jq*) printf '%s\n' $PR_LABELS ;; esac
EOF
chmod +x "$work/bin/gh"

repo="$work/repo"
git init -q -b main "$repo"
cd "$repo"
git -c user.name=t -c user.email=t@t commit -q --allow-empty -m base
git update-ref refs/remotes/origin/main HEAD

failures=0
check() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got '$2', want '$3'"; failures=$((failures + 1)); fi
}

# pr FILE=LINES...: fresh branch off main where each FILE holds LINES lines
pr() {
  git checkout -q -B pr origin/main
  for spec in "$@"; do
    mkdir -p "$(dirname "${spec%=*}")"
    seq "${spec#*=}" > "${spec%=*}"
  done
  git add -A
  git -c user.name=t -c user.email=t@t commit -q -m change
}

# run [VAR=value...]: run pr-size.sh, leaving status, output and gh log behind
run() {
  : > "$work/out"
  : > "$work/gh.log"
  set +e
  env PATH="$work/bin:$PATH" GH_LOG="$work/gh.log" GITHUB_OUTPUT="$work/out" \
    BASE=main PR=1 GH_REPO=o/r SMALL=200 MEDIUM=400 FAIL=0 \
    APPROVE_LABEL=large-pr-approved EXCLUDE='**/package-lock.json' PR_LABELS= \
    "$@" "$here/pr-size.sh" > "$work/stdout" 2>&1
  status=$?
  set -e
}
output() { sed -n "s/^$1=//p" "$work/out"; }
gh_calls() { grep -c -- "$1" "$work/gh.log" || true; }

pr a.txt=150
run
check "150 lines is S" "$(output size)" S
check "lines output" "$(output lines)" 150
check "adds size/S" "$(gh_calls 'labels\[\]=size/S')" 1

pr a.txt=250
run PR_LABELS=size/S
check "250 lines is M" "$(output size)" M
check "flip removes size/S" "$(gh_calls 'DELETE .*size%2FS')" 1
check "flip adds size/M" "$(gh_calls 'labels\[\]=size/M')" 1

run PR_LABELS=size/M
check "label already right: no change" "$(gh_calls 'DELETE\|labels\[\]')" 0

pr a.txt=500
run
check "500 lines is L" "$(output size)" L

pr package-lock.json=5000 sub/package-lock.json=5000 a.txt=10
run
check "lockfiles excluded" "$(output lines)" 10

pr a.txt=10
printf '\0\1\2' > blob.bin
git add blob.bin
git -c user.name=t -c user.email=t@t commit -q -m bin
run
check "binary counts 0" "$(output lines)" 10

pr a.txt=350
run FAIL=300
check "over fail limit fails" "$status" 1
run FAIL=300 PR_LABELS='size/L large-pr-approved'
check "approve label passes" "$status" 0

run FAIL=1,000
check "bad number fails" "$status" 1

pr a.txt=2000
run
check "fail 0 never fails" "$status" 0
check "2000 lines is L" "$(output size)" L

[ "$failures" -eq 0 ]
