# The OwO Line - Master Ticket Queue

20 staged tickets across the brand kit, the three target repositories (`owo-mux`, `owo-terminal`, `owo-harness`), and the `constdecimalserrno.dev` blog pillar. Nothing in any live repository has been modified yet - review and adjust tickets here before filing them into their target repos.

Read [../BRAND-KIT.md](../BRAND-KIT.md) and [../migration-guides/AGENT-ONBOARDING.md](../migration-guides/AGENT-ONBOARDING.md) before picking up any ticket.

## Execution Order & Dependency Map

```mermaid
flowchart LR
    subgraph Shared["Phase 0 · Brand Kit & Governance"]
        BK01["BK-01: Icons & OwO Sprites"]
        BK02["BK-02: Legal & Governance Rollout"]
        BK03["BK-03: README & Self-Hosted Fonts"]
        BK04["BK-04: Blog /owo/ Pillar"]
    end

    subgraph Mux["Repo 1 · OwO-Workshop/owo-mux"]
        M1["MUX-01: Legal"]
        M2["MUX-02: Personal Scrub"]
        M3["MUX-03: Rebrand owo-mux"]
        M4["MUX-04: OwO Sprites"]
        M5["MUX-05: Agent Profiles"]
        M6["MUX-06: Terminal Bridge"]
    end

    subgraph Term["Repo 2 · OwO-Workshop/owo-hardware"]
        T1["TERM-01: Legal"]
        T2["TERM-02: Path Scrub & Audit"]
        T3["TERM-03: Absorb 3KC -> OwO Helper"]
        T4["TERM-04: Fix F13/LT + Profiles"]
        T5["TERM-05: Agnostic MCP, Fonts, PID"]
    end

    subgraph Harn["Repo 3 · OwO-Workshop/owo-harness"]
        H1["HARN-01: Legal & Rebrand"]
        H2["HARN-02: $OWO_HOME Migration"]
        H3["HARN-03: Agnostic Skills & Install"]
        H4["HARN-04: Absorb system-tui"]
        H5["HARN-05: OwO Mux Hooks"]
    end

    BK02 --> M1
    BK02 --> T1
    BK02 --> H1

    M1 --> M2 --> M3 --> M5 --> M6
    BK01 --> M4
    M3 --> M4

    T1 --> T2 --> T3 --> T4 --> T5
    BK01 --> T3
    BK03 --> T5
    M3 --> T3

    H1 --> H2 --> H3 --> H4 --> H5
    M3 --> H5

    M5 --> BK03
    T5 --> BK03
    H5 --> BK03
    BK03 --> BK04
```

## Ticket Index (20 Tickets)

### Brand Kit & Cross-Repo Assets (`BK-*`)

| ID | Target | Summary | Depends On |
|---|---|---|---|
| [BK-01](BK-01-brand-assets-icons-sprites.md) | Shared Assets | Unified `.icns` app icons (`OwO Mux`, `OwO Helper`), `18x18` menu-bar face, Studio favicon, and clean-room Apache-2.0 OwO Buddy sprites | - |
| [BK-02](BK-02-legal-governance-rollout.md) | All 3 Repos | Roll out `LICENSE`, full `CERN-OHL-P-2.0`, No-CLA `CONTRIBUTING.md`, `TRADEMARK.md`, `SECURITY.md`, QMK GPLv2 release notice | - |
| [BK-03](BK-03-cross-repo-readme-landing-kit.md) | All 3 Repos | Standardized README hero, 3-layer OwO Line table, "Works with Any Agent" matrix, `<30 kB` self-hosted `.woff2` font kit | `BK-01`, `M3`, `T4`, `H3` |
| [BK-04](BK-04-blog-owo-line-pillar.md) | `blog` | Add 3-product-line portfolio (`Fitness Frenzy`, `Lego Legacy`, `The OwO Line`), zero-JS `/owo/` page, and `/ai-toolkit/` + `/3kc/` redirects | `BK-03` |

### Repo 1: `OwO-Workshop/owo-mux` (`MUX-*`, was `code-buddy`)

Migration guide: [../migration-guides/owo-mux.md](../migration-guides/owo-mux.md)

| ID | Summary | Depends On |
|---|---|---|
| [MUX-01](MUX-01-legal-governance.md) | Add Apache-2.0 `LICENSE`, update `Cargo.toml`, drop in `CONTRIBUTING.md`, `TRADEMARK.md`, `SECURITY.md` | `BK-02` |
| [MUX-02](MUX-02-oss-personal-scrub.md) | Scrub `/Volumes/Tabletop/.tmp`, `mbp`, `mini`, `Countertop` defaults from Rust core/app and operational scripts | `MUX-01` |
| [MUX-03](MUX-03-rebrand-owo-mux.md) | Rename crates, binary, bundle ID, socket, `scripts/comment-ceiling.json` (80 paths), env vars, legacy shims + `OwO Brass` default theme | `MUX-02` |
| [MUX-04](MUX-04-original-owo-sprites.md) | Replace `assets/fitness-frenzy/*.png` with clean-room OwO Buddy pixel sprites | `BK-01`, `MUX-03` |
| [MUX-05](MUX-05-agent-agnostic-profiles.md) | Move dispatch presets, prompt flags, and env scrubs into `[agents.*]` in `~/.config/owo/mux.toml` | `MUX-03` |
| [MUX-06](MUX-06-terminal-state-bridge.md) | Optional state bridge pushing Mux session states (`idle`/`working`/`alert`/`happy`) to OwO Terminal AMOLED/Foley/RGB | `MUX-05` |

