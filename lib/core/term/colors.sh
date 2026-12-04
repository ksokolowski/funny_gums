#!/usr/bin/env bash
# colors.sh - ANSI color definitions for terminal output
# Source this file to use color variables in your scripts
# shellcheck disable=SC2034 # Variables are exported for external use

# Prevent multiple sourcing
[[ -n "${_COLORS_SH_LOADED:-}" ]] && return 0
_COLORS_SH_LOADED=1

# Basic colors
BLACK=$'\e[30m'
RED=$'\e[31m'
GREEN=$'\e[32m'
YELLOW=$'\e[33m'
BLUE=$'\e[34m'
MAGENTA=$'\e[35m'
CYAN=$'\e[36m'
WHITE=$'\e[37m'

# Bright colors
BRIGHT_BLACK=$'\e[90m'
BRIGHT_RED=$'\e[91m'
BRIGHT_GREEN=$'\e[92m'
BRIGHT_YELLOW=$'\e[93m'
BRIGHT_BLUE=$'\e[94m'
BRIGHT_MAGENTA=$'\e[95m'
BRIGHT_CYAN=$'\e[96m'
BRIGHT_WHITE=$'\e[97m'

# Background colors
BG_BLACK=$'\e[40m'
BG_RED=$'\e[41m'
BG_GREEN=$'\e[42m'
BG_YELLOW=$'\e[43m'
BG_BLUE=$'\e[44m'
BG_MAGENTA=$'\e[45m'
BG_CYAN=$'\e[46m'
BG_WHITE=$'\e[47m'

# Text styles
BOLD=$'\e[1m'
DIM=$'\e[2m'
ITALIC=$'\e[3m'
UNDERLINE=$'\e[4m'
BLINK=$'\e[5m'
REVERSE=$'\e[7m'
HIDDEN=$'\e[8m'
STRIKETHROUGH=$'\e[9m'

# Reset
RESET=$'\e[0m'

# Cyberpunk Neon Palette (256-color ANSI).
# The *_NUM variables are the single source of truth for the palette index;
# the escape strings are derived from them below, so each number is defined
# exactly once. Keep both public forms — callers pass either to gum.
NEON_PINK_NUM="201"
NEON_CYAN_NUM="51"
NEON_PURPLE_NUM="135"
NEON_YELLOW_NUM="226"
NEON_GREEN_NUM="118"
NEON_BLUE_NUM="33"
NEON_ORANGE_NUM="214"
NEON_RED_NUM="196"

# Derive the escape strings from the numeric palette indices.
NEON_PINK=$'\e[38;5;'"$NEON_PINK_NUM"'m'
NEON_CYAN=$'\e[38;5;'"$NEON_CYAN_NUM"'m'
NEON_PURPLE=$'\e[38;5;'"$NEON_PURPLE_NUM"'m'
NEON_YELLOW=$'\e[38;5;'"$NEON_YELLOW_NUM"'m'
NEON_GREEN=$'\e[38;5;'"$NEON_GREEN_NUM"'m'
NEON_BLUE=$'\e[38;5;'"$NEON_BLUE_NUM"'m'
NEON_ORANGE=$'\e[38;5;'"$NEON_ORANGE_NUM"'m'
NEON_RED=$'\e[38;5;'"$NEON_RED_NUM"'m'

# Basic ANSI Border Numbers (for gum style)
# Standard 0–7 ANSI palette indices. Used by ui/layout/base.sh so theme tweaks
# happen in one place instead of being scattered as bare numeric literals.
# (These are the basic-16 indices 0–7, distinct from the 256-color NEON_*_NUM
# indices above; the BLACK..WHITE escapes at the top use the 30–37 form.)
ANSI_BLACK_NUM="0"
ANSI_RED_NUM="1"
ANSI_GREEN_NUM="2"
ANSI_YELLOW_NUM="3"
ANSI_BLUE_NUM="4"
ANSI_MAGENTA_NUM="5"
ANSI_CYAN_NUM="6"
ANSI_WHITE_NUM="7"

# Helper function to colorize text
colorize() {
    local color="$1"
    shift
    printf '%b\n' "${color}$*${RESET}"
}
