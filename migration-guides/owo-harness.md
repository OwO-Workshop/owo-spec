# Migration Guide: `const-decimals-harness` + `system-tui` -> `OwO-Workshop/owo-harness`

Complete agent execution playbook for migrating `const-decimals-harness` and absorbing `system-tui` into **`OwO-Workshop/owo-harness`** (**OwO Harness** + **OwO Monitor**).

Read [`AGENT-ONBOARDING.md`](AGENT-ONBOARDING.md) and [`../BRAND-KIT.md`](../BRAND-KIT.md) first.

---

## 1. Current State Audit (Verified Ground Truth)

Inspected directly from `/Volumes/Tabletop/Office/const-decimals-harness` (`HEAD c8af930`) and `/Volumes/Tabletop/Office/system-tui` (`HEAD 27787c3`).

### 1.1 Repository & Remote Split
- `const-decimals-harness` currently has two remotes pointing to the same commit (`c8af930`):
  - `origin`: `git@github.com:constdecimalserrno/const-decimals-harness.git`
  - `upstream`: `git@github.com:constdecimals9/const-decimals-harness.git`
- Clone URLs inside docs still point to the legacy handle:
  - `const-decimals-harness/README.md:1` (`# const-decimals-harness`) and `:29` (`https://github.com/constdecimals9/const-decimals-harness`)
  - `const-decimals-harness/INSTALL.md:32` (`git clone https://github.com/constdecimals9/const-decimals-harness.git /tmp/harness-install`)
- `system-tui` points to `https://github.com/constdecimals9/system-tui.git` (`CLAUDE.md:7`).
- Neither repository currently has `LICENSE`, `CONTRIBUTING.md`, `SECURITY.md`, `TRADEMARK.md`, or `.github/workflows/` CI.

### 1.2 Hardcoded `~/context` Path References
A full scan across `const-decimals-harness` finds **211 lines (277 occurrences)** across **31 files** referencing `~/context`, `$HOME/context`, `"$HOME"/context`, `:context/`, or `'context/`:

| Category | Key Files & Exact Counts / Citations |
|---|---|
| **Executable scripts** | `tools/macros/macro-helpers.sh:7,13`, `tools/macros/new-ticket.sh:4,8`, `tools/artifact/artifact.sh:8,211`, `tools/artifact/test.sh:4,11`, `tools/install-wizard/install-wizard.sh:249,257,293`, `tools/aliases/aliases.zsh:3,9,10,13` |
| **Core install & rules** | `INSTALL.md` (53 lines), `tools/install-wizard/screens.md` (23 lines), `rules/AGENTS.md` (19 lines), `README.md` (4 lines) |
| **Skills** | `skills/wipe-agent-context/SKILL.md` (17 lines, including `:71` `-x 'context/backups/*'`), `skills/ticket-runbook/SKILL.md` (5 lines), `skills/agent-fuzzing/SKILL.md` (5 lines), `skills/clean-slate-audit/SKILL.md` (2 lines) |
| **Guides & templates** | `guides/extensions.md` (9 lines), `guides/voice.md` (3 lines), `guides/programming.md` (2 lines), `extensions/suggested/README.md` (1 line), `templates/extensions/{README.md,aliases.zsh,voice.md}`, `templates/credentials/README.md` |
| **Tool docs** | `tools/macros/README.md` (9), `tools/artifact/README.md` (8), `tools/install-wizard/README.md` (7), `tools/README.md` (5), `tools/statusline/README.md` (5), `tools/system-tui/README.md` (5), `tools/secret-access/README.md` (3), `tools/aliases/README.md` (3), `tools/ticket-close/README.md` (2) |

**Three non-`~/context` variants caught during inspection (a naive `~/context` replace misses all three):**
1. `tools/install-wizard/install-wizard.sh:257`: `for clone in "$HOME"/context/repos/*/;` (quotes around `$HOME`).
2. `tools/artifact/artifact.sh:211`: `scp -q "$host:context/artifacts/latest.html" "$local_copy"` (remote relative path over SSH).
3. `skills/wipe-agent-context/SKILL.md:71`: `-x 'context/backups/*'` (zip exclude path relative to `$HOME`).

