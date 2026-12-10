# Agent Guide — `OwO-Workshop/owo-spec`

This repository is the single enforceable specification hub for **The OwO Line**. Before making any change:

1. Read [`CHARTER.md`](CHARTER.md) (Six Non-Negotiable Pillars & propagation contract).
2. Read [`policies/ui-design-governance.md`](policies/ui-design-governance.md) and [`design/ui-grid-and-chrome.md`](design/ui-grid-and-chrome.md) before touching any UI token, theme, UI-Kit, or product UI spec (Figma-First rule).
3. Read [`migration-guides/AGENT-ONBOARDING.md`](migration-guides/AGENT-ONBOARDING.md) for the full reading order, locked technical identity contract, and sync rules.
4. Keep `themes/` and `ui-kit/` free of external URLs, keep all tracked files free of personal/machine paths (`ADR-0002`), and run all CI validators (`scripts/test-sync-spec.sh`, `scripts/check-themes.py --check`, `scripts/validate-owo-ctl.py`, `scripts/check-product-icons.py`, `node scripts/test-ui-kit.mjs`, `cargo test --locked` in `crates/owo-ctl`) before opening a PR.

## Ticket runbook

- **Deploy method:** no deploy (spec repository; downstream sync runs via `.github/workflows/propagate-spec.yml` on `main` push)
- **Merge-deploys:** no
- **Autonomous deploy:** no
- **Deploy window/freeze:** none
- **Shared/critical-path code:** `CHARTER.md`, `schemas/v1/*.schema.json`, `themes/themes.json`, `ui-kit/`, `protocols/owo-ctl/v1/`, `crates/owo-ctl/`, `scripts/sync-spec.sh`
- **Merge level:** Free rein (`RULE-013`)
- **Confirmed expected outages:** none
- **Step 13 review override:** none
