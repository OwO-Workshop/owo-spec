# Agent Onboarding Playbook - The OwO Line

Read this manual before editing any repository in **The OwO Line** (`OwO-Workshop/owo-mux`, `OwO-Workshop/owo-hardware`, `OwO-Workshop/owo-macros`, `OwO-Workshop/owo-harness`, `OwO-Workshop/owo-spec`). It applies to every coding agent: Claude Code, Codex, Antigravity (Gemini), OpenCode, Goose, Aider, or any CLI agent.

---

## 0. Non-Negotiable Core Pillars

Every design choice, line of code, dependency, default setting, and CI check across The OwO Line is governed by four locked pillars (enforced in [`../CHARTER.md`](../CHARTER.md)):

1. **Free & Open Source Forever:**
   - Zero telemetry, zero analytics, zero phone-home, zero account/SaaS gates, zero proprietary blobs/fonts/sprites/assets.
   - Clean-room OSI-approved / `CERN-OHL-P-2.0` licensing, No-CLA (Inbound = Outbound) governance, full third-party license notices (e.g. GPLv2 QMK), and zero vendor or agent lock-in.
   - Reproducible local builds; self-hosted assets only (no third-party CDN calls).
2. **Security-Focused to a Fault (Fail Closed Everywhere):**
   - **Least privilege & strict file/IPC permissions:** `0700` on config/state/socket directories, `0600` on sockets, caches, and state files; bind local services strictly to Unix domain sockets or `127.0.0.1` (never `0.0.0.0`); verify peer UID/owner where applicable.
   - **Zero injection & strict input validation:** validate and bound every untrusted input (IPC, CLI args, env vars, config files, serial/USB/HID packets, URLs, paths). Never pass untrusted strings to `eval` or `sh -c`, always quote shell variables, prevent path/symlink traversal, and use atomic `mktemp` writes inside owned directories (never predictable `/tmp` paths).
   - **Secrets hygiene:** never log, persist, forward, or expose API keys, tokens, or unrelated env vars across IPC, child processes, statuslines, or crash output. Prefer explicit allowlists over denylists.
   - **Memory & error safety:** fail closed on every validation/permission error; zero `.unwrap()` / `.expect()` on untrusted input (`RULE-025`).
   - **Supply-chain & web hardening:** minimal dependencies, lockfiles committed, CodeQL + dependency audits in CI, strict CSP and zero external runtime fetches on web surfaces (`OwO Studio`). See [`../policies/security.md`](../policies/security.md).
3. **Apple Silicon M-Series Macs Only (`aarch64-apple-darwin`) + Max Performance:**
   - Host software targets Apple Silicon M-series Macs (`M1`-`M4+`, `aarch64-apple-darwin`) exclusively - no Intel (`x86_64`), no universal binaries, and no Linux/Windows host shims.
   - Optimize directly for Metal/GPUI, Unified Memory zero-copy paths, CoreML/ANE local inference, and native IOKit/Mach/`IOReport`/AppleSMC telemetry.
   - Hand-written `aarch64` NEON, AMX/Accelerate, or `core::arch::asm!` is allowed only when backed by a committed microbenchmark proving a clear speedup plus a safe Rust reference implementation and equivalence tests. See [`../policies/apple-silicon-performance.md`](../policies/apple-silicon-performance.md).
   - *(Hardware boundary: desk companion MCUs remain `ESP32-S3` for OwO Terminal and `RP2040`/QMK for OwO Pad.)*
4. **Dogfooding via `OwO Harness` & Zero Personal Leaks (`ADR-0002`):**
   - Build every repo in The OwO Line using `OwO-Workshop/owo-harness` (Layer 0) and keep `.owo-spec/` synced with `OwO-Workshop/owo-spec` via `scripts/sync-spec.sh`.
   - Strictly `constdecimalserrno` / `OwO-Workshop` public identity - never commit real names, private emails, hostnames, Tailscale IPs, or local volume paths.

---

## 1. Required Reading Order

Before touching code or opening a branch, read these files in order:

