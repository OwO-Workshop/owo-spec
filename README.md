# OwO-Workshop / `owo-spec`

Canonical master specification, **Product Catalog & Design Documents hub**, engineering charter, policies, Brand Kit, design tokens, and governance templates for **The OwO Line** by [`constdecimalserrno`](https://constdecimalserrno.dev/) (`@const_errno`).

This repository is the live single source of truth that every engineer and coding agent relies back on across [`OwO-Workshop`](https://github.com/OwO-Workshop). We dogfood `OwO-Workshop/owo-harness` to build every product and keep `CHARTER.md`, `policies/`, `products/`, `tokens/`, and `templates/` mirrored into each repo's `.owo-spec/` via `scripts/sync-spec.sh` with automated zero-drift CI.

## The Four Locked Pillars

1. **Free & Open Source Forever:** Zero telemetry, zero analytics, zero phone-home, zero SaaS/account walls, zero proprietary blobs/fonts/sprites; clean-room OSI / `CERN-OHL-P-2.0` licenses; **No CLA (Inbound = Outbound)**; zero vendor or agent lock-in (works with Claude Code, Codex, Antigravity, OpenCode, Goose, Aider, or any CLI/MCP agent).
2. **Security-Focused to a Fault (Fail Closed):** **Zero-Network OwO Core** (no OwO binary, daemon, XPC service, web UI, or hardware firmware initiates or accepts network connections - sole exceptions: user-launched inner terminal agents/shells/SSH and isolated zero-TCC pinned-SHA-256 fetchers like `owo-fetch` with air-gap import); **Encrypt Sensitive Local Data at Rest** (`AES-256-GCM` / `ChaCha20-Poly1305` + Keychain/Secure Enclave `WhenUnlockedThisDeviceOnly`, RAM zeroization, cross-product access only via `getpeereid()` `0600` `control.sock`); `0700`/`0600` permissions; Unix domain sockets or `127.0.0.1` only; zero shell/`eval` injection; strict input/path/symlink validation; atomic `mktemp` writes; explicit secrets/env allowlists; zero `.unwrap()`/`.expect()` on untrusted input; CodeQL + dependency audits + strict web CSP; `ADR-0002` zero personal/machine leaks.
3. **Apple Silicon M-Series Macs Only (`aarch64-apple-darwin`) + Max Performance:** Native macOS Apple Silicon (`M1`-`M4+`) host tooling only (no Intel `x86_64`, no Linux/Windows host shims). Built directly on Metal/GPUI, Unified Memory, CoreML/ANE, IOKit/Mach/`IOReport`/AppleSMC, and benchmark-gated `aarch64` NEON/AMX/inline assembly. *(Onboard desk hardware MCUs remain `ESP32-S3` for OwO Terminal and `RP2040`/QMK for OwO Pad.)*
4. **Dogfooding via `OwO Harness`:** Every repository in The OwO Line is built using `OwO-Workshop/owo-harness` (Layer 0).

See [CHARTER.md](CHARTER.md) for the full enforceable contract.

## The OwO Line Repositories

1. [`OwO-Workshop/owo-harness`](https://github.com/OwO-Workshop/owo-harness) (**OwO Harness** + **OwO Monitor**) - Layer 0 pull-only rules, skills, guides, status line, and native Apple Silicon Rust TUI telemetry/keep-awake dashboard.
   - Root: `$OWO_HOME` (default `~/.owo`, fallback `~/context`) · Telemetry: `$OWO_HOME/cache/usage.txt` · License: **MIT**
2. [`OwO-Workshop/owo-mux`](https://github.com/OwO-Workshop/owo-mux) (**OwO Mux** + **OwO Buddy**) - Layer 1 native Apple Silicon macOS Rust/GPUI cockpit for running parallel agents locally and over SSH.
   - CLI: `owo-mux` · App: `OwO Mux.app` · Bundle ID: `dev.constdecimalserrno.owo-mux`
   - Config: `~/.config/owo/mux.toml` · Socket: `~/Library/Application Support/owo-mux/control.sock` · Repo hook: `.owo-mux/setup.sh` · Env: `OWO_MUX_*` · License: **Apache-2.0**
3. [`OwO-Workshop/owo-speak`](https://github.com/OwO-Workshop/owo-speak) (**OwO Speak**) - Layer 1 native Apple Silicon (macOS 15/26+) zero-network 3-fabric local dictation and encrypted raw meeting transcription app.
   - CLI: `owo-speak` · App: `OwO Speak.app` (`dev.constdecimalserrno.owo-speak`) · Sandboxed Core XPC: `owo-core.xpc` (`dev.constdecimalserrno.owo-speak.core`, zero network entitlements) · Ephemeral Fetcher: `owo-fetch` (zero TCC, pinned SHA-256, air-gap import)
   - Config: `~/.config/owo/speak.toml` (`speak/{dictionary,snippets}.toml`) · Encrypted Store: `~/Library/Application Support/owo-speak/transcripts/` · Optional Socket: `~/Library/Application Support/owo-speak/control.sock` (`0600`, `getpeereid()`) · Env: `OWO_SPEAK_*` · License: **Apache-2.0**
4. [`OwO-Workshop/owo-hardware`](https://github.com/OwO-Workshop/owo-hardware) (**OwO Terminal** S1-Audio + **OwO Pad** + **OwO Studio** + **OwO Helper**) - Layer 2 open-source CNC aluminum/brass desktop hardware companion (`ESP32-S3`), snap-on 3-key hot-swap pad (`RP2040`/QMK), static browser configurator, MCP server, and native Apple Silicon macOS menu-bar helper.
   - MCP: `@owo-workshop/mcp` (`owo-terminal-mcp`) · Helper: `OwO Helper.app` (`OwOHelper`, Bundle ID `dev.constdecimalserrno.owo-helper`)
   - Actions: `~/.config/owo/actions.json` (auto-migrates `~/.config/uwu/`) · Env: `OWO_SERIAL_PORT`
   - Licenses: **Apache-2.0** (software/firmware) + **CERN-OHL-P-2.0** (hardware) + GPLv2 QMK `.uf2` source notice
5. [`OwO-Workshop/homebrew-tap`](https://github.com/OwO-Workshop/homebrew-tap) - Homebrew tap (`brew tap OwO-Workshop/tap`) distributing Apple Silicon (`aarch64-apple-darwin`) bottles and casks.

## Master Spec & Product Design Index

| Path | What it holds | Synced to `.owo-spec/`? |
|------|---------------|-------------------------|
| [CHARTER.md](CHARTER.md) | Enforceable master charter (4 pillars, target matrix, propagation contract) | Yes |
| [products/README.md](products/README.md) | **Master Product Catalog & System Architecture** (all 10 products, trust boundaries, ownership) | Yes |
| [products/owo-harness.md](products/owo-harness.md) | Product design doc: **OwO Harness** + **OwO Monitor** (Layer 0) | Yes |
| [products/owo-mux.md](products/owo-mux.md) | Product design doc: **OwO Mux** + **OwO Buddy** (Layer 1) | Yes |
| [products/owo-speak.md](products/owo-speak.md) | Product design doc: **OwO Speak** (Layer 1 zero-network dictation & encrypted meeting transcription) | Yes |
| [products/owo-hardware.md](products/owo-hardware.md) | Product design doc: **OwO Terminal**, **OwO Pad**, **OwO Studio**, **OwO Helper** (Layer 2) | Yes |
| [policies/security.md](policies/security.md) | Security-to-a-fault checklist, language safety rules, and CI gates | Yes |
| [policies/apple-silicon-performance.md](policies/apple-silicon-performance.md) | Apple Silicon M-series build flags, Metal/Unified Memory, telemetry, and SIMD/asm gate | Yes |
| [tokens/tokens.json](tokens/tokens.json) | Machine-readable colors (hex + RGB + ANSI), 6 avatar states, typography, spacing, borders | Yes |
| [tokens/tokens.css](tokens/tokens.css) | Drop-in CSS custom properties matching `tokens.json` | Yes |
| [templates/](templates/) | Canonical `LICENSE-APACHE-2.0`, `LICENSE-MIT`, `CONTRIBUTING.md`, `SECURITY.md`, `TRADEMARK.md` | Yes |
| [BRAND-KIT.md](BRAND-KIT.md) | Visual, verbal, naming, icon/AMOLED/Buddy, portfolio, and trademark brand bible | Hub only |
| [assets/owo-buddies/](assets/owo-buddies/) | Clean-room 2-color Pincer-family sprite atlas, SVGs, strips, and generator | Hub only |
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

# Sync canonical charter, policies, product docs, tokens, templates, and SPEC_VERSION into <repo>/.owo-spec/
bash scripts/sync-spec.sh --target /path/to/repo

# Run the sync script unit test suite
bash scripts/test-sync-spec.sh
```

Changes merged to `CHARTER.md`, `policies/`, `products/`, `tokens/`, `templates/`, or `scripts/sync-spec.sh` on `main` trigger `.github/workflows/propagate-spec.yml` to open sync PRs across downstream `OwO-Workshop/*` repositories (when `OWO_SPEC_SYNC_TOKEN` is configured; degrades cleanly with a summary notice when unset).
