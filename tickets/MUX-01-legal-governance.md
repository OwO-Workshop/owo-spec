# MUX-01 — Legal, Apache-2.0 License & No-CLA Governance

- **ID:** `MUX-01`
- **Repo:** `OwO-Workshop/owo-mux` (migrated from `code-buddy`)
- **Tier:** `S`
- **Depends On:** None (uses `owo-brand-kit/templates/*`)

## Goal

Establish canonical open-source legal and governance files for **OwO Mux**: switch workspace metadata from `MIT` to **Apache-2.0**, add the full Apache-2.0 `LICENSE`, and add No-CLA (`Inbound = Outbound`) `CONTRIBUTING.md`, `SECURITY.md`, and `TRADEMARK.md` aligned with **The OwO Line**.

## Exact File Targets

- `LICENSE` *(create)* — copy full Apache-2.0 text from `owo-brand-kit/templates/LICENSE-APACHE-2.0` (`Copyright 2026 constdecimalserrno`). Currently missing from `code-buddy` root.
- `Cargo.toml:11` — change `license = "MIT"` to `license = "Apache-2.0"`.
- `CONTRIBUTING.md` *(create)* — copy from `owo-brand-kit/templates/CONTRIBUTING.md` (No-CLA Inbound = Outbound, optional DCO `Signed-off-by`, TDD / clean-slate expectations).
- `SECURITY.md` *(create)* — copy from `owo-brand-kit/templates/SECURITY.md` (GitHub Security Advisories, local-only control socket `0o600` & SSH transport scope).
- `TRADEMARK.md` *(create)* — copy from `owo-brand-kit/templates/TRADEMARK.md` (Model Trademark Guidelines + OWO Haptics / Boreal Technology non-affiliation disclaimer; pair `OwO` with product noun).
- `README.md` — add license badge/section referencing `Apache-2.0`, `CONTRIBUTING.md`, `SECURITY.md`, and `TRADEMARK.md`.

## Acceptance Criteria

- [ ] Root `LICENSE` exists and contains the complete Apache License 2.0 text attributed strictly to `constdecimalserrno` (zero real names).
- [ ] `Cargo.toml:11` declares `license = "Apache-2.0"` and both workspace crates inherit `license.workspace = true`.
- [ ] `CONTRIBUTING.md`, `SECURITY.md`, and `TRADEMARK.md` exist at repo root and match `owo-brand-kit/templates/*`.
- [ ] `README.md` documents Apache-2.0 licensing, No-CLA contributions, and the OWO Haptics non-affiliation notice.
- [ ] Existing workspace build, clippy, and test suite remain green.

## Verification Commands

```bash
grep -n 'license = "Apache-2.0"' Cargo.toml
test -f LICENSE && test -f CONTRIBUTING.md && test -f SECURITY.md && test -f TRADEMARK.md
head -n 5 LICENSE
./scripts/ci.sh check
```