### 1.3 Claude-Specific Coupling & Platform Bugs
- **Claude `/pack:skill` invocation syntax:**
  - `rules/AGENTS.md:47,51,82,83` (`/mattpocock-skills:grill-with-docs`, `wayfinder`, `to-tickets`, `improve-codebase-architecture`, `/ponytail:ponytail-audit`)
  - `guides/programming.md:13` (`/mattpocock-skills:tdd`)
  - `guides/extensions.md:109,120-122,135-136` (`EXT-027` + `Called by` lists)
  - `skills/ticket-runbook/SKILL.md:104,105,141` (`/mattpocock-skills:code-review`, `/ponytail:ponytail-review`, `/mattpocock-skills:pr`)
  - `skills/cleanup-comments/SKILL.md:17,27` (`/mattpocock-skills:domain-modeling`, `/ponytail:ponytail-debt`)
  - `INSTALL.md:64,194,242`, `tools/macros/README.md:42`, `tools/install-wizard/screens.md:237`
- **Hardcoded `~/.claude/ponytail-modes/` path:** `guides/extensions.md:142`.
- **Limited Examples table:** `INSTALL.md:235-254` only covers Claude Code, Codex, and Antigravity (missing OpenCode, Goose, Cursor, Aider).
- **BSD-only `sed -i ''`:** `tools/macros/new-ticket.sh:110` breaks on GNU/Linux (`sed: can't read : No such file or directory`).
- **Zsh-only aliases:** `tools/aliases/README.md:3,9,15` and `tools/aliases/aliases.zsh:2` assume `~/.zshrc` only, omitting `~/.bashrc` for Linux/bash users.

### 1.4 Personal & Private References to Scrub
- `const-decimals-harness/guides/voice.md:9` (ties defaults directly to personal blog URL) and `:52` ("leave the blog's profanity, all-caps and typos behind").
- `const-decimals-harness/extensions/suggested/README.md:10-12` (personal hardware CAD/PCB stack: Fusion 360, EagleCAD, PCBWay).
- `system-tui/src/main.rs`:
  - `:166` hardcoded `~/.claude/projects/*/*.jsonl`
  - `:242` `const PROJECT_ROOT: &str = "../../Volumes/Tabletop";`
  - `:244` `const MARKERS: [&str; 4] = [".git", "context", "docs", "CLAUDE.md"];`
  - `:302` doc comment `/// Rows look like \`12345<TAB>/Users/me/Documents/Lhava/clockwork\``
  - `:373-380,390` `draw_claude`, `" CLAUDE "`, `"no usage cached — needs a live Claude session"`
  - `:516` `.title(" DISK BY PROJECT  (~/Documents/Lhava) ")`
  - `:574` `" CLAUDE SESSIONS  {} active (30m) "`
  - `:732` `"{}/.claude/statusline/usage.txt"`
  - `:844,848,849,873,874,885` unit-test fixtures naming `Tickets/Babylon` and `clockwork`.
- `system-tui/statusline/statusline.py`:
  - `:27` hardcoded `CACHE = os.path.expanduser("~/.claude/statusline/usage.txt")`
  - `:39-40` opens `CACHE + ".tmp"` without calling `os.makedirs(os.path.dirname(CACHE), exist_ok=True)`, silently swallowing `FileNotFoundError` inside `except Exception: pass` on fresh machines.
- `system-tui/README.md:12,14`, `system-tui/INSTALL.md:13`, `system-tui/CLAUDE.md:7`, and leftover empty `.last-cleanup-check` file.

