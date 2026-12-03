# HARN-01: Legal Templates, OwO Harness Rebrand, Personal Scrub & CI

| Field | Value |
|---|---|
| **ID** | `HARN-01` |
| **Repo** | `OwO-Workshop/owo-harness` (renamed from `const-decimals-harness`) |
| **Tier** | Standard |
| **Depends On** | Brand Kit locked (`templates/LICENSE-MIT`, `templates/CONTRIBUTING.md`, `templates/SECURITY.md`, `templates/TRADEMARK.md`) |
| **Blocks** | `HARN-02` |
| **Branch** | `<handle>/harn-01-legal-rebrand-scrub` |

---

## Goal

Unify `constdecimals9/const-decimals-harness` and `constdecimalserrno/const-decimals-harness` into `OwO-Workshop/owo-harness` (**OwO Harness**), add the standard MIT + No-CLA governance files, scrub personal blog/CAD references, and wire baseline GitHub Actions CI so every subsequent ticket runs automated checks.

---

## Exact File Targets

### New Files (copied verbatim from `owo-brand-kit/templates/`)
- `LICENSE` <- `templates/LICENSE-MIT`
- `CONTRIBUTING.md` <- `templates/CONTRIBUTING.md` (No-CLA Inbound = Outbound + optional DCO)
- `SECURITY.md` <- `templates/SECURITY.md`
- `TRADEMARK.md` <- `templates/TRADEMARK.md` (includes OWO Haptics / Boreal Technology non-affiliation disclaimer)
- `.github/workflows/ci.yml` (new CI workflow)

### Modified Files (exact current citations in `const-decimals-harness`)
- `README.md:1,29` - rebrand `# const-decimals-harness` -> `# OwO Harness` (part of **The OwO Line**), update clone/install URL from `https://github.com/constdecimals9/const-decimals-harness` to `https://github.com/OwO-Workshop/owo-harness`, and note `MIT` license + link to `TRADEMARK.md` / `CONTRIBUTING.md`.
- `INSTALL.md:32` - update `git clone https://github.com/constdecimals9/const-decimals-harness.git /tmp/harness-install` to `https://github.com/OwO-Workshop/owo-harness.git`.
- `guides/voice.md:9,52`:
  - Line 9: remove personal blog attribution (`The defaults below come from https://constdecimalserrno.dev/ and its author's code.`) and replace with neutral baseline copy (`These defaults establish a direct, plain-English baseline until you override them in extensions/voice.md.`).
  - Line 52: replace `leave the blog's profanity, all-caps and typos behind.` with `clean language, normal case, and accurate spelling - no profanity, all-caps shouting, or sloppy typos.`
- `extensions/suggested/README.md:10-12`:
  - Remove personal hardware CAD/PCB rows (`Fusion 360`, `EagleCAD`, `PCBWay`). Keep general cross-discipline developer workflow suggestions (`Wispr Flow`, `FigJam`, `Google Gemini`).

### Human GitHub Operations (noted in PR body, not automated)
- Rename `constdecimalserrno/const-decimals-harness` -> `OwO-Workshop/owo-harness` on GitHub.
- Land a redirect `README.md` on `constdecimals9/const-decimals-harness` pointing to `https://github.com/OwO-Workshop/owo-harness` and archive it.

---

## Implementation Spec

1. Copy `LICENSE`, `CONTRIBUTING.md`, `SECURITY.md`, and `TRADEMARK.md` verbatim from `owo-brand-kit/templates/` without paraphrasing legal terms.
2. Update `README.md` and `INSTALL.md:32` to use `OwO Harness` and `OwO-Workshop/owo-harness`. Do NOT rename `~/context` paths in this ticket (that belongs strictly to `HARN-02` - one ticket, one fix).
3. Scrub `guides/voice.md:9,52` and `extensions/suggested/README.md:10-12` while keeping all `VOICE-*` rule IDs (`VOICE-001` through `VOICE-018`) intact and unchanged.
4. Add `.github/workflows/ci.yml` running on `push` (`main`) and `pull_request` on `ubuntu-latest` and `macos-latest`:
   - `bash tools/artifact/test.sh`
   - `bash tools/ticket-close/test.sh`
   - Syntax check: `bash -n tools/artifact/artifact.sh tools/artifact/test.sh tools/ticket-close/ticket-close.sh tools/ticket-close/test.sh tools/macros/macro-helpers.sh tools/macros/new-chat.sh tools/macros/new-ticket.sh tools/install-wizard/install-wizard.sh`
   - Privacy leak gate: fail CI if `git grep -n -I -E 'constdecimals9|/Volumes/Tabletop|Documents/Lhava|100\.77\.|Babylon|clockwork'` matches any tracked file.

---

## Acceptance Criteria

- [ ] `LICENSE` (MIT), `CONTRIBUTING.md`, `SECURITY.md`, and `TRADEMARK.md` exist at repo root and match `owo-brand-kit/templates/` byte-for-byte.
- [ ] Zero occurrences of `constdecimals9` or `const-decimals-harness` remain anywhere in tracked files.
- [ ] `guides/voice.md` has no personal blog URL (`:9`) or blog profanity reference (`:52`), and preserves every `VOICE-*` ID.
- [ ] `extensions/suggested/README.md` has no `Fusion 360`, `EagleCAD`, or `PCBWay` rows.
- [ ] `.github/workflows/ci.yml` passes all existing shell tests (`artifact/test.sh`, `ticket-close/test.sh`), `bash -n`, and the privacy grep gate.

---

## Verification Commands

```bash
# 1. Zero legacy handle or personal leak hits (must exit 1 / print nothing)
! git grep -n -I -E 'constdecimals9|const-decimals-harness|Fusion 360|EagleCAD|PCBWay|constdecimalserrno\.dev|profanity'

# 2. Legal files present and non-empty
test -s LICENSE && test -s CONTRIBUTING.md && test -s SECURITY.md && test -s TRADEMARK.md && grep -q 'MIT License' LICENSE && grep -q 'OWO Haptics' TRADEMARK.md

# 3. Existing test suites pass
bash tools/artifact/test.sh
bash tools/ticket-close/test.sh

# 4. Shell syntax checks pass
bash -n tools/artifact/artifact.sh tools/ticket-close/ticket-close.sh tools/macros/macro-helpers.sh tools/macros/new-chat.sh tools/macros/new-ticket.sh tools/install-wizard/install-wizard.sh
```
