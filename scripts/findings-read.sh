#!/usr/bin/env bash
# findings-read.sh: extract a field from findings.json
# Usage: findings-read.sh <audit-id> <jq-path>
# Example: findings-read.sh 2026-04-17-pg_grpc-a1b2 '.findings | length'

set -euo pipefail

audit_id="$1"
query="${2:-.}"
findings_file="./$audit_id/findings.json"

if [ ! -f "$findings_file" ]; then
    echo "Error: $findings_file not found" >&2
    exit 1
fi

jq -r "$query" "$findings_file"
