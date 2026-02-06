#!/usr/bin/env bash
# Validate config file structure and content
# Run: bash tests/test_configs.sh

set -euo pipefail

PASS=0
FAIL=0
SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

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

assert_contains() {
    local label="$1"
    local needle="$2"
    local haystack="$3"

    if [[ "$haystack" == *"$needle"* ]]; then
        echo "  PASS: $label"
        PASS=$(( PASS + 1 ))
    else
        echo "  FAIL: $label (expected to contain '$needle')"
        FAIL=$(( FAIL + 1 ))
    fi
}

assert_file_exists() {
    local label="$1"
    local path="$2"

    if [[ -f "$path" ]]; then
        echo "  PASS: $label"
        PASS=$(( PASS + 1 ))
    else
        echo "  FAIL: $label (file not found: $path)"
        FAIL=$(( FAIL + 1 ))
    fi
}

# =========================================================
# Test: All expected config files exist
# =========================================================
echo "=== Config file existence ==="

assert_file_exists "sysctl hardening" "$SCRIPT_DIR/etc/sysctl.d/99-security-hardening.conf"
assert_file_exists "IPv6 privacy" "$SCRIPT_DIR/etc/sysctl.d/40-ipv6-privacy.conf"
assert_file_exists "kernel cmdline" "$SCRIPT_DIR/etc/kernel/cmdline"
assert_file_exists "zero-trust network" "$SCRIPT_DIR/etc/NetworkManager/conf.d/00-zero-trust.conf"
assert_file_exists "DNS hardening" "$SCRIPT_DIR/etc/systemd/resolved.conf.d/00-dns-hardening.conf"
assert_file_exists "goss tests" "$SCRIPT_DIR/etc/myconmon/goss.yaml"
assert_file_exists "myconmon script" "$SCRIPT_DIR/usr/local/bin/myconmon"
assert_file_exists "Containerfile" "$SCRIPT_DIR/Containerfile"

# =========================================================
# Test: myconmon is executable
# =========================================================
echo "=== myconmon permissions ==="

if [[ -x "$SCRIPT_DIR/usr/local/bin/myconmon" ]]; then
    echo "  PASS: myconmon is executable"
    PASS=$(( PASS + 1 ))
else
    echo "  FAIL: myconmon is not executable"
    FAIL=$(( FAIL + 1 ))
fi

# =========================================================
# Test: Sysctl hardening contains critical settings
# =========================================================
echo "=== Sysctl hardening content ==="

sysctl_content=$(cat "$SCRIPT_DIR/etc/sysctl.d/99-security-hardening.conf")
assert_contains "kptr_restrict" "kernel.kptr_restrict" "$sysctl_content"
assert_contains "sysrq disabled" "kernel.sysrq" "$sysctl_content"
assert_contains "unprivileged BPF" "kernel.unprivileged_bpf_disabled" "$sysctl_content"
assert_contains "log martians" "net.ipv4.conf.all.log_martians" "$sysctl_content"

# =========================================================
# Test: Zero-trust network has key settings
# =========================================================
echo "=== Zero-trust network content ==="

nm_content=$(cat "$SCRIPT_DIR/etc/NetworkManager/conf.d/00-zero-trust.conf")
assert_contains "no auto-default" "no-auto-default=*" "$nm_content"
assert_contains "MAC randomization (scan)" "wifi.scan-rand-mac-address=yes" "$nm_content"
assert_contains "MAC randomization (wifi)" "wifi.cloned-mac-address=random" "$nm_content"
assert_contains "DNS-over-TLS" "connection.dns-over-tls" "$nm_content"
assert_contains "mDNS disabled" "connection.mdns=0" "$nm_content"
assert_contains "LLMNR disabled" "connection.llmnr=0" "$nm_content"

# =========================================================
# Test: DNS hardening has key settings
# =========================================================
echo "=== DNS hardening content ==="

dns_content=$(cat "$SCRIPT_DIR/etc/systemd/resolved.conf.d/00-dns-hardening.conf")
assert_contains "DNSOverTLS" "DNSOverTLS=yes" "$dns_content"
assert_contains "DNSSEC" "DNSSEC=yes" "$dns_content"

# =========================================================
# Test: Kernel cmdline has audit enabled
# =========================================================
echo "=== Kernel cmdline content ==="

cmdline_content=$(cat "$SCRIPT_DIR/etc/kernel/cmdline")
assert_contains "audit enabled" "audit=1" "$cmdline_content"

# =========================================================
# Test: Containerfile structure
# =========================================================
echo "=== Containerfile structure ==="

cf_content=$(cat "$SCRIPT_DIR/Containerfile")
assert_contains "base image" "fedora-silverblue" "$cf_content"
assert_contains "Layer 1 marker" "LAYER 1" "$cf_content"
assert_contains "Layer 2 marker" "LAYER 2" "$cf_content"
assert_contains "Layer 3 marker" "LAYER 3" "$cf_content"
assert_contains "Layer 4 marker" "LAYER 4" "$cf_content"
assert_contains "version label" "image.version" "$cf_content"

# =========================================================
# Test: Goss test file references all hardening configs
# =========================================================
echo "=== Goss test coverage ==="

goss_content=$(cat "$SCRIPT_DIR/etc/myconmon/goss.yaml")
assert_contains "tests zero-trust" "00-zero-trust.conf" "$goss_content"
assert_contains "tests sysctl hardening" "99-security-hardening.conf" "$goss_content"
assert_contains "tests DNS hardening" "00-dns-hardening.conf" "$goss_content"
assert_contains "tests myconmon binary" "/usr/local/bin/myconmon" "$goss_content"

# =========================================================
# Summary
# =========================================================
echo ""
echo "Results: $PASS passed, $FAIL failed"

if (( FAIL > 0 )); then
    exit 1
fi
