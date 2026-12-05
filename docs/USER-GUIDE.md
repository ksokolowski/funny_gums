# User Guide

Welcome to the comprehensive User Guide for Funny Gums. This document covers everything from foundational utilities to advanced system monitoring and UI components.

## Table of Contents

- [1. Core Utilities (Foundational)](#1-core-utilities-foundational)
  - [1.1 Terminal & Appearance](#11-terminal--appearance)
  - [1.2 Text & Emojis](#12-text--emojis)
  - [1.3 Shell Utilities](#13-shell-utilities)
- [2. UI Components (Visualization)](#2-ui-components-visualization)
  - [2.1 Layout & Branding](#21-layout--branding)
  - [2.2 Reusable Widgets](#22-reusable-widgets)
  - [2.3 User Interaction](#23-user-interaction)
  - [2.4 Domain Visualization](#24-domain-visualization)
- [3. System Modules (Monitoring)](#3-system-modules-monitoring)
  - [3.1 Hardware Metrics](#31-hardware-metrics)
  - [3.2 Operating System & BIOS](#32-operating-system--bios)
  - [3.3 Storage & Drives](#33-storage--drives)
  - [3.4 Networking](#34-networking)
- [4. Application Layer (Orchestration)](#4-application-layer-orchestration)
  - [4.1 Dashboard](#41-dashboard)
  - [4.2 Runner](#42-runner)

---

## 1. Core Utilities (Foundational)

The Core modules provide the essential foundation for any script: terminal handling, text processing, and basic shell utilities.

### 1.1 Terminal & Appearance (`lib/core/term/`)

#### Colors (`colors.sh`) 🎨
ANSI color definitions and helper functions.

```bash
source lib/core/term/colors.sh
```

| Type | Variables | Example Output |
|------|-----------|----------------|
| **Standard** | `$RED`, `$GREEN`, `$YELLOW`, `$BLUE` | `colorize "$RED" "Stop"` |
| **Bright** | `$BRIGHT_RED`, `$BRIGHT_GREEN` | `colorize "$BRIGHT_GREEN" "Go"` |
| **Neon** | `$NEON_PINK`, `$NEON_CYAN`, `$NEON_PURPLE` | `colorize "$NEON_PINK" "Vibrant"` |

#### Cursor Control (`cursor.sh`) 🖱️
Functions for terminal cursor manipulation.

```bash
source lib/core/term/cursor.sh
```

**Common Visual Actions:**
- `cursor_hide` / `cursor_show`: 👁️ Toggle visibility.
- `cursor_save` / `cursor_restore`: 💾 Save/load position.
- `clear_line`: 🧹 Clear the current row.

#### Terminal Detection (`terminal.sh`) 🖥️
Capability detection for the 3-tier emoji system.

```bash
source lib/core/term/terminal.sh
```

**Tier Support:**
- **Tier 1 (Full)**: ⚙️ `full` (Kitty, WezTerm, Ghostty)
- **Tier 2 (Compatible)**: 🔧 `compatible` (GNOME Terminal, VTE)
- **Tier 3 (Legacy)**: `[*]` `legacy` (xterm, TTY)

### 1.2 Text & Emojis (`lib/core/text/`)

#### Visual Width (`text.sh`) 📏
Core logic for calculating display width, handling emojis and CJK characters.

```bash
source lib/core/text/text.sh
```

> **Locale note:** width math counts *characters*, not bytes, so it assumes a
> UTF-8 locale. Under `C`/`POSIX`, multi-byte characters are split and widths
> come out wrong — the library prints a one-time warning on stderr when
> `text.sh` is sourced under such a locale. Set the locale *before* sourcing,
> e.g. `LC_ALL=C.UTF-8` (or any UTF-8 locale).

**Visual Mockup (Padding/Truncation):**
```text
Input: "✅ Done" (Width 15)
Buffer: [✅ Done       ]
```

#### Emoji System (`emojis.sh`, `emoji_registry.sh`) 🎭
Terminal-aware semantic emoji constants.

```bash
source lib/core/text/emojis.sh
```

**Semantic Constants:**
| Logic | Full Tier | Compatible | Legacy |
|-------|-----------|------------|--------|
| **Success** | ✅ | ✅ | `[OK]` |
| **Failure** | ❌ | ❌ | `[FAIL]` |
| **Warning** | ⚠️ | 🟡 | `[!]` |
| **CPU** | ⚙️ | 🔧 | `[*]` |
| **Temp** | 🌡️ | 🔥 | `[T]` |

### 1.3 Shell Utilities (`lib/core/sh/`)

#### Logging (`logging.sh`) 📝
Structured logging with support for log files and verbosity.

```bash
source lib/core/sh/logging.sh
```

**Log Format Exhibit:**
```text
2024-05-20 12:00:00 [INFO]  Started process...
2024-05-20 12:00:01 [DEBUG] Checking dependencies...
2024-05-20 12:00:02 [ERROR] Connection failed: timeout
```

#### Sudo Management (`sudo.sh`) 🛡️
Helpers for authentication and credential keep-alive.

```bash
source lib/core/sh/sudo.sh
```

#### HTTP & API (`http.sh`) 🌐
Optional extension for simple API interactions using `curl`.

Provides `net_get_json <url>`: fetches a URL with a spinner and prints the
pretty-printed JSON body (raw body if `jq` is absent) for any **2xx** response.
Returns 1 on any failure (non-2xx status, timeout, `curl` missing).

Timeouts are env-overridable (seconds):

| Variable | Default | Meaning |
|----------|---------|---------|
| `NET_GET_JSON_CONNECT_TIMEOUT` | `10` | TCP connect timeout |
| `NET_GET_JSON_TIMEOUT` | `30` | total transfer timeout |

---

## 2. UI Components (Visualization)

Funny Gums provides a high-level UI system for building terminal interfaces, powered by [gum](https://github.com/charmbracelet/gum).

### 2.1 Layout & Branding (`lib/ui/layout/`)

#### Base Components (`base.sh`) 📦
Styled boxes and standard messages.

```bash
source lib/ui/layout/base.sh
```

**Visual Mockup (Box):**
```text
╭─────── Title ───────╮
│                     │
│  Content goes here  │
│                     │
╰─────────────────────╯
```

**Semantic Alerts:**
- `ui_success`: 🟢 Success message.
- `ui_error`: 🔴 Error message.
- `ui_warn`: 🟡 Warning message.
- `ui_info`: 🔵 Info message.

#### Formatting (`format.sh`) 📄
Rendering markdown and code snippets using standard terminal styles.

### 2.2 Reusable Widgets (`lib/ui/widgets/`)

#### Gauges & Bars (`gauge.sh`) 📊
Horizontal progress indicators with threshold coloring.

```bash
source lib/ui/widgets/gauge.sh
```

**Component Mockups:**
| Widget | Visual Representation | Key Function |
|--------|-----------------------|--------------|
| **Gauge** | `RAM [████████░░░] 72%` | `ui_gauge` |
| **Status** | `● OK` / `● CRIT` | `ui_status` |
| **V-Bar** | `█` `▆` `▄` `▂` ` ` | `ui_vbar` |

#### Progress & Composition (`progress.sh`) 🏗️
Handling long-running tasks and joining UI elements.

#### Spinners (`spinner.sh`) ⏳
Advanced spinner presets for interactive feedback.

| Presets | Visual Frames |
|---------|---------------|
| **DOTS** | `⠋` `⠙` `⠹` `⠸` `⠼` `⠴` `⠦` `⠧` `⠇` `⠏` |
| **GLOBE** | `🌍` `🌎` `🌏` |
| **MOON** | `🌑` `🌒` `🌓` `🌔` `🌕` `🌖` `🌗` `🌘` |
| **CLOCK** | `🕛` `🕒` `🕕` `🕘` |

#### Tables & Viewers (`table.sh`, `viewer.sh`) 📋
Interactive tables and scrollable text viewers.

### 2.3 User Interaction (`lib/ui/interaction/`)

#### Inputs & Selection (`input.sh`) ⌨️
Gathering information from the user with interactive prompts.

**Interaction Patterns:**
- `ui_confirm`: `Are you sure? [y/N]`
- `ui_choose`: Interactive list selection.
- `ui_input`: Single-line text prompt.

#### Fuzzy Selection (`fzf.sh`) 🔍
Advanced selection using `fzf`. (Optional extension)

### 2.4 Domain Visualization (`lib/ui/domain/`)

Presentation-only components for the storage and network domains. These render
data you supply — they do **not** read the hardware themselves, so they stay in
the UI tier and depend only on core colors + the gauge widget (not on the
`lib/mod/` data modules). They were relocated here from `lib/mod/*/ui.sh` in
v1.2; the old paths still work as shims.

#### Storage Visualization (`storage.sh`) 💾
Partition bars, drive layout, and filesystem legend.

```bash
source lib/ui/domain/storage.sh
```

- `ui_partition_bar <total> <width> "size|color" ...` — proportional partition bar.
- `ui_drive_layout "model" "size" "type" <total_bytes> <width> <partitions...>` — a full drive block with bar + per-partition lines.
- `ui_fs_legend` — filesystem color legend.

#### Network Visualization (`network.sh`) 📶
Interface status lines, type icons, and a WiFi signal bar.

```bash
source lib/ui/domain/network.sh
```

- `ui_net_status "up|down|no-driver"` — colored status indicator.
- `ui_net_interface_line "iface" "type" "state" "speed" "ip" "model"` — a compact interface row.
- `ui_wifi_signal <percent> [width]` — WiFi strength bar.

---

## 3. System Modules (Monitoring)

System modules provide hardware monitoring and metrics collection. They are organized by domain and rely on various command-line tools.

### 3.1 Hardware Metrics (`lib/mod/hw/`) ⚙️

#### CPU & Thermal (`cpu.sh`, `sensors.sh`) 🌡️
Monitoring processor usage and temperatures.

| Metric | Source Function | Typical Output |
|--------|-----------------|----------------|
| **Usage** | `get_cpu_usage_live` | `15` (%) |
| **Temp** | `get_cpu_temp_live` | `48` (°C) |

#### Graphics (`gpu.sh`, `nvidia.sh`, `amd.sh`) 🎮
GPU metrics for NVIDIA and AMD hardware.

#### GPU Power Connectors (`astral.sh`) 🔌
Per-pin 12VHPWR monitoring (current, voltage, balance, connector power) read from
the [astral-hwmon](https://github.com/ksokolowski/astral-hwmon) driver. Degrades
cleanly when the driver is not loaded.

```bash
astral_find_hwmon              # Discover the hwmon node ("" if absent)
astral_available               # 0/1 — is the driver present?
astral_get_pin_current_ma <n>  # Per-pin current (mA)
astral_get_connector_power_w   # Total connector power (W)
astral_get_balance_pct         # Min-pin / max-pin balance (%)
```

#### Memory (`memory.sh`) 🧠
RAM and Swap statistics.

### 3.2 Operating System & BIOS (`lib/mod/os/`) 🐧

#### System Info (`system.sh`, `dmidecode.sh`) ℹ️
Aggregator module and BIOS/Motherboard queries.

#### Integration (`inxi.sh`, `lspci.sh`) 🔍
Hardware identification and caching wrappers.

#### Power (`power.sh`) 🔋
Battery and AC power status via `acpi` / `upower` (optional tools).

#### Common Utilities (`base.sh`) 🔧
Shared helpers, e.g. `format_bytes 1234567890` → `1.2 GiB` (also `format_kb`).

### 3.3 Storage & Drives (`lib/mod/storage/`) 💾

#### Metrics & Health (`storage.sh`, `smartctl.sh`) 🏥
Disk usage and drive health.

**Drive Visualization:**
```text
[NVMe] Samsung SSD 980 PRO 1TB
├─ / (ext4)    [██████░░░░] 60%
└─ /home (xfs) [██████████] 100%
```

#### Storage UI → see [2.4](#24-domain-visualization) 🖼️
Disk-layout visualization (`ui_drive_layout`, `ui_partition_bar`) now lives in the UI tier at `lib/ui/domain/storage.sh`. `lib/mod/storage/ui.sh` remains as a shim.

### 3.4 Networking (`lib/mod/net/`) 📶

#### Metrics (`network.sh`) 🌐
Interface status, MAC/IP addresses. Presentation (`ui_net_*`, `ui_wifi_signal`) now lives in the UI tier at `lib/ui/domain/network.sh` (see [2.4](#24-domain-visualization)); `lib/mod/net/ui.sh` remains as a shim.

**Interface Status Icons:**
- 🟢 `up`: Connected and active.
- 🔴 `down`: Disconnected.
- 🟡 `no-driver`: Hardware detected but no driver loaded.

---

## 4. Application Layer (Orchestration)

The `lib/app/` tier is the top of the stack: it draws a multi-step progress
dashboard and runs commands against it. It depends on the core + UI tiers
(cursor, spinner, colors) — not on any `lib/mod/` data module.

### 4.1 Dashboard (`lib/app/dashboard.sh`) 📊
A step-based progress dashboard with in-place redraws. Steps show a spinner while
running, then a ✅ / ❌ marker; a progress bar tracks the whole run.

```bash
source lib/app/dashboard.sh
```

| Function | Purpose |
|----------|---------|
| `dashboard_init [title] [icon]` | Set title (default icon 🔧; pass `""` to suppress) |
| `dashboard_add_step "desc"` | Append a step to the list |
| `dashboard_enable_step idx true\|false` | Enable/disable a step |
| `dashboard_enabled_count` | Count of enabled steps |
| `dashboard_draw` | Render the full dashboard |
| `dashboard_step_start idx` | Mark a step running + redraw |
| `dashboard_step_done idx [success]` | Mark a step done/failed + redraw |
| `dashboard_step_skip idx` | Mark a step skipped |
| `dashboard_has_failure` | 0 if any step failed |
| `dashboard_cleanup` | Release the terminal (add to your `EXIT` trap) |

Tunable globals (set before `dashboard_init`): `DASHBOARD_WIDTH`,
`DASHBOARD_BORDER_COLOR`, `DASHBOARD_PROGRESS_COLOR`, `DASHBOARD_TITLE_ICON`,
`DASHBOARD_QUIET`.

### 4.2 Runner (`lib/app/runner.sh`) 🏃
Runs a command with the spinner animating and the dashboard updating in place,
capturing output to `LOG_FILE` and preserving the caller's INT/TERM handlers.

```bash
source lib/app/runner.sh
```

| Function | Purpose |
|----------|---------|
| `runner_exec idx cmd [args...]` | Run one step (struct — bypasses shell parsing) |
| `runner_exec_all "cmd1" "cmd2" ...` | Run steps from command strings (each parsed by `bash -c`) |
| `runner_cleanup` | Kill the in-flight step (add to your `INT`/`TERM`/`EXIT` trap) |

### Putting it together

```bash
source lib/funny_gums.sh        # or source the specific modules above

dashboard_init "Deploy" "🚀"
dashboard_add_step "Validate config"
dashboard_add_step "Restart service"
dashboard_enable_step 1 false   # optional: skip the second step

cursor_hide
trap 'cursor_show; runner_cleanup; dashboard_cleanup' EXIT

for i in 0 1; do
    runner_exec "$i" my_command --flag value
done

if dashboard_has_failure; then
    ui_error "Some steps failed"
fi
```

> **Note:** `runner_exec`/`runner_exec_all` execute commands exactly as powerful
> as `eval` — safe for literal commands in your own script, but don't pass raw
> user input without quoting (see `runner_exec_all`'s doc comment).
