#!/usr/bin/env bash
# storage/ui.sh - Back-compat shim
#
# The storage domain-UI module moved to lib/ui/domain/storage.sh in v1.2 (so the
# UI tier no longer depends on the mod/ tier). This shim keeps existing
# selective-sourcing of this path working:
#   source lib/mod/storage/ui.sh
# New code should source lib/ui/domain/storage.sh directly.
# shellcheck disable=SC1091

[[ -n "${_UI_STORAGE_LOADED:-}" ]] && return 0
_MOD_STORAGE_UI_SHIM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$_MOD_STORAGE_UI_SHIM_DIR/../../ui/domain/storage.sh"
