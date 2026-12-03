# MUX-03 — Rebrand to OwO Mux, Runtime Paths, `OwO Brass` Default Theme & 1-Release Fallback

- **ID:** `MUX-03`
- **Repo:** `OwO-Workshop/owo-mux`
- **Tier:** `L`
- **Depends On:** `MUX-02`

## Goal

Execute the full technical and visual rebrand from `code-buddy` to **`owo-mux`** (**OwO Mux**): rename workspace crates, binary, macOS bundle/LaunchAgent IDs, config/runtime/cache paths, env vars, tmux/worktree/MCP identifiers, ship a 1-release fallback warning for legacy `~/.config/code-buddy/config.toml` and `.code-buddy/setup.sh`, and switch the default theme to **`OwO Brass`** from `owo-brand-kit/tokens/tokens.json`.

## Exact File Targets

- **Workspace & Crates:**
  - `Cargo.toml:3-6` — rename members to `crates/owo-mux-core` and `crates/owo-mux-app`.
  - Rename directories `crates/code-buddy-core/` -> `crates/owo-mux-core/` and `crates/code-buddy-app/` -> `crates/owo-mux-app/`.
  - `crates/owo-mux-core/Cargo.toml:2,14` — package name `owo-mux-core`.
  - `crates/owo-mux-app/Cargo.toml:2,9,34,43` — package name `owo-mux-app`, binary `name = "owo-mux"`, dependency `owo-mux-core`.
  - All `use code_buddy_core::` / `use code_buddy_app::` imports across `src/`, `tests/`, `benches/`.
- **Config & Compatibility Shim (1-release fallback):**
  - `crates/owo-mux-core/src/host_config.rs:16,18,20,32,297,320-358,468`:
    - Rename `CodeBuddyConfig` -> `OwoMuxConfig` (re-export deprecated type alias if helpful internally, or update all callers cleanly).
    - `CONFIG_RELATIVE_PATH = "owo/mux.toml"`; add `LEGACY_CONFIG_RELATIVE_PATH = "code-buddy/config.toml"`.
    - `load_default()` reads `~/.config/owo/mux.toml` first; if absent and `~/.config/code-buddy/config.toml` exists, loads legacy file and logs a single deprecation warning to stderr.
    - `DEFAULT_LOCAL_TMUX_SOCKET = "owo-mux-local"`, `DEFAULT_LOCAL_TMUX_SESSION = "owo-mux-local"`, `DEFAULT_TMUX_SESSION_NAME = "owo-mux"`.
    - `default_control_socket_path`: `/tmp/owo-mux-ssh-<user>/s-<hash>.sock` (verify `<= 86` B `MAX_CONTROL_PATH_BYTES` even for long usernames).
  - `crates/owo-mux-core/src/tickets.rs:20,23,28,458,1227` — `CONFIG_RELATIVE_PATH = ".config/owo/mux.toml"`, `WORKTREE_SETUP_HOOK_RELATIVE_PATH = ".owo-mux/setup.sh"`, branch format `owo/{}-{slug}`.
  - `crates/owo-mux-app/src/worktree_dispatch.rs:16,49,124,145,152` — `SETUP_HOOK_MARKER = "OWO_MUX_SETUP_HOOK_RAN"`; check `.owo-mux/setup.sh` first, falling back with deprecation warning to `.code-buddy/setup.sh` for 1 release.
- **Runtime, Socket, Cache, PTY & MCP Identifiers:**
  - `crates/owo-mux-core/src/control.rs:47,49-50,195,205` — `MCP_SERVER_NAME = "owo-mux"`, `DEFAULT_CONTROL_SOCKET_RELATIVE_PATH = "Library/Application Support/owo-mux/control.sock"`.
  - `crates/owo-mux-core/src/session_persistence.rs:21-22` — `"Library/Application Support/owo-mux/sessions.json"`.
  - `crates/owo-mux-core/src/ambient.rs:11-12` — `"Library/Application Support/owo-mux/ambient.json"`.
  - `crates/owo-mux-app/src/panels/ambient_sliver.rs:15,17` — `AMBIENT_CACHE_RELATIVE_DIR = "Library/Caches/owo-mux/ambient-wasm"`, `AMBIENT_TEMP_DIR_NAME = "owo-mux-ambient-wasm"`.
  - `crates/owo-mux-app/src/local_pty.rs:51,196` — `DEFAULT_TERM_PROGRAM = "OwOMux"`, thread name `"owo-mux-pty-probe"`.
  - `crates/owo-mux-app/src/control_socket.rs:112-197,1847,2083,2110` — CLI usage/command names `owo-mux`, thread names `owo-mux-control-*`.
  - `crates/owo-mux-app/src/lib.rs:83,87,110,146` & `panels/sidebar.rs:598` — App/window/menu title `"OwO Mux"`, `"Quit OwO Mux"`.
  - `crates/owo-mux-app/src/file_drop.rs:18,20` — `DROP_STAGING_SUBDIR = "owo-mux-drops"`, `REMOTE_DROP_DIR_MARKER = "OWO_MUX_DROP_DIR:"`.
  - `crates/owo-mux-app/src/artifact_server.rs:18,76,100-144,173` — `REVISION_ENDPOINT_PATH = "/__owo_mux_revision"`, update sample panel title & `OwO Brass` CSS colors.
  - `crates/owo-mux-core/src/power.rs:8-9,280` — `"OwO Mux Keep Alive prevents idle sleep for active Sessions"`.
