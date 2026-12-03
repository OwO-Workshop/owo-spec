---
id: BK-03
title: Standardize README heroes, 3-layer OwO Line nav, agent matrix, and self-hosted font bundle
repo: owo-mux, owo-terminal, owo-harness
priority: P2
depends_on:
  - BK-01
  - BK-02
---

# BK-03: Cross-Repo README Kit & Self-Hosted Font Bundle

## Problem

Each repo currently reads like a standalone one-off project with its own visual tokens, its own agent framing (often Claude-only), and no clear map showing how the three layers of **The OwO Line** fit together. Meanwhile, `owo-terminal/host/web` references `Space Grotesk` and `JetBrains Mono` in CSS without bundling the self-hosted `.woff2` files locally.

## Scope & Deliverables

### 1. Standardized README Header & Navigation Block (All 3 Repos)
Add a tight, consistent top-of-README structure across `owo-mux`, `owo-terminal`, and `owo-harness`:
- **Hero block:** Product icon/mark (from `BK-01`), canonical product name (`OwO Mux`, `OwO Terminal`, `OwO Harness`), one-line plain-English pitch, and clean license / open-source badges.
- **3-Layer OwO Line navigation table** (highlighting the current repo in bold):

| Layer | Repo | What it does |
|---|---|---|
| **1. Cockpit** | `OwO-Workshop/owo-mux` | Native macOS Rust/GPUI multiplexer for parallel local & remote agents |
| **2. Desk Hardware & Input** | `OwO-Workshop/owo-hardware` | CNC aluminum + brass AMOLED/audio companion, snap-on OwO Pad, OwO Studio, OwO Helper |
| **3. Workflow & Telemetry** | `OwO-Workshop/owo-harness` | Agent-agnostic rules, skills, guides, status line, and OwO Monitor keep-awake TUI |

- **"Works with Any Agent" matrix** showing verified integration paths across `Claude Code`, `Codex`, `Antigravity`, `OpenCode`, and `Any CLI / MCP / Shell` (labeling agent-specific hooks as adapters/examples, never hard lock-in).
- **Footer disclaimer:** Short license link, `TRADEMARK.md` link, and the OWO Haptics + third-party non-affiliation line.

### 2. Unified Design Token Adoption
- Vendor `tokens/tokens.json` and `tokens/tokens.css` into `owo-terminal/host/web/` and replace duplicated palette hexes in `host/web/src/styles.css`.
- Harmonize `OWO_AVATAR_ACCENT_HEX` in `owo-terminal/host/protocol/src/constants.ts` (and matching firmware defaults) to the unified 6-state hexes in `tokens/tokens.json` (`#7C5CFF`, `#39C5CF`, `#E3B341`, `#56D364`, `#FF6A5C`, `#282A5C`), or document any calibrated hardware-LED offset explicitly in one constant table.
- Add the unified default `OwO` anodized theme preset in `owo-mux/crates/owo-mux-core/src/theme.rs` matching `tokens/tokens.json`.
- Align `owo-harness/tools/monitor/` ANSI state colors to `tokens/tokens.json` (`states.*.ansi`).

### 3. Self-Hosted Webfont Bundle (`owo-terminal/host/web/`)
- Bundle the subsetted OFL-1.1 webfonts (`sub-SpaceGrotesk-700.woff2` ~9.6 kB + `sub-JetBrainsMono-400.woff2` ~18.4 kB, total `< 30 kB`) plus `OFL-SpaceGrotesk.txt` and `OFL-JetBrainsMono.txt` under `owo-terminal/host/web/public/fonts/`.
- Add `@font-face` declarations with `font-display: swap` to `host/web/src/styles.css` so OwO Studio renders identically offline with zero external CDN requests (no Google Fonts phone-home).

## Acceptance Criteria

- [ ] All three repos open with the unified hero, 3-layer OwO Line navigation table, "Works with Any Agent" matrix, and non-affiliation footer.
- [ ] Zero references to retired product names (`code-buddy`, `3-key Claude`, `const-decimals-harness`, `ai-toolkit`) appear as active branding in any README (migration callouts allowed only in dedicated "Migrating from..." notes).
- [ ] `owo-terminal/host/web/` bundles both `.woff2` fonts + both OFL license files, stays under `30 kB` total font weight, and makes zero external font CDN requests.
- [ ] `owo-terminal/host/web/src/styles.css`, `owo-mux` default theme, and `owo-harness` monitor colors all align with `tokens/tokens.json`.

## Verification

```bash
# Verify font bundle size ceiling (< 30 kB combined) and zero external font URLs
stat -f "%z %N" owo-terminal/host/web/public/fonts/*.woff2
! grep -rn "fonts.googleapis.com\|fonts.gstatic.com" owo-terminal/host/web/

# Verify OwO Studio and OwO Mux builds/tests still pass after token updates
npm --prefix owo-terminal/host/web run build
cargo test --manifest-path owo-mux/Cargo.toml
```
