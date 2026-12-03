# HARN-05: First-Class `owo-mux` Integration for Macros & Artifact WebView

| Field | Value |
|---|---|
| **ID** | `HARN-05` |
| **Repo** | `OwO-Workshop/owo-harness` |
| **Tier** | Standard |
| **Depends On** | `HARN-02`, `HARN-03` (IPC subcommand flags aligned with `owo-mux` `MUX-*` control socket contract) |
| **Blocks** | None |
| **Branch** | `<handle>/harn-05-owo-mux-macros-artifact-hook` |

---

## Goal

Wire OwO Harness directly into **OwO Mux** (`OwO-Workshop/owo-mux`) as the first-class terminal and artifact host:
1. `tools/macros/macro-helpers.sh` launches new ticket/chat sessions inside **OwO Mux** (`owo-mux ctl`) FIRST, falling back cleanly to iTerm2 -> Ghostty -> Terminal.app (or Linux terminal) when OwO Mux is not running.
2. `tools/artifact/artifact.sh` detects `TERM_PROGRAM=OwOMux` or `OWO_MUX_SOCKET` and opens HTML artifacts directly inside OwO Mux's docked Artifact WebView, falling back transparently to the local browser or remote SSH `artifact pull` when unavailable.

---

## Exact File Targets

- `tools/macros/macro-helpers.sh:52-88` (`open_in_terminal` + new helper `owo_mux_socket_path` / `can_use_owo_mux`)
- `tools/macros/test.sh` (add unit tests for `open_in_terminal` priority order using fake `owo-mux` and fake `osascript` binaries)
- `tools/macros/README.md:20-23,46-48` (document OwO Mux first-class launch priority and `OWO_MACROS_TERMINAL` override)
- `tools/artifact/artifact.sh:105-143` (`open_target` + new helper `open_in_owo_mux`)
- `tools/artifact/test.sh` (add unit tests for `TERM_PROGRAM=OwOMux`, `OWO_MUX_SOCKET`, fallback when `owo-mux ctl` fails, and remote SSH interaction)
- `tools/artifact/README.md:27-47` (document OwO Mux docked Artifact WebView behavior, `TERM_PROGRAM=OwOMux`, and `OWO_MUX_SOCKET`)
- `.github/workflows/ci.yml` (confirm both `tools/macros/test.sh` and `tools/artifact/test.sh` run on macOS and Linux)

---

## Implementation Spec

### 1. Shared OwO Mux Socket Contract

Match the locked OwO Line contract verbatim:
- Default control socket path: `${OWO_MUX_SOCKET:-$HOME/Library/Application Support/owo-mux/control.sock}`
- CLI binary: `owo-mux` (`command -v owo-mux >/dev/null 2>&1`)
- Terminal identity env var set by OwO Mux panes: `TERM_PROGRAM="OwOMux"`

### 2. Macros -> OwO Mux First (`tools/macros/macro-helpers.sh:55-87`)

1. **Test first (`tools/macros/test.sh`):** Write failing tests with a throwaway `$HOME`, fake `$fake_bin/owo-mux`, and fake `$fake_bin/osascript`:
   - When `owo-mux` is on PATH and the control socket exists (`OWO_MUX_SOCKET` or default path), `open_in_terminal "echo hi"` invokes `owo-mux ctl new-session ...` and does NOT call `osascript`.
   - When `owo-mux ctl` exits non-zero (e.g., stale socket), `open_in_terminal` falls back to iTerm2 / Ghostty / Terminal.app via `osascript`.
   - When `OWO_MACROS_TERMINAL=terminal` (or `iterm` / `ghostty`) is set, `owo-mux` is skipped and the requested terminal is used.
   - When `owo-mux` is absent on PATH, existing iTerm2 -> Ghostty -> Terminal.app behavior is unchanged.
2. **Implement in `tools/macros/macro-helpers.sh`:**
   - Check `OWO_MACROS_TERMINAL` override (default `auto`).
   - When `auto` or `owo-mux`: if `command -v owo-mux >/dev/null 2>&1` and `[ -S "$socket_path" ]` (note: check `-S` for live Unix socket, or allow `OWO_MUX_SOCKET` pointing to a test socket/file when `OWO_MUX_CTL_FORCE` or `-e` in tests — best: test with a real Unix socket created via `python3 -c 'import socket...'` so `-S` is genuinely verified!):
     ```bash
     if owo-mux ctl new-session --command "$command_line" >/dev/null 2>&1; then
         return 0
     fi
     ```
   - On failure or when OwO Mux is not active, fall through cleanly to `has_app iTerm` -> `has_app Ghostty` -> `com.apple.Terminal` (macOS).
   - Keep Bash 3.2 compatibility (`set -euo pipefail`, no associative arrays).

### 3. Artifact Helper -> OwO Mux Docked Artifact WebView (`tools/artifact/artifact.sh:105-143`)

