# OwO Terminal Migration Guide (`owo-terminal` + `3-key-claude` -> `OwO-Workshop/owo-hardware`)

Complete agent execution playbook for updating `/Volumes/Tabletop/Office/owo-terminal` and folding `/Volumes/Tabletop/Office/3-key-claude` into `host/macros-macos/` as **OwO Macros** under **The OwO Line**.

> **Staging rule:** Do not edit `owo-terminal` or `3-key-claude` until the brand kit (`BRAND-KIT.md`, `tokens/tokens.json`, `templates/*`) and tickets (`TERM-01`..`TERM-05`) are approved. Work one ticket per branch/worktree (`RULE-034`), test first (`RULE-030`), and run firmware + host + Swift verification suites after every change.

---

## 1. Pre-Flight Checks

Before starting `TERM-01`, verify the baseline state of both source repositories:

```bash
git -C /Volumes/Tabletop/Office/owo-terminal status -sb
git -C /Volumes/Tabletop/Office/owo-terminal log -n 5 --oneline
make -C /Volumes/Tabletop/Office/owo-terminal/firmware test
make -C /Volumes/Tabletop/Office/owo-terminal/firmware/owo-pad test
npm --prefix /Volumes/Tabletop/Office/owo-terminal/host run ci
/Volumes/Tabletop/Office/3-key-claude/install.sh test
```

### Ticket Execution Order

| Order | Ticket | Goal | Depends On |
|-------|--------|------|------------|
| 1 | [TERM-01](../tickets/TERM-01-legal-governance.md) | Apache-2.0 (`LICENSE-SOFTWARE` + `package.json`), full `CERN-OHL-P-2.0` (`LICENSE-HARDWARE`), GPLv2 QMK notice, No-CLA governance | — |
| 2 | [TERM-02](../tickets/TERM-02-oss-path-scrub-fw-drift.md) | Scrub 34 hardcoded Tabletop paths + 193 `uwu-terminal` refs, add root `.gitignore` (`__pycache__`), verify `ADR-0012` sync (`66369ba`) | `TERM-01` |
| 3 | [TERM-03](../tickets/TERM-03-absorb-3kc-owo-helper.md) | Fold `3-key-claude` into `host/macros-macos/` as **OwO Macros** *(originally seeded as OwO Helper)*, add `ADR-0013`, target `owo-mux ctl` first, agent-agnostic scripts, archive `3-key-claude` | `TERM-01`, `TERM-02` |
| 4 | [TERM-04](../tickets/TERM-04-fix-f13-keymap-profiles.md) | Fix blocking `F13` + `LT()` collision across QMK/Vial, OwO Studio 1-click preset, and OwO Macros keypad profiles + configurable hotkeys | `TERM-03` |
| 5 | [TERM-05](../tickets/TERM-05-agnostic-mcp-fonts-pid.md) | Universal MCP docs for 6+ clients, self-hosted `Space Grotesk` + `JetBrains Mono` in OwO Studio, official `pid.codes` USB PID (replacing `0x0002`) | `TERM-01`, `TERM-02` |

---

## 2. Preserved Product Names & New Component Boundaries

Keep existing **OwO Terminal** branding intact and reconcile the new macOS hotkey daemon via `ADR-0013`:

