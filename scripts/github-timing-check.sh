#!/usr/bin/env bash
# github-timing-check.sh: warn if last gh/git action was less than 2 min ago
# Usage: github-timing-check.sh
# Exit codes:
#   0: safe (no recent action, or > 120 sec ago)
#   1: warn (action within 120 sec; WARN, not block — stderr message)
# State file: $HOME/.oss-contrib/last-gh-action

set -euo pipefail

state_dir="${HOME:-/tmp}/.oss-contrib"
state_file="$state_dir/last-gh-action"
mkdir -p "$state_dir"

now=$(date +%s)
min_gap=120  # seconds

if [ -f "$state_file" ]; then
    last=$(cat "$state_file" 2>/dev/null || echo 0)
    elapsed=$((now - last))
    if [ "$elapsed" -lt "$min_gap" ]; then
        remaining=$((min_gap - elapsed))
        echo "WARN: last GitHub action was ${elapsed}s ago; recommended gap is ${min_gap}s." >&2
        echo "Wait another ${remaining}s for natural cadence, or pass --no-timing-check." >&2
        echo "$now" > "$state_file"
        exit 1
    fi
fi

echo "$now" > "$state_file"
exit 0
