# HARN-04: Absorb `system-tui` + `statusline.py` into `owo-harness` as OwO Monitor

| Field | Value |
|---|---|
| **ID** | `HARN-04` |
| **Repo** | `OwO-Workshop/owo-harness` (+ redirect README & archive on `constdecimals9/system-tui`) |
| **Tier** | Standard |
| **Depends On** | `HARN-02`, `HARN-03` |
| **Blocks** | None |
| **Branch** | `<handle>/harn-04-absorb-system-tui-owo-monitor` |

---

## Goal

Absorb the standalone `system-tui` Rust crate and `statusline/statusline.py` script directly into `OwO-Workshop/owo-harness` under `tools/monitor/` (binary `owo-monitor`) and `tools/statusline/statusline.py`, replacing the spec-only `tools/system-tui/README.md`, scrubbing every personal/Claude-hardcoded path and fixture, fixing `RULE-025` `.unwrap()` and missing-dir bugs, and retiring the old `system-tui` repo cleanly.

---

## Exact File Targets

### New / Moved Files in `OwO-Workshop/owo-harness`
- `tools/monitor/Cargo.toml` <- migrated from `system-tui/Cargo.toml` (renamed `name = "owo-monitor"`, exact pinned deps `crossterm = "=0.29.0"`, `ratatui = "=0.30.2"`, `sysinfo = "=0.39.6"`, `edition = "2024"`)
- `tools/monitor/Cargo.lock` <- committed lockfile for reproducible `--locked` builds
- `tools/monitor/rust-toolchain.toml` <- pinned Rust toolchain channel
- `tools/monitor/src/main.rs` <- migrated and hardened from `system-tui/src/main.rs` (904 lines)
- `tools/monitor/README.md` <- replaces spec-only `tools/system-tui/README.md` with build/install/uninstall/check instructions for `owo-monitor`
- `tools/statusline/statusline.py` <- migrated and hardened from `system-tui/statusline/statusline.py` (177 lines)
- `tools/statusline/test.sh` <- new automated test suite covering all checks in `tools/statusline/README.md:82-92`

### Modified / Removed Files in `OwO-Workshop/owo-harness`
- `tools/system-tui/README.md` - remove (replaced by `tools/monitor/README.md`)
- `tools/statusline/README.md:11-13,76,90,96` - update from "No script ships" to document the shipped `tools/statusline/statusline.py`, `$OWO_HOME/cache/usage.txt`, and `bash tools/statusline/test.sh`
- `tools/aliases/aliases.sh:5-6` - set `alias caffeine='owo-monitor'` and optional `alias monitor='owo-monitor'` (plus note/alias for legacy `system-tui` -> `owo-monitor`)
- `tools/README.md:13-14`, `INSTALL.md:169-177,189,221,223` - update step 6 & Uninstall to install `owo-monitor` directly from `$OWO_HOME/harness/tools/monitor` via `cargo install --path "$OWO_HOME/harness/tools/monitor" --locked` and point statusline at `$OWO_HOME/harness/tools/statusline/statusline.py`
- `.github/workflows/ci.yml` - add `bash tools/statusline/test.sh`, `cargo test --manifest-path tools/monitor/Cargo.toml --locked`, and `cargo clippy --manifest-path tools/monitor/Cargo.toml --all-targets -- -D warnings`

### External Archive Repo (separate PR / human gate after `HARN-04` merges)
- `constdecimals9/system-tui/README.md` - replace body with deprecation banner & link to `https://github.com/OwO-Workshop/owo-harness/tree/main/tools/monitor`, then archive the GitHub repository.

---

## Implementation Spec

### 1. Harden & Scrub `tools/monitor/src/main.rs` (TDD First)

Address every exact line found in `system-tui/src/main.rs`:

1. **Configurable Project Root & Title (`main.rs:242,249-253,516`):**
   - Remove `const PROJECT_ROOT: &str = "../../Volumes/Tabletop";` (`:242`) and hardcoded `.title(" DISK BY PROJECT  (~/Documents/Lhava) ")` (`:516`).
   - Add a `MachineConfig` loader that reads `$OWO_HOME/machine.env` (using the exact 4-step `$OWO_HOME` precedence: `OWO_HOME` -> `~/.owo` -> `~/context` fallback -> `~/.owo`), parsing `KEY="value"` / `KEY='value'` lines and skipping arrays/comments.
   - Resolve projects directory in order:
     1. `OWO_PROJECTS_DIR` env var (if absolute, use as-is; if relative, join under `$HOME`).
     2. `PROJECT_ROOT` from `$OWO_HOME/machine.env` (if absolute, use as-is; if relative, join under `$HOME`).
     3. Default: `$HOME/code`.
   - Render panel title dynamically from the resolved path (shortening `$HOME/` to `~/`): `format!(" DISK BY PROJECT  ({}) ", display_root)`.