1. [`../CHARTER.md`](../CHARTER.md) - enforceable master charter, target matrix, and propagation contract.
2. [`../policies/security.md`](../policies/security.md) - security-to-a-fault checklist and CI gate rules.
3. [`../policies/apple-silicon-performance.md`](../policies/apple-silicon-performance.md) - Apple Silicon M-series build flags, Metal/telemetry rules, and SIMD/asm gate.
4. [`../README.md`](../README.md) - master spec index and local sync/check commands.
5. [`../BRAND-KIT.md`](../BRAND-KIT.md) - product naming, visual language, icon/sprite rules, and trademark boundaries.
6. [`../tokens/tokens.json`](../tokens/tokens.json) (and [`../tokens/tokens.css`](../tokens/tokens.css) for web/UI work) - exact hex, RGB, ANSI, typography, and spacing values.
7. `../templates/` - legal and governance templates (`LICENSE-APACHE-2.0`, `LICENSE-MIT`, `CONTRIBUTING.md`, `SECURITY.md`, `TRADEMARK.md`).
8. Your target repo's migration guide (if migrating legacy code):
   - [`owo-mux.md`](owo-mux.md) for `OwO-Workshop/owo-mux`
   - [`owo-terminal.md`](owo-terminal.md) for `OwO-Workshop/owo-hardware`
   - [`owo-harness.md`](owo-harness.md) for `OwO-Workshop/owo-harness`
9. Your assigned ticket in `../tickets/` or the target repository's GitHub issue tracker.

---

## 2. Locked Technical Identity Contract

Every symbol, config path, bundle ID, socket, and environment variable across the three repositories must match this contract verbatim. Do not invent aliases or alternative spellings.

| Surface | OwO Mux | OwO Hardware (`Terminal` / `Pad` / `Studio`) | OwO Macros | OwO Harness / Monitor |
|---|---|---|---|---|
| **GitHub Repo** | `OwO-Workshop/owo-mux` | `OwO-Workshop/owo-hardware` | `OwO-Workshop/owo-macros` | `OwO-Workshop/owo-harness` |
| **Replaces / Absorbs** | `code-buddy` | `owo-terminal` | `3-key-claude` (formerly `host/macros-macos/`) | `const-decimals-harness` + `system-tui` (`tools/monitor/`) |
| **CLI / Binary** | `owo-mux` (`ctl`, `mcp`, `health`) | `owo-terminal-mcp` (`@owo-workshop/mcp`) / `owo-hw-broker` | `OwOMacros` (`brew install --cask owo-macros`) | `owo-monitor` (optional aliases `caffeine`, `monitor`) |
| **macOS App** | `OwO Mux.app` | `owo ui hardware` (zero `.app`) | `OwO Macros.app` | CLI / TUI only |
| **Bundle ID** | `dev.constdecimalserrno.owo-mux` | `dev.constdecimalserrno.owo-hw-broker` | `dev.constdecimalserrno.owo-macros` | - |
| **Config Path** | `~/.config/owo/mux.toml` | `~/.config/owo/hardware.toml` | `~/.config/owo/macros.toml` (migrates `actions.json`) | `$OWO_HOME` (default `~/.owo`, fallback `~/context`) |
| **Runtime / Cache** | `~/Library/Application Support/owo-mux/control.sock` | USB CDC / WebSerial / WebHID | `~/Library/Application Support/owo/macros/control.sock` | `$OWO_HOME/cache/usage.txt` |
| **Repo Hook** | `.owo-mux/setup.sh` | - | - | - |
| **Env Vars** | `OWO_MUX_*` | `OWO_SERIAL_PORT` | - | `OWO_HOME`, `OWO_PROJECTS_DIR`, `OWO_DING_SOUND` |
| **License** | Apache-2.0 | Apache-2.0 (sw/fw) + CERN-OHL-P-2.0 (hw) + GPLv2 QMK `.uf2` notice | Apache-2.0 | MIT |

### Naming & Casing Rules

- **Prose & UI titles:** Always `OwO` paired with its product noun (`OwO Mux`, `OwO Terminal`, `OwO Pad`, `OwO Studio`, `OwO Macros`, `OwO Harness`, `OwO Monitor`, `OwO Buddy`). Never ship bare `OwO` or bare `owo` as a standalone product name.
- **Slugs, CLIs, paths, npm scopes, bundle IDs:** Lowercase `owo` (`owo-mux`, `@owo-workshop/mcp`, `~/.config/owo/`, `dev.constdecimalserrno.owo-macros`).
- **Environment variables:** Uppercase `OWO_` (`OWO_HOME`, `OWO_MUX_SOCKET`, `OWO_PROJECTS_DIR`, `OWO_SERIAL_PORT`).
- **Collection name:** `The OwO Line` (or `the OwO Line` mid-sentence).
- **Non-affiliation:** Every repo's `TRADEMARK.md` must keep the explicit non-affiliation disclaimer distinguishing The OwO Line from OWO Haptics / Boreal Technology wearable vests.

