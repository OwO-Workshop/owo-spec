# HARN-02: Migrate `~/context` to `$OWO_HOME` (`~/.owo`) with Legacy Fallback

| Field | Value |
|---|---|
| **ID** | `HARN-02` |
| **Repo** | `OwO-Workshop/owo-harness` |
| **Tier** | Standard |
| **Depends On** | `HARN-01` |
| **Blocks** | `HARN-03`, `HARN-04`, `HARN-05` |
| **Branch** | `<handle>/harn-02-owo-home-path-migration` |

---

## Goal

Replace all hardcoded `~/context` / `$HOME/context` references (211 lines / 277 occurrences across 31 files) with a single `$OWO_HOME` path-resolution contract (default `~/.owo`) that automatically detects and preserves existing `~/context` installs without breaking live machines.

---

## Exact File Targets

### New Files
- `tools/lib/owo-home.sh` - single Bash 3.2 + Zsh compatible helper (`resolve_owo_home`, `owo_home_rel_to_home`) sourced by every shell script (`RULE-027`).
- `tools/lib/test-owo-home.sh` - unit tests covering all 4 resolution modes, trailing-slash stripping, relative-path computation, and symlink edge cases.

### Executable Scripts to Update
- `tools/macros/macro-helpers.sh:7,13` (`MACHINE_SETTINGS_FILE="$OWO_HOME/machine.env"`)
- `tools/macros/new-ticket.sh:4,8` (`REFERENCE_REPOS_FOLDER="$OWO_HOME/repos"`)
- `tools/artifact/artifact.sh:8,211` (`ARTIFACT_FOLDER="$OWO_HOME/artifacts"`; update `pull_latest` at `:211` to try `.owo/artifacts/latest.html` first and fall back to `context/artifacts/latest.html` for mixed-version remote hosts)
- `tools/artifact/test.sh:4,11` (test default `~/.owo`, explicit `OWO_HOME`, legacy `~/context` fallback, and remote pull fallback from `context/artifacts/latest.html`)
- `tools/install-wizard/install-wizard.sh:249,257,293` (note non-obvious `"$HOME"/context/repos/*/` at `:257`!)
- `tools/aliases/aliases.zsh:3,9,10,13` (source `tools/lib/owo-home.sh` or derive `OWO_HOME` dynamically so aliases resolve `$OWO_HOME/harness/tools/...`)

### Docs, Rules, Skills & Templates (all remaining files from the 31-file audit)
- `INSTALL.md` (53 lines - update layout tree, step 0/1/2/3/4/5/6/7/Updating/Uninstall, and add a "Migrating from `~/context`" note explaining automatic fallback + optional `mv ~/context ~/.owo` migration)
- `tools/install-wizard/screens.md` (23 lines)
- `rules/AGENTS.md` (19 lines - Files table, `RULE-002`, `RULE-004`, `RULE-020`, `RULE-033`, `RULE-039`, `RULE-043`, `RULE-047`, `RULE-048`)
- `skills/wipe-agent-context/SKILL.md` (17 lines - **critical:** line `:71` `-x 'context/backups/*'` MUST use the `$HOME`-relative `$OWO_HOME` path e.g. `.owo/backups/*` or `context/backups/*`, and line `:21` symlink guard must apply to `$OWO_HOME`)
- `skills/ticket-runbook/SKILL.md` (5 lines), `skills/agent-fuzzing/SKILL.md` (5 lines), `skills/clean-slate-audit/SKILL.md` (2 lines)
- `guides/extensions.md` (9 lines), `guides/voice.md` (3 lines), `guides/programming.md` (2 lines)
- `tools/macros/README.md` (9), `tools/artifact/README.md` (8), `tools/install-wizard/README.md` (7), `tools/README.md` (5), `tools/statusline/README.md` (5), `tools/system-tui/README.md` (5), `tools/secret-access/README.md` (3), `tools/aliases/README.md` (3), `tools/ticket-close/README.md` (2)
- `README.md` (4 lines), `extensions/suggested/README.md` (1 line)
- `templates/extensions/README.md`, `templates/extensions/aliases.zsh`, `templates/extensions/voice.md`, `templates/credentials/README.md`
- `.github/workflows/ci.yml` (add `bash tools/lib/test-owo-home.sh`)

---

## Implementation Spec

1. **Test first (`tools/lib/test-owo-home.sh`):** Write failing tests asserting exact `resolve_owo_home` behavior under isolated throwaway `$HOME`:
   - `OWO_HOME` explicitly set (with trailing slash) -> returns `$OWO_HOME` without trailing slash, even if `~/.owo` or `~/context` exist.
   - `OWO_HOME` unset, `~/.owo` exists -> returns `$HOME/.owo` (even if `~/context` also exists).
   - `OWO_HOME` unset, `~/.owo` absent, `~/context` exists -> returns `$HOME/context` (legacy backwards-compat fallback).
   - `OWO_HOME` unset, neither exists -> returns `$HOME/.owo` (fresh install default).
   - `owo_home_rel_to_home` returns `.owo` for `$HOME/.owo` and `context` for `$HOME/context`.
