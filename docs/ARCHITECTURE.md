# Architecture 🏛️

This document describes the system design, module relationships, and patterns used in Funny Gums.

## Directory Structure 📂

```text
funny_gums/
├── funny_gums.sh           # Main entry point (sources all modules)
├── lib/
│   ├── core/               # Tier 1: Foundation (No specialized deps)
│   │   ├── term/           # Colors, cursor, terminal capability
│   │   ├── text/           # Visual width, emoji processing
│   │   └── sh/             # Logging, sudo, dependency checking
│   │
│   ├── ui/                 # Tier 2: Visualization (Reusable widgets)
│   │   ├── layout/         # Core UI rendering, boxes, branding
│   │   ├── widgets/        # Gauges, tables, spinners, viewers
│   │   ├── interaction/    # Input, choose, confirm, fuzzy selection
│   │   └── domain/         # Storage & network visualization (presentation only)
│   │
│   ├── mod/                # Tier 3: Domain Modules (System specific)
│   │   ├── hw/             # CPU, RAM, Sensors, NVIDIA/AMD
│   │   ├── os/             # power, dmidecode, lspci, inxi
│   │   ├── storage/        # smartctl, hdparm, partition monitoring
│   │   └── net/            # network interface metrics
│   │
│   └── app/                # Application Layer
│       ├── dashboard.sh    # Step-based dashboard UI
│       └── runner.sh       # Script execution orchestration
```
├── tests/                  # Test files
│   ├── run_tests.sh        # Test runner
│   ├── framework.sh        # Test assertions
│   └── test_*.sh           # Individual test files
│
├── examples/               # Example scripts
│   ├── system_dashboard.sh
│   ├── csv_viewer.sh
│   ├── git_commit.sh
│   ├── markdown_preview.sh
│   └── openrgb_fix.sh
│
└── docs/                   # Documentation
    ├── README.md
    ├── GETTING-STARTED.md
    ├── ARCHITECTURE.md
    ├── EXAMPLES.md
    └── ROADMAP.md
