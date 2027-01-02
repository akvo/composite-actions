#!/usr/bin/env bash
# Runs comment-blocks.sh against a throwaway git repo.

set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

repo="$work/repo"
git init -q -b main "$repo"
cd "$repo"
commit() { git add -A && git -c user.name=t -c user.email=t@t commit -q -m "$1"; }
# comments N MARK: N comment lines starting with MARK, indented like code
comments() { for i in $(seq "$1"); do echo "    $2 note $i"; done; }
{ echo 'x = 1'; echo 'def f():'; echo '    y = 1'; echo '    z = 2'; echo '    w = 3'
  comments 10 '#'; echo '    return y'; } > old.py
commit base
git update-ref refs/remotes/origin/main HEAD

failures=0
check() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got '$2', want '$3'"; failures=$((failures + 1)); fi
}

# branch NAME: fresh branch off main
branch() { git checkout -q -B "$1" origin/main; }

run() {
  set +e
  env BASE=main "$here/comment-blocks.sh" > "$work/out" 2>&1
  status=$?
  set -e
}

# body FILE: five lines of code, so blocks after it are past the header lines
body() { printf 'a = 1\nb = 2\nc = 3\nd = 4\ne = 5\n' > "$1"; }

branch four
body new.py; comments 4 '#' >> new.py
commit four; run
check "new 4-line # block fails" "$status" 1
check "the error names the file and line" "$(grep -c '^::error file=new.py,line=6::' "$work/out")" 1

branch three
body new.py; comments 3 '#' >> new.py
commit three; run
check "new 3-line # block passes" "$status" 0

branch untouched
echo 'v = 4' >> old.py
commit untouched; run
check "existing 10-line block untouched passes" "$status" 0

branch grow
sed -i 's/^    # note 5$/&\n    # note 5b/' old.py
commit grow; run
check "a line added to an existing block fails" "$status" 1

branch slashes
body new.ts; comments 4 '//' >> new.ts
commit slashes; run
check "new 4-line // block in .ts fails" "$status" 1

branch tsx
body new.tsx; comments 4 '//' >> new.tsx
commit tsx; run
check "new 4-line // block in .tsx fails" "$status" 1

branch docstring
{ echo 'def g():'; echo '    """Line one.'; for i in $(seq 8); do echo "    more $i"; done; echo '    """'; } > doc.py
commit docstring; run
check "a long docstring passes" "$status" 0

branch jsdoc
body new.js; { echo '/**'; for i in $(seq 6); do echo " * doc $i"; done; echo ' */'; } >> new.js
commit jsdoc; run
check "a long JSDoc block passes" "$status" 0

branch header
{ echo '#!/usr/bin/env python'; comments 6 '#'; echo 'x = 1'; } > script.py
commit header; run
check "a header block at the top passes" "$status" 0

branch shebang
{ echo '#!/usr/bin/env node'; comments 6 '//'; echo 'x = 1'; } > script.js
commit shebang; run
check "a header block after a shebang passes" "$status" 0

branch early
{ echo 'x = 1'; echo 'y = 2'; comments 4 '#'; } > early.py
commit early; run
check "a block near the top but after code fails" "$status" 1

branch rename
git mv old.py moved.py
sed -i 's/^    # note 5$/&\n    # note 5b/' moved.py
commit rename; run
check "a renamed and edited file is checked" "$status" 1

branch moveonly
git mv old.py moved.py
echo 'v = 4' >> moved.py
commit moveonly; run
check "a renamed file's untouched block passes" "$status" 0

branch big
body big.py; for i in $(seq 30000); do echo "v$i = $i"; done >> big.py
commit big; run
check "a very large new file passes" "$status" 0

branch trailing
body new.py; for i in 1 2 3 4 5; do echo "f$i = $i  # why $i"; done >> new.py
commit trailing; run
check "comments after code don't count" "$status" 0

branch other
body new.sh; comments 4 '#' >> new.sh
commit other; run
check "other file types pass" "$status" 0

if [ "$failures" -gt 0 ]; then echo "$failures failed"; cat "$work/out"; exit 1; fi
echo "all passed"