2. **Implement `tools/lib/owo-home.sh`:**
   - Must work when sourced from both macOS Bash 3.2 (`#!/bin/bash`, `set -euo pipefail`) and Zsh (`aliases.zsh`). Avoid `BASH_SOURCE`-only assumptions when sourced from zsh or guard cleanly.
   - Export/set `OWO_HOME` using the exact 4-step precedence above.
3. **Wire all scripts to `tools/lib/owo-home.sh`:**
   - `artifact.sh`: resolve `OWO_HOME` via `owo-home.sh`. In `pull_latest`, try `scp -q "$host:.owo/artifacts/latest.html" "$local_copy"` first; if that fails, fall back to `scp -q "$host:context/artifacts/latest.html" "$local_copy"` before failing with an actionable error.
   - `macro-helpers.sh`, `new-ticket.sh`, `install-wizard.sh`, `aliases.zsh`: source `owo-home.sh` and replace every `$HOME/context`, `"$HOME"/context`, and `~/context` reference.
4. **Update all markdown docs, rules, skills, and templates:**
   - Use `$OWO_HOME` (noting default `~/.owo`, auto-fallback `~/context` once at top of `README.md`, `INSTALL.md`, and `rules/AGENTS.md`).
   - Update `skills/wipe-agent-context/SKILL.md:71` zip exclude and `:94` `find` branch to operate on `"$OWO_HOME"` and `${OWO_HOME#"$HOME"/}/backups/*`.

---

## Edge Cases & Backwards Compatibility

- **3 non-`~/context` variants:** Explicitly verify `tools/install-wizard/install-wizard.sh:257` (`"$HOME"/context/repos/*/`), `tools/artifact/artifact.sh:211` (`$host:context/artifacts/latest.html`), and `skills/wipe-agent-context/SKILL.md:71` (`-x 'context/backups/*'`).
- **Mixed-version `artifact pull`:** A laptop migrated to `~/.owo` pulling from a remote devbox still on `~/context` must succeed transparently via the `scp` fallback.
- **Bash 3.2 & Zsh dual compatibility:** `tools/lib/owo-home.sh` is sourced by both `bash` scripts and `zsh` interactive shells (`aliases.zsh`). Test sourcing under both `bash` and `zsh`.
- **Existing `~/context` machines:** Running `artifact`, `new-ticket`, `new-chat`, or `install-wizard.sh` on a machine with `~/context` and no `~/.owo` must continue reading `~/context/machine.env`, `~/context/artifacts`, and `~/context/repos` with zero manual migration required.

---

## Acceptance Criteria

- [ ] `tools/lib/owo-home.sh` exists and passes all tests in `tools/lib/test-owo-home.sh` under both `bash` and `zsh`.
- [ ] Zero unintentional hardcoded `~/context`, `$HOME/context`, or `"$HOME"/context` references remain (only intentional legacy-fallback documentation/code in `owo-home.sh`, `artifact.sh` pull fallback, `test*.sh`, and `INSTALL.md` migration note).
- [ ] `tools/artifact/test.sh` passes all existing 32 checks plus new tests for default `~/.owo`, explicit `OWO_HOME`, legacy `~/context` fallback, and remote pull fallback.
- [ ] `skills/wipe-agent-context/SKILL.md` excludes `${OWO_HOME#"$HOME"/}/backups/*` dynamically instead of hardcoded `context/backups/*`.
- [ ] CI runs `tools/lib/test-owo-home.sh`, `tools/artifact/test.sh`, and `tools/ticket-close/test.sh`.

---

## Verification Commands

```bash
# 1. Unit tests for OWO_HOME resolution (bash + zsh)
bash tools/lib/test-owo-home.sh
zsh -c 'source tools/lib/owo-home.sh && test -n "$OWO_HOME"'

# 2. Artifact and ticket-close suites pass
bash tools/artifact/test.sh
bash tools/ticket-close/test.sh

# 3. Audit remaining ~/context or HOME/context hits (should ONLY be intentional legacy-compat lines)
git grep -n -E '~/context|\$HOME/context|"\$HOME"/context|:context/|'\''context/'

# 4. Syntax check all shell scripts
bash -n tools/lib/owo-home.sh tools/lib/test-owo-home.sh tools/artifact/artifact.sh tools/macros/macro-helpers.sh tools/macros/new-ticket.sh tools/install-wizard/install-wizard.sh
```
