# OwO Mux Migration Guide (`code-buddy` -> `OwO-Workshop/owo-mux`)

Complete agent execution playbook for migrating `/Volumes/Tabletop/Office/code-buddy` into **`OwO-Workshop/owo-mux`** (**OwO Mux**) as part of **The OwO Line**.

> **Staging rule:** Do not edit `code-buddy` until the brand kit (`BRAND-KIT.md`, `tokens/tokens.json`, `templates/*`) and tickets (`MUX-01`..`MUX-06`) are approved. Work one ticket per branch/worktree (`RULE-034`), test first (`RULE-030`), and keep `scripts/ci.sh` green after every ticket.

---

## 1. Pre-Flight Checks

Before starting `MUX-01`, verify the baseline repository state:

```bash
git -C /Volumes/Tabletop/Office/code-buddy status -sb
git -C /Volumes/Tabletop/Office/code-buddy log -n 5 --oneline
cd /Volumes/Tabletop/Office/code-buddy && ./scripts/ci.sh check
```

Verify required toolchains:
- Rust toolchain matching `rust-toolchain.toml` + `wasm32-unknown-unknown` target (`rustup target list --installed | grep wasm32-unknown-unknown`) if rebuilding `ambient-wasm/module.wasm`.
- `python3` (used by `scripts/check-comments.py` and `scripts/restore-sessions.sh`).
- `shellcheck` (optional, automatically invoked by `scripts/test-ship-and-update.sh:99-100`).

### Ticket Execution Order

| Order | Ticket | Goal | Depends On |
|-------|--------|------|------------|
| 1 | [MUX-01](../tickets/MUX-01-legal-governance.md) | Apache-2.0 license, No-CLA `CONTRIBUTING.md`, `SECURITY.md`, `TRADEMARK.md` | — |
| 2 | [MUX-02](../tickets/MUX-02-oss-personal-scrub.md) | Remove personal paths/hosts (`/Volumes/Tabletop`, `mbp`, `mini`, Countertop) | `MUX-01` |
| 3 | [MUX-03](../tickets/MUX-03-rebrand-owo-mux.md) | Crate/binary/bundle/path/env rename + `OwO Brass` default theme + 1-release fallback | `MUX-02` |
| 4 | [MUX-04](../tickets/MUX-04-original-owo-sprites.md) | Delete `FitnessFrenzy` pack; ship 8-character minimal 2-color Pincer-family `IconPackId::OwOStandard` kit (`16×16` @4x) | `BK-01`, `MUX-03` |
| 5 | [MUX-05](../tickets/MUX-05-agent-agnostic-profiles.md) | Declarative `[agents.*]` profiles in `mux.toml` (`agy`/`claude`/`codex`/`opencode`/`goose`/`crush`/`aider`/`zsh`) | `MUX-03` |
| 6 | [MUX-06](../tickets/MUX-06-terminal-state-bridge.md) | Opt-in OwO Terminal state bridge (`idle`/`thinking`/`working`/`happy`/`alert`/`sleeping`) | `MUX-03`, `MUX-05` |

---

## 2. Canonical Rename Map (`MUX-03`)

Every identifier below is locked across The OwO Line and must match sibling repos (`owo-terminal` / `OwO Helper` and `owo-harness`):

