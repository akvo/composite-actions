#!/usr/bin/env bash
# Runs diff-cover per part over its coverage report: REPORTS holds one folder
# per part, coverage-<path>/, with coverage.xml (Cobertura) or lcov.info.
# Fails when a part's lines changed since origin/BASE are covered under
# THRESHOLD%. Per part because diff-cover can't mix lcov and XML in one run.
# Env: BASE REPORTS THRESHOLD GITHUB_STEP_SUMMARY

set -euo pipefail

rewritten=$(mktemp -d)
trap 'rm -rf "$rewritten"' EXIT

# The reports name files relative to the part (Cobertura under the
# container's /app, or a package folder in it); point them at the part
# folder so they match the diff's repo paths. diff-cover's --src-roots only
# applies to JaCoCo.
failed=0
found=0
for dir in "$REPORTS"/coverage-*/; do
  [ -d "$dir" ] || continue
  part=$(basename "$dir")
  part=${part#coverage-}
  if [ -f "$dir/coverage.xml" ]; then
    report="$rewritten/$part.xml"
    sed -E "s#<source>/app(/|<)#<source>$PWD/$part\1#" "$dir/coverage.xml" > "$report"
  elif [ -f "$dir/lcov.info" ]; then
    report="$rewritten/$part.info"
    sed -E "s|^SF:(/app/)?|SF:$part/|" "$dir/lcov.info" > "$report"
  else
    continue
  fi
  found=1
  echo "== $part"
  diff-cover "$report" --compare-branch="origin/$BASE" --fail-under="$THRESHOLD" \
    --format "markdown:$rewritten/$part.md" || failed=1
  { echo "### Diff coverage: $part"; echo; cat "$rewritten/$part.md"; } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
done

[ "$found" -eq 1 ] || echo "No coverage reports; nothing to check"
exit "$failed"