| Component | Path in `owo-terminal` | Role | License |
|-----------|------------------------|------|---------|
| **OwO Terminal** (S1-Audio V3) | `hardware/`, `firmware/` | CNC aluminum/brass desktop hardware + ESP32-S3 firmware | Hardware: `CERN-OHL-P-2.0`, Firmware: `Apache-2.0` |
| **OwO Pad** (2×1 3-key) | `hardware/`, `firmware/owo-pad/` | Magnetic detachable 3-key RP2040 mechanical keypad | Hardware: `CERN-OHL-P-2.0`, Core C: `Apache-2.0`, QMK/Vial `.uf2` build: `GPL-2.0-or-later` notice |
| **OwO Protocol** (`@owo-workshop/protocol`) | `host/protocol/` | Wire Protocol v1 COBS/CRC-16 codec + virtual simulator | `Apache-2.0` |
| **OwO Terminal MCP** (`@owo-workshop/mcp`, `owo-terminal-mcp`) | `host/mcp/` | Agent-agnostic stdio MCP bridge over USB CDC-ACM | `Apache-2.0` |
| **OwO Studio** (`@owo-workshop/web`) | `host/web/` | Zero-install GitHub Pages WebSerial + Vial WebHID configurator & 3D Digital Twin | `Apache-2.0` |
| **OwO Macros** (`OwO Macros.app`, `OwOMacros`) | `host/macros-macos/` | Optional headless macOS daemon for OS-level global hotkeys (`Hop` + `Macros`) | `Apache-2.0` |

### Reconciling `ADR-0004` (`docs/adr/0013-owo-macros-macos-companion.md`)

`docs/adr/0004-github-pages-webserial-and-mini-mcp.md` explicitly rejected a native desktop *hardware configurator* app. **`ADR-0013`** preserves that rule verbatim and draws a crisp boundary:
- **OwO Studio** (`host/web/`) remains the sole hardware configurator (AMOLED, Foley, RGB, Vial keymap, Firmware flash, Factory Wipe) with zero install required.
- **OwO Macros** (`host/macros-macos/`) is an *optional* macOS companion that handles what a browser cannot: OS-level global Carbon hotkeys (`F13` Hop, `F16`–`F18` Macros), `owo-mux ctl` / iTerm2 / Ghostty window focusing, and local script/type macros. OwO Terminal, OwO Pad Talk/Confirm keys, and OwO Studio all work 100% without OwO Macros.

---

## 3. Exact `file:line` Scrub & Firmware Drift Audit (`TERM-02`)

### 3.1 Hardcoded Local Paths & Legacy `uwu-terminal` Refs
Verified via grep on `/Volumes/Tabletop/Office/owo-terminal`:
- **34 files** contain hardcoded `/Users/constdecimalserrno/Documents/Tabletop/Office/uwu-terminal` (primarily Blender `build_blowout.py`, `build_render.py`, and ECAD/CAD generator scripts under `hardware/`).
  - Replace `REPO_ROOT = "/Users/constdecimalserrno/Documents/Tabletop/Office/uwu-terminal"` with `REPO_ROOT = str(Path(__file__).resolve().parents[N])` (exact parent depth per script).
  - Replace `TMP_DIR = "/Volumes/Tabletop/.tmp/uwu-terminal/..."` with `os.path.join(os.environ.get("OWO_TMP_DIR", tempfile.gettempdir()), "owo-terminal", ...)`.
- **193 occurrences** of `uwu-terminal` across scripts and docs (`docs/mockups/00-wooting-uwu-stealth-reference/NOTES.md:12`, `hardware/**/*.py`, etc.).
  - Scrub every repo-slug/path reference to `uwu-terminal` -> `owo-terminal`.
  - **Preserve** legitimate hardware references to the third-party **Wooting UwU** keypad and protocol enum value `uwu_match` (if locked by Wire Protocol v1 compatibility in `docs/PROTOCOL.md` / `host/protocol`).
- **Python bytecode artifacts:** Add root `.gitignore` ignoring `__pycache__/`, `*.py[cod]`, `.DS_Store`, `node_modules/`, `firmware/build_host/`, `firmware/owo-pad/build_host/`, `host/macros-macos/.build/`, and delete:
  - `hardware/ecad/libraries/__pycache__/`
  - `hardware/ecad/owo-terminal/__pycache__/`