```

## Module Dependency Chain

```
Level 0: lib/core/*           (no dependencies; exception: core/sh/http.sh uses
                               ui/widgets/progress.sh for its fetch spinner)
    │
    ├── Level 1: lib/ui/*     (depends on core/colors; lib/ui/domain/ also uses mod/os/base.sh for format_bytes)
    │
    ├── Level 1: lib/app/*     (depends on core/colors, cursor, spinner)
    │
    └── Level 2: lib/mod/*    (depends on core/colors for ANSI functions)
```

### Core Modules (Level 0)
No dependencies on other Funny Gums modules. Can be sourced independently.
The one exception is `core/sh/http.sh`: `net_get_json` shows a spinner while it
fetches, so it sources `ui/widgets/progress.sh` (and through it `gum_wrapper.sh`).

- `colors.sh` - ANSI color variables and `colorize()` helper
- `cursor.sh` - Terminal cursor manipulation
- `spinner.sh` - Spinner frame animations
- `logging.sh` - Structured logging via gum
- `sudo.sh` - Sudo credential management
- `terminal.sh` - Terminal capability detection (3-tier classification)
- `emoji_data.sh` - Emoji width tables, VS16/ZWJ detection
- `emoji_registry.sh` - VS16 emoji registry with automatic fallbacks
- `emojis.sh` - Semantic emoji constants (auto-adapts to terminal)
- `text.sh` - Visual width calculation, padding, truncation

### UI Modules (Level 1)
Depend on `core/colors.sh` for color support.

- `base.sh` - Styled boxes and messages
- `input.sh` - Interactive input dialogs
- `format.sh` - Text formatting and rendering
- `table.sh` - Tables and pagers
- `progress.sh` - Spinners and layout composition
- `gauge.sh` - Progress bars and gauges
- `domain/storage.sh` - Storage visualization (distinct from the `mod/storage/storage.sh` metrics module)
- `domain/network.sh` - Network interface visualization (distinct from the `mod/net/network.sh` metrics module)

### System Modules (Level 2)
Some depend on `core/colors.sh` for ANSI output.

- **Base:** `base.sh` (format_bytes), `inxi.sh` (caching)
- **Metrics:** `cpu.sh`, `memory.sh`, `storage.sh`, `gpu.sh`, `network.sh`
- **CLI Tools:** `sensors.sh`, `lspci.sh`, `smartctl.sh`, `nvidia.sh`, `amd.sh`, `hdparm.sh`, `dmidecode.sh`, `power.sh`

## Guard Pattern

Every module uses a guard pattern to prevent multiple sourcing:

```bash
#!/usr/bin/env bash
# module.sh - Module description
# shellcheck disable=SC2034

[[ -n "${_MODULE_SH_LOADED:-}" ]] && return 0
_MODULE_SH_LOADED=1

# Module code here...
```

This ensures:
- Modules can be sourced multiple times safely
- Dependencies resolve correctly
- No duplicate function definitions

## Loader Pattern

Domain directories have loader files that source all submodules:

```bash
# lib/ui/layout/ui.sh
[[ -n "${_UI_LOADED:-}" ]] && return 0
_UI_LOADED=1

_UI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "$_UI_DIR/base.sh"
source "$_UI_DIR/input.sh"
source "$_UI_DIR/format.sh"
# ... more modules
```

## Selective Sourcing

For performance, source only what you need:

```bash
# Just colors (very lightweight)
source lib/core/term/colors.sh

# All UI components
source lib/ui/layout/ui.sh

# Specific system module
source lib/mod/hw/cpu.sh

# All system modules
source lib/mod/os/system.sh

# Everything
source funny_gums.sh
```

## Function Naming Conventions

### Public Functions
- **Module-prefixed:** `ui_box()`, `dashboard_init()`, `spinner_set()`
- **Extended variants:** `ui_input_ext()`, `ui_write_ext()` (more options)

### Private/Helper Functions
- **Underscore prefix:** `_ui_build_bar()`, `_ui_threshold_color()`

### System Getters
- **get_* pattern:** `get_cpu_temp_live()`, `get_memory_usage_live()`
- **CLI tool prefixed:** `sensors_get_cpu_temp()`, `hdparm_get_model()`

## Variable Naming Conventions

### Global/Exported Variables
- **UPPER_SNAKE_CASE:** `LOG_FILE`, `VERBOSE`
- **Module prefix:** `SPINNER_IDX`, `RUNNER_CMD_PID`

### Local Variables
- **lower_snake_case:** `local temp_value`, `local bar_width`

## Path Resolution Pattern

Modules use portable path resolution to find their directory:

```bash
_MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$_MODULE_DIR/../core/term/colors.sh"
```

## Testing Pattern

Tests use the framework defined in `tests/framework.sh`:

```bash
#!/usr/bin/env bash
# test_module.sh - Unit tests for module.sh

test_file_start "module.sh"

source "$PROJECT_DIR/lib/path/module.sh"

# Test guard variable
assert_var_defined "_MODULE_LOADED"

# Test functions exist
assert_function_exists "module_function"

# Test function behavior
result=$(module_function "input")
assert_eq "expected" "$result" "Description of test"
```

## Adding New Modules

### To an Existing Domain

1. Create `lib/domain/newmodule.sh` with guard pattern
2. Add functions with appropriate prefix
3. Add `source` line to `lib/domain/domain.sh` loader
4. Create `tests/test_newmodule.sh`

### New Domain

1. Create `lib/newdomain/` directory
2. Create `lib/newdomain/newdomain.sh` loader
3. Create submodules with guard patterns
4. Add `source` line to `funny_gums.sh`
5. Create tests

## Error Handling

Functions follow these conventions:

- Return empty string on failure (not error text)
- Return `-` for missing/unavailable fields in combined output
- Use availability checks before calling tools: `tool_available || return 1`
- Silent failure for optional features

## Terminal-Aware Emoji System

The library includes a sophisticated emoji degradation system that ensures proper display across different terminal emulators.

### The VS16 Problem

VS16 (Variation Selector 16, U+FE0F) causes alignment issues in some terminals:

```
Problem in VTE terminals (GNOME Terminal, Tilix):
┌─────────────────────────────────────────┐
│  ⚠️ Warning message                      │  <- Border misaligned!
│  ✅ Success message                      │
└─────────────────────────────────────────┘
```

**Why it happens:**
- `gum` uses Go's `runewidth` library which calculates VS16 emoji width as **1**
- VTE terminals display VS16 emojis at width **2**
- This 1-character mismatch causes frame borders to shift

### 3-Tier Solution

The library detects terminal capability and selects appropriate emojis:

```
┌─────────────┬────────────────────────────────┬─────────────────────┐
│ Tier        │ Terminals                      │ Emoji Handling      │
├─────────────┼────────────────────────────────┼─────────────────────┤
│ full        │ Kitty, WezTerm, Ghostty,       │ Full VS16 support   │
│             │ iTerm, Alacritty, Win Terminal │                     │
├─────────────┼────────────────────────────────┼─────────────────────┤
│ compatible  │ GNOME Terminal, Tilix,         │ Colorful fallbacks  │
│             │ Terminator (VTE-based)         │ (no VS16)           │
├─────────────┼────────────────────────────────┼─────────────────────┤
│ legacy      │ xterm, TTY, older terminals    │ Text fallbacks      │
└─────────────┴────────────────────────────────┴─────────────────────┘
```

### Emoji Flow

```
┌──────────────────────────────────────────────────────────────────┐
│  Script uses: $EMOJI_WARNING                                     │
│                    │                                             │
│                    ▼                                             │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │  emoji_registry.sh detects TERMINAL_CAPABILITY          │    │
│  └─────────────────────────────────────────────────────────┘    │
│                    │                                             │
│       ┌───────────┼───────────┐                                 │
│       ▼           ▼           ▼                                 │
│   ┌───────┐  ┌─────────┐  ┌────────┐                           │
│   │ full  │  │compatible│  │ legacy │                           │
│   │  ⚠️   │  │   🟡    │  │  [!]   │                           │
│   └───────┘  └─────────┘  └────────┘                           │
└──────────────────────────────────────────────────────────────────┘
```

### Semantic Fallbacks

VS16 emojis map to semantically similar colorful alternatives:

| Original | Compatible | Legacy | Semantic Meaning |
|----------|------------|--------|------------------|
| ⚠️ | 🟡 | `[!]` | Warning/caution (yellow) |
| ⚙️ | 🔧 | `[*]` | Settings/config |
| 🌡️ | 🔥 | `[T]` | Temperature/heat |
| 🖥️ | 💻 | `[S]` | Computer/server |
| ⏸️ | 🟠 | `\|\|` | Paused/waiting |
| 🗑️ | ❌ | `[X]` | Delete/remove |

### Best Practices for Scripts

**Use emoji variables, not hardcoded emojis:**

```bash
# Good - adapts to terminal
echo "$EMOJI_WARNING Configuration missing"
dashboard_add_step "$EMOJI_CPU" "Initialize CPU"

# Bad - may cause alignment issues in VTE
echo "⚙️ Processing..."
```

**For custom emojis, use the registry:**

```bash
# Get emoji appropriate for current terminal
icon=$(emoji "WARNING")

# Or check terminal capability
if [[ "$TERMINAL_CAPABILITY" == "full" ]]; then
    echo "Using fancy ZWJ emoji: 👨‍💻"
fi
```
