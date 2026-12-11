# Agent Onboarding Playbook - The OwO Line

Read this manual before editing any repository in **The OwO Line** (`OwO-Workshop/owo-spec`, `OwO-Workshop/owo-harness`, `OwO-Workshop/owo-control`, `OwO-Workshop/owo-mux`, `OwO-Workshop/owo-speak`, `OwO-Workshop/owo-hardware`, `OwO-Workshop/owo-macros`, `OwO-Workshop/owo-maker`, `OwO-Workshop/owo-print`, `OwO-Workshop/homebrew-owo`). It applies to every coding agent: Claude Code, Codex, Antigravity (Gemini), OpenCode, Goose, Aider, or any CLI agent.

---

## 0. Non-Negotiable Core Pillars

Every design choice, line of code, dependency, default setting, and CI check across The OwO Line is governed by **six locked pillars** (enforced in [`../CHARTER.md`](../CHARTER.md)):

1. **Free & Open Source Forever:**
   - Zero telemetry, zero analytics, zero phone-home, zero account/SaaS gates, zero proprietary blobs/fonts/sprites/assets.
   - Clean-room OSI-approved (`Apache-2.0` / `MIT` / `MIT OR Apache-2.0`) and `CERN-OHL-P-2.0` hardware licensing, 100% FOSS local hardware toolchain (`ADR-0014`: `build123d` + `KiCad 10` + `Blender 5.2.1 LTS`), No-CLA (Inbound = Outbound) governance, explicit GPLv2 source notices for QMK/Vial `.uf2` firmware, and zero vendor or agent lock-in.
   - Reproducible local builds; self-hosted assets only (no third-party CDN calls).