| Surface | Legacy (`code-buddy`) | Target (`owo-mux`) | Primary Source Locations |
|---------|-----------------------|--------------------|--------------------------|
| GitHub Repo | `constdecimalserrno/code-buddy` | `OwO-Workshop/owo-mux` | `AGENTS.md:9`, `README.md`, `tests/gh_tickets.rs` |
| Product Name | `Code Buddy` | `OwO Mux` | `crates/code-buddy-app/src/lib.rs:83,87,110`, `panels/sidebar.rs:598` |
| Core Crate | `crates/code-buddy-core` (`code_buddy_core`) | `crates/owo-mux-core` (`owo_mux_core`) | `Cargo.toml:4`, `crates/code-buddy-core/Cargo.toml:2` |
| App Crate | `crates/code-buddy-app` (`code_buddy_app`) | `crates/owo-mux-app` (`owo_mux_app`) | `Cargo.toml:5`, `crates/code-buddy-app/Cargo.toml:2` |
| Binary | `code-buddy` | `owo-mux` | `crates/code-buddy-app/Cargo.toml:9`, `src/main.rs`, `src/control_socket.rs:112-197` |
| macOS App Bundle | `Code Buddy.app` | `OwO Mux.app` | Packaging scripts & docs |
| Bundle ID | `dev.constdecimalserrno.code-buddy` | `dev.constdecimalserrno.owo-mux` | Bundle `Info.plist`, docs |
| LaunchAgent Label | `dev.constdecimalserrno.code-buddy.tmux-aqua` | `dev.constdecimalserrno.owo-mux.tmux-aqua` | `scripts/mini-aqua-tmux-bootstrap.sh:4` (rename to `scripts/macos-aqua-tmux-bootstrap.sh`) |
| User Config | `~/.config/code-buddy/config.toml` | `~/.config/owo/mux.toml` | `host_config.rs:32`, `tickets.rs:20`, `control.rs:360`, `panels/tickets.rs:85,102,134,339` |
| Config Struct | `CodeBuddyConfig` | `OwoMuxConfig` | `host_config.rs:297`, `control.rs:23,361`, `cockpit_shell.rs:281` |
| Control Socket | `~/Library/Application Support/code-buddy/control.sock` | `~/Library/Application Support/owo-mux/control.sock` | `control.rs:49-50` |
| Sessions State | `~/Library/Application Support/code-buddy/sessions.json` | `~/Library/Application Support/owo-mux/sessions.json` | `session_persistence.rs:21-22`, `scripts/restore-sessions.sh:33-37` |
| Ambient State | `~/Library/Application Support/code-buddy/ambient.json` | `~/Library/Application Support/owo-mux/ambient.json` | `ambient.rs:11-12` |
| Ambient WASM Cache | `~/Library/Caches/code-buddy/ambient-wasm` | `~/Library/Caches/owo-mux/ambient-wasm` | `panels/ambient_sliver.rs:15,17,400` |
| SSH ControlPath | `/tmp/cb-ssh-<user>/s-<hash>.sock` | `/tmp/owo-mux-ssh-<user>/s-<hash>.sock` | `host_config.rs:468` (verify `<= 86` B `MAX_CONTROL_PATH_BYTES`) |
| Worktree Hook | `.code-buddy/setup.sh` | `.owo-mux/setup.sh` | `tickets.rs:23`, `worktree_dispatch.rs:16,49,124,145,152` |
| Worktree Branch Prefix | `cb/<n>-<slug>` | `owo/<n>-<slug>` | `tickets.rs:28,1227` |
| Local tmux Socket/Session | `code-buddy-local` / `code-buddy-local` | `owo-mux-local` / `owo-mux-local` | `host_config.rs:16,18`, `scripts/restore-sessions.sh:29-30` |
| Remote Anchor tmux Session | `code-buddy` | `owo-mux` | `host_config.rs:20`, `scripts/restore-sessions.sh:32` |
| `TERM_PROGRAM` | `"CodeBuddy"` | `"OwOMux"` | `local_pty.rs:51` |
| `MCP_SERVER_NAME` | `"code-buddy"` | `"owo-mux"` | `control.rs:47` |
| Loopback Revision Path | `/__code_buddy_revision` | `/__owo_mux_revision` | `artifact_server.rs:18,173` |
| Remote Drop Subdir/Marker | `code-buddy-drops` / `CB_DROP_DIR:` | `owo-mux-drops` / `OWO_MUX_DROP_DIR:` | `file_drop.rs:18,20` |
| Setup Hook Marker | `CB_SETUP_HOOK_RAN` | `OWO_MUX_SETUP_HOOK_RAN` | `worktree_dispatch.rs:16` |
| Env Var Prefix | `CODE_BUDDY_*` | `OWO_MUX_*` | `scripts/ship.sh`, `scripts/restore-sessions.sh`, `scripts/bench-runtime-macos.sh`, `scripts/macos-aqua-tmux-bootstrap.sh` |
| Thread Names | `code-buddy-pty-probe`, `code-buddy-control-*` | `owo-mux-pty-probe`, `owo-mux-control-*` | `local_pty.rs:196`, `control_socket.rs:1847,2083,2110` |
| Default Icon Pack | `IconPackId::FitnessFrenzy` (`#[default]`), `IconPackId::CodeBuddyStandard` (`"code_buddy_standard"`) | `IconPackId::OwOStandard` (`#[default]`, `"owo_standard"`, label `"OwO"`) + `IconPackId::Agent` (`"Agent (Auto)"`) | `icon_packs.rs`, `buddies.rs`, `buddy_sprites.rs`, `standard_pack.rs` |
| Comment Ceiling Manifest | `crates/code-buddy-{app,core}/...` | `crates/owo-mux-{app,core}/...` | `scripts/comment-ceiling.json:4-81` (**80 entries!**) |