### 3.2 `ADR-0012` Dock-Detect ADC Drift — Already Landed on `main`!
> **Important edge case caught during audit:** Commit `66369ba` (`feat(firmware): sync Terminal V3 pinout & resistive POGO_DOCK_ID to ADR-0012 (#46)`) is already at `HEAD` on `main`.
> - `firmware/main/app_main.c:34-37,89-91,146-158` ALREADY calls `pogo_dock_drv_init`, `pogo_dock_drv_poll`, and `owo_pogo_dock_is_pad_docked(&s_pogo_dock)` backed by GPIO5 ADC median-of-3 sampling in `firmware/components/owo_drivers/src/pogo_dock_drv.c:80-109`.
> - **Do NOT revert or blindly edit `app_main.c:32`** (line 32 is now `rt_now_ms`).
> - Instead, verify `make -C firmware test` passes on both `terminal_v3` and `waveshare_241` targets AND scrub remaining stale `DRV5032` Hall-sensor dock-detect prose in docs (notably `docs/adr/0004-github-pages-webserial-and-mini-mcp.md:14`).

---

## 4. Folding `3-key-claude` into `host/macros-macos/` (`TERM-03`)

### 4.1 Directory & Identity Map

| Surface | Legacy (`3-key-claude` / `OwO Helper`) | Target (`owo-hardware/host/macros-macos/`) | Source File(s) |
|---------|-------------------------|--------------------------------------------|----------------|
| Repo location | `constdecimalserrno/3-key-claude` | `OwO-Workshop/owo-hardware` (`host/macros-macos/`) | Move `helper/*`, `examples/*`, `install.sh` |
| App Bundle | `3-key Claude.app` / `OwO Helper.app` | `OwO Macros.app` | `install.sh:14`, `Info.plist:10` |
| Short Name | `3KC` / `OwO Helper` | `OwO Macros` | `install.sh:15`, `Info.plist:8`, `menubar.swift:29,37,44,63` |
| Executable | `3KeyClaude` / `OwOHelper` | `OwOMacros` | `install.sh:16`, `Info.plist:12` |
| Bundle ID | `dev.constdecimalserrno.uwu` / `dev.constdecimalserrno.owo-helper` | `dev.constdecimalserrno.owo-macros` | `install.sh:13`, `Info.plist:6` |
| Release DMG | `3KeyClaude.dmg` / `OwOHelper.dmg` | `OwOMacros.dmg` | `install.sh:7,20,185` |
| Build Dir | `${TMPDIR:-/tmp}/uwu-build` | `${TMPDIR:-/tmp}/owo-macros-build` | `install.sh:18` |
| Log Prefix | `uwu:` / `owo-helper:` | `owo-macros:` | `install.sh:25`, `main.swift:10` |
| Carbon HotKey Signature | `0x7577_7521` (`"uwu!"`) | `0x6F77_6F21` (`"owo!"`) | `main.swift:241` |
| Config Folder | `~/.config/uwu/` | `~/.config/owo/` | `main.swift:6-7`, `menubar.swift:7,153`, `install.sh:23` |
| Actions File | `~/.config/uwu/actions.json` | `~/.config/owo/actions.json` | `main.swift:7`, `core.swift:51` |
| Default Script 1 | `examples/new-claude-session.sh` | `examples/new-agent-session.sh` | `actions.json:2`, `examples/*`, `tests.swift:26-27` |
| App & Menu Bar Icon | UwU face (`U` eyes + `w` mouth) on `#000` | OwO face (`O` eyes + `w` mouth) on `#101113` + `#C8A86B` brass accent (monochrome template in menu bar) | `icon.swift`, `menubar.swift:182-206` |

### 4.2 Legacy Auto-Migration & Retirement
1. **`~/.config/uwu/` -> `~/.config/owo/` (on first launch of `OwO Macros`):**
   - If `~/.config/owo/actions.json` does not exist AND `~/.config/uwu/actions.json` exists: create `~/.config/owo/`, copy `actions.json`, `scripts/`, and `examples/` non-destructively (leaving `~/.config/uwu/` intact as a backup), log migration, and if `actions.json` still points at unmodified `"examples/new-claude-session.sh"`, rewrite it to `"examples/new-agent-session.sh"`.
