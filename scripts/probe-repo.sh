#!/usr/bin/env bash
# probe-repo.sh: inspect a repo and emit a JSON profile suitable for findings.json
# Usage: probe-repo.sh <repo-path>
# Output: JSON to stdout

set -euo pipefail

REPO="${1:-.}"
cd "$REPO"

# Detect languages and build tools
langs=()
build_tools=()
test_framework=""
required_services=()
is_monorepo="false"
packages=()

[ -f package.json ] && {
    langs+=("javascript")
    # Check for TypeScript
    if [ -f tsconfig.json ] || grep -q '"typescript"' package.json 2>/dev/null; then
        langs+=("typescript")
    fi
    # Extract package manager
    pm=$(grep -o '"packageManager"[[:space:]]*:[[:space:]]*"[^"]*"' package.json 2>/dev/null | sed -E 's/.*"([^@]+)@.*/\1/' || echo "npm")
    build_tools+=("$pm")
    # Monorepo detection
    if grep -q '"workspaces"' package.json 2>/dev/null; then
        is_monorepo="true"
    fi
    [ -f turbo.json ] && is_monorepo="true"
    [ -f nx.json ] && is_monorepo="true"
    [ -f lerna.json ] && is_monorepo="true"
    # Test framework from package.json
    if grep -q '"jest"' package.json; then test_framework="jest"
    elif grep -q '"vitest"' package.json; then test_framework="vitest"
    elif grep -q '"mocha"' package.json; then test_framework="mocha"
    fi
}

[ -f Cargo.toml ] && {
    langs+=("rust")
    build_tools+=("cargo")
    # Detect pgrx
    if grep -q 'pgrx' Cargo.toml; then
        build_tools+=("cargo-pgrx")
        test_framework="pgrx-tests"
        required_services+=("postgres")
    fi
    # Workspace detection
    grep -q '^\[workspace\]' Cargo.toml && is_monorepo="true"
}

[ -f pyproject.toml ] || [ -f requirements.txt ] && {
    langs+=("python")
    build_tools+=("pip")
    if [ -f pyproject.toml ] && grep -q 'poetry' pyproject.toml 2>/dev/null; then
        build_tools+=("poetry")
    fi
    if grep -q 'pytest' pyproject.toml requirements*.txt 2>/dev/null; then
        test_framework="pytest"
    fi
}

[ -f go.mod ] && {
    langs+=("go")
    build_tools+=("go")
    test_framework="go-test"
    [ -f go.work ] && is_monorepo="true"
}

[ -f Gemfile ] && {
    langs+=("ruby")
    build_tools+=("bundler")
}

[ -f mix.exs ] && {
    langs+=("elixir")
    build_tools+=("mix")
}

# Docker?
[ -f Dockerfile ] || [ -f docker-compose.yml ] || [ -f compose.yml ] && {
    build_tools+=("docker")
    # Scan docker-compose for services
    for f in docker-compose.yml compose.yml docker-compose.yaml; do
        [ -f "$f" ] && grep -E '^  [a-z0-9_-]+:' "$f" 2>/dev/null | sed 's/://;s/^  //' | while read svc; do
            required_services+=("$svc") 2>/dev/null
        done
    done
    # Common services from any Dockerfile/compose
    for f in docker-compose.yml compose.yml Dockerfile; do
        [ -f "$f" ] || continue
        grep -qi 'postgres' "$f" 2>/dev/null && required_services+=("postgres")
        grep -qi 'redis' "$f" 2>/dev/null && required_services+=("redis")
        grep -qi 'minio' "$f" 2>/dev/null && required_services+=("minio")
        grep -qi 'grpcbin' "$f" 2>/dev/null && required_services+=("grpcbin")
    done
}

# GH Actions?
[ -d .github/workflows ] && build_tools+=("gh-actions")

# Enumerate monorepo packages
if [ "$is_monorepo" = "true" ]; then
    if [ -f package.json ]; then
        # Read workspaces from package.json
        pkgs=$(grep -oE '"[a-z0-9/*_-]+/\*?"' package.json 2>/dev/null | tr -d '"' | head -20)
        for p in $pkgs; do
            # Expand globs
            for d in $(ls -d $p 2>/dev/null); do
                [ -f "$d/package.json" ] && packages+=("$d")
            done
        done
    fi
fi

# Commit SHA
commit_sha=$(git rev-parse HEAD 2>/dev/null || echo "")
branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")

# JSON output
# Dedupe arrays: filter empty strings and sort-unique
dedupe() {
    local items=()
    for x in "$@"; do
        [ -n "$x" ] && items+=("$x")
    done
    if [ ${#items[@]} -eq 0 ]; then
        echo "[]"
        return
    fi
    printf '%s\n' "${items[@]}" | sort -u | jq -Rn '[inputs | select(length > 0)]'
}

cat <<EOF
{
  "target": {
    "local_path": "$(pwd)",
    "commit_sha": "$commit_sha",
    "branch": "$branch",
    "is_monorepo": $is_monorepo,
    "packages": $(dedupe "${packages[@]:-}")
  },
  "profile": {
    "languages": $(dedupe "${langs[@]:-}"),
    "build_tools": $(dedupe "${build_tools[@]:-}"),
    "test_framework": "$test_framework",
    "required_services": $(dedupe "${required_services[@]:-}")
  }
}
EOF
