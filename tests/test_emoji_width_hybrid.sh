#!/usr/bin/env bash
# test_emoji_width_hybrid.sh - Unit tests for lib/core/text/emoji_width_hybrid.sh
#
# Note: the width cache and hit counters are shell-global, so cache-related
# assertions must run the width calls and the stats dump in ONE subshell
# ($( ...) forks; globals set inside would be lost otherwise).

# Get project directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Source test framework (already loaded by run_tests.sh; guard makes this a no-op)
source "$SCRIPT_DIR/framework.sh"

test_file_start "emoji_width_hybrid.sh"

source "$PROJECT_DIR/lib/core/text/emoji_width_hybrid.sh"

# 1. API exists
assert_function_exists "emoji_width_hybrid"
assert_function_exists "emoji_width_stats"
assert_function_exists "emoji_width_clear_cache"

# 2. Basic width computations
assert_eq 0 "$(emoji_width_hybrid "")" "empty string has width 0"
assert_eq 1 "$(emoji_width_hybrid "a")" "ASCII character has width 1"
assert_eq 2 "$(emoji_width_hybrid "🚀")" "emoji (transport block) has width 2"
assert_eq 2 "$(emoji_width_hybrid "あ")" "hiragana (CJK) has width 2"
assert_eq 4 "$(emoji_width_hybrid "ab🚀")" "mixed string width is the sum of parts"

# 3. Dynamic cache: first call computes (fallback), second is a cache hit
combined=$(
    emoji_width_clear_cache
    emoji_width_hybrid "€"
    emoji_width_hybrid "€"
    emoji_width_stats
)
assert_contains "Fallback hits: 1" "$combined" "unknown character routes through the fallback heuristic"
assert_contains "Cache hits: 1" "$combined" "second lookup of the same character is a cache hit"

# 4. clear_cache resets dynamic state and counters
combined=$(
    emoji_width_hybrid "€"
    emoji_width_clear_cache
    emoji_width_stats
)
assert_contains "Dynamic cache size: 0" "$combined" "clear_cache empties the dynamic cache"
assert_contains "Cache hits: 0" "$combined" "clear_cache resets the hit counters"