2. **Security-Focused to a Fault (Host-Security Fail Closed):**
   - Host-security boundaries fail closed, while agent capability permissions are governed separately by Pillar 5's Start-Free Default (`allow`) + opt-in `~/.config/owo/mcp-policy.toml` (with same-UID, non-symlink regular `0644` mode-drift auto-`chmod 0600` self-healing; symlink, foreign-UID, non-regular, group/world-writable, or corrupt policy files fail closed to `deny`).
   - **Zero-network core & 3-zone installer (Zones B1 / B2 / B3):** Zone B1 binaries, daemons, XPC services, and local web UIs hold zero network entitlements. Only user PTYs inside `OwO Mux`, isolated one-shot Zone B2 `owo-fetch` (`network.client` only, verified offline by Zone B3), and `OwO Print`'s strictly pinned RFC 1918 LAN 3D printer TLS boundary (`MQTT :8883` / `FTPS :990` / local camera; cloud metadata IPs and DNS hostnames rejected fail-closed) touch the network.
   - **Brokered logical store over `owod`, isolated per-product storage & `.owoe` vaults:** Non-secret config lives in `~/.config/owo/{owo,mcp-policy,<service_id>.toml}` (`0700`/`0600`); runtime data stays physically isolated per product under `~/Library/Application Support/owo/<service_id>/` (no shared monolithic SQLite DB across products). Sensitive data uses `.owoe` `AES-256-GCM` vaults with macOS Keychain / Secure Enclave keys (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`).
   - **Strict permissions, local-only IPC, One Master CLI (`owo`), One Master UI (`owo ui`), and One Master MCP (`owo mcp`):** `0700` on config/state/socket directories, `0600` on sockets, caches, and state files; bind strictly to `AF_UNIX` (`getpeereid()`, `LOCAL_PEERTOKEN`, `LOCAL_PEERPID`) or ephemeral `127.0.0.1` + `X-OwO-Token` (never `0.0.0.0`). `OwO Mux.app` is the one app window (`owo-ui://` -> `0600` `AF_UNIX`, 0 TCP ports); every other product is headless (zero native settings windows, zero menu-bar status items). Internal daemons and helpers live off `$PATH` in `libexec/` or `.app/Contents/MacOS/`.
   - **Zero injection, safe atomic writes & error safety:** validate and bound every untrusted input; never pass untrusted strings to `eval` or `sh -c`; prevent path/symlink traversal; write atomically via `mktemp` inside owned directories (never predictable `/tmp`); allowlist child env vars; zero `.unwrap()` / `.expect()` on untrusted input (`RULE-025`).
   - **Supply-chain, web & privacy gates:** lockfiles committed, CodeQL + dependency audits in CI, strict CSP with zero external runtime fetches on static web fallback surfaces (`owo-hardware` `host/web/`), and `ADR-0002` zero personal leaks. See [`../policies/security.md`](../policies/security.md).
3. **Apple Silicon M-Series Macs Only (`aarch64-apple-darwin`) + Max Performance:**
   - Host software targets Apple Silicon M-series Macs (`M1`-`M4+`, `aarch64-apple-darwin`) exclusively - no Intel (`x86_64`), no universal binaries, and no Linux/Windows host shims.
   - Optimize directly for Metal/GPUI, Unified Memory zero-copy paths, CoreML/ANE local inference, and native IOKit/Mach/`IOReport`/AppleSMC telemetry.
   - Hand-written `aarch64` NEON, AMX/Accelerate, or `core::arch::asm!` is allowed only when backed by a committed microbenchmark proving a clear speedup plus a safe Rust reference implementation and equivalence tests. See [`../policies/apple-silicon-performance.md`](../policies/apple-silicon-performance.md).
   - *(Hardware boundary: desk companion MCUs remain `ESP32-S3` for OwO Terminal and `RP2040`/QMK for OwO Pad.)*
4. **Dogfooding via `OwO Harness`:**
   - Build every repo in The OwO Line using `OwO-Workshop/owo-harness` (Layer 0): test-first development (TDD), clean-slate discipline, one agent per git worktree, and `.owo-spec/` zero-drift sync via `scripts/sync-spec.sh`.
   - Strictly `constdecimalserrno` / `OwO-Workshop` public identity (`ADR-0002`) - never commit real names, private emails, hostnames, Tailscale IPs, or local volume paths.
5. **Mandatory Per-Product MCP & 100% Agent-User Action Parity:**
   - Every product exposes its own `0600` `AF_UNIX` `AbilityManifest` / Service RPC v1 surface using canonical underscore wire names (`owo_<service>_<action>`), routed through the single user-facing **`owo mcp`** stdio entry point (`owo mcp`, `owo mcp --service <product>`, `owo mcp --profile {dev,maker,hardware}`).
   - Anything a human can do via CLI or `owo ui`, an agent can invoke via `owo mcp` (zero GUI-only capabilities). Services default to `allow` (Start-Free Default); users can opt into `read-only`, `prompt-user` (staging a 1-click human **Micro-Approval Card** via `owo ui` or Touch ID), or `deny` per-service or per-action in `~/.config/owo/mcp-policy.toml`.
6. **UX First & "Just Works":**
   - Zero manual setup tax: installing and launching any OwO app, CLI, or `owo ui` surface works immediately without hand-editing TOML files or fixing permissions.
   - Missing or legacy configs auto-bootstrap sensible defaults, auto-migrate cleanly on load, or offer a direct 1-click repair in plain English.

---

## 1. Required Reading Order

Before touching code or opening a branch, read these files in order:

1. [`../CHARTER.md`](../CHARTER.md) - enforceable master charter (6 pillars, target platform matrix, repo stack, propagation contract).
2. [`../policies/security.md`](../policies/security.md) - security-to-a-fault checklist and CI gate rules.
3. [`../policies/apple-silicon-performance.md`](../policies/apple-silicon-performance.md) - Apple Silicon M-series build flags, Metal/telemetry rules, and SIMD/asm gate.
4. [`../policies/release-and-versioning.md`](../policies/release-and-versioning.md) - SemVer tags, `SHA256SUMS.txt`, keyless SLSA Sigstore provenance, and macOS signing policy.
5. [`../policies/ui-design-governance.md`](../policies/ui-design-governance.md) and [`../design/ui-grid-and-chrome.md`](../design/ui-grid-and-chrome.md) - mandatory Figma-First UI governance (17 pages / 58 frames), Walled-Garden Cohesion (zero third-party icon packs, zero MCP visual overrides), 3×3 Inset Canvas Grid, `[data-owo-embedded="true"]` contract, and Vector Buddies.
6. [`../README.md`](../README.md) - master spec index and local sync/check commands.
7. [`../products/README.md`](../products/README.md) - complete product catalog, 3 Persona Suites, trust boundaries, and links to every per-product design doc (`../products/owo-*.md`).
8. [`../protocols/owo-ctl/v1/SPEC.md`](../protocols/owo-ctl/v1/SPEC.md) (and [`OWOD.md`](../protocols/owo-ctl/v1/OWOD.md)) - normative `owo-ctl/v1` control-plane protocol, `owod.sock` / `ui.sock` architecture, and Pillar 1 standalone fallback.
9. [`../BRAND-KIT.md`](../BRAND-KIT.md) - product naming, visual language, icon/sprite rules, and trademark boundaries.
10. [`../tokens/tokens.json`](../tokens/tokens.json), [`../themes/themes.json`](../themes/themes.json), and [`../ui-kit/README.md`](../ui-kit/README.md) - canonical colors, 9 shared themes (`owo_brass` default), and zero-network local WebView UI kit.
11. `../templates/` - legal and governance templates (`LICENSE-APACHE-2.0`, `LICENSE-MIT`, `CONTRIBUTING.md`, `SECURITY.md`, `TRADEMARK.md`).
12. Your target product's design doc in `../products/` and your assigned issue in the target repository's GitHub issue tracker.

---

## 2. Locked Technical Identity Contract

Every symbol, config path, bundle ID, socket, and environment variable across The OwO Line must match this contract verbatim. Do not invent aliases or alternative spellings.

### Master Entry Points (Sole `$PATH` CLI, UI Host & MCP Router)

| Surface | Canonical Interface | Runtime & Socket Path |
|---|---|---|
| **One Master CLI** | `owo <service> <action>`, `owo ui`, `owo mcp`, `owo state`, `owo config`, `owo abilities`, `owo health`, `owo update`, `owo daemon` (`bin/owo` from `OwO-Workshop/owo-control`) | Primary: `~/Library/Application Support/owo/owod.sock` (`0600` `AF_UNIX`, `owo-ctl/v1`); Pillar 1 standalone fallback: `~/Library/Application Support/owo/<service>/control.sock` (or `hardware/broker.sock`) |
| **One Master UI** | `owo ui` / `owo ui <surface>[/<path>]` (rendered in `OwO Mux` `WKWebView` over `owo-ui://` -> `0600` `AF_UNIX`, 0 TCP ports; or 1 hardened ephemeral `127.0.0.1` + `X-OwO-Token` browser tab) | `~/Library/Application Support/owo/ui.sock` (`0600` `AF_UNIX`, `launchd` socket-activated via `owod`) |
| **One Master MCP** | `owo mcp` (`--service <product>`, `--profile {dev,maker,hardware}`) exposing `owo_<service>_<action>` | Routes over `owod.sock` with Pillar 1 direct `control.sock` fallback; policy in `~/.config/owo/mcp-policy.toml`; audit in `~/Library/Application Support/owo/mcp/audit.jsonl` |

### Core Product Matrix

| Product | GitHub Repo | Binary / Bundle (off `$PATH` except `bin/owo`) | Bundle / Service ID | Config Path | Direct Standalone Socket | License |
|---|---|---|---|---|---|---|
| **OwO Control** | `OwO-Workshop/owo-control` | `bin/owo` (`$PATH`), `libexec/{owod,owo-hw-broker,owo-fetch}` | `dev.constdecimalserrno.owod` | `~/.config/owo/{owo,mcp-policy}.toml` | `~/Library/Application Support/owo/{owod,ui}.sock` | Apache-2.0 (`owo-config-core`: `MIT OR Apache-2.0`) |
| **OwO Mux** / **OwO Buddy** | `OwO-Workshop/owo-mux` | `OwO Mux.app/Contents/MacOS/owo-mux` (the one app window) | `dev.constdecimalserrno.owo-mux` | `~/.config/owo/mux.toml` | `~/Library/Application Support/owo/mux/control.sock` | Apache-2.0 |
| **OwO Speak** | `OwO-Workshop/owo-speak` | `OwO Speak.app/Contents/MacOS/` + `owo-core.xpc` (headless + `Fn` pill) | `dev.constdecimalserrno.owo-speak` | `~/.config/owo/speak.toml` | `~/Library/Application Support/owo/speak/control.sock` | Apache-2.0 |
| **OwO Hardware** (`Terminal` / `Pad`) | `OwO-Workshop/owo-hardware` | `libexec/owo-hw-broker` (`owo ui hardware` + static web fallback `host/web/`) | `dev.constdecimalserrno.owo-hw-broker` | `~/.config/owo/hardware.toml` | `~/Library/Application Support/owo/hardware/broker.sock` | Apache-2.0 (sw/fw) + CERN-OHL-P-2.0 (hw) + GPLv2 QMK `.uf2` notice |
| **OwO Macros** | `OwO-Workshop/owo-macros` | `OwO Macros.app/Contents/MacOS/OwOMacros` (headless) | `dev.constdecimalserrno.owo-macros` | `~/.config/owo/macros.toml` | `~/Library/Application Support/owo/macros/control.sock` | Apache-2.0 |
| **OwO Maker** | `OwO-Workshop/owo-maker` | `libexec/owo-maker` (headless daemon) | `dev.constdecimalserrno.owo-maker` | `~/.config/owo/maker.toml` | `~/Library/Application Support/owo/maker/control.sock` | Apache-2.0 |
| **OwO Print** | `OwO-Workshop/owo-print` | `libexec/owo-printd` (headless daemon) | `dev.constdecimalserrno.owo-print` | `~/.config/owo/print.toml` | `~/Library/Application Support/owo/print/control.sock` | Apache-2.0 |
| **OwO Harness** / **OwO Monitor** | `OwO-Workshop/owo-harness` | `libexec/owo-monitor` (`owo harness ...`, `owo monitor`) | - | `$OWO_HOME` (default `~/.owo`, fallback `~/context`) + `~/.config/owo/harness.toml` | Client-only (`$OWO_HOME/cache/usage.txt`) | MIT |

### Naming & Casing Rules

- **Prose & UI titles:** Always `OwO` paired with its product noun (`OwO Control`, `OwO Mux`, `OwO Buddy`, `OwO Speak`, `OwO Terminal`, `OwO Pad`, `OwO Macros`, `OwO Maker`, `OwO Print`, `OwO Harness`, `OwO Monitor`, `OwO Spec`). Never ship bare `OwO` or bare `owo` as a standalone product name.
- **Slugs, CLIs, paths, bundle IDs:** Lowercase `owo` (`owo`, `owo-control`, `owo-mux`, `~/.config/owo/`, `dev.constdecimalserrno.owo-macros`).
- **MCP tool wire names:** Canonical `owo_<service>_<action>` (`owo_control_*`, `owo_config_*`, `owo_mux_*`, `owo_speak_*`, `owo_hardware_*`, `owo_macros_*`, `owo_maker_*`, `owo_print_*`, `owo_harness_*`).
- **Environment variables:** Uppercase `OWO_` (`OWO_HOME`, `OWO_PROJECTS_DIR`, `OWO_DING_SOUND`, `OWO_SERIAL_PORT`, `OWO_MUX_*`).
- **Collection name:** `The OwO Line` (or `the OwO Line` mid-sentence).
- **Non-affiliation:** Every repo's `TRADEMARK.md` must keep the explicit non-affiliation disclaimer distinguishing The OwO Line from OWO Haptics / Boreal Technology wearable vests.

---

## 3. Applying Design Tokens, Themes, UI Kit & Legal Templates

### Design Tokens, Shared Themes & Local UI Kit

Never hardcode ad-hoc hex or RGB values. Source every color, theme, and font from `.owo-spec/` (synced from `owo-spec`):

- **Shared Themes & WebView UI (`themes/themes.json`, `themes/themes.css`, `ui-kit/`):** Every `owo ui <surface>` panel consumes `.owo-spec/ui-kit/` and `.owo-spec/themes/` (9 shared presets, default `owo_brass`), with self-hosted subsetted OFL webfonts (`Space Grotesk 700` + `JetBrains Mono 400`, `< 30 kB` total, zero external URLs).
- **OwO Mux (Rust / GPUI):** Map `surfaces.*`, `ink.*`, `brand.brass` (`#C8A86B`), `brand.starlight` (`#8DB4FF`), and `states.*` directly from `.owo-spec/themes/themes.json` and `.owo-spec/tokens/tokens.json`.
- **OwO Hardware (Firmware / Protocol / Static Web Fallback `host/web/`):**
  - Import CSS custom properties from `.owo-spec/tokens/tokens.css` and `.owo-spec/themes/themes.css`.
  - Harmonize avatar state RGBs in `host/protocol/src/constants.ts` and firmware to match `tokens.json` (`idle #7C5CFF`, `thinking #39C5CF`, `working #E3B341`, `happy #56D364`, `alert #FF6A5C`, `sleeping #282A5C`).
- **OwO Harness / Monitor (Ratatui TUI & Python statusline):**
  - Use the `states.*.ansi` / `ansiCode` mappings from `tokens.json`: `cyan` (`36`) for headers/thinking, `magenta` (`35`) for active AI/idle highlights, `green` (`32`) for healthy/on pace, `yellow` (`33`) for warning/burning fast, `red` (`31`) for alert/over budget, `blue` (`34`) for secondary bars/sleep.
  - Always honor `NO_COLOR` in CLI and statusline output.

### Legal & Governance Templates (`templates/`)

Copy the exact template for your target repo - never paraphrase license text:

| File | `owo-harness` | `owo-control`, `owo-mux`, `owo-speak`, `owo-macros`, `owo-maker`, `owo-print`, `owo-spec` | `owo-hardware` |
|---|---|---|---|
| `LICENSE` | `templates/LICENSE-MIT` | `templates/LICENSE-APACHE-2.0` (`owo-config-core` & `crates/owo-ctl`: `MIT OR Apache-2.0`) | `templates/LICENSE-APACHE-2.0` (sw/fw) + `LICENSE-HARDWARE` (CERN-OHL-P-2.0) + GPLv2 QMK `.uf2` notice |
| `CONTRIBUTING.md` | `templates/CONTRIBUTING.md` | `templates/CONTRIBUTING.md` | `templates/CONTRIBUTING.md` |
| `SECURITY.md` | `templates/SECURITY.md` | `templates/SECURITY.md` | `templates/SECURITY.md` |
| `TRADEMARK.md` | `templates/TRADEMARK.md` | `templates/TRADEMARK.md` | `templates/TRADEMARK.md` |

All repos use **No CLA (Inbound = Outbound)** with optional DCO (`Signed-off-by`).

---

## 4. Zero Personal Leaks Gate (Mandatory)

Public repositories under `OwO-Workshop/*` (and `constdecimalserrno/*`) must never contain private machine details, personal/legal names, legacy account handles, employer/client project names, private hostnames, or credentials.

- **Public author handle:** Strictly `constdecimalserrno` (`@const_errno`, `https://constdecimalserrno.dev/`).
- **Never commit:**
  - Real/legal names or private email addresses (use GitHub noreply or `constdecimalserrno` public contact).
  - Legacy personal GitHub handles.
  - Private external volume or local user folder paths (e.g. `/Volumes/<drive>/...`, `/Users/<username>/...`, `/home/<username>/...`).
  - Private employer/client project names in comments, docs, or unit-test fixtures.
  - Private SSH aliases, Tailscale CGNAT IPs (`100.64.0.0/10`), internal hostnames, or secrets/tokens.
- **Where personal state lives:** Machine-specific rules, credentials indices, voice samples, and aliases live in `$OWO_HOME/extensions/` and `$OWO_HOME/credentials/` outside git.

### Pre-PR Privacy Gate Command

Run this scan against your branch before opening any PR (must return zero matches across the entire tracked repository):

```bash
git grep -n -I -E '/(Users|Volumes)/[a-zA-Z0-9._-]+/|(^|[^0-9])100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.[0-9]{1,3}\.[0-9]{1,3}([^0-9]|$)|-----BEGIN [A-Z ]*PRIVATE KEY-----|gh[po]_[A-Za-z0-9]{20,}|sk-(ant|proj)-[A-Za-z0-9_-]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}' | grep -vE '100\.64\.0\.0/10'
```

Also review `git diff` to confirm all example paths and test fixtures use generic placeholders (`example`, `alpha`, `beta`, `/path/to/repo`, `$HOME`).

---

## 5. Backwards-Compatibility & Standalone-First Fallbacks

1. **Pillar 1 Standalone-First (`owod` optional):**
   - `owo` CLI, `owo ui`, and `owo mcp` probe `~/Library/Application Support/owo/owod.sock` first (`250 ms` connect timeout).
   - On `ENOENT`, `ECONNREFUSED`, or `UNAVAILABLE` (hub draining), callers fall back cleanly to the service's direct `0600` `AF_UNIX` `~/Library/Application Support/owo/<service>/control.sock` (or `hardware/broker.sock`) and local `~/.config/owo/*.toml` via `kqueue` (never falling back on security denials).
2. **`owo-harness` (`$OWO_HOME`):**
   - Precedence: `$OWO_HOME` env var -> `~/.owo` (if directory exists) -> `~/context` (if directory exists, legacy fallback) -> `~/.owo` (new install default).
   - Never delete or overwrite `~/context/machine.env`, `~/context/credentials/`, or `~/context/extensions/`.
   - Keep `tools/aliases/aliases.zsh` as a thin wrapper sourcing `tools/aliases/aliases.sh` so existing `~/.zshrc` lines keep working.
3. **`owo-macros` (`OwO Macros`):**
   - Primary config `~/.config/owo/macros.toml`. If missing and legacy `~/.config/owo/hardware.toml` (`[macros]`), `~/.config/owo/actions.json`, or `~/.config/uwu/actions.json` exists, auto-migrate/copy on startup without deleting the legacy file until confirmed.
4. **`owo-mux`:**
   - Primary config `~/.config/owo/mux.toml`, canonical socket `~/Library/Application Support/owo/mux/control.sock`, and repo hook `.owo-mux/setup.sh`.

---

## 6. Agent-Agnostic Workflow & Harness Translation

All docs, rules, and skills in The OwO Line use **canonical bare skill names** per `agentskills.io` (e.g., `tdd`, `code-review`, `ponytail-review`, `ticket-runbook`, `cleanup-comments`) instead of harness-specific prefixes like `/mattpocock-skills:tdd`.

Translate canonical skill names and workspace conventions for the harness you are running in:

| Harness | Global Rules File | Repo Rules File | User Skills Folder | Canonical Skill Call (`tdd`) |
|---|---|---|---|---|
| **Claude Code** | `~/.claude/CLAUDE.md` | `CLAUDE.md` (or `AGENTS.md`) | `~/.claude/skills/` | `/tdd` or `/<pack>:tdd` |
| **Codex** | `~/.codex/AGENTS.md` | `AGENTS.md` | `~/.agents/skills/` | `$tdd` |
| **Antigravity (Gemini)** | `~/.gemini/AGENTS.md` | `AGENTS.md` | `~/.gemini/config/skills/` | `/tdd` |
| **OpenCode** | `~/.config/opencode/AGENTS.md` | `AGENTS.md` | `~/.config/opencode/skills/` | `/tdd` or skill tool |
| **Goose** | `~/.config/goose/.goosehints` | `.goosehints` / `AGENTS.md` | `~/.config/goose/skills/` | `tdd` skill |
| **Cursor** | `~/.cursor/rules/` | `.cursor/rules/` / `AGENTS.md` | `~/.cursor/skills/` | `@tdd` / rule include |
| **Aider** | `~/.aider.conf.yml` (`read:`) | `CONVENTIONS.md` / `AGENTS.md` | manual `--read` | `--read <skill>/SKILL.md` |

If your harness has no subagent tool, execute subagent review steps sequentially in isolated passes using the same checklists.

---

## 7. Engineering Standards, TDD & Verification

Every ticket follows the OwO Harness golden rules:

1. **Test first (TDD):** Write a failing test (red for the right reason) before implementing behavioral changes or bug fixes. Verify the test fails without the fix and passes with it.
2. **Handle every error:** No `.unwrap()`, `.expect()`, or bare `except:` in production or test code. Recover poisoned Rust `Mutex` locks via `PoisonError::into_inner`. Propagate errors with context and non-zero exit codes in shell scripts (`set -euo pipefail`).
3. **Shared logic, one function:** Never copy-paste path resolution (`$OWO_HOME`), `sed` portability shims, or config parsers across scripts. Put shared code in one module/helper and source or import it.
4. **Bash 3.2 compatibility (macOS):** Keep shipped bash scripts compatible with macOS `/bin/bash` 3.2 (e.g., use `${arr[@]+"${arr[@]}"}` under `set -u`, no `declare -A`, no `readarray`).
5. **One ticket, one fix:** Stay strictly inside the ticket's file targets and acceptance criteria. Log unrelated issues as findings instead of bundling drive-by refactors.
6. **Prove it with evidence:** Every completion report cites exact commands run and their passing output lines (or `file:line` references). Mark anything skipped as `unverified`.

### Standard Verification Commands by Repo

- **`owo-spec`:**
  - `/bin/bash -n scripts/sync-spec.sh scripts/test-sync-spec.sh`
  - `/bin/bash scripts/test-sync-spec.sh`
  - `python3 scripts/check-themes.py --check && python3 scripts/validate-owo-ctl.py && python3 scripts/check-product-icons.py`
  - `cargo test --manifest-path crates/owo-ctl/Cargo.toml --locked`
  - `cargo clippy --manifest-path crates/owo-ctl/Cargo.toml --all-targets --locked -- -D warnings`
- **`owo-harness`:**
  - `bash tools/lib/test-owo-home.sh`, `bash tools/artifact/test.sh`, `bash tools/ticket-close/test.sh`, `bash tools/macros/test.sh`, `bash tools/statusline/test.sh`
  - `cargo test --manifest-path tools/monitor/Cargo.toml --locked`
  - `cargo clippy --manifest-path tools/monitor/Cargo.toml --all-targets -- -D warnings`
  - `bash -n tools/*/*.sh`
- **`owo-control`, `owo-mux`, `owo-speak`, `owo-print`, `owo-maker`:**
  - `cargo test --locked`
  - `cargo clippy --all-targets -- -D warnings`
- **`owo-hardware`:**
  - Workspace build/tests per [`../products/owo-hardware.md`](../products/owo-hardware.md) (TypeScript protocol/web fallback + ESP32-S3 / RP2040 firmware checks).
- **`owo-macros`:**
  - Swift/macOS `OwO Macros` unit tests (`tests.swift`) and `arm64-apple-macos` build checks.

---

## 8. Ticket Execution Checklist

For every GitHub issue / ticket:

1. **Check dependencies:** Confirm all blocking issues are closed and merged on `main`.
2. **Isolate workspace:** Create a fresh git worktree and branch `<handle>/<issue>-<slug>` off `origin/main` (one agent per worktree; never edit `main` directly).
3. **Implement test-first:** Follow the ticket's exact file targets and acceptance criteria.
4. **Run verification + privacy gate:** Run the repo's CI checks plus Section 4's privacy grep gate.
5. **Review & cleanup:** Check diff size, remove stale comments/dead code, ensure no temp files remain in the repo.
6. **Open PR & merge per repo policy:** Open a PR referencing the issue (`Refs #<n>`), cite verification output, wait for CI checks, and merge according to the repo's merge level (`RULE-013`).
7. **Teardown:** After merge, remove the worktree, local branch, and scratch files.
