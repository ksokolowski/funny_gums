#!/usr/bin/env bash
# http.sh - HTTP client wrapper using curl + gum spin + jq
# shellcheck disable=SC2034,SC2155

[[ -n "${_EXT_HTTP_LOADED:-}" ]] && return 0
_EXT_HTTP_LOADED=1

# Source core dependencies
# progress.sh provides ui_spin_type (used by net_get_json); spinner.sh is
# sourced transitively but is listed explicitly since it is the animation
# primitive. logging.sh provides log_error.
_EXT_HTTP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$_EXT_HTTP_DIR/../../ui/widgets/spinner.sh"
source "$_EXT_HTTP_DIR/../../ui/widgets/progress.sh"
source "$_EXT_HTTP_DIR/logging.sh"

#######################################
# Fetch JSON data with spinner
# Usage: net_get_json "https://api.example.com/data"
#
# Timeouts (seconds, overridable via environment):
#   NET_GET_JSON_CONNECT_TIMEOUT  TCP connect timeout (default 10)
#   NET_GET_JSON_TIMEOUT          total transfer timeout (default 30)
#
# Returns:
#   JSON content on stdout for any 2xx status
#   Returns 1 on failure (non-2xx status, timeout, or curl missing)
#######################################
net_get_json() {
    local url="$1"
    local http_code

    # Needs curl
    if ! command -v curl &>/dev/null; then
        echo "Error: curl is required for net_get_json" >&2
        return 1
    fi

    local tmp_body tmp_status
    tmp_body=$(mktemp)
    tmp_status=$(mktemp)

    # Cleanup temp files on exit from this function
    # shellcheck disable=SC2064
    trap "rm -f '$tmp_body' '$tmp_status'" RETURN

    # Timeouts guard against hung servers; without them a dead endpoint blocks
    # the caller forever. Defaults are conservative; override via environment.
    # Read into locals so the defaults don't leak into the caller's globals.
    local connect_timeout="${NET_GET_JSON_CONNECT_TIMEOUT:-10}"
    local max_time="${NET_GET_JSON_TIMEOUT:-30}"

    # Run curl with spinner — pass URL as argument, not embedded in string
    if ! ui_spin_type globe "Fetching data from ${url}..." \
        curl -s --connect-timeout "$connect_timeout" --max-time "$max_time" \
        -w '%{http_code}' -o "$tmp_body" "$url" >"$tmp_status" 2>/dev/null; then
        log_error "Failed to execute fetch command"
        return 1
    fi

    http_code=$(cat "$tmp_status" 2>/dev/null)

    # Any 2xx is a success (201 Created, 204 No Content, etc.), not just 200.
    if [[ "$http_code" =~ ^2[0-9][0-9]$ ]]; then
        if command -v jq &>/dev/null; then
            jq . "$tmp_body"
        else
            cat "$tmp_body"
        fi
        return 0
    else
        log_error "HTTP Request failed. Code: $http_code"
        return 1
    fi
}
