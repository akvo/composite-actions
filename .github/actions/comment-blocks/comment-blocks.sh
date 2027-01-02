#!/usr/bin/env bash
# Fails when a pull request adds to a block of more than 3 consecutive comment
# lines: `#` in Python, `//` in JS and TS. Docstrings, JSDoc and a block that
# opens the file (license, or after a shebang) don't count.
# Env: BASE

set -euo pipefail

range="origin/$BASE...HEAD"
types=('*.py' '*.js' '*.ts' '*.tsx')
mapfile -t files < <(git diff --name-only --diff-filter=AMR "$range" -- "${types[@]}")

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# "file:line" for each added line, from the @@ -a,b +c,d @@ hunk headers. All
# types in the pathspec, so a rename pairs with its old path.
git diff -U0 "$range" -- "${types[@]}" | awk '
  /^\+\+\+ b\// { file = substr($0, 7) }
  /^@@/ { split(substr($3, 2), r, ","); n = (r[2] == "") ? 1 : r[2]
          for (i = 0; i < n; i++) print file ":" r[1] + i }' > "$work/added"

failed=0
for file in "${files[@]}"; do
  case "$file" in *.py) mark='#' ;; *) mark=// ;; esac
  awk -v mark="$mark" -v added="$work/added" -v file="$file" '
    BEGIN { while ((getline l < added) > 0) isnew[l] = 1 }
    function flush() {
      if (len > 3 && !header && touched) {
        printf "::error file=%s,line=%d::Comment block of %d lines; keep comments to 3 lines and move the rest to docs or the commit message\n", file, start, len
        bad = 1
      }
      len = 0; touched = 0; header = 0
    }
    NR == 1 && /^#!/ { shebang = 1; next }
    {
      line = $0; sub(/^[ \t]+/, "", line)
      if (index(line, mark) == 1) { if (!len) { start = NR; header = (NR == 1 || (NR == 2 && shebang)) } len++; if ((file ":" NR) in isnew) touched = 1 }
      else flush()
    }
    END { flush(); exit bad }' "$file" || failed=1
done
exit "$failed"
