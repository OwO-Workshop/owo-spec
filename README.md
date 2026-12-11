<p align="center">
  <img src="assets/product-icons/svg/owo-line.svg" alt="The OwO Line logo" width="96" height="96">
</p>

<h1 align="center">OwO-Workshop / <code>owo-spec</code></h1>

<p align="center">
  Canonical master specification, Product Catalog, engineering charter, Brand Kit, themes, UI kit, and governance templates for <strong>The OwO Line</strong>.
</p>

<p align="center">
  <strong>Spec Hub</strong> ·
  <strong>All 3 Persona Suites</strong> ·
  <strong>Apple Silicon (<code>aarch64-apple-darwin</code>)</strong> ·
  <strong>Apache-2.0</strong> ·
  <strong>Zero Telemetry</strong> ·
  <strong>100% FOSS</strong>
</p>

---

Maintained by [`constdecimalserrno`](https://constdecimalserrno.dev/) (`@const_errno`), this repository is the live single source of truth that every engineer and coding agent relies back on across [`OwO-Workshop`](https://github.com/OwO-Workshop). We dogfood `OwO-Workshop/owo-harness` to build every product and keep `CHARTER.md`, `policies/`, `products/`, `protocols/owo-ctl/v1/`, `schemas/`, `tokens/`, `themes/`, `ui-kit/`, `templates/`, `crates/owo-ctl/`, runtime `assets/owo-buddies/`, and `assets/product-icons/` mirrored into each repo's `.owo-spec/` via `scripts/sync-spec.sh` with automated zero-drift CI.

## The Six Non-Negotiable Pillars

1. **Free & Open Source Forever:** Zero telemetry, zero analytics, zero phone-home, zero SaaS/account walls, zero proprietary blobs/fonts/sprites, and **zero proprietary cloud-tethered CAD/ECAD (`ADR-0014`)** (`build123d` + `KiCad 10` `kicad-cli` + `Blender 5.2.1 LTS` locally on Apple Silicon); clean-room OSI / `CERN-OHL-P-2.0` licenses; **No CLA (Inbound = Outbound)**; zero vendor or agent lock-in (works with Claude Code, Codex, Antigravity, OpenCode, Goose, Aider, or any CLI/MCP agent).
2. **Security-Focused to a Fault (Host-Security Fail Closed):** **3-Zone Zero-Network Separation** (Zone B1 runtime apps hold zero network entitlements; Zone B2 App-Sandboxed `libexec/owo-fetch` holds `network.client` only with zero TCC and air-gap `--from-file .owo-pkg` support; Zone B3 verifies SHA-256 + SLSA + Dev ID + notarization + zero-net lint offline); **One-CLI Architecture** (`bin/owo` is the sole `$PATH` CLI across The OwO Line; internal daemons, helpers, and apps live off `$PATH` in `libexec/` or `.app/Contents/MacOS/`); **3-Zone Config & `.owoe` Encrypted Vaults** (`~/.config/owo/*.toml` non-secret + `~/Library/Application Support/owo/` `.owoe` `AES-256-GCM` ARMv8 Crypto vaults with Keychain `WhenUnlockedThisDeviceOnly`, RAM zeroization, and Keychain-first `SecItemDelete` Tier-2 crypto-shred; OpenSSH `ControlPath` strictly in `$DARWIN_USER_TEMP_DIR/owo-ssh/`); `0700`/`0600` permissions; `AF_UNIX` peer verification (`getpeereid()` + `LOCAL_PEERTOKEN` + opt-in `LOCAL_PEERPID` PTY-ancestry guard); fail-closed integrity on malformed/tampered `mcp-policy.toml`; zero shell/`eval` injection; strict input/path/symlink validation; atomic `mktemp` writes; explicit secrets/env allowlists; zero `.unwrap()`/`.expect()` on untrusted input; CodeQL + dependency audits + strict web CSP; `ADR-0002` zero personal/machine leaks.
3. **Apple Silicon M-Series Macs Only (`aarch64-apple-darwin`) + Max Performance:** Native macOS Apple Silicon (`M1`-`M4+`) host tooling only (no Intel `x86_64`, no Linux/Windows host shims). Built directly on Metal/GPUI, Unified Memory, CoreML/ANE, IOKit/Mach/`IOReport`/AppleSMC, and benchmark-gated `aarch64` NEON/AMX/inline assembly. *(Onboard desk hardware MCUs remain `ESP32-S3` for OwO Terminal and `RP2040`/QMK for OwO Pad.)*
4. **Dogfooding via `OwO Harness`:** Every repository in The OwO Line is built using `OwO-Workshop/owo-harness` (Layer 0).
5. **Mandatory Per-Product MCP & 100% Agent-User Action Parity:** Every OwO product exposes its own local `0600` `AF_UNIX` `AbilityManifest` / Service RPC v1 MCP surface (`owo_<service>_<action>`), routed through **`owo mcp`** (`owo mcp`, `owo mcp --service <product>`, `owo mcp --profile {dev,maker,hardware,engine}`) as the sole user-facing MCP stdio entry point (with direct `control.sock` fallback when `owod` is absent). Anything a human user can do is invokable by an agent via MCP through the exact same core command layer — zero GUI-only capabilities; starts totally free (`allow` by default) with an opt-in `~/.config/owo/mcp-policy.toml` permissions layer (`read-only`, `prompt-user` 1-click **Micro-Approval Cards**, or `deny`).
6. **UX First & "Just Works":** Zero manual setup tax — installing and launching any OwO app, CLI, or `owo ui` surface works out of the box with self-healing first-run/upgrade defaults and plain-English, 1-click recovery paths; fail-closed gates protect against untrusted callers without degrading the human user's own local controls.

See [CHARTER.md](CHARTER.md) for the full enforceable contract.

## The OwO Line Repositories

1. [`OwO-Workshop/owo-harness`](https://github.com/OwO-Workshop/owo-harness) (**OwO Harness** + **OwO Monitor**) - Layer 0 pull-only rules, skills, guides, status line, and native Apple Silicon Rust TUI telemetry/keep-awake dashboard (`libexec/owo-monitor` off `$PATH`, invoked via `owo monitor` / `owo harness <action>`).
   - CLI: `owo harness <action>`, `owo monitor` · MCP: `owo mcp --service harness` · WebView: `owo ui harness` · Internal helper (off `$PATH`): `libexec/owo-monitor`
   - Root: `$OWO_HOME` (default `~/.owo`, fallback `~/context`) · Overlay: `~/.config/owo/harness.toml` · Telemetry: `$OWO_HOME/cache/usage.txt` · License: **MIT**
2. [`OwO-Workshop/owo-control`](https://github.com/OwO-Workshop/owo-control) (**OwO Control** — sole `$PATH` **`owo` CLI** + **`owo ui`** + **`owo mcp`** + off-`$PATH` `libexec/` **`owod`**, **`owo-hw-broker`**, **`owo-fetch`**) - Layer 1 Control Plane: sole `$PATH` `bin/owo` CLI (`owo <service> <action>`, `owo ui`, `owo mcp`, `owo config`, `owo abilities`, `owo health`, `owo update`, `owo daemon`), on-demand local WebView server (`owo ui <surface>` styled by `.owo-spec/ui-kit/` + `.owo-spec/themes/`, opening as an `OwO Mux` webview session over `owo-ui://` `0600` `AF_UNIX` or in any standalone browser via ephemeral `127.0.0.1` + 32-hex token `ui_guard.rs`), pure-Rust `owo-config-core` (`< 5 ms` `kqueue` hot reload), zero-network `~2 MB` `owo mcp` stdio router (`owo_<service>_<action>`, start-free `allow` default + opt-in `mcp-policy.toml`), optional `launchd` socket-activated `libexec/owod` hub daemon (`owo-ctl/v1`), `launchd` socket-activated `libexec/owo-hw-broker` (`0%` idle unplugged), and 3-zone verified installer (`libexec/owo-fetch`) + Tier-2 Keychain crypto-shred uninstall. Distributed via `Formula/owo.rb` (standalone SwiftUI `OwO Control.app` retired).
   - Sole `$PATH` CLI: `bin/owo` (`owo <service> <action>`, `owo ui`, `owo mcp`) · Internal daemons/helpers (off `$PATH`): `libexec/owod`, `libexec/owo-hw-broker`, `libexec/owo-fetch` · Formula: `Formula/owo.rb` (zero separate `.app`)
   - Config & Policy: `~/.config/owo/{owo,mcp-policy}.toml` · Schemas: `schemas/v1/*.schema.json` · License: **Apache-2.0** (`owo-config-core`: `MIT OR Apache-2.0`)
3. [`OwO-Workshop/owo-mux`](https://github.com/OwO-Workshop/owo-mux) (**OwO Mux** + **OwO Buddy**) - Layer 1 native Apple Silicon macOS Rust/GPUI Agent Cockpit (the **one app window** of the headless line + generic `WKWebView` webview sessions over `owo-ui://` -> `0600` `AF_UNIX`, 0 TCP ports) for running parallel agents locally and over SSH with Sticky Sessions, Collapsible Folders, Right-Click Context Menu, shared `.owo-spec/themes/`, and quiet `+` Add-ons handoff.
   - CLI: `owo mux <action>` · MCP: `owo mcp --service mux` · WebView: `owo ui mux` · App (off `$PATH`): `OwO Mux.app/Contents/MacOS/owo-mux` · Bundle ID: `dev.constdecimalserrno.owo-mux`
   - Config: `~/.config/owo/{owo,mux}.toml` · Socket: `~/Library/Application Support/owo/mux/control.sock` · SSH ControlPath: `$DARWIN_USER_TEMP_DIR/owo-ssh/` · Repo hook: `.owo-mux/setup.sh` · Env: `OWO_MUX_*` · License: **Apache-2.0**
4. [`OwO-Workshop/owo-speak`](https://github.com/OwO-Workshop/owo-speak) (**OwO Speak**) - Layer 1 native Apple Silicon (macOS 15/26+) zero-network 3-fabric local dictation (`Fn` floating Metal pill, zero native settings window — settings open via `owo ui speak`) and encrypted raw meeting transcription app.
   - CLI: `owo speak <action>` · MCP: `owo mcp --service speak` · WebView: `owo ui speak` · App & Helpers (off `$PATH`): `OwO Speak.app/Contents/MacOS/` (`dev.constdecimalserrno.owo-speak`), sandboxed `owo-core.xpc` (`dev.constdecimalserrno.owo-speak.core`, zero network entitlements), `libexec/owo-fetch` (zero TCC, pinned SHA-256, air-gap import)
   - Config (non-secret): `~/.config/owo/speak.toml` (`public_glossary` only) · Encrypted `.owoe` Vault: `~/Library/Application Support/owo/speak/vault/{dictionary.owoe,snippets.owoe,transcripts/}` (`AES-256-GCM` + Keychain `WhenUnlockedThisDeviceOnly`) · Optional Socket: `~/Library/Application Support/owo/speak/control.sock` (`0600`, `getpeereid()`) · Env: `OWO_SPEAK_*` · License: **Apache-2.0**
5. [`OwO-Workshop/owo-hardware`](https://github.com/OwO-Workshop/owo-hardware) (**OwO Terminal** `owo-hardware-terminal` + **OwO Pad** `owo-hardware-pad`) - Layer 2 physical desk products umbrella: CNC aluminum/brass desktop hardware companion (`ESP32-S3`) and snap-on 3-key hot-swap pad (`RP2040`/QMK), built with `owo-maker` + `owo-print` and configured via `owo ui hardware` (backed by `libexec/owo-hw-broker`) + static web demo/recovery fallback ("OwO Studio" retired as a separate product).
   - CLI: `owo hardware <action>` · MCP: `owo mcp --service hardware` · WebView: `owo ui hardware` · Broker (off `$PATH`): `libexec/owo-hw-broker` · Config: `~/.config/owo/hardware.toml` · Env: `OWO_SERIAL_PORT`
   - Licenses: **Apache-2.0** (software/firmware) + **CERN-OHL-P-2.0** (hardware) + GPLv2 QMK `.uf2` source notice
6. [`OwO-Workshop/owo-macros`](https://github.com/OwO-Workshop/owo-macros) (**OwO Macros**) - Layer 2 standalone headless Developer-ID-notarized Apple Silicon global-hotkey and macro daemon (`OwO Macros.app`, zero settings window, zero menu-bar status item; `F13` Hop into `OwO Mux` / Ghostty / iTerm2, `F16`–`F18` & `macro_1`–`macro_8` actions, keypad profiles `owo-pad` / `wooting-uwu` / `custom`, 3-surface config via `owo_macros_*` MCP, `owo ui macros`, and `OwO Mux` `--surface macros`).
   - CLI: `owo macros <action>` · MCP: `owo mcp --service macros` · WebView: `owo ui macros` · App / Cask (off `$PATH`): `OwO Macros.app/Contents/MacOS/OwOMacros` (`brew install --cask owo-macros`, Bundle ID `dev.constdecimalserrno.owo-macros`) · Config: `~/.config/owo/macros.toml` · Socket: `~/Library/Application Support/owo/macros/control.sock` (`0600`, `getpeereid()`) · License: **Apache-2.0**
7. [`OwO-Workshop/owo-maker`](https://github.com/OwO-Workshop/owo-maker) (**OwO Maker**) - Layer 2 standalone local-only `ADR-0014` CAD/ECAD/Blender/DFM toolkit (`build123d` MCAD, `KiCad 10` `kicad-cli` ECAD, `Blender 5.2.1 LTS` Metal GPU visuals/GLB, offline PCBWay/DFM checks) extracted from `owo-hardware`, with 3-surface UI (`owo ui maker`, `OwO Mux` `--surface maker`, `owo_maker_*` MCP).
   - CLI: `owo maker <action>` · MCP: `owo mcp --service maker` · WebView: `owo ui maker` · Daemon (off `$PATH`): `libexec/owo-maker` · Config: `~/.config/owo/maker.toml` (`schemas/v1/maker.schema.json`) · Socket: `~/Library/Application Support/owo/maker/control.sock` (`0600`, `getpeereid()`) · License: **Apache-2.0**
8. [`OwO-Workshop/owo-print`](https://github.com/OwO-Workshop/owo-print) (**OwO Print**) - Layer 2 lean standalone 100% local, LAN-only 3D printer control (`libexec/owo-printd`), headless slicing wrapper (`OrcaSlicer` / `BambuStudio` CLI via `SlicerBackend`), live bed camera/telemetry WebView (`owo ui print`), and Pillar 5 MCP (`owo_print_*`) targeting Bambu Lab H2C (Vortek multi-hotend) in LAN Only + Developer Mode — pinned RFC 1918 / link-local IPs only (zero internet, zero Bambu Cloud) with opt-in `prompt-user` 1-click Micro-Approval Cards via `mcp-policy.toml`.
   - CLI: `owo print <action>` · MCP: `owo mcp --service print` · WebView: `owo ui print` · Daemon (off `$PATH`): `libexec/owo-printd` · Config (non-secret): `~/.config/owo/print.toml` (Access Codes strictly in macOS Keychain `WhenUnlockedThisDeviceOnly`) · Socket: `~/Library/Application Support/owo/print/control.sock` (`0600`, `getpeereid()`) · Env: `OWO_PRINT_*` · License: **Apache-2.0**
9. [`OwO-Workshop/owo-engine`](https://github.com/OwO-Workshop/owo-engine) (**OwO Engine**) - Layer 2 standalone local-first deterministic fixed-point (zero-float, zero-`i128`) PS1/N64 low-poly 3D Rust game engine & editor (`libexec/owo-engined`), Rhai (`no_float`) 3-layer cake scripting, `SIM`/`RENDER` `.lpak` progressive web streaming, web-only `wasm32-unknown-unknown` game export, and 3-surface parity (`owo engine <action>`, `owo ui engine`, `owo mcp --service engine` / `owo_engine_*` + `owo_engine_play_*`; retires `owo-gaming` per `TRADEMARK.md`).
   - CLI: `owo engine <action>` · MCP: `owo mcp --service engine` · WebView: `owo ui engine` · Daemon (off `$PATH`): `libexec/owo-engined` · Config: `~/.config/owo/engine.toml` · Socket: `~/Library/Application Support/owo/engine/control.sock` (`0600`, `getpeereid()`) · Export: `wasm32-unknown-unknown` (Web only) · License: **Apache-2.0**
10. [`OwO-Workshop/owo-pixel`](https://github.com/OwO-Workshop/owo-pixel) (**OwO Pixel**) - Layer 2 standalone local-first Aseprite-style pixel art, animation, and deterministic PS1/N64 retro texture editor (`libexec/owo-pixeld`), Zero-WASM Canvas2D `owo ui pixel` surface preserving strict CSP (no `'wasm-unsafe-eval'`), pure-integer seeded toroidal noise generator (8 biome presets), `OwO Engine` `64x64`/`128x128` 4-bit/8-bit CLUT & `OwO Spec` `16x16` Buddy presets, `.opix`/PNG/GIF/JSON/`.aseprite` formats, and `owo_pixel_*` 3-surface parity with live watchable agent painting, `Cmd+Z` batch undo, and Instant Human Takeover Lock.
    - CLI: `owo pixel <action>` · MCP: `owo mcp --service pixel` · WebView: `owo ui pixel` (Zero-WASM Canvas2D) · Daemon (off `$PATH`): `libexec/owo-pixeld` · Config: `~/.config/owo/pixel.toml` · Socket: `~/Library/Application Support/owo/pixel/control.sock` (`0600`, `getpeereid()`) · Env: `OWO_PIXEL_*` · License: **Apache-2.0**
11. [`OwO-Workshop/owo-room`](https://github.com/OwO-Workshop/owo-room) (**OwO Room**) - Layer 2 (Dev) standalone à-la-carte local-first, zero-cloud direct P2P WebRTC voice, video, screen-share & Phase 3 terminal co-working room daemon (`libexec/owo-roomd`, Charter Pillar 2 exception #4) with zero idle ports, mandatory Pillar 5 knocking-room admission, fragment-only `#<payload>` universal join links (`https://owoworkshop.dev/room/<id>#<payload>`), fail-closed `owo://room/join` deep link on `OwO Mux.app`, `funnel|serve|lan|custom` ingress modes, Keychain-only BYO TURN, and mandatory visible `OwO Speak` auto-REC broadcast.
    - CLI: `owo room <action>` · MCP: `owo mcp --service room` · WebView: `owo ui room` (local control plane) · Daemon (off `$PATH`): `libexec/owo-roomd` · Config (non-secret): `~/.config/owo/room.toml` (BYO TURN secrets strictly in macOS Keychain `WhenUnlockedThisDeviceOnly`) · Socket: `~/Library/Application Support/owo/room/control.sock` (`0600`, `getpeereid()`) · Env: `OWO_ROOM_*` · License: **Apache-2.0**
12. [`OwO-Workshop/homebrew-owo`](https://github.com/OwO-Workshop/homebrew-owo) - À-la-carte Homebrew tap (`brew tap OwO-Workshop/owo`) distributing Apple Silicon (`aarch64-apple-darwin`) bottles and casks under the **Mandatory Shared Runtime Core Rule** (`owo-spec` is build-time only; `owo-control` / `Formula/owo.rb` is the one lightweight shared runtime core via `depends_on "owo"` installing `bin/owo` on `$PATH` and helpers in `libexec/`; all other products are 100% optional/à-la-carte with zero forced sibling installs) plus Persona Suite meta-formulae (**OwO Dev**, **OwO Maker**, **OwO Hardware**).

### 3 Persona Suites

| Persona Suite | Included Products | MCP Profile |
|---|---|---|
| **OwO Dev** | `owo-control`, `owo-harness`, `owo-mux`, `owo-speak`, `owo-macros` (composes optionally with à-la-carte `owo-room`) | `owo mcp --profile dev` |
| **OwO Maker** | `owo-maker`, `owo-print`, + official Figma MCP (used directly, no wrapper) | `owo mcp --profile maker` |
| **OwO Hardware** | `owo-hardware-terminal`, `owo-hardware-pad` (`owo ui hardware` / `owo-hw-broker`) | `owo mcp --profile hardware` |
| **OwO Engine** | `owo-engine` (composes optionally with `owo-pixel` + `owo-maker` + `owo-mux`) | `owo mcp --profile engine` |

## Master Spec & Product Design Index

| Path | What it holds | Synced to `.owo-spec/`? |
|------|---------------|-------------------------|
| [CHARTER.md](CHARTER.md) | Enforceable master charter (6 pillars incl. One-CLI, Mandatory Per-Product MCP & Agent-User Parity, UX First, target matrix, propagation contract) | Yes |
| [products/README.md](products/README.md) | **Master Product Catalog & System Architecture** (3 Persona Suites, trust boundaries, ownership) | Yes |
| [products/owo-harness.md](products/owo-harness.md) | Product design doc: **OwO Harness** + **OwO Monitor** (Layer 0) | Yes |
| [products/owo-control.md](products/owo-control.md) | Product design doc: **OwO Control**, sole `$PATH` **`owo` CLI**, **`owo ui`** local WebView server, **`owo mcp`**, and off-`$PATH` `libexec/` **`owod`**, **`owo-hw-broker`**, **`owo-fetch`** (Layer 1 Control Plane) | Yes |
| [products/owo-mux.md](products/owo-mux.md) | Product design doc: **OwO Mux** + **OwO Buddy** (Layer 1 Agent Cockpit) | Yes |
| [products/owo-speak.md](products/owo-speak.md) | Product design doc: **OwO Speak** (Layer 1 zero-network dictation & `.owoe` encrypted vaults) | Yes |
| [products/owo-hardware.md](products/owo-hardware.md) | Product design doc: **OwO Hardware** — **OwO Terminal** (`owo-hardware-terminal`) & **OwO Pad** (`owo-hardware-pad`) (Layer 2 physical desk products) | Yes |
| [products/owo-macros.md](products/owo-macros.md) | Product design doc: **OwO Macros** (Layer 2 headless global-hotkey & macro daemon, `owo ui macros`, `owo_macros_*` MCP) | Yes |
| [products/owo-maker.md](products/owo-maker.md) | Product design doc: **OwO Maker** (Layer 2 local-only `ADR-0014` `build123d` MCAD, `KiCad 10` ECAD, `Blender` & offline PCBWay/DFM, `owo ui maker`, `owo_maker_*` MCP) | Yes |
| [products/owo-print.md](products/owo-print.md) | Product design doc: **OwO Print** (Layer 2 lean standalone LAN-only 3D printer control, headless slicing, `owo ui print`, `owo_print_*` MCP) | Yes |
| [products/owo-engine.md](products/owo-engine.md) | Product design doc: **OwO Engine** (Layer 2 deterministic fixed-point low-poly Rust game engine & editor, Rhai `no_float`, `wasm32-unknown-unknown` web export, `owo ui engine`, `owo_engine_*` + `owo_engine_play_*` MCP) | Yes |
| [products/owo-pixel.md](products/owo-pixel.md) | Product design doc: **OwO Pixel** (Layer 2 local-first Aseprite-style pixel art, animation & deterministic PS1/N64 retro texture editor, Zero-WASM Canvas2D `owo ui pixel`, pure-integer toroidal noise, `owo_pixel_*` MCP) | Yes |
| [products/owo-room.md](products/owo-room.md) | Product design doc: **OwO Room** (Layer 2 Dev local-first, zero-cloud direct P2P WebRTC voice/video/screen-share & terminal co-working rooms, Pillar 2 exception #4, `owo ui room`, `owo_room_*` MCP) | Yes |
| [protocols/owo-ctl/v1/](protocols/owo-ctl/v1/SPEC.md) | Normative `owo-ctl/v1` control-plane protocol spec, `OWOD.md`, `MIGRATION.md`, `VERIFICATION.md`, 10 Draft 2020-12 schemas, and golden fixtures | Yes |
| [schemas/v1/](schemas/v1/) | Canonical JSON Schema Draft 2020-12 files (`owo`, `mux`, `speak`, `hardware`, `macros`, `print`, `maker`, `harness`, `mcp-policy`, `component-manifest`) | Yes |
| [policies/security.md](policies/security.md) | Security-to-a-fault checklist, language safety rules, and CI gates | Yes |
| [policies/release-and-versioning.md](policies/release-and-versioning.md) | SemVer `vX.Y.Z` tags, `SHA256SUMS.txt`, keyless SLSA Sigstore provenance, and CI self-verification | Yes |
| [policies/apple-silicon-performance.md](policies/apple-silicon-performance.md) | Apple Silicon M-series build flags, Metal/Unified Memory, telemetry, and SIMD/asm gate | Yes |
| [policies/native-first-governance.md](policies/native-first-governance.md) | Native-First 4-Question Vetting Gate, Universal Structural CI Ratchets, and 4-step cross-product audit playbook (Standards 1–7) | Yes |
| [policies/logging.md](policies/logging.md) | Standardized structured JSONL logging, canonical levels, centralized `owo.toml` `[logging]` hot-reload, and `ADR-0002` privacy redaction | Yes |
| [policies/ui-design-governance.md](policies/ui-design-governance.md) | Figma-First UI governance (`20` pages / `68` frames), Walled-Garden Cohesion (zero third-party icon packs, zero MCP visual overrides), and Minimal Human Friction | Yes |
| [design/ui-grid-and-chrome.md](design/ui-grid-and-chrome.md) | Canonical 3×3 Inset Canvas Grid, role-tinted borders, `[data-owo-embedded="true"]` contract, **#4 Anodized Duo-Tone** Vector Buddies, and Vector Ambient top bars | Hub only |
| [tokens/tokens.json](tokens/tokens.json) | Machine-readable colors (hex + RGB + ANSI), 6 avatar states, typography, spacing, borders | Yes |
| [tokens/tokens.css](tokens/tokens.css) | Drop-in CSS custom properties matching `tokens.json` | Yes |
| [themes/themes.json](themes/themes.json) | Canonical 9-preset shared color theme library (`owo_brass` default + 8 presets, hex/RGB, 6 states, ANSI-16) | Yes |
| [themes/themes.css](themes/themes.css) | Generated `:root` + `[data-owo-theme="<id>"]` CSS custom properties matching `themes.json` | Yes |
| [ui-kit/](ui-kit/) | Shared zero-network local WebView design system (`owo-ui.css`, `owo-ui.js`, `<30 kB` self-hosted OFL `fonts/`, `README.md`) | Yes |
| [templates/](templates/) | Canonical `README.md`, `LICENSE-APACHE-2.0`, `LICENSE-MIT`, `CONTRIBUTING.md`, `SECURITY.md`, `TRADEMARK.md` | Yes |
| [crates/owo-ctl/](crates/owo-ctl/) | Handrolled zero-async `owo-ctl` Rust protocol crate (`Cargo.toml` + `src/`, `MIT OR Apache-2.0`) | Yes (`Cargo.toml` + `src/`) |
| [BRAND-KIT.md](BRAND-KIT.md) | Visual, verbal, naming, icon/AMOLED/Buddy, README identity, portfolio, and trademark brand bible | Hub only |
| [assets/owo-buddies/](assets/owo-buddies/) | Clean-room 16-character 2-color Pincer-family sprite atlas (`512x4096`), markers, manifest (`2.1.0`), 16 SVGs, strips, and generator | Yes (runtime sheet, markers, manifest & SVGs; `concepts/`, `strips/` & generator stay hub-only) |
| [assets/product-icons/](assets/product-icons/) | Canonical Figma Product Icons ([master file](https://www.figma.com/design/QxpkEf3wXU7xgzUz5RWovq/The-OwO-Line-%E2%80%94-Product-Icons)): `manifest.json`, 15 SVGs, and 3 `1024x1024` macOS `.app` PNGs | Yes |
| [scripts/sync-spec.sh](scripts/sync-spec.sh) | Atomic, fail-closed spec sync & drift-check tool (tested by `scripts/test-sync-spec.sh`) | Hub only |
| [scripts/check-override-ratchet.template.py](scripts/check-override-ratchet.template.py) | Reusable stdlib-only Python 3 structural CI ratchet template (`< 15s` on `ubuntu-latest`, `--self-test` built in) | Hub only |
| [migration-guides/AGENT-ONBOARDING.md](migration-guides/AGENT-ONBOARDING.md) | Agent-agnostic onboarding guide across all layers | Hub only |

## Propagation & Drift Checks

### Downstream Repo CI (4 Lines of YAML)

Every product repository enforces zero spec drift on pull requests and `main` by calling the reusable workflow in `OwO-Workshop/.github`:

```yaml
jobs:
  owo-spec:
    uses: OwO-Workshop/.github/.github/workflows/check-owo-spec.yml@main
```

### Local Sync & Verification

```bash
# Check for drift against this checkout of owo-spec
bash scripts/sync-spec.sh --check --target /path/to/repo

# Sync canonical charter, policies, product docs, protocols/owo-ctl/v1/, JSON schemas, tokens, themes, ui-kit, templates, crates/owo-ctl/, runtime assets/owo-buddies/, assets/product-icons/, and SPEC_VERSION into <repo>/.owo-spec/
bash scripts/sync-spec.sh --target /path/to/repo

# Run the sync script, theme parity & JSON schema validation test suite
bash scripts/test-sync-spec.sh
```

Changes merged to `CHARTER.md`, `policies/`, `products/`, `protocols/`, `schemas/`, `tokens/`, `themes/`, `ui-kit/`, `templates/`, `crates/owo-ctl/`, `assets/owo-buddies/`, `assets/product-icons/`, or `scripts/sync-spec.sh` on `main` trigger `.github/workflows/propagate-spec.yml` to open sync PRs across downstream `OwO-Workshop/*` repositories (when `OWO_SPEC_SYNC_TOKEN` is configured; degrades cleanly with a summary notice when unset). Downstream packages (`OwO Mux`, `OwO Control`, etc.) read `.owo-spec/themes/`, `.owo-spec/ui-kit/`, `.owo-spec/assets/owo-buddies/`, and `.owo-spec/assets/product-icons/` directly with zero duplicated branding or UI assets.
