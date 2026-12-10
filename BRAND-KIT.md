# The OwO Line - Brand Kit

**The OwO Line** is an open-source, local-first, security-hardened, Apple Silicon (`aarch64-apple-darwin`) developer toolset by [`constdecimalserrno`](https://constdecimalserrno.dev/) (`@const_errno`). One visual language, zero telemetry, zero lock-in.

Everything in The OwO Line is free and open source forever. Host software targets Apple Silicon M-series Macs (`M1`-`M4+`) exclusively for maximum Metal/ANE/IOKit performance (desk hardware MCUs run on `ESP32-S3` and `RP2040`/QMK), sends zero telemetry, fails closed on security boundaries, and works with whatever coding agent you use - Claude Code, Codex, Antigravity, OpenCode, or plain shell tools. See [CHARTER.md](CHARTER.md), [policies/security.md](policies/security.md), [policies/apple-silicon-performance.md](policies/apple-silicon-performance.md), [policies/ui-design-governance.md](policies/ui-design-governance.md), and [design/ui-grid-and-chrome.md](design/ui-grid-and-chrome.md) for the enforceable engineering and Figma-First UI specs.

---

## 1. Portfolio Position (`constdecimalserrno.dev`)

On [`constdecimalserrno.dev`](https://constdecimalserrno.dev/), public work sits under **three flagship product lines**:

| Product Line | Category | What it is |
|---|---|---|
| **Fitness Frenzy** | Personal health & finance harness | Agent-first nutrition, body composition, and spending tracker on iOS and web |
| **Lego Legacy** | Classic game preservation | Clean-room Rust x86/Win32/DirectX runtime for original late-90s Windows discs |
| **The OwO Line** | Open-source AI developer tooling | Desk hardware, native cockpit, and workflow harness for running parallel coding agents |

**Consolidation rule:** On `constdecimalserrno.dev`, **The OwO Line** replaces and unifies the older `/ai-toolkit/` and `/3kc/` standalone pages into one cohesive `/owo/` pillar (with permanent redirects from `/ai-toolkit/` and `/3kc/` so old links never break).

---

## 2. Product Architecture & Naming

Never ship bare `owo` or bare `OwO` as a standalone product name. Always pair `OwO` with its product noun.

### The Core Product Repositories

| Layer | Repo | Public Product Name(s) | Role | License |
|---|---|---|---|---|
| **1. Control Plane** | `OwO-Workshop/owo-control` *(future target)* | **OwO Control**, **`owo` CLI**, **`owo ui`**, standalone **`owo mcp`** | Unified `owo` CLI + on-demand local WebView server (`owo ui <product>` styled by `.owo-spec/ui-kit/` + `.owo-spec/themes/`), pure-Rust `owo-config-core`, standalone `owo mcp` router, `owo-hw-broker`, and 3-zone verified installer (`Formula/owo.rb`, zero separate SwiftUI `.app`) | Apache-2.0 (`owo-config-core`: `MIT OR Apache-2.0`) |
| **1. Cockpit** | `OwO-Workshop/owo-mux` | **OwO Mux**, **OwO Buddy** | Native Apple Silicon (`aarch64-apple-darwin`) macOS Rust/GPUI Agent Cockpit (the one app window of the headless line + generic `WKWebView` webview sessions over `owo-ui://` -> `0600` `AF_UNIX`, 0 TCP ports) for local and remote SSH agent sessions | Apache-2.0 |
| **1. Voice & Transcripts** | `OwO-Workshop/owo-speak` | **OwO Speak** | Native Apple Silicon (`aarch64-apple-darwin`, macOS 15/26+) zero-network 3-fabric local dictation (`Fn` floating Metal pill, zero native settings window) & encrypted raw meeting transcription | Apache-2.0 |
| **2. Desk Hardware** | `OwO-Workshop/owo-hardware` | **OwO Terminal** (`owo-hardware-terminal`), **OwO Pad** (`owo-hardware-pad`) | Physical desk products umbrella: CNC aluminum + brass AMOLED/audio desk companion (`ESP32-S3`) and snap-on 3-key hot-swap keypad (`RP2040`/QMK), built with `owo-maker` + `owo-print` and configured via `owo ui hardware` (+ static web fallback; "OwO Studio" retired as a separate product) | Apache-2.0 (sw/fw) + CERN-OHL-P-2.0 (hw) + GPLv2 QMK `.uf2` notice |
| **2. Global Hotkeys & Macros** | `OwO-Workshop/owo-macros` | **OwO Macros** (`OwO Macros.app`, `owo ui macros`, `owo_macros_*`) | Standalone headless `arm64` global-hotkey + macro daemon (`F13` Hop, `F16`–`F18` / `macro_1`–`macro_8`, keypad profiles `owo-pad` / `wooting-uwu` / `custom`, zero settings window, zero menu-bar status item) | Apache-2.0 |
| **2. Direct P2P Rooms** | `OwO-Workshop/owo-room` | **OwO Room** (`libexec/owo-roomd`, `owo room`, `owo ui room`, `owo_room_*`) | Standalone à-la-carte local-first, zero-cloud direct P2P WebRTC voice, video, screen-share & Phase 3 terminal co-working room daemon (Charter Pillar 2 exception #4: zero idle ports, knocking-room admission, fragment-only `#<payload>` join links, `OwO Speak` visible auto-REC broadcast) | Apache-2.0 |
| **2. Maker / CAD & DFM** | `OwO-Workshop/owo-maker` *(future target)* | **OwO Maker** (`owo-maker`, `owo ui maker`, `owo_maker_*`) | Standalone local-only `ADR-0014` CAD/ECAD/Blender/DFM toolkit (`build123d` MCAD, `KiCad 10` `kicad-cli` ECAD, `Blender 5.2.1 LTS` visuals/GLB, offline PCBWay/DFM checks) | Apache-2.0 |
| **2. Local Fabrication** | `OwO-Workshop/owo-print` | **OwO Print** (`owo-print`, `owo-printd`, `owo ui print`) | Lean standalone 100% local, LAN-only 3D printer control, headless slicing wrapper (`OrcaSlicer` / `BambuStudio` CLI), live bed camera/telemetry WebView, and Pillar 5 MCP (`owo_print_*`) targeting Bambu Lab H2C (Vortek multi-hotend) in LAN Only + Developer Mode | Apache-2.0 |
| **2. Game Engine & Editor** | `OwO-Workshop/owo-engine` | **OwO Engine** (`libexec/owo-engined`, `owo engine`, `owo ui engine`, `owo_engine_*`) | Standalone local-first deterministic fixed-point (zero-float, zero-`i128`) PS1/N64 low-poly 3D Rust game engine & editor, Rhai (`no_float`) scripting, `SIM`/`RENDER` `.lpak` progressive web streaming, and web-only `wasm32-unknown-unknown` game export (retires `owo-gaming` per `TRADEMARK.md`) | Apache-2.0 |
| **2. Pixel Art & Retro Textures** | `OwO-Workshop/owo-pixel` | **OwO Pixel** (`libexec/owo-pixeld`, `owo pixel`, `owo ui pixel`, `owo_pixel_*`) | Standalone local-first Aseprite-style pixel art, animation & deterministic PS1/N64 retro texture editor, Zero-WASM Canvas2D strict CSP, pure-integer seeded toroidal noise (8 biomes), CLUT/Buddy presets, `.opix`/PNG/GIF/JSON/`.aseprite`, and live watchable agent painting with Instant Human Takeover Lock | Apache-2.0 |
| **0. Workflow & Telemetry** | `OwO-Workshop/owo-harness` | **OwO Harness**, **OwO Monitor** | Agent-agnostic rules, skills, guides, status line, and native Apple Silicon Rust TUI dashboard that keeps the machine awake | MIT |

### Canonical Naming Rules

- **Casing:** Always `OwO` (capital O, lowercase w, capital O) in prose, UI titles, and app names. Always lowercase `owo` in CLI commands, repo slugs, npm scopes, config paths, and bundle IDs. Always uppercase `OWO_` in environment variables.
- **Collection name:** `The OwO Line` (capitalize `The` at the start of a title or sentence; `the OwO Line` mid-sentence is fine).
- **Sub-products:**
  - `OwO Control` - unified `owo` CLI, `owo ui <product>` on-demand local WebView server, standalone `owo mcp` control plane, `owo-hw-broker`, and `owo-fetch` (`OwO-Workshop/owo-control`, `Formula/owo.rb`; standalone SwiftUI `OwO Control.app` retired).
  - `OwO Mux` - never "Code Buddy", "OwO-Mux", or "owomux" in prose.
  - `OwO Speak` - the zero-network local Apple Silicon dictation and encrypted raw meeting transcription app (Layer 1 sibling to `OwO Mux`).
  - `OwO Terminal` (`owo-hardware-terminal`, hardware revision `S1-Audio`, `V3`) - the desk cyberdeck wedge with 2.41" AMOLED and rear speaker.
  - `OwO Pad` (`owo-hardware-pad`) - the detachable magnetic 3-key hot-swap companion keypad. *(Note: "OwO Studio" is retired as a separate product; hardware configuration is `owo ui hardware` with a static web demo/recovery fallback in `owo-hardware/host/web/`.)*
  - `OwO Macros` - the standalone headless macOS global-hotkey + macro daemon (`OwO-Workshop/owo-macros`, `OwO Macros.app`, `owo ui macros`, `owo_macros_*`) that turns an OwO Pad, Wooting UwU, or custom keypad into a one-hand remote for any agent (replaces `3-key Claude`).
  - `OwO Room` - the standalone à-la-carte local-first, zero-cloud direct P2P WebRTC voice, video, screen-share & Phase 3 terminal co-working room daemon (`OwO-Workshop/owo-room`, `libexec/owo-roomd`, `owo room`, `owo ui room`, `owo_room_*`; Charter Pillar 2 exception #4 with zero idle ports, mandatory Pillar 5 knocking-room admission, fragment-only `#<payload>` join links, fail-closed `owo://room/join` deep link, and `OwO Speak` visible auto-REC broadcast).
  - `OwO Maker` - the standalone local-only `ADR-0014` CAD/ECAD/Blender/DFM toolkit (`OwO-Workshop/owo-maker`, `owo ui maker`, `owo_maker_*`) pairing with `OwO Print` and official Figma MCP in the **OwO Maker** persona suite.
  - `OwO Print` - the lean standalone 100% local, LAN-only 3D printer control, headless slicing wrapper (`OrcaSlicer` / `BambuStudio` CLI), live camera/telemetry WebView (`owo ui print`), and Pillar 5 MCP (`owo_print_*`) tool targeting Bambu Lab H2C and other LAN printers (`OwO-Workshop/owo-print`).
  - `OwO Engine` - the standalone local-first deterministic fixed-point (zero-float, zero-`i128`) PS1/N64 low-poly 3D Rust game engine & authoring editor (`OwO-Workshop/owo-engine`, `libexec/owo-engined`, `owo engine`, `owo ui engine`, `owo_engine_*` / `owo_engine_play_*`; web-only `wasm32-unknown-unknown` game export; replaces retired `owo-gaming` per `TRADEMARK.md`).
  - `OwO Pixel` - the standalone local-first Aseprite-style pixel art, animation & deterministic PS1/N64 retro texture editor (`OwO-Workshop/owo-pixel`, `libexec/owo-pixeld`, `owo pixel`, `owo ui pixel`, `owo_pixel_*`; Zero-WASM Canvas2D strict CSP; pure-integer toroidal noise; `OwO Engine` CLUT & `OwO Spec` Buddy presets; live watchable agent painting with `Cmd+Z` batch undo & Instant Human Takeover Lock).
  - `OwO Harness` - the rules, guides, skills, and workflow loop repo (replaces `const-decimals-harness` and `ai-toolkit`).
  - `OwO Monitor` - the Rust TUI system/session dashboard + status line inside `owo-harness/tools/monitor/` (replaces `system-tui`).
  - `OwO Buddy` - the inline pixel companion sprite in OwO Mux sidebar rows, powered by the 16-character `IconPackId::OwOStandard` default character kit (Wave 1 #1–#8 + Wave 2 #9–#16; replaces Fitness Frenzy sprites).

---

## 3. Technical Identity Contract

Every repo, binary, path, socket, and environment variable follows one predictable contract:

| Surface | OwO Control / `owo` | OwO Mux | OwO Speak | OwO Hardware | OwO Macros | OwO Room | OwO Maker | OwO Print | OwO Engine | OwO Pixel | OwO Harness / Monitor |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **GitHub repo** | `OwO-Workshop/owo-control` *(future)* | `OwO-Workshop/owo-mux` | `OwO-Workshop/owo-speak` | `OwO-Workshop/owo-hardware` | `OwO-Workshop/owo-macros` | `OwO-Workshop/owo-room` | `OwO-Workshop/owo-maker` *(future)* | `OwO-Workshop/owo-print` | `OwO-Workshop/owo-engine` | `OwO-Workshop/owo-pixel` | `OwO-Workshop/owo-harness` |
| **CLI / Binary** | `owo`, `owo ui`, `owo mcp`, `owo-hw-broker`, `owo-fetch` | `owo-mux` (`owo-mux ctl`, `owo-mux health`) | `owo-speak`, `owo-core.xpc` | `owo-hw-broker` (on macOS) | `OwOMacros` (`brew install --cask owo-macros`) | `owo room`, `libexec/owo-roomd` | `owo-maker` | `owo-print`, `owo-printd` | `owo engine`, `libexec/owo-engined` | `owo pixel`, `libexec/owo-pixeld` | `owo-monitor` |
| **macOS App** | CLI + on-demand `owo ui <product>` WebView (`Formula/owo.rb`; no `.app`) | `OwO Mux.app` *(the one app window)* | `OwO Speak.app` *(tiny floating Metal pill)* | `owo ui hardware` (zero `.app`) | `OwO Macros.app` *(tiny headless hotkey daemon)* | `owo ui room` (zero `.app`; `owo://room/join` on Mux) | `owo ui maker` (zero `.app`) | `owo ui print` (zero `.app`) | `owo ui engine` (zero `.app`; optional Mux Metal Stage) | `owo ui pixel` (zero `.app`; Zero-WASM Canvas2D) | CLI / TUI only |
| **Bundle ID** | `dev.constdecimalserrno.owo-fetch` / `*.owo-hw-broker` | `dev.constdecimalserrno.owo-mux` | `dev.constdecimalserrno.owo-speak` (`*.core` XPC) | `dev.constdecimalserrno.owo-hw-broker` | `dev.constdecimalserrno.owo-macros` | - | - | - | - | - | - |
| **Config path** | `~/.config/owo/{owo,mcp-policy}.toml` | `~/.config/owo/mux.toml` | `~/.config/owo/speak.toml` (`public_glossary` only) | `~/.config/owo/hardware.toml` | `~/.config/owo/macros.toml` (migrates `hardware.toml` `[macros]` & `actions.json`) | `~/.config/owo/room.toml` (BYO TURN in Keychain) | `~/.config/owo/maker.toml` | `~/.config/owo/print.toml` | `~/.config/owo/engine.toml` | `~/.config/owo/pixel.toml` | `~/.config/owo/harness.toml` + `$OWO_HOME` (`~/.owo`) |
| **Runtime / Cache** | `~/Library/Application Support/owo/{hardware/,mcp/}` | `~/Library/Application Support/owo/mux/control.sock` + `$DARWIN_USER_TEMP_DIR/owo-ssh/` | `~/Library/Application Support/owo/speak/{vault/*.owoe,control.sock}` | `owo-hw-broker` USB CDC / IOKit Vial HID | `~/Library/Application Support/owo/macros/control.sock` | `~/Library/Application Support/owo/room/control.sock` | `~/Library/Application Support/owo/maker/control.sock` | `~/Library/Application Support/owo/print/control.sock` | `~/Library/Application Support/owo/engine/control.sock` | `~/Library/Application Support/owo/pixel/control.sock` | `$OWO_HOME/cache/usage.txt` |
| **Repo Hook** | - | `.owo-mux/setup.sh` | - | - | - | - | - | - | - | - | - |
| **Env Vars** | `OWO_CONFIG_DIR`, `OWO_PROFILE` | `OWO_MUX_*` | `OWO_SPEAK_*` | `OWO_SERIAL_PORT` | - | `OWO_ROOM_*` | - | `OWO_PRINT_*` | `OWO_ENGINE_*` | `OWO_PIXEL_*` | `OWO_HOME`, `OWO_DING_SOUND` |

---

## 4. Visual Identity

The look comes straight from the hardware: **bead-blasted matte-black anodized 6061 aluminum**, **satin-machined brass**, **deep OLED void**, and **crisp telemetry color** that only lights up when a state actually means something.

No gratuitous gradients, no neon slop, no busy cards. Quiet dark machined metal at rest; sharp, legible color when an agent speaks up. For the locked 3×3 Inset Canvas Grid, `[data-owo-embedded="true"]` chrome rules, **#4 Anodized Duo-Tone** Vector Buddies, Vector Ambient top bars, and Figma-First Walled-Garden governance, see [policies/ui-design-governance.md](policies/ui-design-governance.md) and [design/ui-grid-and-chrome.md](design/ui-grid-and-chrome.md).

### Color Palette

All hex values are verified against the existing site, WebView, and telemetry palettes and mirrored in [tokens/tokens.json](tokens/tokens.json) and [tokens/tokens.css](tokens/tokens.css).

#### Surfaces & Ink

| Token | Name | Hex | RGB | Role |
|---|---|---|---|---|
| `surface.void` | Void | `#04050A` | `4, 5, 10` | Deepest OLED / web canvas backdrop |
| `surface.anodized` | Anodized Black | `#101113` | `16, 17, 19` | Primary app/shell window background |
| `surface.recessed` | Recessed | `#121417` | `18, 20, 23` | Inputs, wells, telemetry cells, keycap trays |
| `surface.milled` | Milled Panel | `#17191D` | `23, 25, 29` | Sidebars, inspectors, top bars, modals |
| `surface.elevated` | Elevated | `#1F2228` | `31, 34, 40` | Active tabs, hover states, raised buttons |
| `ink.primary` | Warm Ink | `#ECEAE4` | `236, 234, 228` | Primary body copy and headings |
| `ink.muted` | Muted | `#8C8F96` | `140, 143, 150` | Secondary labels, metadata, inactive controls |
| `hardware.keycap` | Keycap Gray | `#949494` | `148, 148, 148` | Monochrome icon face and top keycap planes |
| `hardware.keycapSkirt` | Keycap Skirt | `#5E5E5E` | `94, 94, 94` | Keycap side/front shadow planes in app icons |

#### Brand & Link Accents

| Token | Name | Hex | RGB | Role |
|---|---|---|---|---|
| `brand.brass` | Satin Brass | `#C8A86B` | `200, 168, 107` | Primary hardware/brand accent, active borders, brass hairline bars, primary WebView CTAs |
| `brand.brassHighlight` | Brass Highlight | `#DEC084` | `222, 192, 132` | Hover state for Satin Brass, active segmented controls |
| `brand.starlight` | Starlight Blue | `#8DB4FF` | `141, 180, 255` | Hyperlinks, focus rings on web/docs, `constdecimalserrno.dev` bridge accent |

#### Semantic & Avatar States (All 6 States)

Every layer - AMOLED face, SK6812MINI-E ambient RGB rim, OwO Mux session indicators, OwO Monitor gauges, and web status pills - speaks the same six-state vocabulary:

| State | Token | Name | Hex | RGB (LED / AMOLED) | ANSI (TUI) | Meaning |
|---|---|---|---|---|---|---|
| `idle` | `state.idle` | Idle Violet | `#7C5CFF` | `[124, 92, 255]` | `magenta` | Ready, calm, waiting for a task |
| `thinking` | `state.thinking` | Telemetry Cyan | `#39C5CF` | `[57, 197, 207]` | `cyan` | Reading, planning, reasoning, panel headers |
| `working` | `state.working` | Working Amber | `#E3B341` | `[227, 179, 65]` | `yellow` | Actively running tools, burning fast, permission prompt |
| `happy` | `state.happy` | Status Green | `#56D364` | `[86, 211, 100]` | `green` | Turn complete, tests pass, coasting/on pace |
| `alert` | `state.alert` | Alert Coral | `#FF6A5C` | `[255, 106, 92]` | `red` | Error, blocked, torching budget, urgent attention |
| `sleeping` | `state.sleeping` | Sleeping Indigo | `#282A5C` | `[40, 42, 92]` | `blue` | Suspended, idle timeout, low-power rest |

*Alignment note:* `owo-terminal/host/protocol/src/constants.ts` currently defines `OWO_AVATAR_ACCENT_HEX` with slightly different bright RGBs (`thinking #00C8FF`, `working #FFA826`, `happy #22C55E`, `alert #FF3B30`). Harmonizing those four to the unified hexes above makes the physical desk lamp, `owo ui hardware` 3D twin, OwO Mux sidebar, and OwO Monitor match 1:1.

#### Shared Theme Library (`themes/themes.json` & `themes/themes.css`) & Local WebView UI Kit (`ui-kit/`)

All 9 built-in color palettes lifted from `OwO Mux` live once in [themes/themes.json](themes/themes.json) and [themes/themes.css](themes/themes.css) (`owo_brass` default + `midnight`, `nord`, `gruvbox`, `catppuccin`, `tokyo_night`, `monochrome_dark`, `slate_light`, `monochrome_light`), verified bit-for-bit by `scripts/check-themes.py`. `OwO Mux`, `OwO Control` (`owo ui <product>`), `OwO Speak`'s Metal pill, `owo-hardware` static web fallback, and `OwO Monitor` consume this single source of truth instead of maintaining separate palettes.

Every on-demand local WebView (`owo ui <product>` or the `/owo` OwO Helper agent skill) styles itself with [ui-kit/owo-ui.css](ui-kit/owo-ui.css) and [ui-kit/owo-ui.js](ui-kit/owo-ui.js) (machined-metal shell, recessed inputs, Satin Brass CTAs, 6-state pills, diff blocks, Micro-Approval Cards, `< 30 kB` self-hosted OFL fonts, zero external URLs) and switches themes in one attribute (`document.documentElement.dataset.owoTheme = preset`).

### Typography

Self-hosted, fast, and strict about byte budget (keep total subsetted webfont payload under `30 kB`, matching `constdecimalserrno.dev`):

| Role | Font Family | Weight | Delivery | Usage |
|---|---|---|---|---|
| **Display / Headings** | `Space Grotesk` | `700` | Self-hosted subsetted `.woff2` (`sub-SpaceGrotesk-700.woff2`, ~9.6 kB, OFL-1.1) | H1-H3, product wordmarks, primary buttons |
| **Code / Telemetry** | `JetBrains Mono` | `400` | Self-hosted subsetted `.woff2` (`sub-JetBrainsMono-400.woff2`, ~18.4 kB, OFL-1.1) | CLI blocks, status lines, tabular numbers (`font-variant-numeric: tabular-nums`), hardware tags |
| **Body / UI Prose** | `ui-sans-serif, system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif` | `400 / 500 / 600` | Zero-byte OS system font | Docs, paragraphs, dense inspector forms |

Always ship `OFL-SpaceGrotesk.txt` and `OFL-JetBrainsMono.txt` alongside any bundled `.woff2` files.

### WebView Layout, Proportions & Top-Right Product Branding

Every local WebView (`owo ui <product>`), `OwO Mux` session surface, and standalone web fallback conforms to a single normative layout and contrast contract defined in `tokens/tokens.css`, `themes/themes.css`, `ui-kit/owo-ui.css`, and `ui-kit/owo-ui.js`:

- **Topbar (`52px`):** `.owo-topbar` is locked to `--owo-topbar-height: 52px` with horizontal padding `var(--owo-canvas-pad, 20px)` (`24px` at `>= 1200px`) and a `1px` bottom hairline tinted from `--owo-accent-text-rgb`.
- **Top-Right Product Badge (`.owo-product-badge`):** Pinned rightmost inside `.owo-topbar-actions` (`order: 999`), locked to `36px` (`--owo-control-height`). Displays the product's canonical `24×24` SVG icon (`border-radius: 5px`), full product name in `Space Grotesk` `700` at `14px` (bare `"OwO"` / `"owo"` is rejected per §2), optional `11.5px` mono metadata, and an optional `8×8` 6-state live dot driven by `data-owo-state="idle|thinking|working|happy|alert|sleeping"`. Mounted exclusively via `OwOUI.mountProductBadge()` with strict-CSP pure DOM construction and a 15-slug allowlist matching `assets/product-icons/manifest.json`.
- **Sidebar & Canvas Rhythm:** `.owo-sidebar` defaults to `--owo-sidebar-width: 260px` (`--owo-inspector-width: 300px` for split inspector rails). `.owo-main` uses `--owo-canvas-pad: 20px` (`24px` at `>= 1200px`), `.owo-card` bodies use `--owo-card-pad: 16px`, and `.owo-grid` / `.owo-split` use `--owo-grid-gap: 16px`.
- **Typography Floor (`>= 11.5px`):** No UI text declaration may drop below `--owo-font-mono-min: 11.5px` (body prose `--owo-font-body: 13px`, panel title `--owo-font-panel-title: 20px`).
- **Control Height & Focus Integrity:** Interactive controls (`.owo-input`, `.owo-select`, `.owo-btn`, `.owo-segmented`, `.owo-nav-item`) align to `--owo-control-height: 36px` (`--owo-control-height-sm: 28px` for compact buttons). `:focus-visible` outlines (`2px solid var(--owo-border-accent)`, `outline-offset: 1px`) must never be suppressed with `outline: none`, and `.owo-card` must never clip focus rings with `overflow: hidden`.
- **WCAG 2.1 AA Accent & Surface Contrast:** Every preset in `themes/themes.json` defines `--owo-accent-text` (`--owo-accent-text-rgb`) verified at `>= 4.5:1` contrast against `bg_window`, `bg_panel`, and `bg_surface`, alongside `>= 4.5:1` for all text/pill/diff/danger pairs and `>= 3.0:1` non-text contrast (WCAG 1.4.11) for `--owo-accent-primary` against `bg_panel`, enforced in CI by `scripts/check-themes.py`.

---

## 5. Signature Marks, Icons & Sprites

### 1. The `O w O` Glowing AMOLED Face
The centerpiece mark of the line. Rendered on true OLED black (`#04050A`) inside the 4:3 `600x450` display and echoed in web/README heroes:
- **`idle` (`#7C5CFF`):** Rounded vertical pill eyes with subtle dark catchlights, soft `w` mouth, slow 4.4s blink cycle.
- **`thinking` (`#39C5CF`):** Asymmetric scanning pill eyes shifting horizontally + three orbiting progress dots below.
- **`working` (`#E3B341`):** Wide focused visor eyes with animated dark scanline sweep + solid horizontal progress bar.
- **`happy` (`#56D364`):** Joyful upward-arched eyes + double-bowl `w` mouth.
- **`alert` (`#FF6A5C`):** Sharp angled chevron eyes pulsing rapidly + vertical `!` bar (never blinks).
- **`sleeping` (`#282A5C`):** Soft downward closed-crescent eyes + drifting `z z Z`, slow low-amplitude breathe.

### 2. macOS Menu-Bar Template Icon (`18x18` pt)
Retired: the headless OwO Line ships no menu-bar status items, so this mark has no shipping surface (kept for reference):
- Crisp monochrome vector template image (`isTemplate = true` so macOS tints it automatically for light/dark menu bars).
- Simple geometric `OwO` face: two round `O` eyes and a clean `w` mouth, aligned to whole pixels at `@1x` (`18x18`) and `@2x` (`36x36`). No color fills, no drop shadows, no tiny keycap details that blur at 18 pt.

### 3. Canonical Product Icons & macOS App Icons (`assets/product-icons/`)
Master vector and macOS app icon sources live in the [The OwO Line — Product Icons](https://www.figma.com/design/QxpkEf3wXU7xgzUz5RWovq/The-OwO-Line-%E2%80%94-Product-Icons) Figma file (`fileKey: QxpkEf3wXU7xgzUz5RWovq`) and are mirrored into every downstream repository's `.owo-spec/assets/product-icons/` via `scripts/sync-spec.sh`:

- **Shared chassis:** Anodized Black (`#101113`) superellipse squircle (`824/1024`, `n=5`) with a subtle `1 px` Satin Brass (`#C8A86B`) inner hairline rim or bottom brass skirt bar.
- **`assets/product-icons/manifest.json` *(synced)*:** Machine-readable registry mapping all 15 product slugs to Figma `fileKey`, `nodeId`, SVG path, and `1024x1024` PNG path (where applicable).
- **`assets/product-icons/svg/<slug>.svg` *(synced)*:** All 15 zero-network `256x256` vector product icons for WebView headers (`owo ui`), `OwO Mux` session chrome, repository READMEs, docs, and landing pages.
- **`assets/product-icons/png/<slug>.png` *(synced)*:** `1024x1024` RGBA PNG masters for the 3 shipping macOS `.app` bundles (`OwO Mux.app`, `OwO Speak.app`, `OwO Macros.app`) used to build `.icns` iconsets.

| Product | Slug | Figma `nodeId` | SVG (`.owo-spec/assets/product-icons/`) | `1024x1024` `.app` PNG |
|---|---|---|---|---|
| **The OwO Line** | `owo-line` | `4:109` | `svg/owo-line.svg` | - |
| **OwO Mux** | `owo-mux` | `4:119` | `svg/owo-mux.svg` | `png/owo-mux.png` |
| **OwO Control** | `owo-control` | `4:134` | `svg/owo-control.svg` | - |
| **OwO Speak** | `owo-speak` | `4:146` | `svg/owo-speak.svg` | `png/owo-speak.png` |
| **OwO Terminal** | `owo-terminal` | `4:163` | `svg/owo-terminal.svg` | - |
| **OwO Pad** | `owo-pad` | `4:180` | `svg/owo-pad.svg` | - |
| **OwO Studio** *(legacy fallback icon for `owo ui hardware`)* | `owo-studio` | `4:198` | `svg/owo-studio.svg` | - |
| **OwO Macros** | `owo-macros` | `4:210` | `svg/owo-macros.svg` | `png/owo-macros.png` |
| **OwO Maker** | `owo-maker` | - | `svg/owo-maker.svg` | - |
| **OwO Print** | `owo-print` | `4:225` | `svg/owo-print.svg` | - |
| **OwO Engine** | `owo-engine` | - | `svg/owo-engine.svg` | - |
| **OwO Pixel** | `owo-pixel` | - | `svg/owo-pixel.svg` | - |
| **OwO Room** | `owo-room` | - | `svg/owo-room.svg` | - |
| **OwO Harness** | `owo-harness` | `4:240` | `svg/owo-harness.svg` | - |
| **OwO Monitor** | `owo-monitor` | `4:251` | `svg/owo-monitor.svg` | - |

### 4. Structural Motifs
- **Satin Brass Hairline Bar:** A `1 px` or `2 px` `#C8A86B` rule framing top bars, active tabs, or the physical bottom skirt of the hardware. Use sparingly - brass is an accent, not a background.
- **3-Dot Terminal Divider:** Horizontal hairline interrupted at center by three `7 px` dots in `Alert Coral` (`#FF6A5C`), `Working Amber` (`#E3B341`), and `Status Green` (`#56D364`) - carried over from `/ai-toolkit/` to separate major sections in web docs and landing pages.

### 5. OwO Buddy Pixel Sprites & Default Character Kit (`IconPackId::OwOStandard`, v2.1 Minimal 2-Color Pincer-Family Spec)

Original, clean-room, Apache-2.0 pixel companions for **OwO Mux**, replacing both the private Fitness Frenzy sprite pack (`IconPackId::FitnessFrenzy`, deleted completely) and the legacy `IconPackId::CodeBuddyStandard` pack.

#### Icon Pack Contract (`owo-mux`)

| Pack Variant | Default | Wire Slug | UI Label | Legacy Parse Aliases | Roster |
|---|---|---|---|---|---|
| `IconPackId::OwOStandard` | `#[default]` | `owo_standard` | `OwO` | `codebuddystandard`, `codebuddy`, `standard` | 16 built-in 2-color OwO critters (Wave 1 #1–#8 + Wave 2 #9–#16, `pincer` #1 flagship) |
| `IconPackId::Agent` | - | `agent` | `Agent (Auto)` | `agentauto`, `auto` | Live auto-detected CLI agent icons (Claude Code, Codex, Gemini/Antigravity, open CLI agents, Shell) |

`IconPackId::FitnessFrenzy` and `assets/fitness-frenzy/*.png` are removed entirely. Unknown legacy Fitness Frenzy pack or species entries in old `sessions.json` / `settings.json` files fall back deterministically to `IconPackId::OwOStandard` rather than failing restore.

#### Strict 2-Color & Grid Rules

- **Strict 2-color rule (enforced by automated test):** Every character frame uses **strictly 2 opaque colors: 1 flat signature color from `tokens/tokens.json` + Pure White (`#FFFFFF`)** for eyes, `w` mouth, and floating pose text (`!`, `?`, `z`). Zero outlines, zero gradients, zero multi-tone shading, zero screen bezels.
- **Chunky `16x16` logical grid:** Designed on a `16x16` logical pixel grid modeled directly on **Pincer** (Space Invaders / pocket critter simplicity), upscaled `4x` via nearest-neighbor to `64x64` Retina BGRA8/RGBA on a transparent background (zero purple chroma-key hack).
- **License:** Apache-2.0 (same as `owo-mux`), generated deterministically from clean-room source with zero third-party or closed-source assets.

#### The 16 Default `OwOStandard` Characters (Pincer-Family Roster)

**Wave 1 (#1–#8):**

| # | Slug | Label | Signature Color + White | Silhouette (`16x16` Logical) |
|---|---|---|---|---|
| 1 | `pincer` | **Pincer** | Alert Coral `#FF6A5C` + `#FFFFFF` | Flagship blocky pixel crab with raised claws & 4 legs |
| 2 | `owo_bot` | **Owo** | Starlight Blue `#8DB4FF` + `#FFFFFF` | Blocky invader-bot with 2 antenna nubs & 2 feet |
| 3 | `neko` | **Neko** | Idle Violet `#7C5CFF` + `#FFFFFF` | Blocky pixel cat with 2 triangle ears & tiny tail |
| 4 | `clack` | **Clack** | Satin Brass `#C8A86B` + `#FFFFFF` | Blocky keycap-critter with top switch stem & 2 feet |
| 5 | `pip` | **Pip** | Status Green `#56D364` + `#FFFFFF` | Blocky blob/frog-bot with tiny arms & 2 feet |
| 6 | `hex` | **Hex** | Telemetry Cyan `#39C5CF` + `#FFFFFF` | Blocky hex chip-critter with 2 feelers & 3 pin-feet |
| 7 | `spark` | **Spark** | Working Amber `#E3B341` + `#FFFFFF` | Blocky axolotl/star-tuft critter with side frills & 2 feet |
| 8 | `wisp` | **Wisp** | Keycap Gray `#949494` + `#FFFFFF` | Blocky 3-bump wavy pixel ghost |

**Wave 2 (#9–#16):**

| # | Slug | Label | Signature Color + White | Silhouette (`16x16` Logical) |
|---|---|---|---|---|
| 9 | `hoot` | **Hoot** | Satin Brass `#C8A86B` + `#FFFFFF` | Blocky pixel owl with twin ear-tufts, flapping side wings & 2 talon-feet |
| 10 | `squid` | **Squid** | Telemetry Cyan `#39C5CF` + `#FFFFFF` | Blocky pixel squid/octo with domed mantle, tiny side fins & 4 wiggly tentacles |
| 11 | `sprout` | **Sprout** | Status Green `#56D364` + `#FFFFFF` | Blocky pixel seedling/radish critter with 2-leaf bouncing top sprout & 2 stubby feet |
| 12 | `byte` | **Byte** | Alert Coral `#FF6A5C` + `#FFFFFF` | Blocky pixel mini-dino/chomper with dorsal spikes, tiny tail & 2 stomping feet |
| 13 | `moth` | **Moth** | Idle Violet `#7C5CFF` + `#FFFFFF` | Blocky pixel moth/bat critter with feathery twin antennae & wide flapping wings |
| 14 | `bolt` | **Bolt** | Working Amber `#E3B341` + `#FFFFFF` | Blocky pixel zap-fox with tall pointed ears, lightning tail & 2 quick feet |
| 15 | `shell` | **Shell** | Starlight Blue `#8DB4FF` + `#FFFFFF` | Blocky pixel turtle/shell-bot with chunky ridged dome shell & 3 stubby feet |
| 16 | `cloud` | **Cloud** | Keycap Gray `#949494` + `#FFFFFF` | Blocky pixel cumulus/puff critter with puffy 3-lobe cloud crown & floating rain-drop feet |

#### 4-Pose × 8-Frame Animation Contract (`64x64` Retina)

| Pose (`BuddyPose`) | Session Status | Cadence | Motion & Luma | Eye & Face Shift (`#FFFFFF`) | Floating Pose Text (`#FFFFFF`) |
|---|---|---|---|---|---|
| `Typing` | `Running` | `125 ms` (8 fps) | 1 px limb/ear/claw/wing/tentacle wiggle | Eye glance, blink `- w -` on frame 6 | - |
| `Waving` | `NeedsAttention` | `125 ms` (8 fps) | 1–2 px hop | Happy eyes (`^ w ^`) | Crisp white `!` badge |
| `Snoozing` | `Stopped` | `500 ms` (2 fps) | Uniformly dimmed ~62% luma (still strictly 2 colors) | Sleepy eyes (`u _ u`) | Drifting white `z` |
| `Alarmed` | `Error` | `110 ms` (~9 fps) | ±1 px shake | Startled eyes (`! w !` / `> w <`) | Flashing white `?` badge |

#### Brand Kit Asset Layout (`assets/owo-buddies/`)

Downstream packages (`OwO Mux`, etc.) depend directly on `.owo-spec/assets/owo-buddies/` synced via `scripts/sync-spec.sh` (with zero duplicated sprites). Hub-only build/reference artifacts (`strips/`, `concepts/`, `generate_owo_buddies.py`) stay in `owo-spec` so downstream mirrors stay lightweight:
- `assets/owo-buddies/owo-buddies-sheet.png` *(synced)* - `512x4096` master atlas (16 characters × 4 poses × 8 frames = 512 frames @ `64x64` Retina, `16x16` logical @4x)
- `assets/owo-buddies/markers.png` *(synced)* - crisp 2-color floating pose text badge strip (`!`, `?`, `zZ`, `...`, `ok!`, `★`)
- `assets/owo-buddies/svg/<slug>.svg` *(synced)* - 16 crisp vector masters (`viewBox="0 0 16 16"`, `shape-rendering="crispEdges"`, strictly 2 colors)
- `assets/owo-buddies/owo-buddies.json` *(synced)* - machine-readable `schemaVersion: 2.1.0` frame, pose, and expression manifest
- `assets/owo-buddies/strips/<slug>.png` *(hub only)* - 16 per-character `512x256` strips
- `assets/owo-buddies/generate_owo_buddies.py` *(hub only)* - deterministic clean-room Apache-2.0 generator (enforces 512-frame 2-color invariant)
- `assets/owo-buddies/concepts/owo-characters-concept.jpg` *(hub only)* - studio concept sheet reference
- **Live Figma Character Kit (`fileKey: bzS5pV0RQojAI8gV93vyxj`):**
  - Wave 1 (#1–#8): [v2 — Minimal 2-Color Pincer Family](https://www.figma.com/design/bzS5pV0RQojAI8gV93vyxj/The-OwO-Line-%E2%80%94-Mux-Character-Kit?node-id=12-3)
  - Wave 2 (#9–#16): [v2.1 — Wave 2 Roster (#9–#16)](https://www.figma.com/design/bzS5pV0RQojAI8gV93vyxj/The-OwO-Line-%E2%80%94-Mux-Character-Kit?node-id=22-2)

### Canonical Repository README Visual Identity

Every repository in **The OwO Line** uses the canonical README template synced to `.owo-spec/templates/README.md` (source: [templates/README.md](templates/README.md)) so every GitHub landing page shares one recognizable, zero-tracker visual identity.

#### Zero-External-Badge Rule (Pillar 1 & Pillar 2)
- **Zero third-party image beacons:** Never embed `img.shields.io`, `badgen.net`, `badge.fury.io`, or any remote `https://` `<img>` / Markdown image URL in repository READMEs. External badge hosts act as IP/referrer trackers and break offline/air-gapped viewing.
- **Local synced SVG logos only:** Every repo renders its product mark directly from `.owo-spec/assets/product-icons/svg/<slug>.svg` (`width="96" height="96"`), or `assets/product-icons/svg/owo-line.svg` inside `owo-spec` itself.
- **Plain-text inline metadata:** State `Layer`, `Persona Suite`, `Apple Silicon (aarch64-apple-darwin)`, `License`, `Zero Telemetry`, and `100% FOSS` as clean centered inline text separated by middle dots (`·`).

#### Repository Logo Mapping

| Repository | Canonical Logo SVG(s) | Notes |
|---|---|---|
| `OwO-Workshop/owo-spec` | `assets/product-icons/svg/owo-line.svg` | Master spec hub (dogfoods directly from `assets/`) |
| `OwO-Workshop/homebrew-owo` | `.owo-spec/assets/product-icons/svg/owo-line.svg` | Tap-level umbrella mark |
| `OwO-Workshop/owo-control` | `.owo-spec/assets/product-icons/svg/owo-control.svg` | Layer 1 Control Plane (`owo`, `owo ui`, `owo mcp`) |
| `OwO-Workshop/owo-mux` | `.owo-spec/assets/product-icons/svg/owo-mux.svg` | Layer 1 Agent Cockpit |
| `OwO-Workshop/owo-speak` | `.owo-spec/assets/product-icons/svg/owo-speak.svg` | Layer 1 zero-network dictation & `.owoe` vaults |
| `OwO-Workshop/owo-hardware` | `.owo-spec/assets/product-icons/svg/owo-terminal.svg` + `.owo-spec/assets/product-icons/svg/owo-pad.svg` | Dual-product desk hardware umbrella (pair side-by-side at `96x96`) |
| `OwO-Workshop/owo-macros` | `.owo-spec/assets/product-icons/svg/owo-macros.svg` | Layer 2 headless hotkey & macro daemon |
| `OwO-Workshop/owo-maker` | `.owo-spec/assets/product-icons/svg/owo-maker.svg` | Layer 2 local CAD/ECAD/Blender/DFM toolkit |
| `OwO-Workshop/owo-print` | `.owo-spec/assets/product-icons/svg/owo-print.svg` | Layer 2 LAN-only 3D printer control & slicing |
| `OwO-Workshop/owo-engine` | `.owo-spec/assets/product-icons/svg/owo-engine.svg` *(tracked in `SPEC-05`)* | Layer 2 deterministic fixed-point Rust game engine & editor |
| `OwO-Workshop/owo-pixel` | `.owo-spec/assets/product-icons/svg/owo-pixel.svg` *(tracked in `PIX-SPEC-03`)* | Layer 2 local-first pixel art, animation & retro texture editor |
| `OwO-Workshop/owo-room` | `.owo-spec/assets/product-icons/svg/owo-room.svg` | Layer 2 (Dev) local-first, zero-cloud direct P2P voice/video/screen-share & terminal co-working rooms |
| `OwO-Workshop/owo-harness` | `.owo-spec/assets/product-icons/svg/owo-harness.svg` + `.owo-spec/assets/product-icons/svg/owo-monitor.svg` | Layer 0 workflow harness (`owo-harness.svg` primary; `owo-monitor.svg` for Monitor section/pair) |

#### Standard 6-Section README Cadence
1. **Header:** Centered local product SVG (`96x96`), `<h1>` product title, 1-line tagline, and zero-tracker inline metadata.
2. **Overview / What It Does:** Direct engineering summary, bullet capabilities, and the standard *"Works with any CLI or MCP coding agent"* snippet.
3. **Install & Quick Start:** `brew tap OwO-Workshop/owo` and à-la-carte install (`depends_on "owo"` Mandatory Shared Runtime Core Rule).
4. **3-Surface Interface:** `owo ui <product>`, `OwO Mux --surface <product>`, and `owo_<service>_*` MCP table.
5. **Configuration & Security:** `~/.config/owo/<product>.toml`, `0600` `AF_UNIX` `control.sock`, and Pillar 2 invariants.
6. **The OwO Line:** Consistent ecosystem footer, governance links (`LICENSE`, `SECURITY.md`, `CONTRIBUTING.md`, `TRADEMARK.md`, `CHARTER.md`), and non-affiliation notice.

---

## 6. Voice & Copy Guidelines

Write like an engineer talking to another engineer. Answer first, then the why.

- **Direct and concrete:** Lead with what the tool does and what problem it solves. No "revolutionize", "supercharge", "next-gen", or "seamless synergy".
- **Plain words and contractions:** Use "we", "you", "it's", "don't". Use spaced hyphens (` - `) for asides.
- **Name trade-offs plainly:** Host tools target Apple Silicon M-series Macs (`aarch64-apple-darwin`) only - say so on line one instead of promising Intel or cross-OS support we aren't building. If hardware costs $112 at qty 10, put the number right there.
- **Zero hype, zero telemetry brag:** State "100% local, zero telemetry, no account required" as a plain fact, not a marketing slogan.
- **No private leakage:** Public copy uses `constdecimalserrno`, `https://constdecimalserrno.dev/`, and `@const_errno` exclusively. Never mention real names or private machine/volume names.

### "Works with Any Agent" Messaging Rules

Every repo in The OwO Line is **agent-agnostic by default**. Never frame an OwO tool as "for Claude Code only" (mention Claude Code as one supported example alongside others).

**Standard copy snippet (READMEs & landing page):**
> Works with any CLI or MCP coding agent - Claude Code, Codex, Antigravity, OpenCode, or your own scripts. Zero prompt injection, zero vendor lock-in.

**Standard compatibility badge / matrix columns:**
- `Claude Code` · `Codex` · `Antigravity` · `OpenCode` · `Any CLI / MCP / Shell`

When an optional integration is specific to one agent (for example, a Claude Code status-line hook or Codex `config.toml` snippet), label it as an **adapter** or **example config**, never as a hard requirement.

---

## 7. Packaging, Licensing & Trademark Guardrails

### Open Source Licenses
- `owo-mux`: **Apache-2.0** (full text in [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0)).
- `owo-speak`: **Apache-2.0** (full text in [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0)).
- `owo-macros`: **Apache-2.0** (full text in [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0)).
- `owo-maker`: **Apache-2.0** (full text in [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0)).
- `owo-print`: **Apache-2.0** (full text in [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0)).
- `owo-engine`: **Apache-2.0** (full text in [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0)).
- `owo-pixel`: **Apache-2.0** (full text in [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0)).
- `owo-room`: **Apache-2.0** (full text in [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0)).
- `owo-hardware`: **Apache-2.0** for `firmware/`, `host/`, scripts, and docs (`LICENSE-SOFTWARE` / `LICENSE`) + **CERN-OHL-P-2.0** for `hardware/` (`LICENSE-HARDWARE`, full text included, not just a link) + explicit **GPLv2 source offer notice** for any distributed QMK/Vial `.uf2` binaries built from QMK Firmware.
- `owo-harness`: **MIT** (full text in [templates/LICENSE-MIT](templates/LICENSE-MIT)).
- **Contributions:** Inbound = Outbound (no CLA). Contributors license PRs under the repo's existing license(s); optional DCO `Signed-off-by` supported.

### Trademark Guardrails
1. **OWO Haptics non-affiliation:** OWO / OWO Game (Boreal Technology S.L.) manufactures haptic gaming vests under the "OWO" mark. Every OwO Line repo and landing page includes a clear non-affiliation notice in `TRADEMARK.md` (and footer where relevant), and we **never** use bare `OWO` alone - always `OwO Control`, `OwO Terminal`, `OwO Pad`, `OwO Macros`, `OwO Room`, `OwO Maker`, `OwO Print`, `OwO Engine`, `OwO Pixel`, `OwO Mux`, `OwO Speak`, `OwO Harness`, `OwO Monitor`, or `The OwO Line`.
2. **Third-party agent & hardware marks:** Never imply endorsement by Anthropic (`Claude`), OpenAI (`Codex`), Google (`Antigravity`), or Wooting (`UwU`). Always use third-party product names strictly for nominative compatibility ("works with Claude Code", "compatible with Wooting UwU") and keep the short non-affiliation line in footers/docs.
3. **CodeBuddy retirement:** `code-buddy` is retired completely in favor of `owo-mux` to avoid collision with third-party "CodeBuddy" IDE/assistant products. No lingering `code-buddy` product branding in docs, app titles, bundle IDs, or sockets.
4. **`owo-gaming` retirement:** `owo-gaming` / `OwO Gaming` is retired completely in favor of `OwO Engine` (`owo-engine`) per `TRADEMARK.md` to avoid gaming-class collision with OWO / OWO Game (Boreal Technology S.L.). No active `owo-gaming` branding, repo slugs, Homebrew formulae, or MCP prefixes.
5. **Forks welcome, brand protected:** Anyone can fork, modify, and redistribute the code and hardware designs freely under the open licenses, provided forks rename the product and swap out The OwO Line logos and wordmarks (per [templates/TRADEMARK.md](templates/TRADEMARK.md)).