---

## 3. Applying Design Tokens & Legal Templates

### Design Tokens (`tokens/tokens.json` & `tokens/tokens.css`)

Never hardcode ad-hoc hex or RGB values. Source every color and font from `tokens/tokens.json`:

- **OwO Mux (Rust / GPUI):** Map `surfaces.*`, `ink.*`, `brand.brass` (`#C8A86B`), `brand.starlight` (`#8DB4FF`), and `states.*` directly into the default theme palette (`theme.rs`).
- **OwO Hardware (Firmware / Protocol / Studio Web):**
  - Import CSS custom properties from `tokens/tokens.css` for OwO Studio and web docs.
  - Harmonize avatar state RGBs in `host/protocol/src/constants.ts` and firmware to match `tokens.json` (`idle #7C5CFF`, `thinking #39C5CF`, `working #E3B341`, `happy #56D364`, `alert #FF6A5C`, `sleeping #282A5C`).
  - Keep self-hosted subsetted webfonts (`Space Grotesk 700` + `JetBrains Mono 400`, OFL-1.1) under `30 kB` total and ship `OFL-SpaceGrotesk.txt` + `OFL-JetBrainsMono.txt` beside them.
- **OwO Harness / Monitor (Ratatui TUI & Python statusline):**
  - Use the `states.*.ansi` / `ansiCode` mappings from `tokens.json`: `cyan` (`36`) for headers/thinking, `magenta` (`35`) for active AI/idle highlights, `green` (`32`) for healthy/on pace, `yellow` (`33`) for warning/burning fast, `red` (`31`) for alert/over budget, `blue` (`34`) for secondary bars/sleep.
  - Always honor `NO_COLOR` in CLI and statusline output.

### Legal & Governance Templates (`templates/`)

Copy the exact template for your target repo - never paraphrase license text:

| File | `owo-mux` | `owo-terminal` | `owo-harness` |
|---|---|---|---|
| `LICENSE` | `templates/LICENSE-APACHE-2.0` | `templates/LICENSE-APACHE-2.0` (sw/fw) + `LICENSE-HARDWARE` (CERN-OHL-P-2.0) + GPLv2 QMK `.uf2` notice | `templates/LICENSE-MIT` |
| `CONTRIBUTING.md` | `templates/CONTRIBUTING.md` | `templates/CONTRIBUTING.md` | `templates/CONTRIBUTING.md` |
| `SECURITY.md` | `templates/SECURITY.md` | `templates/SECURITY.md` | `templates/SECURITY.md` |
| `TRADEMARK.md` | `templates/TRADEMARK.md` | `templates/TRADEMARK.md` | `templates/TRADEMARK.md` |

All three repos use **No CLA (Inbound = Outbound)** with optional DCO (`Signed-off-by`).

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

Run this scan against your branch before opening any PR (must return zero matches):

```bash
git grep -n -I -E '/Users/[a-zA-Z0-9._-]+/|/Volumes/[a-zA-Z0-9._-]+/|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.[0-9]+\.[0-9]+|BEGIN (RSA|OPENSSH|EC|DSA) PRIVATE KEY|gh[po]_[A-Za-z0-9_]+|sk-(ant|proj)-[A-Za-z0-9_-]+' -- ':!*.lock'
```

Also review `git diff` to confirm all example paths and test fixtures use generic placeholders (`example`, `alpha`, `beta`, `/path/to/repo`, `$HOME`).

---

## 5. Backwards-Compatibility & Zero-Downtime Shims

Live users already run `code-buddy`, `3-key-claude`, `owo-terminal` (`~/.config/uwu/`), `const-decimals-harness` (`~/context`), and `system-tui`. Migrations must never silently break existing machines.

