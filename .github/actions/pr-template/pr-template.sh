#!/usr/bin/env bash
# Checks that the PR body (PR_BODY) has each section of the org PR template
# and that each says something: after dropping HTML comments, sub-headings and
# whitespace, the text must not be empty, TODO, N/A or -.
# Env: PR_BODY

set -euo pipefail

sections=("Why" "What changed" "How verified" "Risk / rollback")

# Prints "<heading>\t<text>" per `## ` section, comments and sub-headings gone
parse() {
  tr -d '\r' | awk '
    {
      line = $0; out = ""
      while (line != "") {
        if (incomment) {
          i = index(line, "-->"); if (!i) { line = ""; break }
          line = substr(line, i + 3); incomment = 0
        } else {
          i = index(line, "<!--"); if (!i) { out = out line; break }
          out = out substr(line, 1, i - 1); line = substr(line, i + 4); incomment = 1
        }
      }
      if (out ~ /^## /) { if (h != "") print h "\t" text; h = substr(out, 4); sub(/[ \t]+$/, "", h); text = ""; next }
      if (out ~ /^#+ /) next
      gsub(/^[ \t]+|[ \t]+$/, "", out)
      if (out != "") text = (text == "" ? out : text " " out)
    }
    END { if (h != "") print h "\t" text }'
}

parsed=$(printf '%s\n' "${PR_BODY:-}" | parse)
failed=0
for s in "${sections[@]}"; do
  if ! text=$(printf '%s\n' "$parsed" | awk -F'\t' -v h="$s" '$1 == h { print $2; found = 1 } END { exit !found }'); then
    echo "::error::PR description has no \"## $s\" section (see the PR template)"
    failed=1
  elif [ -z "$text" ] || printf '%s\n' "$text" | grep -qixE 'todo|n/a|-'; then
    echo "::error::\"## $s\" is empty; say what applies, even briefly"
    failed=1
  fi
done
exit "$failed"
