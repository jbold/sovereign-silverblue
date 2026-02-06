#!/usr/bin/env bash
# Sovereign Silverblue - Lint & Test Runner
#
# Usage:
#   ./test.sh              Run all checks (lint + test)
#   ./test.sh lint         Run linters only
#   ./test.sh test         Run tests only
#   ./test.sh build        Build the container image

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
FAILURES=0

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

section() {
    echo ""
    echo -e "${YELLOW}── $1 ──${NC}"
}

run_step() {
    local name="$1"
    shift

    if "$@" 2>&1; then
        echo -e "${GREEN}✓ $name${NC}"
    else
        echo -e "${RED}✗ $name${NC}"
        FAILURES=$(( FAILURES + 1 ))
    fi
}

# =========================================================
# Linters
# =========================================================
lint() {
    section "shellcheck"
    run_step "usr/local/bin/myconmon" shellcheck "$SCRIPT_DIR/usr/local/bin/myconmon"

    # Lint test scripts too
    for f in "$SCRIPT_DIR"/tests/*.sh; do
        run_step "$(basename "$f")" shellcheck "$f"
    done

    section "yamllint"
    if command -v yamllint &>/dev/null; then
        run_step "etc/myconmon/goss.yaml" yamllint -c "$SCRIPT_DIR/.yamllint.yml" "$SCRIPT_DIR/etc/myconmon/goss.yaml"
    else
        echo -e "${YELLOW}  skipped (yamllint not installed)${NC}"
    fi

    section "hadolint"
    if command -v hadolint &>/dev/null; then
        run_step "Containerfile" hadolint -c "$SCRIPT_DIR/.hadolint.yml" "$SCRIPT_DIR/Containerfile"
    elif command -v docker &>/dev/null && docker info &>/dev/null; then
        run_step "Containerfile (via docker)" docker run --rm -i \
            -v "$SCRIPT_DIR/.hadolint.yml:/.config/hadolint.yaml" \
            hadolint/hadolint < "$SCRIPT_DIR/Containerfile"
    else
        echo -e "${YELLOW}  skipped (hadolint not installed)${NC}"
    fi
}

# =========================================================
# Tests
# =========================================================
tests() {
    section "myconmon unit tests"
    run_step "test_myconmon.sh" bash "$SCRIPT_DIR/tests/test_myconmon.sh"

    section "config validation tests"
    run_step "test_configs.sh" bash "$SCRIPT_DIR/tests/test_configs.sh"
}

# =========================================================
# Build
# =========================================================
build() {
    section "container build"
    local engine="podman"
    if ! command -v podman &>/dev/null; then
        engine="docker"
    fi
    run_step "build image" $engine build -t sovereign-silverblue "$SCRIPT_DIR"
}

# =========================================================
# Main
# =========================================================
case "${1:-all}" in
    lint)
        lint
        ;;
    test)
        tests
        ;;
    build)
        build
        ;;
    all)
        lint
        tests
        ;;
    -h|--help)
        sed -n '2,/^$/s/^# //p' "$0"
        exit 0
        ;;
    *)
        echo "Unknown command: $1"
        echo "Usage: $0 {lint|test|build|all}"
        exit 1
        ;;
esac

# =========================================================
# Summary
# =========================================================
echo ""
if (( FAILURES > 0 )); then
    echo -e "${RED}$FAILURES check(s) failed${NC}"
    exit 1
else
    echo -e "${GREEN}All checks passed${NC}"
fi