2. **Agent-Agnostic Project Markers (`main.rs:244`):**
   - Replace `const MARKERS: [&str; 4] = [".git", "context", "docs", "CLAUDE.md"];` with `const MARKERS: [&str; 4] = [".git", "AGENTS.md", "context", "docs"];`.
3. **Agent-Agnostic Session Logs (`main.rs:166,209-216,574`):**
   - Replace hardcoded `~/.claude/projects/*/*.jsonl` (`:166`) with `SESSION_LOGS_GLOB` read from `$OWO_HOME/machine.env` (passed as an argument to `python3 -c`, never interpolated into Python source). When `SESSION_LOGS_GLOB` is empty, render `no session logs configured` instead of spawning python.
   - Rename panel title (`:574`) from `" CLAUDE SESSIONS  {} active (30m) "` to `" AGENT SESSIONS  {} active (30m) "`.
4. **Agent-Agnostic Usage Panel & `$OWO_HOME` Cache Path (`main.rs:373-395,713-750`):**
   - Rename `draw_claude` (`:373`) -> `draw_agent_usage`, `claude_usage` (`:713`) -> `agent_usage`.
   - Change panel titles (`:377,379`) from `" CLAUDE  (stale {}m) "` / `" CLAUDE "` to `" AGENT USAGE  (stale {}m) "` / `" AGENT USAGE "`.
   - Change missing-file message (`:390`) from `"no usage cached — needs a live Claude session"` to `"no usage cached - needs the statusline in a live session"`.
   - Change `usage_path()` (`:732`) from `"{}/.claude/statusline/usage.txt"` to `resolve_owo_home().join("cache/usage.txt")`.
   - **Fix `parse_usage` (`:739-750`):** Per `tools/system-tui/README.md:112-113`, trim only line endings (`trim_end_matches(['\r', '\n'])` - NOT `trim_end()`, which strips trailing empty tab fields!), require at least 6 tab-separated fields and a valid `epoch`, and store `five_pct: Option<f32>`, `five_reset: Option<String>`, `seven_pct: Option<f32>`, `seven_reset: Option<String>`, `pace: Option<i32>` so partial rows display `--` for missing fields instead of dropping the whole row.
5. **Eliminate Personal/Employer Leaks in Comments & Tests (`main.rs:302,844,848,849,873,874,885`):**
   - Replace `Documents/Lhava/clockwork` (`:302`) and `Tickets/Babylon` / `clockwork` (`:844,848,849,873,874,885`) with generic fixtures (`projects/alpha`, `projects/beta`).
   - Do NOT copy the untracked `.last-cleanup-check` file from `system-tui`.
6. **Eliminate All `.unwrap()` Calls (`RULE-025` & `tools/system-tui/README.md:60`):**
   - Replace all 7 `.lock().unwrap()` calls (`main.rs:76,77,78,127,212,260,716`) with a shared helper `lock_recover(m)` calling `m.lock().unwrap_or_else(|e| e.into_inner())`.
   - Remove `.unwrap()` in unit tests (`:873-901`) by returning `Result<(), Box<dyn std::error::Error>>` or asserting cleanly.
7. **Token-Aligned ANSI Palette & AI Process Keywords:**
   - Merge `AI_PROCESS_KEYWORDS` from `$OWO_HOME/machine.env` with the built-in ML runtime list (`ollama`, `llama`, etc.) in `is_ai`.
   - Confirm Ratatui ANSI colors match `owo-brand-kit/tokens/tokens.json` (`Cyan` headers, `Magenta` active/AI, `Green` <60% / on pace, `Yellow` <85% / burning fast, `Red` >=85% / torching, `Blue` project bars).
8. **Expand Unit Tests (`tools/monitor/src/main.rs`):**
   - Add tests for: `resolve_owo_home` precedence, `parse_machine_env` (double/single quotes, arrays/comments skipped, defaults), `resolve_projects_dir` (`OWO_PROJECTS_DIR` override > `PROJECT_ROOT` > `code`), partial `parse_usage` rows (blank trailing fields preserved, bad `epoch` rejected, `<6` fields rejected), and `AGENTS.md` project marker detection.