### Repo 2: `OwO-Workshop/owo-hardware` (`TERM-*`, absorbs `3-key-claude`)

Migration guide: [../migration-guides/owo-terminal.md](../migration-guides/owo-terminal.md)

| ID | Summary | Depends On |
|---|---|---|
| [TERM-01](TERM-01-legal-governance.md) | Switch software license to Apache-2.0, replace 22-line hardware stub with full `CERN-OHL-P-2.0`, add QMK GPLv2 notice + governance docs | `BK-02` |
| [TERM-02](TERM-02-oss-path-scrub-fw-drift.md) | Scrub 34 personal path files + 193 `uwu-terminal` refs, add root `.gitignore`, audit stale Hall-sensor docs (preserve `66369ba` ADC fix) | `TERM-01` |
| [TERM-03](TERM-03-absorb-3kc-owo-helper.md) | Absorb `3-key-claude` into `host/helper-macos/` as **OwO Helper**, retire `dev.constdecimalserrno.uwu`, route `Hop` to `owo-mux ctl` first, archive `3-key-claude` | `TERM-02`, `BK-01`, `MUX-03` |
| [TERM-04](TERM-04-fix-f13-keymap-profiles.md) | **BLOCKING fix:** resolve `F13`/`LT()` collision on OwO Pad, add `KC_RCTL`/`KC_F16..18` to Studio & QMK stubs, ship 1-click Vial preset + 3-key/6-key Setup profiles | `TERM-03` |
| [TERM-05](TERM-05-agnostic-mcp-fonts-pid.md) | Universal MCP docs for 6+ agents, self-host Studio fonts, register official `pid.codes` USB PID for OwO Pad | `TERM-04`, `BK-03` |

### Repo 3: `OwO-Workshop/owo-harness` (`HARN-*`, absorbs `system-tui`)

Migration guide: [../migration-guides/owo-harness.md](../migration-guides/owo-harness.md)

| ID | Summary | Depends On |
|---|---|---|
| [HARN-01](HARN-01-legal-rebrand-scrub.md) | Add MIT `LICENSE` + governance docs, unify `constdecimals9` -> `OwO-Workshop/owo-harness`, scrub personal blog/CAD refs | `BK-02` |
| [HARN-02](HARN-02-owo-home-path-migration.md) | Add shared `tools/lib/owo-home.sh` (`$OWO_HOME` -> `~/.owo` -> `~/context` fallback), migrate all 277 refs + 3 sneaky path variants | `HARN-01` |
| [HARN-03](HARN-03-agent-agnostic-skills-install.md) | Pure `agentskills.io` skill names, 7-agent `INSTALL.md` table, portable `new-ticket.sh` (drop BSD `sed -i ''`), bash+zsh aliases | `HARN-02` |
| [HARN-04](HARN-04-absorb-system-tui-owo-monitor.md) | Fold `system-tui` -> `tools/monitor/` (`owo-monitor`) + `statusline.py`, scrub `Lhava`/`clockwork`/`Babylon`/`CLAUDE.md`, fix 7 `.unwrap()` calls & `os.makedirs`, archive `system-tui` | `HARN-03` |
| [HARN-05](HARN-05-owo-mux-macros-artifact-hook.md) | Wire `tools/macros/` and `tools/artifact/artifact.sh` to target `owo-mux` first (with SSH/stale-socket guards & fallback) | `HARN-04`, `MUX-03` |

## Open Items to Sign Off Before Filing

1. **Hardware LED saturation vs unified hexes:** `owo-terminal/host/protocol/src/constants.ts` currently uses slightly more saturated LED hexes (`#00C8FF`, `#FFA826`, `#22C55E`, `#FF3B30`). `BRAND-KIT.md` harmonizes all 6 states to the unified tokens (`#39C5CF`, `#E3B341`, `#56D364`, `#FF6A5C`, `#7C5CFF`, `#282A5C`) - keep unified or split a hardware LED override table?
2. **`owo-terminal` root license file name:** Putting Apache-2.0 at root `LICENSE` (with `LICENSE-HARDWARE` holding full `CERN-OHL-P-2.0`) lets GitHub auto-detect the software license badge cleanly while keeping hardware terms explicit - confirm if `LICENSE-SOFTWARE` should be replaced by root `LICENSE`.

## How to Onboard Agents Once Approved

1. File each group (`MUX-*`, `TERM-*`, `HARN-*`, `BK-04`) as GitHub issues in its target repo (or work them directly from these local ticket files with `/ticket-runbook`).
2. Point every executing agent at [../migration-guides/AGENT-ONBOARDING.md](../migration-guides/AGENT-ONBOARDING.md) plus its repo's migration guide before cutting a branch.
3. Once all 3 repos are live and verified, archive this staging folder or fold `BRAND-KIT.md` + `tokens/` into `owo-harness/brand/`.