### 1.5 Existing Test Suite & Code-Quality Baseline
- `bash tools/artifact/test.sh` -> **passes** (32 checks, `all checks passed`).
- `bash tools/ticket-close/test.sh` -> **passes** (`all checks passed`).
- `system-tui/src/main.rs` has 4 unit tests (`parses_nettop_and_formats`, `parses_du_and_clock`, `ball_bounces`, `finds_projects_but_not_their_insides`), **plus** three spec/rule gaps found during inspection:
  1. **7 `.lock().unwrap()` calls** (`main.rs:76,77,78,127,212,260,716`) violating `RULE-025` and `tools/system-tui/README.md:60` (which mandates recovering poisoned locks via `PoisonError::into_inner`).
  2. **`parse_usage` rejects partial rows** (`main.rs:739-750` uses `?` on `f[1]`, `f[3]`, `f[5]`), whereas `tools/system-tui/README.md:112-113` specifies that blank/unparseable individual metrics render as missing (`--`) while keeping valid fields.
  3. **Unpinned `Cargo.toml` dependencies** (`system-tui/Cargo.toml:7-9` uses caret semver `"0.29.0"` instead of exact `"=0.29.0"` per `tools/system-tui/README.md:18-20`).

---

## 2. Target Repository Layout (`OwO-Workshop/owo-harness`)

```text
owo-harness/
├── LICENSE                          # MIT (from owo-brand-kit/templates/LICENSE-MIT)
├── CONTRIBUTING.md                  # No-CLA Inbound=Outbound + optional DCO
├── SECURITY.md                      # Local-only security scope & GitHub advisories
├── TRADEMARK.md                     # OwO Line trademark rules + OWO Haptics disclaimer
├── README.md                        # OwO Harness & OwO Monitor overview
├── INSTALL.md                       # 7-harness installer ($OWO_HOME, macOS + Linux)
├── .github/
│   └── workflows/
│       └── ci.yml                   # Shell tests, bash -n, privacy grep, cargo test/clippy
├── rules/
│   └── AGENTS.md                    # Canonical bare skill names, $OWO_HOME paths
├── guides/
│   ├── extensions.md                # Harness-driven ponytail paths, canonical skill names
│   ├── programming.md               # Canonical `tdd` skill reference
│   └── voice.md                     # Scrubbed neutral defaults, $OWO_HOME override
├── skills/
│   ├── agent-fuzzing/
│   ├── clean-slate-audit/
│   ├── cleanup-comments/
│   ├── ticket-runbook/
│   └── wipe-agent-context/
├── extensions/
│   └── suggested/README.md          # General dev suggestions (CAD/PCB rows scrubbed)
├── templates/
│   ├── credentials/
│   └── extensions/
└── tools/
    ├── README.md
    ├── lib/
    │   ├── owo-home.sh              # Single source of truth for $OWO_HOME resolution
    │   └── test-owo-home.sh         # Unit tests for all 4 $OWO_HOME resolution modes
    ├── aliases/
    │   ├── aliases.sh               # Bash + Zsh portable aliases (caffeine, monitor, new-chat, new-ticket, artifact)
    │   ├── aliases.zsh              # Backwards-compatible wrapper sourcing aliases.sh
    │   └── README.md
    ├── artifact/
    │   ├── artifact.sh              # $OWO_HOME + OwO Mux WebView hook + remote fallback
    │   ├── test.sh                  # Expanded tests (OwO Home + OwO Mux WebView + fallback)
    │   └── README.md
    ├── install-wizard/
    │   ├── install-wizard.sh        # Uses tools/lib/owo-home.sh
    │   ├── screens.md
    │   └── README.md
    ├── macros/
    │   ├── macro-helpers.sh         # $OWO_HOME + OwO Mux first-class launcher
    │   ├── new-chat.sh
    │   ├── new-ticket.sh            # Portable in-place edit (no BSD sed -i '')
    │   ├── test.sh                  # Unit tests for OwO Mux priority & portable replacement
    │   ├── ticket-template/
    │   └── README.md
    ├── monitor/                     # Absorbed from system-tui -> binary `owo-monitor`
    │   ├── Cargo.toml               # name = "owo-monitor", exact pinned deps
    │   ├── Cargo.lock
    │   ├── rust-toolchain.toml
    │   ├── src/main.rs              # Configurable root/logs, AGENT USAGE, no unwrap()
    │   └── README.md
    ├── secret-access/README.md
    ├── statusline/
    │   ├── statusline.py            # Shipped stdlib script writing $OWO_HOME/cache/usage.txt
    │   ├── test.sh                  # Automated checks from statusline README
    │   └── README.md
    └── ticket-close/
        ├── ticket-close.sh
        ├── test.sh
        └── README.md
```

