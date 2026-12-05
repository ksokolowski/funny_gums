# Clean Code Cleanup Plan

Actionable plan from the 2026-12 clean-code review. Organized in three phases,
ordered by risk (lowest first) and by dependency (Phase 2 refactors are safest
*after* Phase 1 establishes conventions and Phase 2's own tests land first).

Every phase ends with `make check` green and one conventional commit
(per the repo's milestone-granularity rule — no push unless asked).

---

## Phase 1 — Quick wins, zero behaviour change

Low risk, mostly docs/consistency. Each item is small; do them together in one
commit (`refactor: clean-code phase 1 — naming, docs, dead code`).

| # | Item | Files | Action |
|---|------|-------|--------|
| 1.1 | `dep_suggest` contract contradicts its header ("returns 0" vs actual `return 1`) | `lib/core/sh/deps.sh:104-125` | Keep the code behaviour (returning 1 enables boolean use); fix the header comment. Grep callers to confirm none rely on 0. |
| 1.2 | Ad-hoc scratch scripts live in `tests/` | `tests/debug_text.sh`, `tests/check_storage_fix.sh` | Neither is referenced anywhere (verified). Move to `scripts/dev/` or delete — prefer delete if they still serve no purpose; ask maintainer. |
| 1.3 | Dead fallback in `dashboard_init` | `lib/app/dashboard.sh:79-80` | `DASHBOARD_BORDER_COLOR`/`DASHBOARD_PROGRESS_COLOR` are unconditionally set at module load (lines 57-58), so `${VAR:-default}` can never fire. Remove the redundant fallback lines. |
| 1.4 | Guard-variable naming: 4 conventions in use (`_X_SH_LOADED`, `_X_LOADED`, `_EXT_X_LOADED`, `_SYSTEM_X_LOADED`) | all `lib/**/*.sh` | Standardize on `_<PATH-derived>_LOADED` per file (e.g. `_CORE_TERM_COLORS_LOADED`). Guards are file-local; rename is mechanical. Update the ROADMAP "Naming Conventions" table to state the rule. |
| 1.5 | `echo -e` (7 files) and unquoted-`echo` hazards | `lib/app/dashboard.sh`, `lib/core/sh/gum_wrapper.sh`, `lib/core/term/colors.sh`, `lib/mod/storage/storage.sh`, `lib/ui/interaction/input.sh`, `lib/ui/layout/format.sh`, `lib/ui/domain/storage.sh` | Replace `echo -e` with `printf '%b\n'` (or restructure to avoid escape expansion). Audit `echo "$var"` where `$var` may start with `-` or contain backslashes → `printf '%s\n'`. |
| 1.6 | Magic numbers without rationale | `lib/core/text/text.sh:394` (`max_seq_len=11`) | Derive from the longest key actually present in `EMOJI_WIDTH` at source time, or document why 11 (longest ZWJ sequence?). Prefer derive-if-cheap, document otherwise. |
| 1.7 | Deprecated functions have no removal milestone | `lib/core/text/text.sh` (`fix_vte_vs16`, `fix_vs16_spacing`), any other `DEPRECATED` markers | Grep all `DEPRECATED` markers; add "remove in v1.x" notes to CHANGELOG `[Unreleased]` so deprecations actually expire. |

**Verification:** `make check` (shellcheck + shfmt + full test suite). Phase 1
must not change any observable behaviour — tests pass unchanged.

---

## Phase 2 — DRY consolidation (single source of truth)

Medium risk: these change internal structure, not behaviour. Land **one commit
per item or per small cluster**, each with its test run green. Characterization
tests first where coverage is thin.

| # | Item | Files | Action |
|---|------|-------|--------|
| 2.1 | ANSI state machine duplicated: `_ansi_strip_to_var` vs the inline ESC/CSI lookahead in `visual_width` | `lib/core/text/text.sh:41-71` vs `:222-243` | Extract one scanner (e.g. `_ansi_scan_skip` returning advance count, or have `visual_width` call the shared strip per-segment). The file header already promises "the fix lands here once" — make it true. Add a test feeding mixed ANSI+emoji+wide text through both paths and asserting identical treatment. |
| 2.2 | Zero-width codepoints (`0xFE0F/0xFE0E/0x200D`) hardcoded in two modules | `lib/core/text/text.sh`, `lib/core/text/emoji_width_hybrid.sh` | Define once (e.g. in `terminal.sh` or a small `text/constants` section) and reference. |
| 2.3 | `dashboard_enabled_count` loop duplicated inside `dashboard_draw` | `lib/app/dashboard.sh:119-134` | Call the existing function (or a `_`-private variant) from `dashboard_draw`. |
| 2.4 | Color constants stored twice (`NEON_PINK` + `NEON_PINK_NUM`) | `lib/core/term/colors.sh:53-85` | Derive the `_NUM` form from the escape string (parameter expansion), or vice versa, so the 256-color index exists once. Keep both public names (API stability). |
| 2.5 | Emoji values defined in two places ("definitions here serve as documentation") | `lib/core/text/emojis.sh`, `lib/core/text/emoji_registry.sh` | Make `emojis.sh` a pure loader/re-exporter of registry-populated vars, or generate one from the other. Decide which file owns truth; delete the duplicate block. |
| 2.6 | `dashboard_step_skip` / `DASHBOARD_COMPLETED` asymmetry | `lib/app/dashboard.sh:223-245` | Determine intent: should skips count toward progress? If yes, increment in `dashboard_step_skip` too; if no, document the choice. Add a test either way. |

**Verification:** `make check` after each item. 2.1 and 2.5 get new/extended
tests in the same commit as the refactor (test-first if preferred).

---

## Phase 3 — Robustness & behaviour changes (user-visible)

Each of these changes behaviour, so each needs a CHANGELOG `[Unreleased]`
entry and, where relevant, a doc update. One commit each (they're independent).

| # | Item | Files | Action |
|---|------|-------|--------|
| 3.1 | `net_get_json`: no curl timeout; only HTTP 200 accepted | `lib/core/sh/http.sh` | Add `--connect-timeout`/`--max-time` (make configurable via e.g. `NET_GET_JSON_TIMEOUT`, default ~10s/30s). Accept any 2xx (`[[ "$http_code" =~ ^2 ]]`). Extend `tests/test_http.sh` (mocked curl already exists). |
| 3.2 | Locale assumption: `${text:i:1}` splits bytes under non-UTF-8 locales | `lib/core/text/text.sh`, width tests | Detect UTF-8 at source time (hook into existing `detect_terminal_capability` or a `text_width_locale_check`); warn/degrade gracefully rather than computing wrong widths. Document the requirement in USER-GUIDE if full support isn't feasible. |
| 3.3 | Load order is prose, not data | `funny_gums.sh` | Optional: replace the hand-ordered `source` list with a `LIB_ORDER` array (path-only entries) sourced in a loop. Makes ordering diffable and keeps the "why early" comments attached to entries. Skip if the current comments are deemed sufficient — this is taste, not a defect. |
| 3.4 | Back-compat shims need an expiry policy | `lib/mod/net/ui.sh`, `lib/mod/storage/ui.sh` | Note target removal version in CHANGELOG so shims don't live forever. |

**Verification:** `make check` + targeted tests per item; 3.1 gets a new
timeout test case; 3.2 gets a `LC_ALL=C` behaviour test.

---

## Sequencing & commit plan

1. **Phase 1** → one commit: `refactor: clean-code phase 1 (naming, docs, dead code, printf)`
2. **Phase 2** → up to six commits, or cluster 2.1+2.2 (text module) and
   2.3+2.6 (dashboard) and 2.4+2.5 (constants) into three commits:
   `refactor(text): single ANSI scanner + zero-width constants`,
   `refactor(dashboard): dedupe enabled count, resolve skip semantics`,
   `refactor(constants): single-source colors and emoji values`
3. **Phase 3** → one commit per behavioural change
   (`fix(http): timeouts + 2xx acceptance`, etc.)

Release note: Phase 1+2 are internal (no semver impact beyond CHANGELOG
`[Unreleased]`); Phase 3 items are `Fixed`/`Changed` entries — 3.1 and 3.2
could justify a patch/minor bump depending on how the maintainer versions it.

## Open questions for the maintainer — all resolved 2026-12-04

- 1.2: **Delete** `tests/debug_text.sh` / `tests/check_storage_fix.sh` (unreferenced
  anywhere; `check_storage_fix.sh` duplicates `test_storage.sh` coverage; precedent:
  `test_logic.sh` removed in 1.2.0). Done.
- 2.6: **Keep current semantics** — skipped steps leave the enabled set, so the
  progress denominator shrinks and progress still reaches 100%. Self-consistent;
  now documented at the definition site and pinned by a test in `test_dashboard.sh`.
- 3.3: **Skip** the `LIB_ORDER` array refactor — taste, not a defect; the current
  ordering comments suffice.
- 1.4: **No wholesale guard rename** (46 files of diff churn for zero behaviour
  gain, and the `lib/mod/{net,storage}/ui.sh` shims short-circuit on the targets'
  guard vars — renaming stale-mates them). Documented the per-tier convention and
  the de-facto-API caveat in `docs/ROADMAP.md` instead.

## Execution log

- Phase 1: complete (1.1 header fix, 1.2 deletions, 1.3 dead fallbacks, 1.4 docs,
  1.5 `printf '%b'` at all runtime `echo -e` sites — examples/ left as-is, they are
  demo code, 1.6 `_EMOJI_MAX_KEY_LEN` derived at source time, 1.7 deprecation
  milestones in CHANGELOG).
- Phase 2: complete (2.1 single `_ansi_advance_past_escape` scanner, 2.2 `CP_*`
  constants in `emoji_data.sh`, 2.3 `dashboard_draw` reuses `dashboard_enabled_count`,
  2.4 NEON escapes derived from `*_NUM`, 2.5 registry is the single emoji source,
  2.6 as above).
- Phase 3: 3.2 first shipped as a *lazy* warning; corrected to source-time
  detection (see Review follow-up).
- Phase 3: complete (3.1 timeouts + any-2xx with tests, 3.2 lazy non-UTF-8 locale
  warning + USER-GUIDE note, 3.4 shim expiry noted in CHANGELOG *Deprecated*).
- Verification: `make check` green (shellcheck + shfmt + 579 tests) before each commit.
- Commits: two local commits per the milestone rule — Phases 1+2 (internal refactor)
  and Phase 3 (behaviour). No push.

## Review follow-up (2026-12-05)

- 2.5 was partial: only 5 of 40 registry-managed names had been removed from
  `emojis.sh`, and the "override bug" claimed for them did not exist (the trailing
  `_export_emoji_vars` always won). All 40 are now registry-only; the registry derives
  its export list from `_add_emoji`. Real bug found on the way: deprecated `_VS`
  aliases copied hardcoded values before the re-export (legacy got `⚙️`, not `[*]`)
  and went stale on re-export — now registry-owned and refreshed on every export.
- 3.2: the lazy "warn once" flag could not survive `$(visual_width …)` subshells
  (warned on every call). Moved to source time, pure-bash detection, as this plan
  originally specified.
- 2.1: the planned cross-path test (strip_ansi vs visual_width on ANSI edge cases)
  had not been added — added.
- 1.5 second half (`echo "$var"` audit): text-returning functions in `text.sh`
  swallowed `-n`/`-e` input — switched to `printf '%s\n'`, tests added.
- 3.1 nits: timeout defaults no longer leak into caller globals; strict 2xx regex;
  timeout tests assert flag+value pairs.
