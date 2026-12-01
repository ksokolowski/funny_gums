#!/usr/bin/env bash
# test_terminal.sh - Unit tests for lib/core/term/terminal.sh capability detection
#
# The detector reads a fixed set of environment variables; we save, clear,
# set per-case and restore them so the assertions are deterministic no matter
# which terminal the suite runs in.

# Get project directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Source test framework (already loaded by run_tests.sh; guard makes this a no-op)
source "$SCRIPT_DIR/framework.sh"

test_file_start "terminal.sh"

source "$PROJECT_DIR/lib/core/term/terminal.sh"

# 1. API exists
assert_function_exists "detect_terminal_capability"
assert_function_exists "get_terminal_capability"
assert_function_exists "needs_vs16_stripping"
assert_function_exists "supports_zwj"
assert_function_exists "is_modern_terminal"

# 2. Save + clear the variables the detector reads, restore at the end of this
#    file (test files are sourced into the shared runner shell, so leaking
#    TERM_PROGRAM=vscode into later test files would skew their detection).
#    `declare -p` captures value AND attributes (notably the export flag:
#    `unset` drops it, and a plain re-assignment would leave TERM visible to
#    this shell but not to child processes such as gum or tput).
_term_saved=()
for _v in TERM_PROGRAM TERM VTE_VERSION KITTY_WINDOW_ID WEZTERM_PANE ITERM_SESSION_ID WT_SESSION GHOSTTY_RESOURCES_DIR VSCODE_GIT_ASKPASS_NODE TERMINFO_PROGRAM FUNNY_GUMS_TERMINAL_CAPABILITY FUNNY_GUMS_LEGACY_TERMINAL FUNNY_GUMS_MODERN_TERMINAL; do
    if [[ -v "$_v" ]]; then
        _term_saved+=("$(declare -p "$_v")")
    fi
    unset "$_v"
done
unset _v

# 3. Clean environment -> legacy tier
detect_terminal_capability
assert_eq "legacy" "$(get_terminal_capability)" "clean environment classifies as legacy"
assert_eq "legacy" "$(get_terminal_mode)" "legacy tier maps to TERMINAL_MODE=legacy"
assert_fails is_modern_terminal "clean environment is not a modern terminal"

# 4. TERM_PROGRAM=WezTerm -> full tier
TERM_PROGRAM="WezTerm"
detect_terminal_capability
assert_eq "full" "$(get_terminal_capability)" "TERM_PROGRAM=WezTerm classifies as full"
assert_eq "modern" "$(get_terminal_mode)" "full tier maps to TERMINAL_MODE=modern"
assert_success supports_zwj "full tier supports ZWJ sequences"
unset TERM_PROGRAM

# 5. TERM=ghostty -> full tier (TERM pattern branch)
TERM="ghostty"
detect_terminal_capability
assert_eq "full" "$(get_terminal_capability)" "TERM=ghostty classifies as full"
unset TERM

# 6. VTE_VERSION -> compatible tier
VTE_VERSION="6900"
detect_terminal_capability
assert_eq "compatible" "$(get_terminal_capability)" "VTE terminals classify as compatible"
assert_success needs_vs16_stripping "compatible tier strips VS16"
unset VTE_VERSION

# 7. TERM_PROGRAM=vscode -> compatible tier
TERM_PROGRAM="vscode"
detect_terminal_capability
assert_eq "compatible" "$(get_terminal_capability)" "VS Code classifies as compatible"
assert_fails supports_zwj "compatible tier does not support ZWJ sequences"
unset TERM_PROGRAM

# 8. Explicit override wins over environment detection
TERM_PROGRAM="WezTerm"
FUNNY_GUMS_TERMINAL_CAPABILITY="compatible"
detect_terminal_capability
assert_eq "compatible" "$(get_terminal_capability)" "FUNNY_GUMS_TERMINAL_CAPABILITY override wins"
unset TERM_PROGRAM FUNNY_GUMS_TERMINAL_CAPABILITY

# 9. Restore the saved environment, then re-detect so TERMINAL_CAPABILITY /
#    TERMINAL_MODE reflect the real terminal again rather than the last forced
#    case. `declare -g` keeps the restored variables global even though eval
#    runs the saved `declare` lines (sourced files may be read from inside a
#    function).
for _decl in "${_term_saved[@]}"; do
    eval "${_decl/#declare /declare -g }"
done
unset _decl _term_saved
detect_terminal_capability