---

## 3. Core Architectural Contracts

### 3.1 `$OWO_HOME` Resolution (`tools/lib/owo-home.sh`)

Every shell script in `owo-harness` sources `tools/lib/owo-home.sh` (`RULE-027` - shared logic in one function). Rust (`tools/monitor/src/main.rs`) and Python (`tools/statusline/statusline.py`) mirror the exact same 4-step precedence:

1. If `$OWO_HOME` is set and non-empty -> use it (strip trailing `/`).
2. Else if `$HOME/.owo` exists as a directory -> use `$HOME/.owo`.
3. Else if `$HOME/context` exists as a directory -> use `$HOME/context` (seamless backwards compatibility for existing machines).
4. Else -> default to `$HOME/.owo`.

**Machine layout under `$OWO_HOME`:**
- `$OWO_HOME/harness/` - pull-only git clone of `OwO-Workshop/owo-harness`
- `$OWO_HOME/machine.env`, `harnesses.md`, `credentials/`, `extensions/`, `repos/`, `backups/`, `secret-access/`, `audits/`, `artifacts/`, `cache/usage.txt`

### 3.2 Canonical Agent-Agnostic Skill Names

- Replace `/mattpocock-skills:<name>` and `/ponytail:<name>` in rules, guides, and skills with bare `agentskills.io` names (`tdd`, `grill-with-docs`, `wayfinder`, `to-tickets`, `setup-matt-pocock-skills`, `improve-codebase-architecture`, `code-review`, `pr`, `domain-modeling`, `ponytail-review`, `ponytail-audit`, `ponytail-debt`).
- Keep one explicit translation note in `rules/AGENTS.md` and `guides/extensions.md` (`EXT-027`): invoke each skill using the syntax recorded in `$OWO_HOME/harnesses.md` (e.g., `/tdd` or `/pack:tdd` in Claude Code, `$tdd` in Codex, `/tdd` in Antigravity/OpenCode).
- Expand `INSTALL.md` Examples table to 7 harnesses: **Claude Code**, **Codex**, **Antigravity**, **OpenCode**, **Goose**, **Cursor**, **Aider**.

### 3.3 `owo-monitor` & `statusline.py` Integration

- **Project root resolution (`tools/monitor/src/main.rs`):**
  1. `OWO_PROJECTS_DIR` env var (absolute path or relative to `$HOME`).
  2. `PROJECT_ROOT` key in `$OWO_HOME/machine.env` (relative to `$HOME`, or absolute if starting with `/`).
  3. Default: `$HOME/code`.
- **Project markers:** `[".git", "AGENTS.md", "context", "docs"]` (agent-agnostic; replaces `CLAUDE.md`).
- **Session logs:** Reads `SESSION_LOGS_GLOB` from `$OWO_HOME/machine.env`; renders `no session logs configured` when unset instead of hardcoding `~/.claude/projects/*/*.jsonl`.
- **Usage cache:** Both `statusline.py` (writer) and `owo-monitor` (reader) use `$OWO_HOME/cache/usage.txt`.
- **Palette alignment:** Ratatui and `statusline.py` ANSI codes follow `tokens/tokens.json` (`cyan` headers, `magenta` active AI/where column, `green`/`yellow`/`red` thresholds, `blue` project bars, `NO_COLOR` respected).

### 3.4 First-Class `owo-mux` Integration

1. **Macros (`tools/macros/macro-helpers.sh`):**
   - `open_in_terminal()` checks `owo-mux` FIRST (unless `OWO_MACROS_TERMINAL` overrides):
     - If `command -v owo-mux` succeeds AND the control socket (`${OWO_MUX_SOCKET:-$HOME/Library/Application Support/owo-mux/control.sock}`) exists (or `OwO Mux.app` responds), launch via `owo-mux ctl new-session --command "$command_line"`.
     - If `owo-mux` is unavailable or returns non-zero, cleanly fall back to iTerm2 -> Ghostty -> Terminal.app (macOS) or Linux terminal emulator.
