#!/usr/bin/env bash
# test_viewer.sh - Unit tests for lib/ui/widgets/viewer.sh (ui_view_file)
#
# Hermetic: bat/glow are hidden from PATH so the gum fallback chain is
# exercised, and a mock `gum` makes `gum pager`/`gum format` non-interactive
# (they pass stdin through instead of requiring a TTY).

# Get project directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Source test framework (already loaded by run_tests.sh; guard makes this a no-op)
source "$SCRIPT_DIR/framework.sh"

test_file_start "viewer.sh"

source "$PROJECT_DIR/lib/ui/widgets/viewer.sh"

# 1. API exists
assert_function_exists "ui_view_file"

# 2. Missing file -> rc 1 + clear error (no TTY needed)
res=$(ui_view_file "/nonexistent/viewer_test_file" 2>&1)
rc=$?
assert_eq 1 "$rc" "ui_view_file returns 1 for a missing file"
assert_contains "File not found" "$res" "ui_view_file reports the missing file"

# Mock gum: `pager`/`format` pass stdin through, everything else is a no-op.
# Pure bash builtins only — the PATH at runtime may have been filtered, so no
# external commands (not even cat) may be relied upon.
VIEWER_GUM_MOCK_BIN="$(mktemp -d)"
cat >"$VIEWER_GUM_MOCK_BIN/gum" <<'EOF'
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
chmod +x "$VIEWER_GUM_MOCK_BIN/gum"

# Build a PATH that contains no bat/glow (so the gum fallback chain is taken)
no_bat_path=""
IFS=':' read -ra _nb_parts <<<"$PATH"
for d in "${_nb_parts[@]}"; do
    [[ -x "$d/bat" || -x "$d/glow" ]] && continue
    no_bat_path+="$d:"
done
no_bat_path="${no_bat_path%:}"

# 3. Plain text file -> rendered through the generic pager path
plain_file="$(mktemp)"
printf 'hello viewer\nsecond line\n' >"$plain_file"
out=$(PATH="$VIEWER_GUM_MOCK_BIN:$no_bat_path" ui_view_file "$plain_file")
assert_contains "second line" "$out" "ui_view_file renders plain text (generic pager path)"
rm -f "$plain_file"

# 4. Markdown file -> routed through the gum format path
md_file="$(mktemp --suffix=.md)"
printf '# Title\n\nbody text here\n' >"$md_file"
out=$(PATH="$VIEWER_GUM_MOCK_BIN:$no_bat_path" ui_view_file "$md_file")
assert_contains "body text here" "$out" "ui_view_file renders markdown (gum format path)"
rm -f "$md_file"

rm -rf "$VIEWER_GUM_MOCK_BIN"
