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

Maintained by [`constdecimalserrno`](https://constdecimalserrno.dev/) (`@const_errno`), this repository is the live single source of truth that every engineer and coding agent relies back on across [`OwO-Workshop`](https://github.com/OwO-Workshop). We dogfood `OwO-Workshop/owo-harness` to build every product and keep `CHARTER.md`, `policies/`, `products/`, `schemas/`, `tokens/`, `themes/`, `ui-kit/`, `templates/`, runtime `assets/owo-buddies/`, and `assets/product-icons/` mirrored into each repo's `.owo-spec/` via `scripts/sync-spec.sh` with automated zero-drift CI.

## The Five Locked Pillars

1. **Free & Open Source Forever:** Zero telemetry, zero analytics, zero phone-home, zero SaaS/account walls, zero proprietary blobs/fonts/sprites, and **zero proprietary cloud-tethered CAD/ECAD (`ADR-0014`)** (`build123d` + `KiCad 10` `kicad-cli` + `Blender 5.2.1 LTS` locally on Apple Silicon); clean-room OSI / `CERN-OHL-P-2.0` licenses; **No CLA (Inbound = Outbound)**; zero vendor or agent lock-in (works with Claude Code, Codex, Antigravity, OpenCode, Goose, Aider, or any CLI/MCP agent).
2. **Security-Focused to a Fault (Fail Closed):** **3-Zone Zero-Network Separation** (Zone B1 runtime apps hold zero network entitlements; Zone B2 App-Sandboxed `owo-fetch` holds `network.client` only with zero TCC and air-gap `--from-file .owo-pkg` support; Zone B3 verifies SHA-256 + SLSA + Dev ID + notarization + zero-net lint offline); **3-Zone Config & `.owoe` Encrypted Vaults** (`~/.config/owo/*.toml` non-secret + `~/Library/Application Support/owo/` `.owoe` `AES-256-GCM` ARMv8 Crypto vaults with Keychain `WhenUnlockedThisDeviceOnly`, RAM zeroization, and Keychain-first `SecItemDelete` Tier-2 crypto-shred; OpenSSH `ControlPath` strictly in `$DARWIN_USER_TEMP_DIR/owo-ssh/`); `0700`/`0600` permissions; `AF_UNIX` peer verification (`getpeereid()` + `LOCAL_PEERTOKEN` + `LOCAL_PEERPID` PTY-ancestry guard); fail-closed `mcp-policy.toml` + `prompt-user` Micro-Approval Cards / Touch ID; zero shell/`eval` injection; strict input/path/symlink validation; atomic `mktemp` writes; explicit secrets/env allowlists; zero `.unwrap()`/`.expect()` on untrusted input; CodeQL + dependency audits + strict web CSP; `ADR-0002` zero personal/machine leaks.
3. **Apple Silicon M-Series Macs Only (`aarch64-apple-darwin`) + Max Performance:** Native macOS Apple Silicon (`M1`-`M4+`) host tooling only (no Intel `x86_64`, no Linux/Windows host shims). Built directly on Metal/GPUI, Unified Memory, CoreML/ANE, IOKit/Mach/`IOReport`/AppleSMC, and benchmark-gated `aarch64` NEON/AMX/inline assembly. *(Onboard desk hardware MCUs remain `ESP32-S3` for OwO Terminal and `RP2040`/QMK for OwO Pad.)*
4. **Dogfooding via `OwO Harness`:** Every repository in The OwO Line is built using `OwO-Workshop/owo-harness` (Layer 0).
5. **Mandatory Per-Product MCP & 100% Agent-User Action Parity:** Every OwO product exposes its own local `0600` `AF_UNIX` Service RPC v1 MCP surface (`owo_<service>_<action>`, standalone and via `owo mcp`). Anything a human user can do is invokable by an agent via MCP through the exact same core command layer — zero GUI-only capabilities; privileged or trust-boundary mutations resolve to `prompt-user` and stage a 1-click human **Micro-Approval Card** (`owo ui` / `OwO Mux` `WKWebView`) or macOS Touch ID prompt so prompt-injected agents can never silently cross trust boundaries.

See [CHARTER.md](CHARTER.md) for the full enforceable contract.

## The OwO Line Repositories

1. [`OwO-Workshop/owo-harness`](https://github.com/OwO-Workshop/owo-harness) (**OwO Harness** + **OwO Monitor**) - Layer 0 pull-only rules, skills, guides, status line, and native Apple Silicon Rust TUI telemetry/keep-awake dashboard.
   - Root: `$OWO_HOME` (default `~/.owo`, fallback `~/context`) · Overlay: `~/.config/owo/harness.toml` · Telemetry: `$OWO_HOME/cache/usage.txt` · License: **MIT**
2. `OwO-Workshop/owo-control` *(future target)* (**OwO Control** + **`owo` CLI** + **`owo ui`** + standalone **`owo mcp`** + **`owo-hw-broker`** + **`owo-fetch`**) - Layer 1 Control Plane: unified `owo` CLI + on-demand local WebView server (`owo ui <product>` styled by `.owo-spec/ui-kit/` + `.owo-spec/themes/`, opening as an `OwO Mux` webview session over `owo-ui://` `0600` `AF_UNIX` or in any standalone browser via ephemeral `127.0.0.1` + 32-hex token `ui_guard.rs`), pure-Rust `owo-config-core` (`< 5 ms` `kqueue` hot reload), standalone zero-network `~2 MB` `owo mcp` router (`owo_<service>_<action>`, human-only `mcp-policy.toml`), `launchd` socket-activated `owo-hw-broker` (`0%` idle unplugged), and 3-zone verified installer + Tier-2 Keychain crypto-shred uninstall. Distributed via `Formula/owo.rb` (standalone SwiftUI `OwO Control.app` retired).
   - CLI: `owo`, `owo ui`, `owo mcp`, `owo-hw-broker`, `owo-fetch` · Formula: `Formula/owo.rb` (zero separate `.app`)
   - Config & Policy: `~/.config/owo/{owo,mcp-policy}.toml` · Schemas: `schemas/v1/*.schema.json` · License: **Apache-2.0** (`owo-config-core`: `MIT OR Apache-2.0`)
3. [`OwO-Workshop/owo-mux`](https://github.com/OwO-Workshop/owo-mux) (**OwO Mux** + **OwO Buddy**) - Layer 1 native Apple Silicon macOS Rust/GPUI Agent Cockpit (the **one app window** of the headless line + generic `WKWebView` webview sessions over `owo-ui://` -> `0600` `AF_UNIX`, 0 TCP ports) for running parallel agents locally and over SSH with Sticky Sessions, Collapsible Folders, Right-Click Context Menu, shared `.owo-spec/themes/`, and quiet `+` Add-ons handoff.
   - CLI: `owo-mux` · App: `OwO Mux.app` · Bundle ID: `dev.constdecimalserrno.owo-mux`
   - Config: `~/.config/owo/{owo,mux}.toml` · Socket: `~/Library/Application Support/owo/mux/control.sock` · SSH ControlPath: `$DARWIN_USER_TEMP_DIR/owo-ssh/` · Repo hook: `.owo-mux/setup.sh` · Env: `OWO_MUX_*` · License: **Apache-2.0**
4. [`OwO-Workshop/owo-speak`](https://github.com/OwO-Workshop/owo-speak) (**OwO Speak**) - Layer 1 native Apple Silicon (macOS 15/26+) zero-network 3-fabric local dictation (`Fn` floating Metal pill, zero native settings window — settings open via `owo ui speak`) and encrypted raw meeting transcription app.
   - CLI: `owo-speak` · App: `OwO Speak.app` (`dev.constdecimalserrno.owo-speak`) · Sandboxed Core XPC: `owo-core.xpc` (`dev.constdecimalserrno.owo-speak.core`, zero network entitlements) · Ephemeral Fetcher: `owo-fetch` (zero TCC, pinned SHA-256, air-gap import)
   - Config (non-secret): `~/.config/owo/speak.toml` (`public_glossary` only) · Encrypted `.owoe` Vault: `~/Library/Application Support/owo/speak/vault/{dictionary.owoe,snippets.owoe,transcripts/}` (`AES-256-GCM` + Keychain `WhenUnlockedThisDeviceOnly`) · Optional Socket: `~/Library/Application Support/owo/speak/control.sock` (`0600`, `getpeereid()`) · Env: `OWO_SPEAK_*` · License: **Apache-2.0**
5. [`OwO-Workshop/owo-hardware`](https://github.com/OwO-Workshop/owo-hardware) (**OwO Terminal** `owo-hardware-terminal` + **OwO Pad** `owo-hardware-pad`) - Layer 2 physical desk products umbrella: CNC aluminum/brass desktop hardware companion (`ESP32-S3`) and snap-on 3-key hot-swap pad (`RP2040`/QMK), built with `owo-maker` + `owo-print` and configured via `owo ui hardware` (backed by `owo-hw-broker`) + static web demo/recovery fallback ("OwO Studio" retired as a separate product).
   - Config: `~/.config/owo/hardware.toml` · Env: `OWO_SERIAL_PORT`
   - Licenses: **Apache-2.0** (software/firmware) + **CERN-OHL-P-2.0** (hardware) + GPLv2 QMK `.uf2` source notice
6. [`OwO-Workshop/owo-macros`](https://github.com/OwO-Workshop/owo-macros) (**OwO Macros**) - Layer 2 standalone headless Developer-ID-notarized Apple Silicon global-hotkey and macro daemon (`OwO Macros.app`, zero settings window, zero menu-bar status item; `F13` Hop into `OwO Mux` / Ghostty / iTerm2, `F16`–`F18` & `macro_1`–`macro_8` actions, keypad profiles `owo-pad` / `wooting-uwu` / `custom`, 3-surface config via `owo_macros_*` MCP, `owo ui macros`, and `OwO Mux` `--surface macros`).
   - App / Cask: `OwO Macros.app` (`OwOMacros`, `brew install --cask owo-macros`, Bundle ID `dev.constdecimalserrno.owo-macros`) · Config: `~/.config/owo/macros.toml` (migrates `hardware.toml` `[macros]`, `actions.json`, and `~/.config/uwu/`) · Socket: `~/Library/Application Support/owo/macros/control.sock` (`0600`, `getpeereid()`) · License: **Apache-2.0**
7. `OwO-Workshop/owo-maker` *(future target)* (**OwO Maker**) - Layer 2 standalone local-only `ADR-0014` CAD/ECAD/Blender/DFM toolkit (`build123d` MCAD, `KiCad 10` `kicad-cli` ECAD, `Blender 5.2.1 LTS` Metal GPU visuals/GLB, offline PCBWay/DFM checks) extracted from `owo-hardware`, with 3-surface UI (`owo ui maker`, `OwO Mux` `--surface maker`, `owo_maker_*` MCP).
   - CLI: `owo-maker` · Config: `~/.config/owo/maker.toml` (`schemas/v1/maker.schema.json`) · Socket: `~/Library/Application Support/owo/maker/control.sock` (`0600`, `getpeereid()`) · License: **Apache-2.0**
8. [`OwO-Workshop/owo-print`](https://github.com/OwO-Workshop/owo-print) (**OwO Print**) - Layer 2 lean standalone 100% local, LAN-only 3D printer control (`owo-print`, `owo-printd`), headless slicing wrapper (`OrcaSlicer` / `BambuStudio` CLI via `SlicerBackend`), live bed camera/telemetry WebView (`owo ui print`), and Pillar 5 MCP (`owo_print_*`) targeting Bambu Lab H2C (Vortek multi-hotend) in LAN Only + Developer Mode — pinned RFC 1918 / link-local IPs only (zero internet, zero Bambu Cloud) with 1-click Micro-Approval Cards for all physical actions.
   - CLI / Daemon: `owo-print`, `owo-printd` · Config (non-secret): `~/.config/owo/print.toml` (Access Codes strictly in macOS Keychain `WhenUnlockedThisDeviceOnly`) · Socket: `~/Library/Application Support/owo/print/control.sock` (`0600`, `getpeereid()`) · Env: `OWO_PRINT_*` · License: **Apache-2.0**
9. [`OwO-Workshop/homebrew-owo`](https://github.com/OwO-Workshop/homebrew-owo) - À-la-carte Homebrew tap (`brew tap OwO-Workshop/owo`) distributing Apple Silicon (`aarch64-apple-darwin`) bottles and casks under the **Mandatory Shared Runtime Core Rule** (`owo-spec` is build-time only; `owo-control` / `Formula/owo.rb` is the one lightweight shared runtime core via `depends_on "owo"`; all other products are 100% optional/à-la-carte with zero forced sibling installs) plus 3 Persona Suite meta-formulae (**OwO Dev**, **OwO Maker**, **OwO Hardware**).

### 3 Persona Suites

| Persona Suite | Included Products | MCP Profile |
|---|---|---|
| **OwO Dev** | `owo-control`, `owo-harness`, `owo-mux`, `owo-speak`, `owo-macros` | `owo mcp --profile dev` |
| **OwO Maker** | `owo-maker`, `owo-print`, + official Figma MCP (used directly, no wrapper) | `owo mcp --profile maker` |
| **OwO Hardware** | `owo-hardware-terminal`, `owo-hardware-pad` (`owo ui hardware` / `owo-hw-broker`) | `owo mcp --profile hardware` |

## Master Spec & Product Design Index

| Path | What it holds | Synced to `.owo-spec/`? |
|------|---------------|-------------------------|
| [CHARTER.md](CHARTER.md) | Enforceable master charter (5 pillars incl. Mandatory Per-Product MCP & Agent-User Parity, target matrix, propagation contract) | Yes |
| [products/README.md](products/README.md) | **Master Product Catalog & System Architecture** (3 Persona Suites, trust boundaries, ownership) | Yes |
| [products/owo-harness.md](products/owo-harness.md) | Product design doc: **OwO Harness** + **OwO Monitor** (Layer 0) | Yes |
| [products/owo-control.md](products/owo-control.md) | Product design doc: **OwO Control**, **`owo` CLI**, **`owo ui`** local WebView server, standalone **`owo mcp`**, **`owo-hw-broker`**, **`owo-fetch`** (Layer 1 Control Plane) | Yes |
| [products/owo-mux.md](products/owo-mux.md) | Product design doc: **OwO Mux** + **OwO Buddy** (Layer 1 Agent Cockpit) | Yes |
| [products/owo-speak.md](products/owo-speak.md) | Product design doc: **OwO Speak** (Layer 1 zero-network dictation & `.owoe` encrypted vaults) | Yes |
| [products/owo-hardware.md](products/owo-hardware.md) | Product design doc: **OwO Hardware** — **OwO Terminal** (`owo-hardware-terminal`) & **OwO Pad** (`owo-hardware-pad`) (Layer 2 physical desk products) | Yes |
| [products/owo-macros.md](products/owo-macros.md) | Product design doc: **OwO Macros** (Layer 2 headless global-hotkey & macro daemon, `owo ui macros`, `owo_macros_*` MCP) | Yes |
| [products/owo-maker.md](products/owo-maker.md) | Product design doc: **OwO Maker** (Layer 2 local-only `ADR-0014` `build123d` MCAD, `KiCad 10` ECAD, `Blender` & offline PCBWay/DFM, `owo ui maker`, `owo_maker_*` MCP) | Yes |
| [products/owo-print.md](products/owo-print.md) | Product design doc: **OwO Print** (Layer 2 lean standalone LAN-only 3D printer control, headless slicing, `owo ui print`, `owo_print_*` MCP) | Yes |
| [schemas/v1/](schemas/v1/) | Canonical JSON Schema Draft 2020-12 files (`owo`, `mux`, `speak`, `hardware`, `macros`, `print`, `maker`, `harness`, `mcp-policy`) | Yes |
| [policies/security.md](policies/security.md) | Security-to-a-fault checklist, language safety rules, and CI gates | Yes |
| [policies/release-and-versioning.md](policies/release-and-versioning.md) | SemVer `vX.Y.Z` tags, `SHA256SUMS.txt`, keyless SLSA Sigstore provenance, and CI self-verification | Yes |
| [policies/apple-silicon-performance.md](policies/apple-silicon-performance.md) | Apple Silicon M-series build flags, Metal/Unified Memory, telemetry, and SIMD/asm gate | Yes |
| [tokens/tokens.json](tokens/tokens.json) | Machine-readable colors (hex + RGB + ANSI), 6 avatar states, typography, spacing, borders | Yes |
| [tokens/tokens.css](tokens/tokens.css) | Drop-in CSS custom properties matching `tokens.json` | Yes |
| [themes/themes.json](themes/themes.json) | Canonical 9-preset shared color theme library (`owo_brass` default + 8 presets, hex/RGB, 6 states, ANSI-16) | Yes |
| [themes/themes.css](themes/themes.css) | Generated `:root` + `[data-owo-theme="<id>"]` CSS custom properties matching `themes.json` | Yes |
| [ui-kit/](ui-kit/) | Shared zero-network local WebView design system (`owo-ui.css`, `owo-ui.js`, `<30 kB` self-hosted OFL `fonts/`, `README.md`) | Yes |
| [templates/](templates/) | Canonical `README.md`, `LICENSE-APACHE-2.0`, `LICENSE-MIT`, `CONTRIBUTING.md`, `SECURITY.md`, `TRADEMARK.md` | Yes |
| [BRAND-KIT.md](BRAND-KIT.md) | Visual, verbal, naming, icon/AMOLED/Buddy, README identity, portfolio, and trademark brand bible | Hub only |
| [assets/owo-buddies/](assets/owo-buddies/) | Clean-room 16-character 2-color Pincer-family sprite atlas (`512x4096`), markers, manifest (`2.1.0`), 16 SVGs, strips, and generator | Yes (runtime sheet, markers, manifest & SVGs; `concepts/`, `strips/` & generator stay hub-only) |
| [assets/product-icons/](assets/product-icons/) | Canonical Figma Product Icons ([master file](https://www.figma.com/design/QxpkEf3wXU7xgzUz5RWovq/The-OwO-Line-%E2%80%94-Product-Icons)): `manifest.json`, 12 SVGs, and 3 `1024x1024` macOS `.app` PNGs | Yes |
| [scripts/sync-spec.sh](scripts/sync-spec.sh) | Atomic, fail-closed spec sync & drift-check tool (tested by `scripts/test-sync-spec.sh`) | Hub only |
| [migration-guides/AGENT-ONBOARDING.md](migration-guides/AGENT-ONBOARDING.md) | Agent-agnostic onboarding guide across all layers | Hub only |
| [tickets/README.md](tickets/README.md) | Historical migration ticket index (`BK-*`, `MUX-*`, `TERM-*`, `HARN-*`) | Hub only |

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

# Sync canonical charter, policies, product docs, JSON schemas, tokens, themes, ui-kit, templates, runtime assets/owo-buddies/, assets/product-icons/, and SPEC_VERSION into <repo>/.owo-spec/
bash scripts/sync-spec.sh --target /path/to/repo

# Run the sync script, theme parity & JSON schema validation test suite
bash scripts/test-sync-spec.sh
```

Changes merged to `CHARTER.md`, `policies/`, `products/`, `schemas/`, `tokens/`, `themes/`, `ui-kit/`, `templates/`, `assets/owo-buddies/`, `assets/product-icons/`, or `scripts/sync-spec.sh` on `main` trigger `.github/workflows/propagate-spec.yml` to open sync PRs across downstream `OwO-Workshop/*` repositories (when `OWO_SPEC_SYNC_TOKEN` is configured; degrades cleanly with a summary notice when unset). Downstream packages (`OwO Mux`, `OwO Control`, etc.) read `.owo-spec/themes/`, `.owo-spec/ui-kit/`, `.owo-spec/assets/owo-buddies/`, and `.owo-spec/assets/product-icons/` directly with zero duplicated branding or UI assets.
