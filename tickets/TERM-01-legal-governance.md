# TERM-01 — Legal, Apache-2.0 Software, Full CERN-OHL-P-2.0 Hardware, GPLv2 QMK Notice & No-CLA Governance

- **ID:** `TERM-01`
- **Repo:** `OwO-Workshop/owo-hardware`
- **Tier:** `S`
- **Depends On:** None (uses `owo-brand-kit/templates/*`)

## Goal

Bring **OwO Terminal** (`OwO Terminal` + `OwO Pad` + `OwO Studio` + `@owo-terminal/{protocol,mcp,web}` + future `OwO Helper`) into full legal alignment with **The OwO Line**: relicense software/firmware from `MIT` to **Apache-2.0**, replace the 22-line `LICENSE-HARDWARE` stub with the full official **CERN-OHL-P-2.0** license text, add an explicit **GPLv2 QMK/Vial binary source-offer notice** for distributed OwO Pad `.uf2` firmware, and add unified No-CLA governance files (`CONTRIBUTING.md`, `SECURITY.md`, `TRADEMARK.md`).

## Exact File Targets

- `LICENSE-SOFTWARE` — replace current 21-line MIT text with the full Apache License 2.0 text from `owo-brand-kit/templates/LICENSE-APACHE-2.0` (`Copyright 2026 constdecimalserrno`).
- `LICENSE-HARDWARE` — replace the current 22-line summary stub with the **complete official text** of the CERN Open Hardware Licence Version 2 - Permissive (`CERN-OHL-P-2.0`), preserving `SPDX-License-Identifier: CERN-OHL-P-2.0` and the dual-licensing scope note pointing to `LICENSE-SOFTWARE` (Apache-2.0).
- `firmware/owo-pad/NOTICE-GPLv2.md` *(create)* — clear GPLv2 / GPL-2.0-or-later compliance notice stating that `firmware/owo-pad/core/*` is Apache-2.0, while compiled QMK/Vial `.uf2` binaries link against GPLv2 QMK/Vial firmware and are distributed under GPLv2 with exact corresponding source commit/build instructions.
- `host/package.json:5`, `host/protocol/package.json:5`, `host/mcp/package.json:5`, `host/web/package.json:5` — change `"license": "MIT"` to `"license": "Apache-2.0"`.
- `host/mcp/README.md:3`, `README.md`, `docs/adr/0005-fusion360-pcbway-and-open-licensing.md` — update MIT references to Apache-2.0 + full CERN-OHL-P-2.0 + GPLv2 QMK notice (preserving `OwO Terminal`, `OwO Pad`, `OwO Studio`, `@owo-terminal/{protocol,mcp,web}`, `owo-terminal-mcp`).
- `CONTRIBUTING.md` *(create)* — copy from `owo-brand-kit/templates/CONTRIBUTING.md` (No-CLA Inbound = Outbound, optional DCO `Signed-off-by`).
- `SECURITY.md` *(create)* — copy from `owo-brand-kit/templates/SECURITY.md` (USB Wire Protocol, WebSerial/WebHID, firmware flashing, and local-only helper scope).
- `TRADEMARK.md` *(create)* — copy from `owo-brand-kit/templates/TRADEMARK.md` (Model Trademark Guidelines + OWO Haptics / Boreal Technology non-affiliation disclaimer; pair `OwO` with product noun).

## Acceptance Criteria

- [ ] `LICENSE-SOFTWARE` contains full Apache-2.0 text (`constdecimalserrno`, zero real names).
- [ ] `LICENSE-HARDWARE` contains the full legal text of CERN-OHL-P-2.0 (not a 22-line URL pointer stub).
- [ ] `firmware/owo-pad/NOTICE-GPLv2.md` documents GPLv2 source-offer terms for any distributed OwO Pad QMK/Vial `.uf2` release artifacts.
- [ ] All four `host/**/package.json` manifests declare `"license": "Apache-2.0"`.
- [ ] `CONTRIBUTING.md`, `SECURITY.md`, and `TRADEMARK.md` exist at repo root and match `owo-brand-kit/templates/*`.
- [ ] Firmware and host test suites remain green.

## Verification Commands

```bash
grep -rn '"license":' host/package.json host/protocol/package.json host/mcp/package.json host/web/package.json
wc -l LICENSE-SOFTWARE LICENSE-HARDWARE
test -f CONTRIBUTING.md && test -f SECURITY.md && test -f TRADEMARK.md && test -f firmware/owo-pad/NOTICE-GPLv2.md
make -C firmware test
make -C firmware/owo-pad test
npm --prefix host run ci
```
