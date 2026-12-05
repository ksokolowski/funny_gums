# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.3.0] - 2026-12-05

### Added
- **lib/core/text/text.sh**: One-time stderr warning, at source time, when the shell's locale is not UTF-8 (`LC_ALL=C`/`POSIX` splits multi-byte characters, so emoji/wide widths come out wrong). Detection is pure bash (no `locale` fork) and runs in the caller's shell, so it fires exactly once even though `visual_width` is normally called inside `$(...)`. Documented in USER-GUIDE §1.2.
- **lib/core/sh/http.sh**: `net_get_json` timeout guards, env-overridable: `NET_GET_JSON_CONNECT_TIMEOUT` (default 10 s) and `NET_GET_JSON_TIMEOUT` (default 30 s). Without them a hung server blocked the caller indefinitely. Documented in USER-GUIDE §1.3.
- **tests/**: Skip semantics of `dashboard_step_skip` pinned in `test_dashboard.sh` (skips leave the enabled set/denominator; the completed counter is untouched — intended behaviour, now regression-guarded). `test_http.sh` extended for 2xx acceptance and timeout flags (mock curl records its argv); `test_text.sh` extended for the locale warning (warns exactly once under `LC_ALL=C` across repeated `$(...)` calls, quiet under UTF-8), for `strip_ansi`/`visual_width` agreeing on ANSI edge cases (shared scanner), and for `-n`/`-e` text round-tripping. `test_emojis.sh` guards that `emojis.sh` never redefines a registry-managed name and that deprecated `_VS` aliases follow their target's tier.

### Changed
- **lib/core/sh/http.sh**: `net_get_json` now treats **any 2xx** as success (previously only the exact code 200), so 201/204-style responses no longer fail.
- **lib/ + printf portability**: Replaced `echo -e` with `printf '%b\n'` at every runtime call site (dashboard, gum_wrapper, colors, format, ui/domain/storage). `echo -e` is not portable across shells/`echo` implementations; `printf` is.
- **lib/core/text/text.sh**: All ANSI/CSI escape parsing now flows through one primitive (`_ansi_advance_past_escape`) shared by `strip_ansi` (and friends, via `_ansi_strip_to_var`) and `visual_width` — the two remaining copies of the state machine could only diverge, now they can't. The multi-character emoji scan length is derived from the lookup table (`_EMOJI_MAX_KEY_LEN`, computed at source time in emoji_data.sh) instead of a hardcoded `11`.
- **lib/core/text/emoji_data.sh**: Single source of truth for the zero-width/joiner codepoints (`CP_VS16`/`CP_VS15`/`CP_ZWJ`); text.sh and emoji_width_hybrid.sh compare against these instead of repeating `0xFE0F`-style literals.
- **lib/core/term/colors.sh**: The NEON escape strings are derived from the `NEON_*_NUM` indices — each palette number is now defined exactly once. Both public forms (`NEON_PINK` and `NEON_PINK_NUM`) are unchanged.
- **lib/app/dashboard.sh**: `dashboard_draw` reuses `dashboard_enabled_count` instead of repeating the enabled-loop inline; dropped dead `${VAR:-default}` fallbacks in `dashboard_init` (the variables are unconditionally set two lines earlier); documented the intended skip semantics of `dashboard_step_skip`.
- **lib/core/text/emojis.sh**, **emoji_registry.sh**: The registry is the single source of truth for capability-aware emojis. `emojis.sh` no longer hardcodes any of the 40 registry-managed names (they were dead: the registry re-export at the end of `emojis.sh` always overwrote them), and drops that trailing re-export. The registry derives its export list from the `_add_emoji` calls instead of a hand-maintained duplicate array; removed its unused `_VS16` constant.
- **lib/core/sh/http.sh**: Timeout defaults are read into locals instead of `:=`-assigned, so they no longer leak into the caller's globals; the success check matches exactly three digits (`^2[0-9][0-9]$`).
- **lib/core/sh/deps.sh**: `dep_suggest` header comment corrected — it returns 1 when the dependency is missing (by design, so callers can use it as a boolean check); the comment claimed 0.
- **docs/ROADMAP.md**: Documented the per-tier guard-variable conventions and why guard names are de-facto API (back-compat shims short-circuit on the target's guard var) — not to be renamed drive-by.

### Fixed
- **lib/core/text/emojis.sh**, **emoji_registry.sh**: Deprecated `_VS` aliases (`EMOJI_GEAR_VS`, `EMOJI_SUN_VS`, `EMOJI_THERMOMETER_VS`, …) were copied from hardcoded full-VS16 values before the registry's re-export ran, so legacy/compatible terminals got `⚙️` instead of `[*]`; they also went stale after re-detection + `_export_emoji_vars`. Aliases are now defined in the registry (`_EMOJI_DEPRECATED_ALIASES`) and refreshed on every export.
- **lib/core/text/text.sh**: `strip_ansi`, `truncate_visual` and friends returned an empty string for text such as `-n` or `-e` (`echo` took it as an option); they now print via `printf '%s\n'`.

### Removed
- **tests/debug_text.sh, tests/check_storage_fix.sh**: Scratch/debug scripts, unreferenced by the runner or CI; their coverage lives in `test_text.sh`/`test_storage.sh` (same precedent as the `test_logic.sh` removal in 1.2.0).

### Deprecated (planned for removal in 1.4.0)
- **lib/mod/net/ui.sh, lib/mod/storage/ui.sh**: Back-compat shims for the 1.2.0 relocation to `lib/ui/domain/`. Source the new paths directly.
- `EMOJI_*_VS` deprecated aliases (`EMOJI_GEAR_VS`, `EMOJI_WARNING_VS`, …; now defined in **lib/core/text/emoji_registry.sh**) and **lib/core/text/text.sh** `fix_vte_vs16()`/`fix_vs16_spacing()`: superseded by the registry/3-tier classification API.

## [1.2.0] - 2026-12-01

### Added
- **docs/USER-GUIDE.md**: New **Application Layer** section documenting the `lib/app/` tier (`dashboard.sh` orchestration API + `runner.sh` step execution, with a worked example). Added the previously-undocumented `astral.sh` (12VHPWR power) to the GPU section, `power.sh` and the `format_bytes` util to the OS section, and a **Domain Visualization** section (2.4) for the storage/network presentation modules.
- **tests/**: Coverage for previously-untested modules, all hermetic (mocked `curl`/`gum` executables on `PATH`, no network or TTY): `test_http.sh` (`net_get_json` 200/404/missing-curl paths), `test_emoji_width_hybrid.sh` (widths, dynamic cache, `clear_cache`), `test_fzf.sh` (`ui_fzf_select` fallback branch), `test_viewer.sh` (`ui_view_file` error path + gum fallback rendering), `test_terminal.sh` (3-tier capability detection across a controlled environment).
- **tests/test_storage.sh**: Reworked onto the `assert_*` framework (previously 5 manual `((TESTS_RUN++))` blocks), same mocked `lsblk` fixture, with the mock `unset -f`'d afterwards so the shared runner shell keeps the real `lsblk`.

### Changed
- **lib/ui/domain/**: Relocated the storage & network *visualization* modules from `lib/mod/storage/ui.sh` and `lib/mod/net/ui.sh` into the UI tier as `lib/ui/domain/storage.sh` and `lib/ui/domain/network.sh`, so the UI loader (`lib/ui/layout/ui.sh`) no longer sources the `mod/` data tier. The old paths remain as back-compat shims, so existing selective-sourcing (`source lib/mod/*/ui.sh`) keeps working. These modules are presentation-only (depend on core colors + the gauge widget; `storage.sh` additionally uses `mod/os/base.sh` for `format_bytes`) and never pull in the `smartctl`/`network` data modules. Structure docs (README, CLAUDE.md, ARCHITECTURE.md) updated to match.
- **funny_gums.sh**: Added `tput` to the entry-point core dependency gate (`dep_require_all`) so it agrees with `scripts/check_deps.sh` (both list it as core; `cursor.sh` uses it). **Note:** sourcing `funny_gums.sh` now fails fast where `tput` is missing (e.g. minimal Alpine images without `ncurses`); previously only the cursor show/hide calls broke. Install `ncurses` there, or source the individual modules you need.
- **tests/run_tests.sh**: shellcheck step now collects the `lib/` file list with `mapfile` and expands it quoted (`"${lib_scripts[@]}"`) instead of an unquoted `$(find ...)` word-splitting the path.
- **Makefile**: `lint` target now also checks `scripts/*.sh`.
- **CI (`test.yml`)**: Replaced stale `network-manager` package with `iproute2 acpi upower fzf` — the tools the modules actually wrap (`lib/mod/net/network.sh` uses `ip`, not `nmcli`; `os/power.sh` uses `acpi`/`upower`; `ui/interaction/fzf.sh` uses `fzf`).
- **scripts/check_deps.sh**: `EXT_DEPS` `nmcli` → `ip` (matches `network.sh`; `nmcli` is referenced nowhere in `lib/`).
- **README.md**: Test-count claim 440+ → 500+.
- **test_logic.sh** (root): Removed the 13-line scratch file (no shebang, duplicated the `_is_full_terminal` regex, invisible to the test runner); the terminal-detection logic it echoed is now properly covered by `tests/test_terminal.sh`.

### Fixed
- **lib/core/sh/http.sh**: `net_get_json` called `ui_spin_type` (defined in `ui/widgets/progress.sh`) without ever sourcing it — selective sourcing of `http.sh` alone broke `net_get_json` with `ui_spin_type: command not found`. Now sources `progress.sh` explicitly — a deliberate core→UI dependency, now documented as the one exception to the Level 0 rule in ARCHITECTURE.md and CLAUDE.md. Also dropped the redundant `--output-dir ""` curl flag.
- **progress.sh / table.sh / input.sh**: Guard pattern moved above the internal `source` lines so a second `source` short-circuits before re-sourcing dependencies (consistent with the rest of the library).
- **tests/test_nvidia_dashboard.sh**: Mocks `nvidia_available` too, so the test no longer depends on `nvidia-smi` being installed (it failed on CI runners without an NVIDIA driver).
- **examples/nvidia_dashboard.sh**: Marked executable, like the other examples.
- **tests/test_terminal.sh**: Saving and restoring the terminal environment now keeps each variable's export flag (`declare -p` instead of a `printf -v` re-assignment), and detection runs again at the end. Before this, `TERM` stayed set in the runner shell but was no longer exported to child processes (`gum`, `tput`) in later test files, and `TERMINAL_CAPABILITY` stayed at the last forced value (`compatible`).
- **tests/** (`test_fzf.sh`, `test_viewer.sh`, `test_http.sh`): Hiding a tool from `PATH` now uses a new `test_path_without` framework helper. It shadows only the hidden command, instead of dropping its whole directory (usually all of `/usr/bin`) from `PATH`.
- **lib/mod/{net,storage}/ui.sh** shims: The directory variable is now module-prefixed (`_MOD_NET_UI_SHIM_DIR` / `_MOD_STORAGE_UI_SHIM_DIR`); both shims used to share one generic `_SHIM_DIR` global.
- **tests/test_dashboard.sh**: Now calls `dashboard_cleanup` after its `dashboard_init` assertions, so the `LOGGING_QUIET=true` the dashboard sets no longer leaks into later test files sharing the runner shell (it made `log_error` write to the log file only, silently emptying captured stderr in downstream tests).

## [1.1.3] - 2026-09-13

### Added
- **lib/mod/hw/astral.sh**: New `lib/mod/hw/` module reading per-pin 12VHPWR sensors from the [astral-hwmon](https://github.com/ksokolowski/astral-hwmon) kernel driver (`currN_input` current in mA, `inN_input` voltage in mV). Provides discovery (`astral_find_hwmon`), per-pin readers, aggregates (total/max/balance/connector power) and status classifiers mirroring the driver's `astral-guard` thresholds (9.2 A warn / 9.5 A crit per pin, min pin ratio, voltage range). Discovered via the existing `SYSFS_HWMON_DIR` override convention; degrades cleanly when the driver is absent. Loaded from `lib/mod/hw/gpu.sh` alongside nvidia/amd. Covered by `tests/test_astral.sh`.
- **lib/mod/hw/nvidia.sh**: `nvidia_get_metrics` fetches temp/util/vram/power/fan/clocks/name/driver in a single `nvidia-smi --query-gpu` call instead of per-field processes. Covered by extended `tests/test_nvidia.sh`.
- **examples/nvidia_dashboard.sh**: New single-screen dashboard for NVIDIA cards, with dedicated 12VHPWR connector panel showing per-pin current/voltage bars, totals, pin balance and connector power from the astral-hwmon driver. Full in-place redraw every second (same composed-layout technique as the system dashboard), `a`/`r`/`q` keys, degrades to a GPU-only view when the astral driver is not loaded. Covered by `tests/test_nvidia_dashboard.sh`.

### Fixed
- **examples/system_dashboard.sh**: Composed-layout sensor bar now tracks its real terminal row (`SENSOR_BAR_ROW`, measured from the emitted lines) instead of assuming a hardcoded `TERM_ROWS - 4` offset. Auto-refresh previously painted a duplicate sensor bar over the page body whenever the bar's actual row drifted from that assumption. Regression coverage added in `tests/test_dashboard_parallel.sh`.

## [1.1.2] - 2026-09-13

### Fixed
- **runner.sh**: `runner_exec` now saves and restores the caller's pre-existing INT/TERM signal dispositions instead of wiping them with `trap -` after each step. Fixes a silent bug where a caller's own cleanup handler would be permanently lost after the first step.
- **format.sh**: `ui_version_check` now gracefully passes when gum is a dev build that doesn't report a parseable semver version (e.g. "version unknown (built from source)") instead of failing hard.

### Changed
- **examples/README.md**: Corrected stale `lib/ext/*` module paths to their current locations.
- **CI**: `actions/checkout@v4` → `@v7` (Node 24 runtime, safer `pull_request_target` defaults).

## [1.1.1] - 2026-05-17

### Added
- **logging.sh**: `LOGGING_QUIET` contract. When set to `true`, all `log_*` functions write to `LOG_FILE` only — no `tee` to stdout. Lets TUI components own the terminal without log lines desynchronising cursor accounting. `dashboard_init` toggles it automatically; new `dashboard_cleanup` restores prior state and is recommended in the EXIT trap alongside `cursor_show` / `runner_cleanup`.
- **tests/test_strict_mode.sh**: Smoke test that loads the full library under `set -uo pipefail` and exercises a representative slice of the public API (every `NEON_*_NUM` and `EMOJI_*` the bundled examples touch, plus dashboard state machine and pure helpers). Catches the class of unbound-variable regression that `NEON_RED_NUM` slipped through.
- **tests/test_deps.sh**: First unit tests for `deps.sh`, including the standalone-bootstrap path.
- **colors.sh**: `ANSI_<COLOR>_NUM` constants (BLACK..WHITE = 0..7) mirroring the existing `NEON_*_NUM` pattern. `ui/layout/base.sh` now uses the named constants instead of bare numeric literals.
- **dashboard.sh**: `DASHBOARD_TITLE_ICON` global + optional second argument to `dashboard_init` for replacing or suppressing the hardcoded 🔧 prefix. Default behaviour unchanged.
- **dashboard.sh**: `DASHBOARD_PADDING_TOP` / `DASHBOARD_PADDING_LEFT` plus internal `_dashboard_steps_start` / `_dashboard_spinner_col` helpers. The frame padding fed to gum, the first-step row offset, and the spinner glyph column are now derived from one set of inputs; bumping the padding can no longer silently move the spinner off-glyph.
- **sudo.sh**: `sudo_auth_styled [width]` / `sudo_setup_styled [keepalive] [width]` now accept width as an explicit argument. `SUDO_FRAME_WIDTH` is kept as a back-compat fallback.

### Fixed
- **colors.sh**: Added missing `NEON_RED_NUM`, `NEON_YELLOW_NUM`, `NEON_BLUE_NUM`, `NEON_ORANGE_NUM` 256-color index siblings. `examples/openrgb_fix.sh` aborted under `set -u` on the failure path because `NEON_RED_NUM` was undefined.
- **runner.sh + dashboard.sh**: The `tee`-to-stdout in `log_error` advanced the cursor below the dashboard between steps, desynchronising `dashboard_draw`'s `cursor_up`/`clear_to_end` arithmetic and leaving an orphan `╭──╮` top border on the next redraw whenever a step failed. Now solved generally via the `LOGGING_QUIET` contract (see Added).
- **deps.sh**: Standalone-bootstrap branch checked `$_DEPS_DIR/colors.sh` for existence, but `colors.sh` lives in `../term/`. The conditional `source` therefore never ran when `deps.sh` was loaded on its own. Path fixed.
- **tests/test_text.sh**: Removed three misplaced `strip_vs16` assertions from the `emoji_registry.sh` test section — `strip_vs16` is defined in `text.sh`, so the assertions only passed inside `make check` (where earlier test files happened to source `text.sh` first) and failed in isolation. Already-covered by the `text.sh` section.
- **funny_gums.sh** + **CLAUDE.md**: The loader sourced `lib/ui/widgets/spinner.sh` under the "Core modules (no dependencies)" block but the architecture doc claimed spinner is at Level 1. Reconciled: spinner is a leaf widget loaded early so the dashboard can depend on it.

### Changed
- **text.sh**: `strip_ansi`, `strlen_no_ansi`, `strlen_no_ansi_ref` consolidated onto a single `_ansi_strip_to_var` state machine. Previously each function inlined its own ESC-CSI scanner; diverging fixes was a matter of when. `strip_ansi` now also takes the no-ESC fast-path that the two `strlen` variants already had.
- **runner.sh**: `runner_exec_all` comment no longer claims the `bash -c "$cmd"` form is "safely without eval" — it isn't. Documented the real safety property (only safe with script-author literal commands, never with user input).
- **gum_wrapper.sh**: Removed duplicated doc-comment block above `gum_exec_style_visual`.
- **sudo.sh**: Removed dead `width_arg` local variable that was assigned but never read.
- **examples/**: All eight bundled examples now use a unified two-line `readlink -f` bootstrap instead of the verbose 7-line manual symlink-walking preamble (or the 2-line non-symlink-safe variant). `LIB_DIR` is no longer defined in scripts that don't actually use it.
- **examples/system_dashboard.sh**: CLR_* palette moved below the `source` so it can alias the lib's NEON_* constants for the slots that match (CLR_HIGHLIGHT, CLR_CRIT, CLR_POWER); local block stays because it's appropriately richer than the lib's 8-shade accent palette. Documented as the recommended pattern for layering a script-local theme on top of the library.

## [1.1.0] - 2026-03-15

### Fixed
- **gum_wrapper.sh**: `exit 1` at source time killed host scripts when gum was missing — changed to `return 1`
- **logging.sh**: Bare `$VERBOSE` command execution replaced with safe `[[ "$VERBOSE" == "true" ]]` check
- **dashboard.sh**: All bare-command boolean patterns (`$DASHBOARD_QUIET`, `$enabled`, etc.) replaced with safe comparisons
- **terminal.sh**: `_is_full_terminal` required both TERM and TERM_PROGRAM to match — split into independent checks
- **spinner.sh**: `((SPINNER_IDX++))` returned exit code 1 under `set -e` when index was 0
- **base.sh (ui)**: `ui_info` was missing `--no-strip-ansi` flag unlike sibling functions
- **text.sh**: `truncate_visual` lost ANSI formatting when text already fit within limit
- **system_dashboard.sh**: Wrong variable names for battery metrics (`POWER_BATTERY_*` → `LIVE_BATTERY_*`), missing VRAM raw values for GPU percentage calculation
- **power.sh**: Fractional minutes calculation broken by locale comma separator (`3,5` vs `3.5`)
- **sensors.sh**: Added `LC_ALL=C` to all `sensors` calls for locale-safe parsing; awk-based adapter matching replaces fragile sed regex
- **Makefile**: `shellcheck lib/**/*.sh` glob didn't recurse — replaced with `find | xargs`

### Improved
- **http.sh**: Eliminated command injection via `bash -c "$cmd"` — calls curl directly; added `trap` for temp file cleanup
- **runner.sh**: Added INT/TERM signal traps around background jobs for proper cleanup
- **sudo.sh**: Keepalive loop now exits when credentials expire instead of looping forever
- **sensors.sh**: `sensors_get_fan_speeds` outputs structured `name|rpm` pairs via awk instead of bare numbers
- **base.sh (mod)**: Input validation in `format_bytes` and `format_kb` for non-numeric/empty values
- **inxi.sh**: Added `command -v inxi` guard before cache attempt
- **storage.sh**: Added `command -v jq` guard before JSON parsing
- **input.sh**: `shift || true` for optional args in 5 interaction functions
- **lspci.sh**: `grep -E "$filter"` → `grep -F "$filter"` to prevent regex injection
- **deps.sh**: `dep_require_all` uses `return 1` instead of `exit 1`
- **emoji_registry.sh**: Removed duplicate `strip_vs16` (already defined in text.sh)
- **ui.sh**: Added missing module sources for spinner, viewer, and fzf
- **progress.sh**: Simplified `ui_join_h`/`ui_join_v` from N-1 subshell loop to single gum call

### Tests
- **framework.sh**: Clarified `assert_contains` parameter naming (`expected` → `substring`)
- **test_dashboard_parallel.sh**: Mocked sequential functions to isolate parallel timing; fixed mock leakage via re-sourcing modules after cleanup
- **test_dmidecode.sh**: Replaced `exit 1` with proper assertions; added mock cleanup
- **test_hdparm.sh**, **test_amd.sh**, **test_nvidia.sh**: Replaced manual echo checks with `assert_*` framework calls
- **test_sensors_parsing.sh**: Registered sub-checks in test counters
- **test_enhancements.sh**, **test_inxi_helper.sh**: Removed premature `print_summary` calls that caused mid-suite partial summaries

### Developer Experience
- **scripts/pre-commit**: Silent on success, shows full output on failure
- **Makefile**: `make clean` now removes test log temp files
- **.editorconfig**: Added to codify formatting conventions (4-space indent for `.sh`, tabs for Makefile, LF, UTF-8)

## [1.0.0] - 2026-02-09

### Added
- Initial public release
- **Core modules**: Colors, cursor control, terminal detection, logging, sudo management
- **UI components**: Boxes, inputs, tables, progress bars, spinners, pagers
- **System monitoring**: CPU, GPU, memory, storage, network, sensors
- **Dashboard system**: Multi-step progress tracking with live updates
- **Emoji system**: 3-tier capability detection (full/compatible/legacy) with VS16 support
- **Extension modules**: HTTP client (curl+jq), FZF integration, smart file viewer (bat/glow)
- **Examples**: 9 working examples including system_dashboard, openrgb_fix, git_commit, api_browser
- **Testing**: 300+ automated tests with shellcheck integration
- **CI/CD**: GitHub Actions workflow for automated testing
- **Documentation**: Comprehensive docs (Getting Started, Architecture, User Guide, API Reference)
- **Funding**: GitHub Sponsors and Ko-fi support

### Features
- Modular architecture with hierarchical dependency loading
- Terminal capability detection (Kitty, WezTerm, iTerm, VS Code, GNOME Terminal)
- Visual width calculation for emoji-aware text processing
- Structured logging with gum integration
- Sudo credential management with keepalive
- Hardware monitoring wrappers (inxi, nvidia-smi, smartctl, sensors)
- Color-coded thresholds for system metrics
- Auto-refresh dashboard with keyboard navigation

[Unreleased]: https://github.com/ksokolowski/funny_gums/compare/v1.3.0...HEAD
[1.3.0]: https://github.com/ksokolowski/funny_gums/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/ksokolowski/funny_gums/compare/v1.1.3...v1.2.0
[1.1.3]: https://github.com/ksokolowski/funny_gums/compare/v1.1.2...v1.1.3
[1.1.2]: https://github.com/ksokolowski/funny_gums/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/ksokolowski/funny_gums/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/ksokolowski/funny_gums/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/ksokolowski/funny_gums/releases/tag/v1.0.0
