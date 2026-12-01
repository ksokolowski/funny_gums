#!/usr/bin/env bash
# test_fzf.sh - Unit tests for lib/ui/interaction/fzf.sh (ui_fzf_select)
#
# Hermetic: fzf is hidden from PATH so the gum-filter fallback branch is
# exercised deterministically, and a mock `gum` makes `gum filter` non-
# interactive (it passes stdin through instead of requiring a TTY).

# Get project directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Source test framework (already loaded by run_tests.sh; guard makes this a no-op)
source "$SCRIPT_DIR/framework.sh"

test_file_start "fzf.sh"

source "$PROJECT_DIR/lib/ui/interaction/fzf.sh"

# 1. API exists
assert_function_exists "ui_fzf_select"

# Mock gum: `filter`/`pager` pass stdin through, everything else is a no-op.
# Pure bash builtins only — the PATH at runtime may have been filtered, so no
# external commands (not even cat) may be relied upon.
FZF_GUM_MOCK_BIN="$(mktemp -d)"
cat >"$FZF_GUM_MOCK_BIN/gum" <<'EOF'
#!/bin/bash
case "${1:-}" in
filter | pager | format)
    while IFS= read -r line; do
        printf '%s\n' "$line"
    done
    ;;
*) : ;;
esac
EOF
chmod +x "$FZF_GUM_MOCK_BIN/gum"

# Build a PATH that contains no fzf (so the fallback is taken)
no_fzf_path=""
IFS=':' read -ra _nf_parts <<<"$PATH"
for d in "${_nf_parts[@]}"; do
    [[ -x "$d/fzf" ]] && continue
    no_fzf_path+="$d:"
done
no_fzf_path="${no_fzf_path%:}"

# 2. Fallback branch is taken when fzf is absent and warns if a preview was requested
err=$(PATH="$FZF_GUM_MOCK_BIN:$no_fzf_path" ui_fzf_select "Pick:" "cat {}" <<<"alpha" 2>&1 >/dev/null)
assert_contains "fzf not found" "$err" "fallback warns when a preview is requested without fzf"

# 3. Fallback returns the input items (mock gum passes stdin through)
out=$(printf "alpha\nbeta\n" | PATH="$FZF_GUM_MOCK_BIN:$no_fzf_path" ui_fzf_select "Pick:")
assert_contains "alpha" "$out" "gum filter fallback receives and returns the input items"

rm -rf "$FZF_GUM_MOCK_BIN"
