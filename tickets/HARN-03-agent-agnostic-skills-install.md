# HARN-03: Agent-Agnostic Skills, 7-Harness Installer & Cross-Platform Linux Fixes

| Field | Value |
|---|---|
| **ID** | `HARN-03` |
| **Repo** | `OwO-Workshop/owo-harness` |
| **Tier** | Standard |
| **Depends On** | `HARN-02` |
| **Blocks** | `HARN-04`, `HARN-05` |
| **Branch** | `<handle>/harn-03-agent-agnostic-skills-install` |

---

## Goal

Remove all remaining Claude Code lock-in across rules, guides, skills, and install docs; replace Claude `/pack:skill` invocation strings with canonical `agentskills.io` skill names; expand `INSTALL.md` to 7 coding harnesses (Claude Code, Codex, Antigravity, OpenCode, Goose, Cursor, Aider); and fix macOS/zsh-only bugs so OwO Harness works cleanly on bash and Linux as well as macOS/zsh.

---

## Exact File Targets

### Canonical Skill Naming (`agentskills.io`)
- `rules/AGENTS.md:37-55,81-84` - replace `/mattpocock-skills:grill-with-docs`, `/mattpocock-skills:wayfinder`, `/mattpocock-skills:to-tickets`, `/mattpocock-skills:improve-codebase-architecture`, `/ponytail:ponytail-audit`, `/ticket-runbook`, `/clean-slate-audit`, `/agent-fuzzing` with canonical bare skill names (`grill-with-docs`, `wayfinder`, `to-tickets`, `improve-codebase-architecture`, `ponytail-audit`, `ticket-runbook`, `clean-slate-audit`, `agent-fuzzing`) and add a 1-line translation note referencing `$OWO_HOME/harnesses.md`.
- `guides/programming.md:13,45,97` - replace `/mattpocock-skills:tdd` -> `tdd`, `/agent-fuzzing` -> `agent-fuzzing`, `/cleanup-comments` -> `cleanup-comments`.
- `skills/ticket-runbook/SKILL.md:104,105,141,175` - replace `/mattpocock-skills:code-review` -> `code-review`, `/ponytail:ponytail-review` -> `ponytail-review`, `/mattpocock-skills:pr` -> `pr`, `/cleanup-comments` -> `cleanup-comments`.
- `skills/cleanup-comments/SKILL.md:17,27` - replace `/mattpocock-skills:domain-modeling` -> `domain-modeling`, `/ponytail:ponytail-debt` -> `ponytail-debt`.
- `guides/extensions.md:107-143`:
  - Update `EXT-027` (`:107-109`) from `pack:skill` spelling to canonical `agentskills.io` bare names + harness translation note.
  - Update `Called by` lists (`:120-122`, `:135-136`) to canonical bare names.
  - **Remove `~/.claude/ponytail-modes/` coupling (`:142`):** replace hardcoded `~/.claude/ponytail-modes/` with harness-driven lookup (`<harness global home>/ponytail-modes/` per `$OWO_HOME/harnesses.md`, plus `~/.config/ponytail/`).
- `INSTALL.md:64,194,242`, `tools/macros/README.md:42`, `tools/install-wizard/screens.md:237` - replace `/mattpocock-skills:tdd` and `/mattpocock-skills:setup-matt-pocock-skills` with canonical bare names + invocation note.

### 7-Harness `INSTALL.md` Expansion & Cross-Platform Support
- `INSTALL.md:231-254` - expand Examples table from 3 columns to 7 columns:
  1. **Claude Code**
  2. **Codex**
  3. **Antigravity**
  4. **OpenCode**
  5. **Goose**
  6. **Cursor**
  7. **Aider**
  Include every row (`Global home`, `Global rules file`, `A repo's rules file`, `Second rules files`, `User skills folder`, `Skill call`, `Plugins`, `Auto-update off`, `Permissions`, `Hooks`, `Artifacts`, `Status line`, `Session logs`, `Agent command`, `Quick answer`, `Session name`, `Process names`, `Wipe folders`) with accurate values or `-` where unsupported, and verify `tools/install-wizard/install-wizard.sh:221-227` (`agent_commands_on_path`) parses all 7 columns cleanly.
- `INSTALL.md` - add concise Linux/bash notes alongside macOS/zsh steps (e.g., `~/.bashrc` vs `~/.zshrc`, `unzip` vs `tar` restore, `xdg-open` vs `open`).

### Cross-Platform Shell Fixes (TDD)
- `tools/macros/new-ticket.sh:110` - replace BSD-only `sed -i '' "s/TICKET_NAME/$ticket_name/g" "$markdown_file"` with a portable helper (e.g., `replace_in_file` in `tools/macros/macro-helpers.sh` using `sed ... > "$tmp" && mv "$tmp" "$file"`, preserving permissions and working identically on macOS BSD `sed` and GNU/Linux `sed`).
- `tools/macros/test.sh` (new) - regression test proving `replace_in_file` works on both BSD and GNU `sed` without leaving stray `''` backup files, and verifying `new-ticket.sh` template substitution on a temp workspace.
- `tools/aliases/aliases.sh` (new) + `tools/aliases/aliases.zsh` (thin backwards-compat wrapper sourcing `aliases.sh`) + `tools/aliases/README.md` - support both `~/.bashrc` (bash) and `~/.zshrc` (zsh) on macOS and Linux.
- `.github/workflows/ci.yml` - add `bash tools/macros/test.sh` and `bash -n tools/aliases/aliases.sh`.

