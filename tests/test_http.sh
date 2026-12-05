#!/usr/bin/env bash
# test_http.sh - Unit tests for lib/core/sh/http.sh (net_get_json)
#
# Hermetic: a mock `curl` executable is placed first in PATH, so no network
# access is required. The mock honours -o (and the legacy --output-dir flag),
# writes CURL_MOCK_BODY to the output file, and reports CURL_MOCK_CODE (the
# value curl -w '%{http_code}' would print) on stdout.

# Get project directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Source test framework (already loaded by run_tests.sh; guard makes this a no-op)
source "$SCRIPT_DIR/framework.sh"

test_file_start "http.sh"

# Build a mock curl honoring -o (and the legacy --output-dir flag)
HTTP_MOCK_BIN="$(mktemp -d)"
cat >"$HTTP_MOCK_BIN/curl" <<'EOF'
#!/bin/bash
out=""
prev=""
for a in "$@"; do
    case "$prev" in
    -o) out="$a" ;;
    --output-dir) : ;;
    esac
    prev="$a"
done
# Optionally record the full argv so tests can assert on flags
if [[ -n "${CURL_MOCK_ARGS_FILE:-}" ]]; then
    printf '%s\n' "$@" >"$CURL_MOCK_ARGS_FILE"
fi
[[ -n "${CURL_MOCK_BODY:-}" && -n "$out" ]] && printf '%s' "$CURL_MOCK_BODY" >"$out"
printf '%s' "${CURL_MOCK_CODE:-200}"
EOF
chmod +x "$HTTP_MOCK_BIN/curl"

# Source the module under test (selective sourcing must be self-sufficient)
source "$PROJECT_DIR/lib/core/sh/http.sh"

# 1. API exists
assert_function_exists "net_get_json"

# 2. HTTP 200 -> body on stdout, rc 0
#    (exported so the mock curl child process can see the control values)
export CURL_MOCK_BODY='{"ok":true}'
res=$(PATH="$HTTP_MOCK_BIN:$PATH" net_get_json "https://example.invalid/data" </dev/null 2>/dev/null)
rc=$?
assert_eq 0 "$rc" "net_get_json returns 0 on HTTP 200"
# net_get_json pretty-prints via `jq .`; compare in canonical compact form
assert_eq '{"ok":true}' "$(jq -c . <<<"$res" 2>/dev/null)" "net_get_json returns the JSON body on success"
unset CURL_MOCK_BODY

# 3. HTTP 404 -> rc 1, error message carries the failing code.
#    The error path logs via log_error, which honours LOGGING_QUIET (the
#    dashboard tests set it true); under quiet logging the message goes to
#    the log file only, so pin console logging on for the duration of this
#    case.
_saved_quiet="${LOGGING_QUIET:-false}"
LOGGING_QUIET=false
export CURL_MOCK_CODE=404
res=$(PATH="$HTTP_MOCK_BIN:$PATH" net_get_json "https://example.invalid/missing" </dev/null 2>&1)
rc=$?
LOGGING_QUIET="$_saved_quiet"
unset _saved_quiet
assert_eq 1 "$rc" "net_get_json returns 1 on HTTP 404"
assert_contains "404" "$res" "net_get_json reports the failing HTTP code"
unset CURL_MOCK_CODE

# 3b. Any 2xx succeeds, not just 200 (e.g. 201 Created).
export CURL_MOCK_BODY='{"created":true}' CURL_MOCK_CODE=201
res=$(PATH="$HTTP_MOCK_BIN:$PATH" net_get_json "https://example.invalid/new" </dev/null 2>/dev/null)
rc=$?
assert_eq 0 "$rc" "net_get_json returns 0 on HTTP 201"
assert_eq '{"created":true}' "$(jq -c . <<<"$res" 2>/dev/null)" "net_get_json returns the body for non-200 2xx"
unset CURL_MOCK_BODY CURL_MOCK_CODE

# 3c. Timeouts are passed to curl, with env-overridable defaults.
#     (Exported so the mock curl child process can see it.)
export CURL_MOCK_ARGS_FILE="$HTTP_MOCK_BIN/args.txt"
res=$(PATH="$HTTP_MOCK_BIN:$PATH" net_get_json "https://example.invalid/data" </dev/null 2>/dev/null)
args=$(<"$CURL_MOCK_ARGS_FILE")
assert_contains $'--connect-timeout\n10' "$args" "default connect timeout is 10s"
assert_contains $'--max-time\n30' "$args" "default max timeout is 30s"
# Called directly (not in $(...)) so a leaked global would be visible here.
unset NET_GET_JSON_CONNECT_TIMEOUT NET_GET_JSON_TIMEOUT
saved_path=$PATH
PATH="$HTTP_MOCK_BIN:$PATH"
net_get_json "https://example.invalid/data" </dev/null >/dev/null 2>&1
PATH=$saved_path
assert_eq "" "${NET_GET_JSON_CONNECT_TIMEOUT:-}${NET_GET_JSON_TIMEOUT:-}" "timeout defaults do not leak into caller globals"
res=$(NET_GET_JSON_CONNECT_TIMEOUT=5 NET_GET_JSON_TIMEOUT=60 PATH="$HTTP_MOCK_BIN:$PATH" net_get_json "https://example.invalid/data" </dev/null 2>/dev/null)
args=$(<"$CURL_MOCK_ARGS_FILE")
assert_contains $'--connect-timeout\n5' "$args" "connect timeout is env-overridable"
assert_contains $'--max-time\n60' "$args" "max timeout is env-overridable"
unset CURL_MOCK_ARGS_FILE

# 4. curl missing -> clear error, rc 1
#    PATH in which curl cannot be found; all other commands stay reachable.
nc_path=$(test_path_without "$HTTP_MOCK_BIN" curl)
res=$(PATH="$nc_path" net_get_json "https://example.invalid/data" </dev/null 2>&1)
rc=$?
assert_eq 1 "$rc" "net_get_json returns 1 when curl is missing"
assert_contains "curl is required" "$res" "net_get_json reports the missing curl"

# 5. Full entry point still exposes net_get_json
entry_ok=1
bash -c "source '$PROJECT_DIR/funny_gums.sh' 2>/dev/null && declare -f net_get_json >/dev/null" || entry_ok=0
assert_eq 1 "$entry_ok" "entry point (funny_gums.sh) exposes net_get_json"

rm -rf "$HTTP_MOCK_BIN"
