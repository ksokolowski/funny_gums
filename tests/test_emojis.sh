#!/usr/bin/env bash
# test_emojis.sh - Unit tests for emojis.sh
# Verifies emoji constants are defined and non-empty

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Source test framework
source "$SCRIPT_DIR/framework.sh"

test_file_start "emojis.sh"

# Source the module
source "$PROJECT_DIR/lib/core/text/emojis.sh"

# Test that core emoji functions exist
assert_function_exists "detect_terminal_capability"
assert_function_exists "is_modern_terminal"

# Test that essential emoji constants are defined and non-empty
assert_not_empty "$EMOJI_SUCCESS" "EMOJI_SUCCESS should be defined"
assert_not_empty "$EMOJI_FAILURE" "EMOJI_FAILURE should be defined"
assert_not_empty "$EMOJI_WARNING" "EMOJI_WARNING should be defined"
assert_not_empty "$EMOJI_ERROR" "EMOJI_ERROR should be defined"
assert_not_empty "$EMOJI_OK" "EMOJI_OK should be defined"
assert_not_empty "$EMOJI_PENDING" "EMOJI_PENDING should be defined"
assert_not_empty "$EMOJI_RUNNING" "EMOJI_RUNNING should be defined"
assert_not_empty "$EMOJI_DONE" "EMOJI_DONE should be defined"
assert_not_empty "$EMOJI_SKIP" "EMOJI_SKIP should be defined"

# Test hardware emoji constants
assert_not_empty "$EMOJI_CPU" "EMOJI_CPU should be defined"
assert_not_empty "$EMOJI_MEMORY" "EMOJI_MEMORY should be defined"
assert_not_empty "$EMOJI_DISK" "EMOJI_DISK should be defined"
assert_not_empty "$EMOJI_GPU" "EMOJI_GPU should be defined"
assert_not_empty "$EMOJI_TEMP" "EMOJI_TEMP should be defined"

# Test colored circle constants
assert_not_empty "$EMOJI_RED" "EMOJI_RED should be defined"
assert_not_empty "$EMOJI_GREEN" "EMOJI_GREEN should be defined"
assert_not_empty "$EMOJI_YELLOW" "EMOJI_YELLOW should be defined"
assert_not_empty "$EMOJI_BLUE" "EMOJI_BLUE should be defined"

# Single source of truth: emojis.sh must not hardcode any registry-managed name
# (a hardcoded value would mask the capability-aware one, or feed a stale
# value into anything copied from it).
dup_defs=""
for name in "${_EMOJI_REGISTRY_NAMES[@]}" "${!_EMOJI_DEPRECATED_ALIASES[@]}"; do
    grep -qE "^[[:space:]]*EMOJI_${name}=" "$PROJECT_DIR/lib/core/text/emojis.sh" && dup_defs+="EMOJI_${name} "
done
assert_eq "" "$dup_defs" "emojis.sh does not redefine registry-managed emojis"

# Every registered name is exported under every capability tier, and
# deprecated aliases follow their target (incl. after a re-export).
legacy_out=$(FUNNY_GUMS_TERMINAL_CAPABILITY=legacy bash -c "
    source '$PROJECT_DIR/lib/core/text/emojis.sh'
    printf '%s|%s|%s|' \"\$EMOJI_CPU\" \"\$EMOJI_GEAR_VS\" \"\$EMOJI_THERMOMETER_VS\"
    TERMINAL_CAPABILITY=full; _export_emoji_vars
    printf '%s|%s' \"\$EMOJI_GEAR_VS\" \"\$EMOJI_CPU\"
")
assert_eq "[*]|[*]|[T]|${_EMOJI_REGISTRY[CPU_full]}|${_EMOJI_REGISTRY[CPU_full]}" "$legacy_out" \
    "deprecated _VS aliases follow their target's capability tier and refresh on re-export"
