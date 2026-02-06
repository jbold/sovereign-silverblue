#!/usr/bin/env bash
# Unit tests for myconmon pure functions
# Run: bash tests/test_myconmon.sh

set -euo pipefail

PASS=0
FAIL=0

assert_eq() {
    local label="$1"
    local expected="$2"
    local actual="$3"

    if [[ "$expected" == "$actual" ]]; then
        echo "  PASS: $label"
        PASS=$(( PASS + 1 ))
    else
        echo "  FAIL: $label (expected '$expected', got '$actual')"
        FAIL=$(( FAIL + 1 ))
    fi
}

# --- Source the functions under test ---
# We source only the function definitions by extracting them,
# avoiding the main case dispatch and side effects.

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
MYCONMON="$SCRIPT_DIR/usr/local/bin/myconmon"

# Extract pure functions (calculate_rpn, phase_from_rpn)
eval "$(sed -n '/^calculate_rpn()/,/^}/p' "$MYCONMON")"
eval "$(sed -n '/^phase_from_rpn()/,/^}/p' "$MYCONMON")"

# =========================================================
# Test: calculate_rpn
# Formula: S^2 * O * D / 13
# =========================================================
echo "=== calculate_rpn ==="

# Basic calculation: (8^2 * 5 * 5) / 13 = 1600 / 13 = 123 (integer division)
assert_eq "S=8 O=5 D=5 -> 123" "123" "$(calculate_rpn 8 5 5)"

# Low severity: (1^2 * 1 * 1) / 13 = 0 (integer division)
assert_eq "S=1 O=1 D=1 -> 0" "0" "$(calculate_rpn 1 1 1)"

# High severity: (10^2 * 10 * 10) / 13 = 10000 / 13 = 769
assert_eq "S=10 O=10 D=10 -> 769" "769" "$(calculate_rpn 10 10 10)"

# Mid-range: (5^2 * 3 * 4) / 13 = 300 / 13 = 23
assert_eq "S=5 O=3 D=4 -> 23" "23" "$(calculate_rpn 5 3 4)"

# Severity squared matters most: (9^2 * 1 * 1) / 13 = 81 / 13 = 6
assert_eq "S=9 O=1 D=1 -> 6" "6" "$(calculate_rpn 9 1 1)"

# =========================================================
# Test: phase_from_rpn
# Thresholds: >300 CRITICAL, >100 HIGH, >30 MEDIUM, else LOW
# =========================================================
echo "=== phase_from_rpn ==="

assert_eq "rpn=0 -> LOW" "LOW" "$(phase_from_rpn 0)"
assert_eq "rpn=30 -> LOW" "LOW" "$(phase_from_rpn 30)"
assert_eq "rpn=31 -> MEDIUM" "MEDIUM" "$(phase_from_rpn 31)"
assert_eq "rpn=100 -> MEDIUM" "MEDIUM" "$(phase_from_rpn 100)"
assert_eq "rpn=101 -> HIGH" "HIGH" "$(phase_from_rpn 101)"
assert_eq "rpn=300 -> HIGH" "HIGH" "$(phase_from_rpn 300)"
assert_eq "rpn=301 -> CRITICAL" "CRITICAL" "$(phase_from_rpn 301)"
assert_eq "rpn=769 -> CRITICAL" "CRITICAL" "$(phase_from_rpn 769)"

# Boundary: exact threshold values
assert_eq "rpn=29 -> LOW" "LOW" "$(phase_from_rpn 29)"
assert_eq "rpn=99 -> MEDIUM" "MEDIUM" "$(phase_from_rpn 99)"
assert_eq "rpn=299 -> HIGH" "HIGH" "$(phase_from_rpn 299)"

# =========================================================
# Test: RPN + phase integration
# =========================================================
echo "=== RPN -> phase integration ==="

# Default drift failure (S=8, O=5, D=5) should be HIGH
rpn=$(calculate_rpn 8 5 5)
phase=$(phase_from_rpn "$rpn")
assert_eq "drift default S=8,O=5,D=5 -> HIGH" "HIGH" "$phase"

# Minor issue (S=3, O=2, D=2) should be LOW
rpn=$(calculate_rpn 3 2 2)
phase=$(phase_from_rpn "$rpn")
assert_eq "minor S=3,O=2,D=2 -> LOW" "LOW" "$phase"

# Critical issue (S=10, O=8, D=8) should be CRITICAL
rpn=$(calculate_rpn 10 8 8)
phase=$(phase_from_rpn "$rpn")
assert_eq "critical S=10,O=8,D=8 -> CRITICAL" "CRITICAL" "$phase"

# =========================================================
# Summary
# =========================================================
echo ""
echo "Results: $PASS passed, $FAIL failed"

if (( FAIL > 0 )); then
    exit 1
fi
