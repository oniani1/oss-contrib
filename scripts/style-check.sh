#!/usr/bin/env bash
# style-check.sh: check prose for banned words/phrases from banned-words.txt
# Usage: style-check.sh <file>       check a file
#        echo "..." | style-check.sh -   check stdin
# Exit codes:
#   0: clean (no banned patterns)
#   2: found banned patterns (for PreToolUse hooks — blocks the tool call)
# Output to stderr: what was found + suggested rewrites

set -euo pipefail

banned_file="${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}/templates/banned-words.txt"

if [ ! -f "$banned_file" ]; then
    banned_file="$(dirname "$0")/../templates/banned-words.txt"
fi

input="${1:-/dev/stdin}"
text=$(cat "$input")

found=()

while IFS= read -r line; do
    # Skip comments and blank lines
    [[ "$line" =~ ^#.*$ ]] && continue
    [[ -z "${line// }" ]] && continue

    pattern="$line"
    # Case-insensitive whole-word search
    if echo "$text" | grep -iE "\b${pattern}\b" > /dev/null 2>&1; then
        matched=$(echo "$text" | grep -iE "\b${pattern}\b" | head -1)
        found+=("$pattern: $matched")
    fi
done < "$banned_file"

# Em-dash overuse check (>1 per paragraph)
em_dashes=$(echo "$text" | tr -cd '—' | wc -c | tr -d ' ')
paragraphs=$(echo "$text" | awk 'BEGIN{RS=""} END{print NR}')
if [ "${em_dashes:-0}" -gt "${paragraphs:-1}" ]; then
    found+=("em-dash overuse: $em_dashes em-dashes across $paragraphs paragraphs; use commas or periods")
fi

if [ ${#found[@]} -eq 0 ]; then
    exit 0
fi

{
    echo "Blocked: banned AI-tell patterns found:"
    echo ""
    for f in "${found[@]}"; do
        echo "  - $f"
    done
    echo ""
    echo "Maintainer feedback on file: charlesBochet (Twenty) called AI-written PRs 'disrespectful'."
    echo "Rewrite the flagged passages in plain, specific prose."
    echo ""
    echo "Quick rewrites:"
    echo "  delves into X     -> drop or say what the sentence actually says"
    echo "  crucial           -> just state the thing"
    echo "  pivotal role      -> just state what it does"
    echo "  is a testament to -> shows, proves, or demonstrates"
    echo "  serves as         -> is"
} >&2

exit 2