- **Default Theme (`OwO Brass`):**
  - `crates/owo-mux-core/src/theme.rs:8-177` — add `ThemePreset::OwoBrass` as `#[default]` (`"owo-brass"` | `"default"`) using exact `tokens/tokens.json` hexes (`#101113`, `#17191D`, `#121417`, `#1F2228`, `#ECEAE4`, `#8C8F96`, `#C8A86B`, `#DEC084`, `#8DB4FF`, `#56D364`, `#E3B341`, `#FF6A5C`, `#7C5CFF`). Retain `midnight`, `nord`, `gruvbox`, `catppuccin`, `slate-light`.
  - `crates/owo-mux-core/src/terminal.rs:22-40` — align `DEFAULT_TERMINAL_BG` (`0x101113`), `DEFAULT_TERMINAL_FG` (`0xECEAE4`), and `DEFAULT_TERMINAL_CURSOR` (`0x8DB4FF`).
  - `crates/owo-mux-app/src/control_socket.rs:135` — update `theme set` CLI help to list `owo-brass` first.
- **Scripts, Packaging & Comment Ceiling Manifest:**
  - `scripts/comment-ceiling.json:4-81` — update ALL **80** paths from `crates/code-buddy-{app,core}/...` to `crates/owo-mux-{app,core}/...` (CI breaks if missed!).
  - `scripts/build-ambient-wasm.sh:5` — update `ASSET_DIR` to `crates/owo-mux-app/assets/ambient-wasm`.
  - `scripts/macos-aqua-tmux-bootstrap.sh:4,7-9,74,76` — `LABEL="dev.constdecimalserrno.owo-mux.tmux-aqua"`, `OWO_MUX_TMUX_*` env vars, log files `owo-mux-tmux-aqua.{out,err}.log`.
  - `scripts/restore-sessions.sh`, `scripts/ship.sh`, `scripts/bench-runtime-macos.sh`, `scripts/test-ship-and-update.sh` — rename all `CODE_BUDDY_*` env vars to `OWO_MUX_*`, binary `owo-mux`, app bundle `OwO Mux.app`, Bundle ID `dev.constdecimalserrno.owo-mux`.
  - `docs/*`, `README.md`, `AGENTS.md`, `GLOSSARY.md` — update all paths, CLI examples, and repo links to `OwO-Workshop/owo-mux`.

## Acceptance Criteria

- [ ] `cargo build --workspace` produces binary `owo-mux`; zero references to `code-buddy` crates remain in `Cargo.toml` or Rust imports.
- [ ] Default theme is `ThemePreset::OwoBrass` with exact `OwO Brass` hex tokens matching `owo-brand-kit/tokens/tokens.json`; legacy theme presets still parse and render.
- [ ] Unit tests verify `OwoMuxConfig::load_default()` prefers `~/.config/owo/mux.toml` and falls back with a warning to `~/.config/code-buddy/config.toml` when the new file is absent.
- [ ] Unit tests verify `.owo-mux/setup.sh` runs first and `.code-buddy/setup.sh` falls back with a warning; worktree branches use `owo/<n>-<slug>`.
- [ ] Unit test verifies `default_control_socket_path` stays `<= MAX_CONTROL_PATH_BYTES` (86 B) even for a 32-character username.
- [ ] `scripts/comment-ceiling.json` lists all 80 `crates/owo-mux-*` paths and `python3 scripts/check-comments.py` exits `0`.
- [ ] `TERM_PROGRAM="OwOMux"`, `MCP_SERVER_NAME="owo-mux"`, LaunchAgent `dev.constdecimalserrno.owo-mux.tmux-aqua`, and `OWO_MUX_*` env vars are verified by tests.

## Verification Commands

```bash
./scripts/ci.sh check
cargo test -p owo-mux-core --features sim
./scripts/test-ship-and-update.sh
grep -rnE "code-buddy|code_buddy|CodeBuddy|Code Buddy" crates/ scripts/ Cargo.toml | grep -v -E "legacy|fallback|deprecated|code-buddy/config\.toml|\.code-buddy/setup\.sh" || true
```
