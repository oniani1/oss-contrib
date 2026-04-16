#!/usr/bin/env bash
# findings-write.sh: modify findings.json safely (read-modify-write with jq)
# Usage:
#   findings-write.sh <audit-id> init '{audit_id: "..", ...}'
#   findings-write.sh <audit-id> add-finding '{id: "F001", ...}'
#   findings-write.sh <audit-id> set <jq-path> <json-value>
#   findings-write.sh <audit-id> append-label F001 live-verified
#   findings-write.sh <audit-id> drop F001 "dead-code: no callers"
#   findings-write.sh <audit-id> complete-stage survey
#   findings-write.sh <audit-id> degrade-stage live "docker missing"

set -euo pipefail

audit_id="$1"
op="$2"
shift 2
findings_dir="./$audit_id"
findings_file="$findings_dir/findings.json"

mkdir -p "$findings_dir"

# Atomic write helper
atomic_write() {
    local new_content="$1"
    local tmp="$findings_file.tmp.$$"
    echo "$new_content" | jq . > "$tmp"
    mv "$tmp" "$findings_file"
}

case "$op" in
    init)
        if [ -f "$findings_file" ]; then
            echo "Error: $findings_file already exists; refusing to overwrite" >&2
            exit 1
        fi
        atomic_write "$1"
        ;;

    add-finding)
        new_finding="$1"
        current=$(cat "$findings_file")
        updated=$(echo "$current" | jq --argjson f "$new_finding" '.findings += [$f]')
        atomic_write "$updated"
        ;;

    set)
        path="$1"
        value="$2"
        current=$(cat "$findings_file")
        updated=$(echo "$current" | jq --argjson v "$value" "$path = \$v")
        atomic_write "$updated"
        ;;

    append-label)
        fid="$1"
        label="$2"
        current=$(cat "$findings_file")
        updated=$(echo "$current" | jq --arg fid "$fid" --arg lbl "$label" \
            '(.findings[] | select(.id == $fid) | .labels) |= (. + [$lbl] | unique)')
        atomic_write "$updated"
        ;;

    drop)
        fid="$1"
        reason="$2"
        current=$(cat "$findings_file")
        updated=$(echo "$current" | jq --arg fid "$fid" --arg r "$reason" \
            '(.findings[] | select(.id == $fid)) |= (.dropped = true | .dropped_reason = $r)')
        atomic_write "$updated"
        ;;

    complete-stage)
        stage="$1"
        current=$(cat "$findings_file")
        updated=$(echo "$current" | jq --arg s "$stage" '.stages_completed |= (. + [$s] | unique)')
        atomic_write "$updated"
        ;;

    skip-stage)
        stage="$1"
        current=$(cat "$findings_file")
        updated=$(echo "$current" | jq --arg s "$stage" '.stages_skipped |= (. + [$s] | unique)')
        atomic_write "$updated"
        ;;

    degrade-stage)
        stage="$1"
        reason="$2"
        current=$(cat "$findings_file")
        updated=$(echo "$current" | jq --arg s "$stage" --arg r "$reason" \
            '.stages_degraded += [{stage: $s, reason: $r}]')
        atomic_write "$updated"
        ;;

    next-finding-id)
        current=$(cat "$findings_file")
        max=$(echo "$current" | jq -r '.findings | map(.id | sub("^F"; "") | tonumber) | max // 0')
        printf "F%03d" $((max + 1))
        ;;

    *)
        echo "Unknown op: $op" >&2
        echo "Usage: findings-write.sh <audit-id> <op> [args]" >&2
        exit 1
        ;;
esac