2. **Retiring `3-key Claude.app` (`dev.constdecimalserrno.uwu`), `UwU Helper.app`, & `OwO Helper.app` (`dev.constdecimalserrno.owo-helper`):**
   - Because the Bundle ID changes from `dev.constdecimalserrno.uwu` / `dev.constdecimalserrno.owo-helper` to `dev.constdecimalserrno.owo-macros`, `main.swift:25`'s single-instance check will NOT catch an already-running `3-key Claude.app` or `OwO Helper.app`!
   - Update `install.sh` `migrate()` AND first-launch check in `main.swift` to detect running/installed `dev.constdecimalserrno.uwu` (`3-key Claude.app`, `UwU Helper.app`) and `dev.constdecimalserrno.owo-helper` (`OwO Helper.app`), run `--uninstall` + terminate it, and warn/remove old app copies so two hotkey daemons never fight over `F13`/`F16..18`.

### 4.3 OwO Mux-First Hop Routing
Update `core.swift` and `main.swift` so pressing **Hop** (`F13`) follows this deterministic priority:
1. **Check `owo-mux` live control socket first:** Check whether `~/Library/Application Support/owo-mux/control.sock` exists and responds (bounded timeout `<= 500 ms`, never blocking).
   - If live: invoke `owo-mux ctl sessions next-attention` (or direct Unix socket JSON-RPC `focus_next_attention`).
   - If no session needs attention (or `owo-mux` is already on the only attention session), invoke `owo-mux ctl sessions cycle next` (which also activates `OwO Mux`).
   - Return early — zero AppleScript calls needed when OwO Mux owns the session loop!
2. **Fallback to iTerm2 / Ghostty AppleScript:** If `control.sock` is absent or unreachable, execute the existing deterministic AppleScript cycle across `com.googlecode.iterm2` and `com.mitchellh.ghostty`.
3. **Pure core testability (`core.swift` / `tests.swift`):** Model OwO Mux socket state (`owoMuxLive: Bool`, `owoMuxHasAttention: Bool`) inside `World` and add `.owoMuxNextAttention` / `.owoMuxCycleNext` cases to `Effect` so `tests.swift` covers every transition without spawning processes or sockets.

### 4.4 Agent-Agnostic Example Scripts
Replace Claude-only examples:
- `examples/new-agent-session.sh` (replaces `new-claude-session.sh`):
  - Honors `AGENT_CMD` (default auto-detect first available of `claude`, `codex`, `agy`, `opencode`, `goose`, `aider`, else `$SHELL`).
  - If `owo-mux` socket is live and `TERMINAL` is unset, opens a new session via `owo-mux ctl sessions create --cwd "$FOLDER" --program "$AGENT_CMD"`; otherwise opens iTerm2 / Ghostty / Apple Terminal.
- `examples/scratch-agent.sh` (replaces `scratch-claude.sh`): creates `~/scratch/<timestamp>` and execs `new-agent-session.sh "$DIR"`.
- `examples/new-agent-session.applescript` (replaces `new-claude-session.applescript`): parameterizes `property agentCommand : "claude"` with comment explaining any CLI agent works.

### 4.5 Archiving `constdecimalserrno/3-key-claude`
Once `TERM-03` and `TERM-04` merge into `OwO-Workshop/owo-hardware`:
1. Commit a concise redirect `README.md` in `constdecimalserrno/3-key-claude` pointing users to `OwO-Workshop/owo-hardware` (`host/macros-macos/`) and `OwOMacros.dmg` releases.
2. Mark `constdecimalserrno/3-key-claude` as **Archived** on GitHub (after human confirmation).

---

## 5. Fixing the Blocking `F13` + `LT()` Collision (`TERM-04`)

