#!/usr/bin/env bash
# detect-tools.sh: probe host for required tools, emit JSON status
# Usage: detect-tools.sh <tool1> <tool2> ...
#        detect-tools.sh --from-profile <profile.json>
# Output: JSON to stdout keyed by tool name

set -euo pipefail

tools=()

if [ "${1:-}" = "--from-profile" ]; then
    profile="$2"
    # Extract build_tools + required_services from profile JSON
    tools+=($(jq -r '.profile.build_tools[]?' "$profile" 2>/dev/null))
    tools+=($(jq -r '.profile.required_services[]?' "$profile" 2>/dev/null))
else
    tools=("$@")
fi

# Dedupe
if [ ${#tools[@]} -gt 0 ]; then
    tools=($(printf '%s\n' "${tools[@]}" | sort -u))
fi

# Probe each tool. Known probes map tool name to the command to check.
probe() {
    local tool="$1"
    local cmd version status install_hint

    case "$tool" in
        docker)
            cmd="docker"; install_hint="https://docs.docker.com/get-docker/" ;;
        node|nodejs)
            cmd="node"; install_hint="nvm install node, or https://nodejs.org" ;;
        npm)
            cmd="npm"; install_hint="bundled with node" ;;
        pnpm)
            cmd="pnpm"; install_hint="npm install -g pnpm" ;;
        yarn)
            cmd="yarn"; install_hint="npm install -g yarn" ;;
        bun)
            cmd="bun"; install_hint="curl -fsSL https://bun.sh/install | bash" ;;
        cargo|rust|rustc)
            cmd="cargo"; install_hint="curl https://sh.rustup.rs -sSf | sh" ;;
        cargo-pgrx)
            cmd="cargo-pgrx"; install_hint="cargo install cargo-pgrx --version 0.17.0 --locked" ;;
        python|python3)
            cmd="python3"; install_hint="apt install python3, brew install python, or https://www.python.org" ;;
        pip|pip3)
            cmd="pip3"; install_hint="bundled with python3" ;;
        poetry)
            cmd="poetry"; install_hint="curl -sSL https://install.python-poetry.org | python3 -" ;;
        uv)
            cmd="uv"; install_hint="curl -LsSf https://astral.sh/uv/install.sh | sh" ;;
        go|golang)
            cmd="go"; install_hint="https://go.dev/doc/install" ;;
        ruby)
            cmd="ruby"; install_hint="rbenv install, or https://www.ruby-lang.org" ;;
        bundler)
            cmd="bundle"; install_hint="gem install bundler" ;;
        elixir)
            cmd="elixir"; install_hint="https://elixir-lang.org/install.html" ;;
        mix)
            cmd="mix"; install_hint="bundled with elixir" ;;
        gh)
            cmd="gh"; install_hint="https://cli.github.com" ;;
        git)
            cmd="git"; install_hint="https://git-scm.com/downloads" ;;
        jq)
            cmd="jq"; install_hint="apt install jq, brew install jq" ;;
        gh-actions)
            cmd=""; install_hint="" ;;  # not a host tool
        postgres|postgresql)
            cmd=""; install_hint="provisioned via Docker (postgres image)" ;;
        grpcbin)
            cmd=""; install_hint="provisioned via Docker (moul/grpcbin image)" ;;
        minio)
            cmd=""; install_hint="provisioned via Docker (minio/minio image)" ;;
        redis)
            cmd=""; install_hint="provisioned via Docker (redis image)" ;;
        *)
            cmd="$tool"; install_hint="check $tool homepage" ;;
    esac

    if [ -z "$cmd" ]; then
        # Non-host or service; skip probing
        status="n/a"
        version=""
    elif command -v "$cmd" >/dev/null 2>&1; then
        status="installed"
        version=$("$cmd" --version 2>/dev/null | head -1 | sed 's/"/\\"/g' || echo "")
    else
        status="missing"
        version=""
    fi

    jq -n \
        --arg tool "$tool" \
        --arg status "$status" \
        --arg version "$version" \
        --arg hint "$install_hint" \
        '{($tool): {status: $status, version: $version, install_hint: $hint}}'
}

# Emit one merged JSON object
results=()
for t in "${tools[@]:-}"; do
    results+=("$(probe "$t")")
done

if [ ${#results[@]} -eq 0 ]; then
    echo '{}'
else
    printf '%s\n' "${results[@]}" | jq -s 'add'
fi
