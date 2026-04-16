#!/usr/bin/env bash
# install-guide.sh: given a tools JSON, print install instructions for missing tools
# Usage: install-guide.sh <tools.json>  (or: cat tools.json | install-guide.sh -)

set -euo pipefail

input="${1:-/dev/stdin}"
tools=$(cat "$input")

missing=$(echo "$tools" | jq -r 'to_entries[] | select(.value.status == "missing") | .key')

if [ -z "$missing" ]; then
    echo "All required tools are installed."
    exit 0
fi

os=""
case "$(uname -s)" in
    Linux*)    os="linux" ;;
    Darwin*)   os="macos" ;;
    CYGWIN*|MINGW*|MSYS*) os="windows" ;;
    *) os="unknown" ;;
esac

echo "Missing tools for this repo:"
echo ""
printf '  %-20s %s\n' "TOOL" "INSTALL COMMAND"
printf '  %-20s %s\n' "----" "---------------"

echo "$tools" | jq -r '
    to_entries[]
    | select(.value.status == "missing")
    | "  \(.key)\t\(.value.install_hint)"
' | column -t -s $'\t'

echo ""
echo "OS detected: $os"
echo ""
echo "Options:"
echo "  [1] I'll install these myself, tell me when to continue"
echo "  [2] Run install commands now (may need sudo)"
echo "  [3] Proceed with degraded pipeline (skip live-verify, source-only evidence)"