---

## 3. Exact `file:line` Personal Scrub List (`MUX-02`)

Every personal host name, volume path, and two-Mac private workflow must be replaced with neutral open-source defaults:

| File & Line(s) | Current Personal Default | Open-Source Replacement |
|----------------|--------------------------|-------------------------|
| `crates/code-buddy-app/src/file_drop.rs:16,256-268` | `DEFAULT_TABLETOP_TMP_DIR = "/Volumes/Tabletop/.tmp"` + `if [ -d '/Volumes/Tabletop/.tmp' ]` shell branch | Remove Tabletop constant & probe branch; resolve `${TMPDIR:-/tmp}/owo-mux-drops` unless `[hosts.<id>].drop_staging_dir` is set |
| `crates/code-buddy-core/src/host_config.rs:12,14` | `DEFAULT_LOCAL_HOST_ID = "mbp"`, `DEFAULT_LOCAL_HOST_LABEL = "MacBook Pro"` | `DEFAULT_LOCAL_HOST_ID = "local"`, `DEFAULT_LOCAL_HOST_LABEL = "Local"` |
| `crates/code-buddy-core/src/tickets.rs:14` | `DEFAULT_DISPATCH_HOST = "mini"` | `DEFAULT_DISPATCH_HOST = "local"` |
| `crates/code-buddy-core/src/power.rs:8-9,280,342-379` | `"Code Buddy Keep Alive..."`, `"MacBook lid"`, `"such as mini"`, `"for example ssh mini"`, `"MacBook Pro lid"` | `"OwO Mux Keep Alive prevents idle sleep for active Sessions"`, `"laptop lid"`, `"a remote SSH Host"`, `"remote Host Sessions"` |
| `crates/code-buddy-core/src/domain.rs:3,28,30` | Docstrings naming `mbp`, `MacBook Pro`, `mini` | Generic local machine / remote SSH host examples (`local`, `devbox`) |
| `crates/code-buddy-core/src/session_persistence.rs:35` | Docstring `(`mbp`, `mini`, etc.)` | `(`local`, `devbox`, etc.)` |
| `scripts/ship.sh:2-3,47-49,99-107,191` | Hardcoded `/Volumes/Tabletop/.tmp` refusal, `mini`/`mbp`/`update-mbp.sh` messages | Default `TMPDIR="${OWO_MUX_TMPDIR:-${TMPDIR:-/tmp}}"`; generalize into local release/install script (`scripts/install-local.sh` or `scripts/package-macos.sh`) with zero Tabletop/Countertop assumptions |
| `scripts/update-mbp.sh:1-385` | Entire script targets `mini:/Volumes/Tabletop/Office/code-buddy/play-kit/` -> `~/Documents/Countertop/code-buddy` | Remove personal `update-mbp.sh` from public repo (keep personal pull-only workflow in private machine dotfiles/harness, or replace with generic `scripts/update-from-remote.sh` requiring explicit `--source` and defaulting `--dest` to `~/.local/share/owo-mux`) |
| `scripts/mini-aqua-tmux-bootstrap.sh:4,14-16,98-99,121` | `dev.constdecimalserrno.code-buddy.tmux-aqua`, `mini`, `/Volumes/Tabletop` | Rename to `scripts/macos-aqua-tmux-bootstrap.sh`; label `dev.constdecimalserrno.owo-mux.tmux-aqua`; `doctor` requires explicit `<ssh-alias>` and defaults check dir to `$HOME` |
| `scripts/restore-sessions.sh:27-46` | `CODE_BUDDY_LOCAL_HOST` default `"mbp"`, `CODE_BUDDY_*` envs | `OWO_MUX_LOCAL_HOST` default `"local"`, `OWO_MUX_*` envs (optional 1-release fallback to `CODE_BUDDY_*`) |
| `scripts/bench-runtime-macos.sh:15,73-80` | Refuses to run unless `/Volumes/Tabletop` exists or `CODE_BUDDY_TMPDIR` set | Default to `${OWO_MUX_TMPDIR:-${TMPDIR:-/tmp}}` |
| `scripts/test-ship-and-update.sh:5-9` | `TMP_BASE="${CODE_BUDDY_TEST_TMP_ROOT:-/Volumes/Tabletop/.tmp}"` | Default to `${OWO_MUX_TEST_TMP_ROOT:-${TMPDIR:-/tmp}}` |
| `docs/remote-mini-host.md` | Mac Mini / MacBook Pro / `/Volumes/Tabletop/Office` guide | Rename to `docs/remote-ssh-hosts.md` with neutral `devbox` / `~/projects` examples |
| `AGENTS.md:3,9,27` | `local (mbp)`, `remote (ssh mini)`, `constdecimalserrno/code-buddy`, `publish on mini` | Neutral local + remote SSH framing, `OwO-Workshop/owo-mux` |
| `crates/*/tests/*.rs` & `benches/*.rs` | Fixture literals `"mbp"`, `"MacBook Pro"`, `"mini"`, `"/Volumes/Tabletop/..."` | Replace with `"local"`, `"Local"`, `"devbox"`, `"/workspace/..."` |

