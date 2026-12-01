#!/usr/bin/env bash
# net/ui.sh - Back-compat shim
#
# The network domain-UI module moved to lib/ui/domain/network.sh in v1.2 (so the
# UI tier no longer depends on the mod/ tier). This shim keeps existing
# selective-sourcing of this path working:
#   source lib/mod/net/ui.sh
# New code should source lib/ui/domain/network.sh directly.
# shellcheck disable=SC1091

[[ -n "${_UI_NETWORK_LOADED:-}" ]] && return 0
_MOD_NET_UI_SHIM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$_MOD_NET_UI_SHIM_DIR/../../ui/domain/network.sh"