### 2. Harden & Ship `tools/statusline/statusline.py` + `tools/statusline/test.sh`

1. Replace hardcoded `CACHE = os.path.expanduser("~/.claude/statusline/usage.txt")` (`statusline.py:27`) with `resolve_owo_home() / "cache" / "usage.txt"` implementing the exact 4-step `$OWO_HOME` precedence.
2. **Fix silent fresh-install bug (`statusline.py:39-40`):** Call `os.makedirs(os.path.dirname(cache_path), exist_ok=True)` before opening `cache_path + ".tmp"`.
3. Add configurable `FIELDS` mapping dict at the top of `statusline.py` (defaulting to Claude Code JSON paths so existing Claude users work out-of-the-box, while allowing any harness's dotted JSON paths via `FIELDS` or `OWO_STATUSLINE_FIELDS_JSON`).
4. Preserve zero external dependencies (Python stdlib only), `NO_COLOR` support, and never-crash guarantee (`exit 0` on bad/empty stdin).
5. Write `tools/statusline/test.sh` verifying:
   - Model + context without plan limits prints `Big-Model │ ctx 27% 268k │ plan n/a` (`NO_COLOR=1`).
   - Full payload prints all 5 segments and atomically creates `$OWO_HOME/cache/usage.txt` even when `$OWO_HOME/cache/` does not exist yet.
   - Legacy `~/context` fallback writes to `~/context/cache/usage.txt` when `~/.owo` is absent.
   - Invalid JSON prints `statusline` and exits `0`.

---

## Edge Cases & Backwards Compatibility

- **Trailing empty fields in `usage.txt`:** `str::trim_end()` strips trailing `\t` characters as whitespace, breaking 6-field rows when `pace` is empty (`1700000000\t32\t3h\t5\t6d\t\n`). Use `trim_end_matches(['\r', '\n'])` in `parse_usage`.
- **Linux builds:** `owo-monitor` must compile and pass `cargo test` on both macOS and Ubuntu Linux (`nettop` and `caffeinate` gracefully no-op when absent).
- **Existing `caffeine` & `system-tui` users:** `tools/aliases/aliases.sh` maps `caffeine='owo-monitor'` and `monitor='owo-monitor'`, and `tools/monitor/README.md` documents optional `ln -sf ~/.cargo/bin/owo-monitor ~/.cargo/bin/system-tui` for scripts calling the old name.

---

## Acceptance Criteria

- [ ] `tools/monitor/` builds cleanly as binary `owo-monitor` with pinned `Cargo.toml` dependencies and committed `Cargo.lock`.
- [ ] Zero occurrences of `Tabletop`, `Lhava`, `Babylon`, `clockwork`, `CLAUDE.md`, `" CLAUDE "`, `CLAUDE SESSIONS`, or `~/.claude/` remain in `tools/monitor/` or `tools/statusline/`.
- [ ] Zero `.unwrap()` or `.expect()` calls remain in `tools/monitor/src/main.rs` (`RULE-025`).
- [ ] `tools/statusline/statusline.py` creates `$OWO_HOME/cache/` automatically before writing `usage.txt` and passes `bash tools/statusline/test.sh`.
- [ ] `cargo test --manifest-path tools/monitor/Cargo.toml --locked` and `cargo clippy --manifest-path tools/monitor/Cargo.toml --all-targets -- -D warnings` pass on both macOS and Linux CI.
- [ ] Spec-only `tools/system-tui/README.md` is replaced by `tools/monitor/README.md`, and `INSTALL.md` + `tools/README.md` + `tools/aliases/aliases.sh` are updated.

---

## Verification Commands

```bash
# 1. Rust unit tests and clippy (strict, locked)
cargo test --manifest-path tools/monitor/Cargo.toml --locked
cargo clippy --manifest-path tools/monitor/Cargo.toml --all-targets -- -D warnings

# 2. Zero unwrap/expect and zero personal/Claude leaks in monitor & statusline
! git grep -n -E '\.unwrap\(|\.expect\(|Tabletop|Lhava|Babylon|clockwork|CLAUDE\.md|" CLAUDE|CLAUDE SESSIONS|/\.claude/' -- tools/monitor tools/statusline

# 3. Statusline test suite
bash tools/statusline/test.sh

# 4. Full harness test suite
bash tools/lib/test-owo-home.sh
bash tools/artifact/test.sh
bash tools/macros/test.sh
bash tools/ticket-close/test.sh

# 5. Interactive PTY smoke test (local macOS after cargo install --path tools/monitor --locked)
command -v owo-monitor
```