---

## Implementation Spec

1. **Test first (`tools/macros/test.sh`):**
   - Write a failing test exercising `replace_in_file` (or template substitution) on a temp markdown file containing `TICKET_NAME`, asserting the replacement succeeds on both macOS and Linux and leaves no `.bak` or `''` sidecar files.
   - Write a check verifying `agent_commands_on_path` in `tools/install-wizard/install-wizard.sh` extracts all 7 harness commands from `INSTALL.md`'s expanded Examples table without choking on `-` or extra columns.
2. **Fix BSD `sed -i ''` (`tools/macros/new-ticket.sh:110`):**
   - Add `replace_in_file <pattern> <replacement> <file>` to `tools/macros/macro-helpers.sh` using `mktemp` beside the target file (atomic `mv`), escaping sed delimiter characters safely.
   - Call `replace_in_file "TICKET_NAME" "$ticket_name" "$markdown_file"` in `tools/macros/new-ticket.sh:110`.
3. **Make aliases bash + zsh portable:**
   - Move alias definitions into `tools/aliases/aliases.sh` (POSIX/Bash 3.2/Zsh compatible).
   - Keep `tools/aliases/aliases.zsh` as a 2-line shim that sources `aliases.sh` from its own directory so existing `~/.zshrc` installs never break.
   - Update `tools/aliases/README.md` with install/uninstall one-liners for both `~/.zshrc` and `~/.bashrc`.
4. **Convert all skill references to canonical `agentskills.io` names:**
   - Strip `/mattpocock-skills:` and `/ponytail:` prefixes across `rules/`, `guides/`, `skills/`, `INSTALL.md`, `tools/macros/README.md`, and `tools/install-wizard/screens.md`.
   - Keep `RULE-051` and `EXT-027` clear on how each harness spells a skill invocation.
   - Remove hardcoded `~/.claude/ponytail-modes/` in `guides/extensions.md:142`.
5. **Expand `INSTALL.md` Examples table to 7 harnesses:**
   - Add OpenCode (`~/.config/opencode/`), Goose (`~/.config/goose/`), Cursor (`~/.cursor/`), and Aider (`~/.aider.conf.yml`) columns, marking every unverified detail clearly as a step-2 lead per `INSTALL.md:233`.

---

## Edge Cases & Backwards Compatibility

- **`install-wizard.sh:223` parser:** `agent_commands_on_path` greps `^\| Agent command \|` in `INSTALL.md` and extracts backtick-wrapped first tokens (`grep -oE '\`[^\` ]+'`). Ensure every harness in the `Agent command` row wraps its CLI command in backticks (e.g., `` `opencode` ``, `` `goose` ``, `` `cursor` ``, `` `aider` ``) so auto-detection automatically discovers all 7 harnesses!
- **Existing `~/.zshrc` users:** Keeping `tools/aliases/aliases.zsh` as a wrapper ensures zero breakage for machines that still source `aliases.zsh`.
- **Special characters in `$ticket_name`:** `folder_safe_name` restricts names to `[A-Za-z0-9_-]`, so `|` or `/` delimiter is safe, and `replace_in_file` should still quote variables strictly.

---

## Acceptance Criteria

- [ ] Zero `/mattpocock-skills:` or `/ponytail:` prefixes remain in `rules/`, `guides/`, `skills/`, `INSTALL.md`, `tools/macros/README.md`, or `tools/install-wizard/screens.md`.
- [ ] Zero `~/.claude/ponytail-modes` hardcoding remains in `guides/extensions.md`.
- [ ] `INSTALL.md` Examples table covers all 7 harnesses (Claude Code, Codex, Antigravity, OpenCode, Goose, Cursor, Aider) and `agent_commands_on_path` parses all 7 commands.
- [ ] Zero BSD-only `sed -i ''` calls remain in `tools/`; `tools/macros/test.sh` passes on both macOS and Ubuntu CI.
- [ ] `tools/aliases/aliases.sh` sources cleanly in both `bash` and `zsh`, and `tools/aliases/aliases.zsh` remains backwards-compatible.

---

## Verification Commands

```bash
# 1. No Claude pack prefixes, ponytail ~/.claude coupling, or BSD sed -i '' remain
! git grep -n -E '/mattpocock-skills:|/ponytail:|~/\.claude/ponytail-modes|sed -i '\'''\'''

# 2. Verify all 7 harnesses appear in INSTALL.md Examples table
grep -E '^\| \| Claude Code \| Codex \| Antigravity \| OpenCode \| Goose \| Cursor \| Aider \|$' INSTALL.md

# 3. Verify portable macros and aliases in bash + zsh
bash tools/macros/test.sh
bash -c 'source tools/aliases/aliases.sh && alias artifact'
zsh -c 'source tools/aliases/aliases.zsh && alias artifact'

# 4. Run full harness test suite
bash tools/lib/test-owo-home.sh
bash tools/artifact/test.sh
bash tools/ticket-close/test.sh
```
