#!/usr/bin/env bash
# Lints prose with Vale and this repo's Akvo package: the PR body (PR_BODY) in
# full, and in the Markdown, Python, JS and TS files the branch changed, the
# added lines only (comments and docstrings in code). Errors fail; warnings
# only annotate.
# Env: BASE PR_BODY GITHUB_ACTION_PATH

set -euo pipefail

image=jdkato/vale:v3.34.0@sha256:e6cb82c241c26678929eef273b3dfd2cd9893b9566adde040a30a892bd9ec7ad
pkg=$(cd "$GITHUB_ACTION_PATH/../../../vale/Akvo" && pwd)
range="origin/$BASE...HEAD"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# The repo's own terms, or an empty list
vocab="$work/styles/config/vocabularies"
mkdir -p "$vocab/Repo"
touch "$vocab/Repo/accept.txt"
[ -d .vale/styles/config/vocabularies/Repo ] && cp -r .vale/styles/config/vocabularies/Repo "$vocab/"
printf 'StylesPath = %s\nPackages = %s\nVocab = Repo\n' "$work/styles" "$pkg" > "$work/.vale.ini"

vale() {
  docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:$PWD" -v "$work:$work" -v "$pkg:$pkg:ro" -w "$PWD" \
    "$image" --config "$work/.vale.ini" "$@"
}
vale sync > /dev/null

body="$work/pr-body.md"
printf '%s\n' "${PR_BODY:-}" > "$body"
types=('*.md' '*.py' '*.js' '*.ts' '*.tsx')
mapfile -t files < <(git diff --name-only --diff-filter=AMR "$range" -- "${types[@]}")

# "file:line" for each added line, from the @@ -a,b +c,d @@ hunk headers. All
# types in the pathspec, so a rename pairs with its old path.
git diff -U0 "$range" -- "${types[@]}" | awk '
    /^\+\+\+ b\// { file = substr($0, 7) }
    /^@@/ { split(substr($3, 2), r, ","); n = (r[2] == "") ? 1 : r[2]
            for (i = 0; i < n; i++) print file ":" r[1] + i }' > "$work/added"

# Vale exits 1 on findings, 2 when it can't run
rc=0
vale --output=JSON "$body" "${files[@]}" > "$work/alerts.json" || rc=$?
[ "$rc" -le 1 ] || { cat "$work/alerts.json"; exit "$rc"; }

jq -r 'to_entries[] | .key as $f | .value[] | [$f, .Line, .Span[0], .Severity, .Check, .Message] | @tsv' \
  "$work/alerts.json" | awk -F '\t' -v body="$body" -v added="$work/added" '
  BEGIN { while ((getline l < added) > 0) isnew[l] = 1 }
  $1 != body && !(($1 ":" $2) in isnew) { next }
  {
    kind = ($4 == "error") ? "error" : "warning"
    where = ($1 == body) ? "title=PR description" : "file=" $1 ",line=" $2 ",col=" $3
    printf "::%s %s::%s: %s\n", kind, where, $5, $6
    if (kind == "error") bad = 1
  }
  END { exit bad }'