### Root Cause
Two incompatible key assignments currently break out-of-the-box pairing of **OwO Pad** + **OwO Macros**:
1. **`F13` collision:** `firmware/owo-pad/keyboards/owo_pad/keymaps/vial/keymap.c:22` maps Left key to `LT(LAYER_MEDIA, KC_F13)` ("Voice/Dictation"), while `3-key-claude/helper/main.swift:50` binds global `kVK_F13` to **Hop**. Pressing Talk on a stock OwO Pad hops terminals instead of starting dictation.
2. **`LT()` modifier collision:** Wrapping `KC_RCTL` (Right Control — macOS Dictation / Wispr Flow Talk key) inside QMK `LT(layer, kc)` is invalid/broken because `LT()` delays key delivery until tapping-term/release and only encodes 8-bit basic keycodes cleanly without modifier hold semantics.
3. **Missing keycodes in OwO Studio:** `host/web/src/pad-controller.ts:78-111` (`QMK_KEYCODE_MAP` and `PAD_COMMON_KEYCODES`) omits `KC_RCTL`, `KC_F16`, `KC_F17`, `KC_F18`, and `LT(...)` layer-tap entries.

### Locked Conflict-Free 4-Layer OwO Pad Keymap ("Talk / Hop / Confirm")

| Layer | Key 0 (Left) | Key 1 (Middle) | Key 2 (Right) | Notes |
|-------|--------------|----------------|---------------|-------|
| **Layer 0 (`LAYER_BASE`)** | `KC_RCTL` *(unwrapped!)* | `LT(LAYER_MACROS, KC_F13)` | `LT(LAYER_RGB, KC_ENT)` | Pure zero-lag Talk modifier; Tap Middle = Hop (`F13`), Tap Right = Confirm (`Enter`) |
| **Layer 1 (`LAYER_MACROS`)** *(Hold Middle)* | `KC_F16` (Macro 1) | `KC_TRNS` | `KC_F17` (Macro 2) | Hold Hop + Left/Right triggers Macros 1 & 2 |
| **Layer 2 (`LAYER_RGB`)** *(Hold Right)* | `KC_F18` (Macro 3) | `LT(LAYER_UTILITY, RGB_MOD)` | `KC_TRNS` | Hold Confirm + Left = Macro 3; Tap Middle = Next RGB effect; Hold Middle = Layer 3 |
| **Layer 3 (`LAYER_UTILITY`)** *(Hold Right -> Hold Middle)* | `QK_BOOT` | `KC_TRNS` | `EE_CLR` | Full reachability on 3 physical keys (once Middle activates `LT`, releasing Right lets Right tap `EE_CLR`) |

Every keycode across all 4 layers is physically reachable on 3-key hardware, `DYNAMIC_KEYMAP_LAYER_COUNT` stays `4`, `KC_RCTL` has zero `LT()` wrapper, and `F13` is exclusively Hop.

### Synchronized Updates Required in `TERM-04`
1. **Firmware:** Update `firmware/owo-pad/keyboards/owo_pad/keymaps/vial/keymap.c`, `firmware/owo-pad/tests/qmk_stubs/quantum.h` (add `KC_RCTL 0x00E4u`, `KC_F16 0x006Bu`, `KC_F17 0x006Cu`, `KC_F18 0x006Du`), and `firmware/owo-pad/tests/test_owo_pad_qmk_integration.c:241-259`.
2. **OwO Studio (`host/web/`):**
   - Update `host/web/src/pad-controller.ts` `QMK_KEYCODE_MAP`, `PAD_COMMON_KEYCODES`, and `DEFAULT_LAYERS` to match the locked 4-layer map (also clean stale comments referencing removed `owo_pad_keymap_logic.c`).
   - Add a **1-click "Apply Talk / Hop / Confirm Preset"** button in `host/web/index.html` (OwO Pad tab) that sends VIA dynamic keymap packets for Layers 0–3 over WebHID and refreshes the 3D Digital Twin.