1. **Test first (`tools/artifact/test.sh`):** Write failing tests using a fake `owo-mux` binary in `$fake_bin`:
   - **Local HTML inside OwO Mux (`TERM_PROGRAM=OwOMux`, no `ARTIFACT_OPENER`):** calls `owo-mux ctl artifact open --title "$title" "$stored_path"`, does NOT launch local browser, and prints the standard `📄 Artifact - <title>` block.
   - **Local HTML with `OWO_MUX_SOCKET` set (even if `TERM_PROGRAM` is unset/tmux):** calls `owo-mux ctl artifact open --title "$title" "$stored_path"`.
   - **Graceful fallback:** when `TERM_PROGRAM=OwOMux` is set but `owo-mux ctl` exits non-zero (or `owo-mux` is not installed), transparently falls back to `ARTIFACT_OPENER` / `open` / `xdg-open` and still succeeds!
   - **Remote SSH without forwarded `OWO_MUX_SOCKET`:** keeps existing remote behavior (`artifact pull <host>` for HTML, URL block for links), even if `TERM_PROGRAM=OwOMux` leaked over SSH `SendEnv`.
   - **Remote SSH WITH forwarded `OWO_MUX_SOCKET`:** if `-S "$OWO_MUX_SOCKET"` exists and `owo-mux ctl artifact open` succeeds, opens in OwO Mux; otherwise falls back cleanly to `artifact pull <host>`.
   - **URL artifacts:** inside OwO Mux, URLs continue to open via browser or `owo-mux` (HTML files are the primary docked WebView target; pass URLs through local opener / remote OSC 8 unless `owo-mux ctl` explicitly handles URLs, documented clearly in `tools/artifact/README.md`).
2. **Implement in `tools/artifact/artifact.sh`:**
   - Add `open_in_owo_mux()` helper:
     - Active only when `[ -z "${ARTIFACT_OPENER:-}" ]` (so the existing `ARTIFACT_OPENER` test seam and user override always win) AND `command -v owo-mux >/dev/null 2>&1`.
     - For HTML files (`! is_url "$target"`):
       - In a local session with `TERM_PROGRAM="OwOMux"` OR a live `OWO_MUX_SOCKET` (`[ -S "$socket" ]`): attempt `owo-mux ctl artifact open --title "$title" "$target" </dev/null >/dev/null 2>&1`.
       - On exit 0: print the `📄 Artifact - <title>` block (with `owo-mux` or `short_path`) and return 0.
       - On non-zero: fall through without failing, letting the standard local opener (or remote `artifact pull <host>`) handle it.

---

## Edge Cases & Backwards Compatibility

- **Stale `control.sock` after crash:** A leftover socket file can still match `-S` even if `OwO Mux.app` crashed. Because both `macro-helpers.sh` and `artifact.sh` check the exit status of `owo-mux ctl ...` and fall through on non-zero, a stale socket never blocks launching a macro or opening an artifact.
- **Leaked `TERM_PROGRAM=OwOMux` over SSH:** SSH configs sometimes forward `TERM_PROGRAM`. Checking `is_remote_session` first (and requiring a live local/forwarded `OWO_MUX_SOCKET` when remote) prevents `artifact.sh` from trying to open a remote HTML path on a non-existent local OwO Mux instance.
- **Preserving `ARTIFACT_OPENER` seam:** Existing 32+ tests in `tools/artifact/test.sh` set `ARTIFACT_OPENER="$fake_bin/fake-opener"` under `env -i`. Explicitly testing OwO Mux paths WITHOUT `ARTIFACT_OPENER` (and verifying `ARTIFACT_OPENER` still overrides when set) keeps all existing tests deterministic even when run from inside an active OwO Mux session.
- **IPC CLI alignment with `owo-mux`:** Coordinate exact subcommand flags (`owo-mux ctl new-session --command <cmd>` and `owo-mux ctl artifact open --title <title> <path>`) with the corresponding `MUX-*` ticket before merging; keep the command invocation isolated in one helper function per script so any flag tweak is a 1-line edit.

---

## Acceptance Criteria

- [ ] `tools/macros/macro-helpers.sh` tries `owo-mux ctl` FIRST ahead of iTerm2 / Ghostty / Terminal.app and falls back cleanly on missing binary, missing/stale socket, or non-zero exit.
- [ ] `tools/artifact/artifact.sh` detects `TERM_PROGRAM=OwOMux` / live `OWO_MUX_SOCKET` to open HTML artifacts inside OwO Mux's docked Artifact WebView, falling back cleanly to local browser or remote `artifact pull <host>`.
- [ ] `tools/macros/test.sh` verifies `owo-mux` priority, fallback on failure, and `OWO_MACROS_TERMINAL` override using a real temp Unix domain socket.
- [ ] `tools/artifact/test.sh` verifies `TERM_PROGRAM=OwOMux`, `OWO_MUX_SOCKET`, fallback on `owo-mux ctl` failure, and remote SSH safety (no regression on any existing check).
- [ ] `tools/macros/README.md` and `tools/artifact/README.md` document OwO Mux integration, env vars, and fallback behavior.

---

## Verification Commands

```bash
# 1. Run macro and artifact suites (including new OwO Mux + fallback tests)
bash tools/macros/test.sh
bash tools/artifact/test.sh

# 2. Run remaining harness checks
bash tools/lib/test-owo-home.sh
bash tools/statusline/test.sh
bash tools/ticket-close/test.sh
cargo test --manifest-path tools/monitor/Cargo.toml --locked

# 3. Shell syntax check
bash -n tools/macros/macro-helpers.sh tools/macros/test.sh tools/artifact/artifact.sh tools/artifact/test.sh
```