1. **`owo-harness` (`$OWO_HOME`):**
   - Precedence: `$OWO_HOME` env var -> `~/.owo` (if directory exists) -> `~/context` (if directory exists, legacy fallback) -> `~/.owo` (new install default).
   - Never delete or overwrite `~/context/machine.env`, `~/context/credentials/`, or `~/context/extensions/`.
   - Remote `artifact pull <host>` tries `.owo/artifacts/latest.html` first and falls back to `context/artifacts/latest.html` so updated laptops still pull from un-migrated remote boxes.
   - Keep `tools/aliases/aliases.zsh` as a thin wrapper sourcing `tools/aliases/aliases.sh` so existing `~/.zshrc` lines keep working.
2. **`owo-macros` (`OwO Macros`):**
   - Primary config `~/.config/owo/macros.toml`. If missing and legacy `~/.config/owo/hardware.toml` (`[macros]`), `~/.config/owo/actions.json`, or `~/.config/uwu/actions.json` exists, auto-migrate/copy on startup without deleting the legacy file until confirmed.
3. **`owo-mux`:**
   - Primary config `~/.config/owo/mux.toml` and socket `~/Library/Application Support/owo-mux/control.sock`. Document clean migration from `code-buddy` config/hooks (`.owo-mux/setup.sh`).
4. **Archived legacy repos (`system-tui`, `3-key-claude`, `code-buddy`, `const-decimals-harness`):**
   - Never force-delete history. Land a redirect `README.md` pointing to the new canonical `OwO-Workshop/owo-*` location before archiving on GitHub.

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

Every migration ticket follows the OwO Harness golden rules:

1. **Test first (TDD):** Write a failing test (red for the right reason) before implementing behavioral changes or bug fixes. Verify the test fails without the fix and passes with it.
2. **Handle every error:** No `.unwrap()`, `.expect()`, or bare `except:` in production or test code. Recover poisoned Rust `Mutex` locks via `PoisonError::into_inner`. Propagate errors with context and non-zero exit codes in shell scripts (`set -euo pipefail`).
3. **Shared logic, one function:** Never copy-paste path resolution (`$OWO_HOME`), `sed` portability shims, or config parsers across scripts. Put shared code in one module/helper and source or import it.
4. **Bash 3.2 compatibility (macOS):** Keep shipped bash scripts compatible with macOS `/bin/bash` 3.2 (e.g., use `${arr[@]+"${arr[@]}"}` under `set -u`, no `declare -A`, no `readarray`).
5. **One ticket, one fix:** Stay strictly inside the ticket's file targets and acceptance criteria. Log unrelated issues as findings instead of bundling drive-by refactors.
6. **Prove it with evidence:** Every completion report cites exact commands run and their passing output lines (or `file:line` references). Mark anything skipped as `unverified`.

### Standard Verification Commands by Repo

- **`owo-harness`:**
  - `bash tools/lib/test-owo-home.sh`
  - `bash tools/artifact/test.sh`
  - `bash tools/ticket-close/test.sh`
  - `bash tools/macros/test.sh`
  - `bash tools/statusline/test.sh`
  - `cargo test --manifest-path tools/monitor/Cargo.toml --locked`
  - `cargo clippy --manifest-path tools/monitor/Cargo.toml --all-targets -- -D warnings`
  - `bash -n tools/*/*.sh`
- **`owo-mux`:**
  - `cargo test --locked`
  - `cargo clippy --all-targets -- -D warnings`
- **`owo-hardware`:**
  - Workspace build/tests per `migration-guides/owo-terminal.md` (TypeScript protocol/MCP/Studio + firmware checks).
- **`owo-macros`:**
  - Swift/macOS `OwO Macros` unit tests (`tests.swift`) and `arm64-apple-macos` build checks.

---

## 8. Ticket Execution Checklist

For every ticket (`BK-*`, `MUX-*`, `TERM-*`, `HARN-*`):

1. **Check dependencies:** Confirm all tickets in `Depends On` are merged on `main`.
2. **Isolate workspace:** Create a fresh git worktree and branch `<handle>/<ticket-id>-<slug>` off `origin/main` (one agent per worktree; never edit `main` directly).
3. **Implement test-first:** Follow the ticket's exact file targets and acceptance criteria.
4. **Run verification + privacy gate:** Run every command in the ticket's Verification section plus Section 4's privacy grep gate.
5. **Review & cleanup:** Check diff size, remove stale comments/dead code, ensure no temp files remain in the repo.
6. **Open PR & wait for human merge:** Open a PR referencing the ticket ID, citing verification output, and stop for human merge approval unless explicitly granted.
7. **Teardown:** After merge, remove the worktree, local branch, and scratch files.