---

## 4. Compatibility Shims (1-Release Deprecation Window)

To avoid breaking existing users upgrading from `code-buddy` to `owo-mux` v0.2:

1. **Config file fallback (`host_config.rs`, `tickets.rs`, `control.rs`):**
   - Primary path: `$XDG_CONFIG_HOME/owo/mux.toml` or `~/.config/owo/mux.toml`.
   - If the primary path does not exist AND `~/.config/code-buddy/config.toml` exists: load the legacy file and emit a single stderr warning (`owo-mux: reading legacy ~/.config/code-buddy/config.toml; migrate to ~/.config/owo/mux.toml (removed next release)`).
   - Never silently merge both files; if `~/.config/owo/mux.toml` exists, it is authoritative.
2. **Worktree hook fallback (`worktree_dispatch.rs`):**
   - Check `.owo-mux/setup.sh` first. If absent and `.code-buddy/setup.sh` exists, run it with a deprecation warning on stderr.
3. **Theme preset alias (`theme.rs`):**
   - Set `ThemePreset::OwoBrass` as `#[default]` (`"owo-brass"` / `"default"`). Keep `"midnight"`, `"nord"`, `"gruvbox"`, `"catppuccin"`, `"slate-light"` working without breaking existing `set_theme` scripts.
4. **Icon pack & legacy species fallback (`icon_packs.rs`, `buddies.rs`, `session_persistence.rs`):**
   - `IconPackId::parse` accepts legacy aliases `"codebuddystandard" | "codebuddy" | "standard"` → `IconPackId::OwOStandard`.
   - Old `sessions.json` or `settings.json` entries referencing the deleted `fitness_frenzy` pack or Fitness Frenzy species names degrade cleanly to deterministic `IconPackId::OwOStandard` rotation instead of failing session restore.

---

## 5. `OwO Brass` Default Theme Mapping (`MUX-03`)

Match `owo-brand-kit/tokens/tokens.json` verbatim in `crates/owo-mux-core/src/theme.rs` and `crates/owo-mux-core/src/terminal.rs`:

| Token (`ThemeColors` / `terminal.rs`) | Hex | Brand Kit Token |
|----------------------------------------|-----|-----------------|
| `bg_window` / `DEFAULT_TERMINAL_BG` | `0x101113` | `surfaces.anodized` (Anodized Black) |
| `bg_panel` | `0x17191D` | `surfaces.milled` (Milled Panel) |
| `bg_surface` | `0x121417` | `surfaces.recessed` (Recessed) |
| `bg_surface_active` | `0x1F2228` | `surfaces.elevated` (Elevated) |
| `bg_surface_hover` | `0x1F2228` | `surfaces.elevated` (Elevated) |
| `border_subtle` | `0x262930` | `borders.hairline` opaque equivalent |
| `border_accent` | `0x8DB4FF` | `brand.starlight` (Starlight Blue focus) |
| `text_primary` / `DEFAULT_TERMINAL_FG` | `0xECEAE4` | `ink.primary` (Warm Ink) |
| `text_secondary` | `0xB8B6B0` | Secondary warm ink |
| `text_muted` | `0x8C8F96` | `ink.muted` (Muted) |
| `status_running` | `0x56D364` | `states.happy` (Status Green) |
| `status_attention` | `0xE3B341` | `states.working` (Working Amber) |
| `status_stopped` | `0x7C5CFF` | `states.idle` (Idle Violet) |
| `status_error` | `0xFF6A5C` | `states.alert` (Alert Coral) |
| `context_warn` | `0xE3B341` | `states.working` (Working Amber) |
| `accent_primary` | `0xC8A86B` | `brand.brass` (Satin Brass) |
| `accent_primary_hover` | `0xDEC084` | `brand.brassHighlight` (Brass Highlight) |
| `DEFAULT_TERMINAL_CURSOR` | `0x8DB4FF` | `brand.starlight` (Starlight Blue) |

Also update `SAMPLE_WASM_CSS` (`artifact_server.rs:100-144`) from Midnight hexes (`#0b0e14`, `#11151f`, `#34d399`) to OwO Brass (`#101113`, `#17191d`, `#c8a86b`, `#eceae4`).

---

## 6. `OwOStandard` Minimal 2-Color Pincer-Family Character Kit & Pack Migration (`MUX-04`)

Replace the private Fitness Frenzy sprite pack and rebrand the default character pack directly in `crates/owo-mux-core/src/icon_packs.rs`, `buddies.rs`, `crates/owo-mux-app/src/buddy_sprites.rs`, and `standard_pack.rs`:

- **Strict 2-color & grid rules (enforced by automated test):**
  - Every character frame uses **strictly 2 opaque colors: 1 flat signature color from `tokens.json` + Pure White (`#FFFFFF`)** for eyes, `w` mouth, and floating pose text (`!`, `?`, `z`). Zero outlines, zero gradients, zero multi-tone shading, zero screen bezels.
  - Chunky `16×16` logical pixel grid upscaled `4×` nearest-neighbor to `64×64` Retina BGRA8/RGBA (modeled directly on **Pincer** — Space Invaders / pocket critter simplicity).
  - SVG masters use `viewBox="0 0 16 16"` with `shape-rendering="crispEdges"`, strictly 2 colors.
- **Pack changes:**
  - Delete `IconPackId::FitnessFrenzy` (13 Fitness Frenzy pets + `assets/fitness-frenzy/*.png` + `ROBOT_BACKGROUND_KEY_RGBA` chroma-key code) completely.
  - Rebrand `IconPackId::CodeBuddyStandard` → **`IconPackId::OwOStandard`** (`#[default]`, slug `"owo_standard"`, label `"OwO"`, legacy parse aliases `"codebuddystandard" | "codebuddy" | "standard"`).
  - Keep `IconPackId::Agent` (`"Agent (Auto)"`) as Pack 2, extending it to open CLI agents alongside Claude Code, Codex, Gemini/Antigravity, and Shell.