2. **Artifacts (`tools/artifact/artifact.sh`):**
   - In `open_target()`:
     - Preserve `ARTIFACT_OPENER` override when explicitly set (keeps tests deterministic).
     - When `TERM_PROGRAM="OwOMux"` OR (`OWO_MUX_SOCKET` is set and socket exists and `command -v owo-mux` succeeds): call `owo-mux ctl artifact open --title "$title" "$target"` to render HTML artifacts directly in OwO Mux's docked Artifact WebView.
     - If `owo-mux ctl` fails or is absent, fall back transparently to local browser (`open`/`xdg-open`) or remote SSH behavior (`artifact pull <host>` / OSC 8 URL).

---

## 4. Execution Plan & Ticket Dependency Graph

Execute the 5 tickets in this exact order:

```mermaid
flowchart LR
    BK["Brand Kit Locked<br/>(templates & tokens)"] --> H1["HARN-01<br/>Legal, Rebrand & Scrub + CI"]
    H1 --> H2["HARN-02<br/>$OWO_HOME & Compat Shim"]
    H2 --> H3["HARN-03<br/>Agent-Agnostic Skills, 7 Harnesses & Linux"]
    H3 --> H4["HARN-04<br/>Absorb system-tui -> owo-monitor + statusline"]
    H3 --> H5["HARN-05<br/>OwO Mux First-Class Macros & Artifact WebView"]
```

- **`HARN-01` -> `HARN-02` -> `HARN-03`** run strictly sequentially (each touches overlapping docs/rules).
- **`HARN-04`** and **`HARN-05`** can run in parallel once `HARN-03` merges (separate file sets, except minor `ci.yml` / `aliases` coordination - rebase the second onto `main`).
- **GitHub repo rename/archive (human gate):**
  - Rename `constdecimalserrno/const-decimals-harness` -> `OwO-Workshop/owo-harness` (GitHub auto-redirects old clone URLs) and archive `constdecimals9/const-decimals-harness` with a redirect README.
  - After `HARN-04` lands, add a redirect README to `constdecimals9/system-tui` and archive it.

---

## 5. Edge Cases & Gotchas Caught During Audit

1. **Remote `artifact pull` across mixed machines:** An upgraded laptop (`~/.owo`) running `artifact pull devbox` against a server still on `~/context` will fail if `scp` hardcodes only `.owo/artifacts/latest.html`. `HARN-02` handles this by trying `.owo/artifacts/latest.html` first and falling back to `context/artifacts/latest.html`.
2. **Zip exclude path in `wipe-agent-context`:** `skills/wipe-agent-context/SKILL.md:71` uses `-x 'context/backups/*'`. When `$OWO_HOME` is `~/.owo`, that exclude must compute the `$HOME`-relative path (`.owo/backups/*`) dynamically, otherwise `zip` recursively includes prior backup zips.
3. **Symlinked `$OWO_HOME`:** `skills/wipe-agent-context/SKILL.md:21` stops and asks the human if `~/context` is a symlink. Preserve this guard for `$OWO_HOME`.
4. **Bash 3.2 on macOS:** macOS ships `/bin/bash` 3.2 (`new-chat.sh:32` explicitly notes the `${arr[@]+"${arr[@]}"}` idiom under `set -u`). Every new shell helper (`owo-home.sh`, `macro-helpers.sh`, `test.sh`) must stay Bash 3.2 compatible.
5. **`statusline.py` missing cache directory:** `system-tui/statusline/statusline.py:39-40` opens `CACHE + ".tmp"` without creating its parent directory, silently swallowing `FileNotFoundError` on fresh machines. `HARN-04` fixes this with `os.makedirs(..., exist_ok=True)`.
6. **`system-tui` lock poisoning & partial usage rows:** `main.rs` has 7 `.lock().unwrap()` calls (`:76,77,78,127,212,260,716`) and drops the entire `usage.txt` row when any optional field is blank (`:739-750`). `HARN-04` fixes both to satisfy `RULE-025` and the `tools/system-tui/README.md` contract.
7. **Offline/sandboxed Cargo builds:** Keep `Cargo.lock` committed and run `cargo test --locked` so CI and local dev builds stay reproducible.
