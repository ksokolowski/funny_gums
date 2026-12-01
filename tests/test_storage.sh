#!/usr/bin/env bash
# test_storage.sh - Unit tests for lib/mod/storage/storage.sh (get_physical_drives)

# Get project directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Source test framework (already loaded by run_tests.sh; guard makes this a no-op)
source "$SCRIPT_DIR/framework.sh"

test_file_start "storage.sh"

# Mock lsblk command (get_physical_drives consumes the -J JSON branch)
lsblk() {
    # Check if JSON output requested
    if [[ "$*" == *"-J"* ]]; then
        cat <<EOF
{
   "blockdevices": [
      {"name":"sda", "size":500107862016, "model":"Samsung SSD 860", "rota":false, "tran":"sata", "type":"disk"},
      {"name":"nvme0n1", "size":1000204886016, "model":"Samsung SSD 970 EVO", "rota":false, "tran":"nvme", "type":"disk"},
      {"name":"sr0", "size":1073741312, "model":"DVD-ROM", "rota":true, "tran":"sata", "type":"rom"},
      {"name":"zram0", "size":4294967296, "model":null, "rota":false, "tran":null, "type":"disk"},
      {"name":"loop0", "size":104857600, "model":null, "rota":false, "tran":null, "type":"loop"}
   ]
}
EOF
    else
        # Fallback for non-JSON calls if any
        command lsblk "$@"
    fi
}

# Source library under test
source "$PROJECT_DIR/lib/mod/storage/storage.sh"

drives=$(get_physical_drives)

# 1. Should identify sda as SSD
assert_contains "sda|500107862016|Samsung SSD 860|ssd" "$drives" "identifies sda as an SSD"

# 2. Should identify nvme0n1 as nvme
assert_contains "nvme0n1|1000204886016|Samsung SSD 970 EVO|nvme" "$drives" "identifies nvme0n1 as NVMe"

# 3. Should NOT include sr0 (rom)
has_rom=0
[[ "$drives" == *"sr0"* ]] && has_rom=1
assert_eq 0 "$has_rom" "excludes ROM devices (no sr0)"

# 4. Should NOT include loop0
has_loop=0
[[ "$drives" == *"loop0"* ]] && has_loop=1
assert_eq 0 "$has_loop" "excludes loop devices (no loop0)"

# 5. BUG FIX VERIFICATION: Should NOT include zram0
has_zram=0
[[ "$drives" == *"zram0"* ]] && has_zram=1
assert_eq 0 "$has_zram" "excludes zram devices (no zram0)"

# The test files are sourced into one shared shell — drop the mock so later
# files (and the caller) see the real lsblk again.
unset -f lsblk
