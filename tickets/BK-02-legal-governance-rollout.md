---
id: BK-02
title: Roll out LICENSE, CONTRIBUTING, TRADEMARK, SECURITY, and CERN-OHL-P-2.0 across all 3 repos
repo: owo-mux, owo-terminal, owo-harness
priority: P0
depends_on:
  - Brand Kit sign-off (templates/*)
---

# BK-02: Cross-Repo Legal & Governance Rollout

## Problem

The three OwO Line repositories currently have inconsistent or missing open-source governance files:

- `owo-mux` (currently `code-buddy`) has no root `LICENSE`, `CONTRIBUTING.md`, `TRADEMARK.md`, or `SECURITY.md`.
- `owo-terminal` currently licenses software under MIT (`LICENSE-SOFTWARE`) instead of the locked **Apache-2.0**, ships only a 22-line summary stub for `LICENSE-HARDWARE` instead of the full verbatim `CERN-OHL-P-2.0` text, lacks the GPLv2 QMK `.uf2` source notice, and has no `CONTRIBUTING.md`, `TRADEMARK.md`, or `SECURITY.md`.
- `owo-harness` (currently `const-decimals-harness`) has no root `LICENSE`, `CONTRIBUTING.md`, `TRADEMARK.md`, or `SECURITY.md`.

All three repos need identical No-CLA (Inbound = Outbound) governance, accurate SPDX-detectable license files, and explicit OWO Haptics non-affiliation wording before public release.

## Scope & Deliverables

### 1. `OwO-Workshop/owo-mux`
- Copy `templates/LICENSE-APACHE-2.0` -> `LICENSE`.
- Copy `templates/CONTRIBUTING.md` -> `CONTRIBUTING.md`.
- Copy `templates/TRADEMARK.md` -> `TRADEMARK.md`.
- Copy `templates/SECURITY.md` -> `SECURITY.md`.
- Verify `Cargo.toml` workspace metadata sets `license = "Apache-2.0"` and `repository = "https://github.com/OwO-Workshop/owo-mux"`.

### 2. `OwO-Workshop/owo-hardware`
- Replace `LICENSE-SOFTWARE` with the full text of `templates/LICENSE-APACHE-2.0` (and set root `LICENSE` to Apache-2.0 with `LICENSE-HARDWARE` as full CERN-OHL-P-2.0 so GitHub's license detector resolves cleanly while clearly scoping hardware files).
- Replace the `LICENSE-HARDWARE` stub with the **full verbatim `CERN-OHL-P-2.0` licence text** (sourced from `https://cern-ohl.web.cern.ch/` / SPDX `CERN-OHL-P-2.0`) plus the `Copyright (c) 2026 constdecimalserrno` header.
- Add `NOTICE` (or explicit section in `firmware/pad/` and release notes) documenting the **GPLv2** license and corresponding source offer for any prebuilt QMK / Vial `.uf2` firmware binaries distributed in releases.
- Copy `templates/CONTRIBUTING.md`, `templates/TRADEMARK.md`, and `templates/SECURITY.md` to repo root.
- Update `package.json` files (`host/protocol`, `host/mcp`, `host/web`) to `"license": "Apache-2.0"`.
- Update `README.md` License section from MIT to Apache-2.0 + CERN-OHL-P-2.0 + GPLv2 QMK `.uf2` notice.

### 3. `OwO-Workshop/owo-harness`
- Copy `templates/LICENSE-MIT` -> `LICENSE`.
- Copy `templates/CONTRIBUTING.md` -> `CONTRIBUTING.md`.
- Copy `templates/TRADEMARK.md` -> `TRADEMARK.md`.
- Copy `templates/SECURITY.md` -> `SECURITY.md`.
- Ensure `tools/monitor/Cargo.toml` sets `license = "MIT"` and `repository = "https://github.com/OwO-Workshop/owo-harness"`.

### 4. GitHub Repository Settings
- Enable **Private vulnerability reporting** (GitHub Security Advisories) on all three repos so the steps in `SECURITY.md` work out of the box.

## Acceptance Criteria

- [ ] All three repos contain `CONTRIBUTING.md`, `TRADEMARK.md`, and `SECURITY.md` with zero personal-name or private-path leakage.
- [ ] `owo-mux` root `LICENSE` is full verbatim `Apache-2.0` (`Copyright 2026 constdecimalserrno`) and `Cargo.toml` matches.
- [ ] `owo-terminal` has full verbatim `Apache-2.0` for software/firmware, full verbatim `CERN-OHL-P-2.0` in `LICENSE-HARDWARE`, explicit GPLv2 QMK `.uf2` source notice, and matching `package.json` licenses.
- [ ] `owo-harness` root `LICENSE` is `MIT` (`Copyright (c) 2026 constdecimalserrno`) and `tools/monitor/Cargo.toml` matches.
- [ ] Every `TRADEMARK.md` includes the OWO Haptics / Boreal Technology S.L. non-affiliation notice and nominative-use wording for third-party agents/hardware.
- [ ] GitHub Private Vulnerability Reporting is enabled on all three repos.

## Verification

```bash
# Verify required governance files exist in each repo
for repo in owo-mux owo-terminal owo-harness; do
  ls -la "$repo"/{CONTRIBUTING.md,TRADEMARK.md,SECURITY.md}
done

# Verify full CERN-OHL-P-2.0 text (not the 22-line stub)
wc -l owo-terminal/LICENSE-HARDWARE   # expect > 150 lines

# Verify SPDX license fields in manifests
grep -n 'license' owo-mux/Cargo.toml owo-terminal/host/*/package.json owo-harness/tools/monitor/Cargo.toml

# Verify GitHub private vulnerability reporting enabled
for repo in owo-mux owo-terminal owo-harness; do
  gh api "repos/constdecimalserrno/$repo/private-vulnerability-reporting"
done
```
