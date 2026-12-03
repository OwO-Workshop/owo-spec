---
id: BK-04
title: Update constdecimalserrno.dev with 3 flagship product lines and unified /owo/ pillar
repo: blog (constdecimalserrno.dev)
priority: P2
depends_on:
  - BK-01
  - BK-02
  - BK-03
---

# BK-04: `constdecimalserrno.dev` Three-Product-Line Portfolio & `/owo/` Pillar

## Problem

`constdecimalserrno.dev` currently splits developer tooling across two older, Claude-framed standalone pages (`/3kc/` for `3-key Claude` and `/ai-toolkit/` for `ai-toolkit`) alongside `Fitness Frenzy` and `Lego Legacy` in a flat `/portfolio/` list. With **The OwO Line** unifying `OwO Mux`, `OwO Terminal` (`OwO Pad`, `OwO Studio`, `OwO Helper`), and `OwO Harness` (`OwO Monitor`), the site needs one clean flagship pillar at `/owo/` and a clear 3-product-line structure on `/portfolio/`.

## Scope & Deliverables

### 1. New `/owo/` Landing Page (`src/pages/owo.astro`)
Build a zero-JavaScript Astro one-pager matching the site's existing architecture (Galaxy + Scrim + `< 30 kB` subsetted `Space Grotesk 700` & `JetBrains Mono 400` + canonical/OG/sitemap + 1200x630 `/owo/card.png`):
- **Hero:** Glowing `O w O` mark on Anodized Black + Satin Brass hairline accent, plain-English headline ("Open-source desk hardware, native cockpit, and harness for parallel coding agents"), and direct GitHub links to all three repos.
- **3-Layer Showcase (separated by the 3-dot terminal divider):**
  1. **OwO Mux** (`owo-mux`) - native macOS Rust/GPUI cockpit for running 4-8+ local and SSH agent sessions with zero prompt injection.
  2. **OwO Terminal** (`owo-terminal`) - `S1-Audio` CNC aluminum/brass AMOLED + speaker companion, snap-on 3-key **OwO Pad**, browser **OwO Studio**, and **OwO Helper** (works with OwO Pad or Wooting UwU).
  3. **OwO Harness** (`owo-harness`) - agent-agnostic rules, skills, status line, and **OwO Monitor** keep-awake TUI.
- **"Works with Any Agent" section:** Clear agent-agnostic stance (`Claude Code`, `Codex`, `Antigravity`, `OpenCode`, any CLI/MCP tool).
- **Footer:** Licenses (`Apache-2.0`, `CERN-OHL-P-2.0`, `MIT`), link to `TRADEMARK.md`, and the short OWO Haptics + third-party non-affiliation disclaimer.
- **Visual tokens:** Import unified colors from `tokens/tokens.css` (Void `#04050A`, Anodized `#101113`, Satin Brass `#C8A86B`, Starlight `#8DB4FF`, and the 6 state colors).

### 2. Three-Product-Line Portfolio Structure (`src/pages/portfolio.astro`)
Reorganize `/portfolio/` so the **three flagship product lines** lead clearly at the top:
1. **Fitness Frenzy** (`/fitness-frenzy/`)
2. **Lego Legacy** (`/lego-legacy/`)
3. **The OwO Line** (`/owo/`)

Keep smaller standalone projects (`consts-osrs`, `User Picks`, `const's quizzes`, and the blog itself) cleanly listed below under a secondary heading (e.g., "Other projects") so nothing public disappears.

### 3. Clean Redirects from `/ai-toolkit/` and `/3kc/`
- Permanently redirect (`301` or static meta-refresh + canonical redirect matching the site's hosting setup, e.g. the same pattern used for `/consts-afk/` -> `/consts-osrs/`):
  - `/ai-toolkit/` -> `/owo/#harness`
  - `/3kc/` -> `/owo/#helper`
- Remove `/ai-toolkit/` and `/3kc/` from the sitemap once redirected so search engines index `/owo/` cleanly without duplicate-content splits.
- Update `llms.txt` / `llms-full.txt` and `scripts/shoot-card.mjs` to cover `/owo/` and generate `/owo/card.png`.

### 4. ADR Compliance Check
- Check `blog`'s existing ADRs (especially `ADR-0005` 0 B JS, `ADR-0010` canonical images, `ADR-0012` SEO/OG/sitemap, `ADR-0013` public-first pseudonym attribution, `ADR-0015` 30 kB webfont budget) before merging. Do **not** publish `/owo/` until the three OwO Line repos are public under `constdecimalserrno` with clean histories.

## Acceptance Criteria

- [ ] `/owo/` builds with **0 B client JavaScript**, stays under the `30 kB` webfont ceiling, and includes valid canonical, OG tags, and `1200x630` `/owo/card.png`.
- [ ] `/portfolio/` prominently presents the three flagship product lines: **Fitness Frenzy**, **Lego Legacy**, and **The OwO Line**.
- [ ] `/ai-toolkit/` and `/3kc/` redirect cleanly to `/owo/` with zero broken internal links across the site (including existing blog posts that linked to `/ai-toolkit/` or `/3kc/`).
- [ ] `sitemap.xml`, `llms.txt`, and `llms-full.txt` reflect `/owo/` accurately.
- [ ] Footer carries the OWO Haptics and third-party trademark non-affiliation notice, and zero private paths or real names appear in rendered HTML.

## Verification

```bash
# Inside blog repo
npm run build
# Confirm 0 B JS on /owo/ and check built output
! grep -i "<script" dist/owo/index.html
grep -i "constdecimalserrno" dist/owo/index.html
grep "/owo/" dist/sitemap.xml
```
