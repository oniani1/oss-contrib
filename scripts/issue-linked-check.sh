#!/usr/bin/env bash
# issue-linked-check.sh: confirm a PR body contains "Closes #N" (or Fixes/Resolves #N)
# Usage: issue-linked-check.sh <file-with-body>
#        echo "..." | issue-linked-check.sh -
# Exit codes:
#   0: linked (found Closes|Fixes|Resolves #NNN)
#   2: missing link (for PreToolUse hook to block)

set -euo pipefail

input="${1:-/dev/stdin}"
body=$(cat "$input")

if echo "$body" | grep -iE '\b(closes|fixes|resolves)[[:space:]]+#[0-9]+\b' > /dev/null 2>&1; then
    exit 0
fi

{
    echo "Blocked: PR body does not link to an issue."
    echo ""
    echo "Every PR must link to an issue with 'Closes #N' (or 'Fixes #N' / 'Resolves #N')."
    echo "File the issue first, wait 2-3 minutes, then open the PR with the link."
    echo ""
    echo "If this is a trivial fix (typo, one-liner) that the target repo's CONTRIBUTING.md"
    echo "allows without an issue, override with --no-issue-check."
} >&2

exit 2
