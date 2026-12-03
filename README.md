# The OwO Line - Brand Kit & Migration Staging

Staging folder for **The OwO Line** by [`constdecimalserrno`](https://constdecimalserrno.dev/) (`@const_errno`). Everything here is the single source of truth to review and approve before touching any repository.

Nothing in the live repos has been modified yet. Review the brand bible, design tokens, legal templates, migration guides, and tickets here first; once signed off, each ticket runs in its target repo.

## Locked Decisions

- **Brand:** **The OwO Line** - 100% open source forever, free, local-first, and agent-agnostic. Works with Claude Code, Codex, Antigravity, OpenCode, or any CLI coding agent.
- **Portfolio position:** One of three flagship product lines on [`constdecimalserrno.dev`](https://constdecimalserrno.dev/), sitting cleanly beside **Fitness Frenzy** and **Lego Legacy**. Replaces and unifies the older `/ai-toolkit/` and `/3kc/` one-pagers under `/owo/`.
- **Three repositories:**
  1. [`OwO-Workshop/owo-mux`](https://github.com/OwO-Workshop/owo-mux) (**OwO Mux**, replaces `code-buddy`) - native macOS Rust/GPUI cockpit for running parallel agents locally and over SSH.
     - CLI: `owo-mux` · App: `OwO Mux.app` · Bundle ID: `dev.constdecimalserrno.owo-mux`
     - Config: `~/.config/owo/mux.toml` · Socket: `~/Library/Application Support/owo-mux/control.sock` · Repo hook: `.owo-mux/setup.sh` · Env: `OWO_MUX_*`
     - License: **Apache-2.0**
  2. [`OwO-Workshop/owo-hardware`](https://github.com/OwO-Workshop/owo-hardware) (**OwO Terminal** S1-Audio + **OwO Pad** + **OwO Studio** + **OwO Helper**, absorbs `3-key-claude` into `host/helper-macos/`) - open-source CNC aluminum/brass desktop hardware companion, snap-on 3-key hot-swap pad, browser configurator, MCP server, and macOS menu-bar helper.
     - MCP: `@owo-workshop/mcp` (`owo-terminal-mcp`) · Helper: `OwO Helper.app` (`OwOHelper`, Bundle ID `dev.constdecimalserrno.owo-helper`)
     - Actions: `~/.config/owo/actions.json` (auto-migrates `~/.config/uwu/`) · Env: `OWO_SERIAL_PORT`
     - Licenses: **Apache-2.0** (software/firmware) + **CERN-OHL-P-2.0** (hardware) + GPLv2 QMK `.uf2` source notice
  3. [`OwO-Workshop/owo-harness`](https://github.com/OwO-Workshop/owo-harness) (**OwO Harness**, replaces `const-decimals-harness`, folds `system-tui` + `statusline.py` into `tools/monitor/` as **OwO Monitor**) - rules, skills, guides, and live telemetry/keep-awake dashboard for running parallel agent loops.
     - Root: `$OWO_HOME` (default `~/.owo`, smooth fallback from `~/context`) · Telemetry: `$OWO_HOME/cache/usage.txt`
     - License: **MIT**
- **Governance across all three repos:** No CLA (**Inbound = Outbound**), optional DCO (`Signed-off-by`), unified `CONTRIBUTING.md`, `SECURITY.md`, and `TRADEMARK.md` (Model Trademark Guidelines + explicit non-affiliation disclaimer for OWO Haptics / Boreal Technology wearable vests; always pair `OwO` with a product noun rather than bare `owo`).

## Staging Index

| Path | What it holds |
|------|---------------|
| [BRAND-KIT.md](BRAND-KIT.md) | Visual, verbal, naming, icon/AMOLED/Buddy, portfolio, and trademark brand bible |
| [tokens/tokens.json](tokens/tokens.json) | Machine-readable colors (hex + RGB + ANSI), 6 avatar states, typography, spacing, borders |
| [tokens/tokens.css](tokens/tokens.css) | Drop-in CSS custom properties matching `tokens.json` |
| [templates/LICENSE-APACHE-2.0](templates/LICENSE-APACHE-2.0) | Full Apache License 2.0 text with `constdecimalserrno` appendix notice |
| [templates/LICENSE-MIT](templates/LICENSE-MIT) | Standard MIT License text for `constdecimalserrno` |
| [templates/CONTRIBUTING.md](templates/CONTRIBUTING.md) | No-CLA (Inbound = Outbound), optional DCO, clean-slate & TDD contributor guide |
| [templates/TRADEMARK.md](templates/TRADEMARK.md) | Model Trademark Guidelines adapted for The OwO Line + non-affiliation disclaimers |
| [templates/SECURITY.md](templates/SECURITY.md) | GitHub Security Advisories policy and local-only/no-telemetry security scope |
| `migration-guides/AGENT-ONBOARDING.md` | Agent-agnostic onboarding guide across all three layers |
| `migration-guides/owo-mux.md` | Repo migration plan (`code-buddy` -> `owo-mux`) |
| `migration-guides/owo-terminal.md` | Repo migration plan (`owo-terminal` + `3-key-claude` -> `OwO Helper`) |
| `migration-guides/owo-harness.md` | Repo migration plan (`const-decimals-harness` + `system-tui` -> `owo-harness`) |
| `tickets/README.md` | Master ticket index and execution order across all scopes (`BK-*`, `MUX-*`, `TERM-*`, `HARN-*`) |

## Review & Approval Flow

1. Read [BRAND-KIT.md](BRAND-KIT.md) and confirm product names, colors, icon/sprite direction, and trademark rules.
2. Spot-check [tokens/tokens.json](tokens/tokens.json), [tokens/tokens.css](tokens/tokens.css), and `templates/*`.
3. Review the migration guides in `migration-guides/` and the ticket queue in `tickets/`.
4. Approve or edit anything here - once locked, file the tickets in their target repos and run them one by one.