- **8 Default `OwOStandard` Characters (replacing `StandardBuddy::ALL` 1:1 — `pincer` #1 flagship, `spark` replaces `orb`):**
  1. `pincer` ("Pincer") — Alert Coral `#FF6A5C` + `#FFFFFF` (flagship blocky pixel crab with raised claws & 4 legs)
  2. `owo_bot` ("Owo") — Starlight Blue `#8DB4FF` + `#FFFFFF` (blocky invader-bot with 2 antenna nubs & 2 feet)
  3. `neko` ("Neko") — Idle Violet `#7C5CFF` + `#FFFFFF` (blocky pixel cat with 2 triangle ears & tiny tail)
  4. `clack` ("Clack") — Satin Brass `#C8A86B` + `#FFFFFF` (blocky keycap-critter with top switch stem & 2 feet)
  5. `pip` ("Pip") — Status Green `#56D364` + `#FFFFFF` (blocky blob/frog-bot with tiny arms & 2 feet)
  6. `hex` ("Hex") — Telemetry Cyan `#39C5CF` + `#FFFFFF` (blocky hex chip-critter with 2 feelers & 3 pin-feet)
  7. `spark` ("Spark") — Working Amber `#E3B341` + `#FFFFFF` (blocky axolotl/star-tuft critter with side frills & 2 feet)
  8. `wisp` ("Wisp") — Keycap Gray `#949494` + `#FFFFFF` (blocky 3-bump wavy pixel ghost)
- **4-Pose × 8-Frame Animation Contract (`64×64` Retina, `512×256` strips, `512×2048` master atlas):**
  - `Typing` (`125 ms` / 8 fps): 1 px limb/ear/claw wiggle, eye glance, blink `- w -` on frame 6.
  - `Waving` (`125 ms` / 8 fps, `NeedsAttention`): 1–2 px hop, `^ w ^` happy eyes, crisp white `!` badge.
  - `Snoozing` (`500 ms` / 2 fps, `Stopped`): uniformly dimmed ~62% luma (still strictly 2 colors), `u _ u` sleepy eyes, drifting white `z`.
  - `Alarmed` (`110 ms` / ~9 fps, `Error`): ±1 px shake, `! w !` / `> w <` startled eyes, flashing white `?` badge.
- **Asset Copy Map (`owo-brand-kit/assets/owo-buddies/` → `crates/owo-mux-app/assets/owo-buddies/`):**
  - `owo-buddies-sheet.png` (`512×2048` master atlas), `strips/<slug>.png` (8 × `512×256` strips), `markers.png` (pure-white `#FFFFFF` `!`, `?`, `z` badge strip), `svg/<slug>.svg` (8 × `viewBox="0 0 16 16"` `crispEdges` 2-color vector masters), `owo-buddies.json` (manifest), `generate_owo_buddies.py` (clean-room Apache-2.0 generator with automated 2-color test). (`concepts/` stays in `owo-brand-kit` as design reference.)

---

## 7. Agent-Agnostic Profiles (`MUX-05`)

Replace hardcoded agent logic in 4 files with a single `[agents.<id>]` configuration model in `crates/owo-mux-core/src/agents.rs` parsed from `~/.config/owo/mux.toml`:

1. `crates/owo-mux-app/src/panels/tickets.rs:16` — remove `const DISPATCH_AGENT_PRESETS: [&str; 4] = ["agy", "claude", "codex", "zsh"];`.
2. `crates/owo-mux-core/src/tickets.rs:17,1161-1172` — remove hardcoded `DEFAULT_DISPATCH_AGENT = "agy"` and `match binary_name { "agy" => ... }`.
3. `crates/owo-mux-app/src/local_pty.rs:53-59` — make `SCRUBBED_PARENT_ENV_VARS` base list (`TMUX`, `TMUX_PANE`, `TERM_PROGRAM_VERSION`, `ITERM_SESSION_ID`) extensible via per-agent `scrub_env = [...]` (e.g., `claude` scrubs `CLAUDECODE`).
4. `crates/owo-mux-core/src/telemetry.rs:19-34` — merge profile `telemetry_keywords` into `STATUSLINE_KEYWORDS`.

Built-in default profiles (zero-config out of the box, all overridable in `mux.toml`):
`agy`, `claude`, `codex`, `opencode`, `goose`, `crush`, `aider`, `zsh`.

---

## 8. OwO Terminal State Bridge (`MUX-06`)

Bridge aggregated OwO Mux cockpit state into **OwO Terminal S1-Audio (V3)** Wire Protocol v1 (`avatar.set`, `foley.play`, `rgb.set`) behind a strict opt-in `[terminal_bridge]` config section (disabled by default):

| OwO Mux Aggregate State | OwO Terminal Avatar State | Default Foley Cue | Coplanar RGB Accent |
|-------------------------|---------------------------|-------------------|---------------------|
| Any session `Error` | `alert` | `tone_alert` | `#FF6A5C` |
| Any session `NeedsAttention` | `alert` (or `working` for permission) | `tone_alert` / `chime_soft` | `#E3B341` |
| Active session `Running` (recent output burst) | `working` | *(silent)* | `#E3B341` |
| Active session `Running` (post-Enter thinking grace) | `thinking` | `pulse_think` | `#39C5CF` |
| Session transitioned `Running` -> `Stopped` cleanly | `happy` (transient 4 s -> `idle`) | `ding_happy` | `#56D364` |
| All sessions idle / waiting | `idle` | *(silent)* | `#7C5CFF` |
| No activity > `sleep_after_secs` (default `600`) | `sleeping` | `whoosh_sleep` | `#282A5C` |

---

## 9. Edge Cases & Gotchas Caught During Audit

1. **`scripts/comment-ceiling.json` will break CI on crate rename:** `scripts/ci.sh:18` runs `python3 scripts/check-comments.py`, which validates 80 exact paths under `crates/code-buddy-{app,core}/...`. Update every path in `scripts/comment-ceiling.json` in `MUX-03`.
2. **Root `LICENSE` is currently missing and `Cargo.toml:11` says `MIT`:** `MUX-01` must both add the full `LICENSE` (Apache-2.0) AND change `workspace.package.license = "Apache-2.0"`.
3. **macOS 104-byte `sun_path` limit on SSH `ControlPath`:** `host_config.rs:30,468` enforces `MAX_CONTROL_PATH_BYTES = 86`. `/tmp/owo-mux-ssh-<user>/s-<16-hex>.sock` is 4 bytes longer than `/tmp/cb-ssh-<user>/s-<16-hex>.sock` — keep `current_user_socket_tag()` bounded so total path length always stays `<= 86` bytes (add a unit test for a 32-char username!).
4. **`scripts/build-ambient-wasm.sh:5` hardcodes `crates/code-buddy-app/assets/ambient-wasm`:** Update in `MUX-03` and verify `ambient-wasm/lib.rs` compiles cleanly with `rustc --target wasm32-unknown-unknown`.
5. **Fitness Frenzy sprites and `IconPackId::FitnessFrenzy` are baked into both core and app crates:** `icon_packs.rs` defaults to `IconPackId::FitnessFrenzy` (13 pets) alongside `CodeBuddyStandard` (`StandardBuddy::ALL`, 8 SDF companions), and `buddy_sprites.rs:48-70` hardcodes `pets.png` (`64x144`), `robot_spritesheet_full.png` (`180x64`, purple chroma key `[118, 66, 138, 255]`), and `misc_sprite_sheet.png` (`16x80`). `MUX-04` must delete `IconPackId::FitnessFrenzy` and `assets/fitness-frenzy/*`, rebrand `CodeBuddyStandard` → `OwOStandard` (`#[default]`, keeping `"codebuddystandard" | "codebuddy" | "standard"` parse aliases), and wire the `512×2048` 2-color Pincer-family atlas (`16×16` logical @4x) + pure-white `markers.png` strip cleanly with an automated strict 2-color frame test.

---

## 10. Verification Commands

Run after every ticket (and before opening any PR):

```bash
# Full workspace format, comment-ceiling, clippy (-D warnings, deny unwrap/expect/panic), and test suite
./scripts/ci.sh check

# Explicit cargo verification (including sim feature)
cargo test --workspace
cargo test -p owo-mux-core --features sim
cargo clippy --workspace --all-targets -- -D warnings

# Shell script syntax & integration checks
bash -n scripts/*.sh
./scripts/test-ship-and-update.sh

# Verify zero remaining legacy/personal leaks after MUX-02, MUX-03 & MUX-04
grep -rnE "/Volumes/Tabletop|Countertop|code-buddy|code_buddy|CodeBuddy|Code Buddy|fitness-frenzy|fitness_frenzy|Fitness Frenzy|FitnessFrenzy|CodeBuddyStandard|LilCoach|MrMelts" crates/ scripts/ docs/ Cargo.toml README.md AGENTS.md || true
```