3. **OwO Macros (`host/macros-macos/`):**
   - **Setup Step 2 keypad profiles (`setup.swift`):** Replace hardcoded Wooting UwU page with a segmented selector:
     - **OwO Pad (3-key):** 1-click button opening OwO Studio (`#pad`) + live verification of Talk (`Right Ctrl`), Hop (`F13`), Confirm (`Return`), and hold-layer Macros (`F16`–`F18`).
     - **Wooting UwU (6-key):** Retains Wootility share code + onboard slot 1 steps.
     - **Custom Keypad / Keyboard:** Shows expected keycodes + link to custom hotkey bindings.
   - **Configurable hotkeys (`core.swift`, `main.swift`, `menubar.swift`):** Allow overriding Hop (`F13`) and Macro 1–3 (`F16`–`F18`) virtual keycodes via `~/.config/owo/hotkeys.json` (or optional object form of `actions.json`, staying 100% backwards-compatible with plain JSON array `actions.json`).

---

## 6. Universal MCP, Self-Hosted Fonts, & `pid.codes` PID (`TERM-05`)

1. **Universal MCP (`host/mcp/package.json`, `host/mcp/README.md`):**
   - Update `host/mcp/package.json:4` description to remove Claude-only phrasing (`"Agent-agnostic MCP server bridging AI coding sessions to OwO Terminal S1-Audio (V3) over the open USB Wire Protocol v1"`).
   - Update `host/mcp/README.md` with copy-paste install blocks for **6+ MCP clients**:
     1. Claude Code (`claude mcp add`)
     2. Antigravity (`agy` MCP config)
     3. OpenAI Codex CLI (`~/.codex/config.toml`)
     4. OpenCode (`opencode.json`)
     5. Cursor (`.cursor/mcp.json`)
     6. Windsurf / Zed / Goose
2. **Self-hosted fonts in OwO Studio (`host/web/`):**
   - Remove `<link rel="preconnect" href="https://fonts.googleapis.com" />`, `fonts.gstatic.com`, and Google Fonts stylesheet from `host/web/index.html:16-21`.
   - Bundle `Space Grotesk` (`400`, `500`, `600`, `700`) and `JetBrains Mono` (`400`, `500`, `600`) `.woff2` files (OFL-1.1, with `OFL.txt` notice) in `host/web/public/fonts/` and declare `@font-face` rules in `host/web/src/styles.css`.
   - Align `--danger` (`#FF6A5C`) and `--ok` (`#56D364`) in `host/web/src/styles.css:12-13` with `owo-brand-kit/tokens/tokens.json`.
3. **Official `pid.codes` USB PID for OwO Pad (replacing `0x0002`):**
   - Open PR to `pidcodes/pidcodes.github.com` requesting a permanent PID under `VID 0x1209` for `OwO-Workshop/owo-hardware` (**OwO Pad**).
   - Once assigned (`0xXXXX`), update atomically across:
     - `firmware/owo-pad/keyboards/owo_pad/keyboard.json:10`
     - `firmware/owo-pad/keyboards/owo_pad/keymaps/vial/vial.json:4`
     - `firmware/owo-pad/README.md:72`
     - `host/protocol/src/constants.ts` (and any WebHID filter constants in `host/web/src/pad-controller.ts`)
     - `docs/SPEC.md` & `docs/PROTOCOL.md`

---

## 7. Verification Commands

Run all relevant suites after each ticket:

```bash
# 1. Terminal ESP32-S3 host tests (both Terminal V3 and Waveshare 2.41 targets, ASan+UBSan)
make -C firmware test

# 2. OwO Pad C unit tests + QMK integration tests + JSON/Vial/build-graph validator
make -C firmware/owo-pad test

# 3. Host TypeScript workspaces (@owo-terminal/{protocol,mcp,web}): typecheck, Vitest, bundle
npm --prefix host run ci

# 4. OwO Macros Swift unit tests + local build check (after TERM-03)
./host/macros-macos/install.sh test
./host/macros-macos/install.sh build

# 5. Scrub verification (after TERM-02 & TERM-05)
grep -rnE "/Users/constdecimalserrno/Documents/Tabletop|uwu-terminal|fonts\.googleapis|fonts\.gstatic" \
  firmware/ hardware/ host/ docs/ README.md AGENTS.md --exclude-dir=node_modules --exclude-dir=dist || true
find . -name "__pycache__" -not -path './.git/*' -not -path '*/node_modules/*'
```
