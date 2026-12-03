# TERM-03 — Absorb `3-key-claude` into `host/helper-macos/` as OwO Helper + OwO Mux-First Hop + Archive Old Repo

- **ID:** `TERM-03`
- **Repo:** `OwO-Workshop/owo-hardware` (+ archive redirect PR in `constdecimalserrno/3-key-claude`)
- **Tier:** `L`
- **Depends On:** `TERM-01`, `TERM-02`

## Goal

Fold `constdecimalserrno/3-key-claude` into `OwO-Workshop/owo-hardware` at `host/helper-macos/` as **OwO Helper** (`OwO Helper.app`), reconcile `ADR-0004` with a new `ADR-0013`, make **Hop** (`F13`) target `owo-mux ctl` (`next-attention` / `cycle next`) first with iTerm2/Ghostty fallback, replace `new-claude-session.sh` with agent-agnostic `new-agent-session.sh`, auto-migrate `~/.config/uwu/` -> `~/.config/owo/`, retire `3-key Claude.app`, and archive the old `3-key-claude` repo with a redirect README.

## Exact File Targets

- **Architecture Decision Record:**
  - `docs/adr/0013-owo-helper-macos-companion.md` *(create)* — reconciles `ADR-0004`: **OwO Studio** (`host/web/`) remains the zero-install WebSerial/WebHID hardware configurator; **OwO Helper** (`host/helper-macos/`) is an optional macOS menu-bar companion solely for OS-level global hotkeys (`Hop` + `Macros`), `owo-mux` / terminal focusing, and local script execution.
- **OwO Helper macOS App (`host/helper-macos/`, migrated from `3-key-claude`):**
  - `host/helper-macos/Info.plist`:
    - `CFBundleIdentifier`: `dev.constdecimalserrno.owo-helper` (was `dev.constdecimalserrno.uwu`)
    - `CFBundleName`: `OwO Helper` (was `3KC`)
    - `CFBundleDisplayName`: `OwO Helper` (was `3-key Claude`)
    - `CFBundleExecutable`: `OwOHelper` (was `3KeyClaude`)
    - `NSAppleEventsUsageDescription`: update copy to name OwO Mux, iTerm2, Ghostty, and agent-agnostic script macros.
  - `host/helper-macos/install.sh`:
    - `ID=dev.constdecimalserrno.owo-helper`, `NAME="OwO Helper"`, `SHORT="OwO Helper"`, `EXE=OwOHelper`, `DMG="$BUILD/OwOHelper.dmg"`, `BUILD="${TMPDIR:-/tmp}/owo-helper-build"`, `ACTIONS="$HOME/.config/owo/actions.json"`, log prefix `owo-helper:`.
    - `migrate()` retires BOTH legacy `UwU Helper.app` AND `3-key Claude.app` (`dev.constdecimalserrno.uwu` in `~/Applications` and `/Applications`, running `--uninstall` + `pkill -x 3KeyClaude` + `tccutil reset` on `dev.constdecimalserrno.uwu`).
  - `host/helper-macos/src/core.swift`:
    - Extend `World` with `owoMuxLive: Bool` and `owoMuxHasAttention: Bool` (default `false`).
    - Extend `Effect` with `.owoMuxNextAttention` and `.owoMuxCycleNext`.
    - Update `cycle(_ world: World)`: when `world.owoMuxLive` is `true`, return `.owoMuxNextAttention` if `world.owoMuxHasAttention` else `.owoMuxCycleNext`; otherwise fall back cleanly to iTerm2 / Ghostty AppleScript cycle.
    - Update missing-file messages to `~/.config/owo/actions.json`.
  - `host/helper-macos/src/main.swift`:
    - Config folder `~/.config/owo`, `actionsFile = ~/.config/owo/actions.json`, log prefix `owo-helper:`, Carbon HotKey signature `OSType(0x6F77_6F21)` (`"owo!"`).
    - **Auto-migrate `~/.config/uwu/` -> `~/.config/owo/`** on first launch if `~/.config/owo/actions.json` does not exist and `~/.config/uwu/actions.json` exists (non-destructive copy; rewrite unmodified `"examples/new-claude-session.sh"` -> `"examples/new-agent-session.sh"`).
    - **Retire running `dev.constdecimalserrno.uwu`** on startup (terminate old `3-key Claude` / `UwU Helper` instance so hotkeys do not collide across the Bundle ID change).
    - **Live `owo-mux` probe & dispatch:** Probe `~/Library/Application Support/owo-mux/control.sock` non-blockingly (`<= 500 ms` timeout) using `owo-mux ctl` (or direct Unix socket JSON-RPC): execute `owo-mux ctl sessions next-attention` (falling back to `owo-mux ctl sessions cycle next` when no session needs attention).
  - `host/helper-macos/src/icon.swift` & `host/helper-macos/src/menubar.swift`:
    - Update app icon (`icon.swift`) and menu-bar template icon (`menubar.swift:182-206`) from the old **UwU** face (`U` eyes) to the **OwO** face (`O` eyes + `w` mouth) on `#101113` anodized black with `#C8A86B` satin brass detail (`tokens/tokens.json`), keeping menu-bar icon a crisp monochrome `isTemplate = true` image.
    - Replace all `3KC` / `3-key Claude` / `~/.config/uwu` UI labels with `OwO Helper` / `~/.config/owo`.
  - `host/helper-macos/src/setup.swift` — update window title, copy, and bundle references to `OwO Helper` (Step 2 keypad branching lands in `TERM-04`).
  - `host/helper-macos/actions.json` — point Macro 1 to `"examples/new-agent-session.sh"`.
  - `host/helper-macos/examples/`:
    - `new-agent-session.sh` *(replaces `new-claude-session.sh`)* — honors `$AGENT_CMD` (auto-detecting installed `claude`/`codex`/`agy`/`opencode`/`goose`/`aider` -> `$SHELL`); targets `owo-mux ctl sessions create --cwd "$FOLDER" --program "$AGENT_CMD"` first when `control.sock` is live, else falls back to iTerm2 / Ghostty / Apple Terminal.
    - `scratch-agent.sh` *(replaces `scratch-claude.sh`)* — creates `~/scratch/<timestamp>` and execs `new-agent-session.sh`.
    - `new-agent-session.applescript` *(replaces `new-claude-session.applescript`)* — parameterizes `property agentCommand : "claude"`.
    - `open-project.sh` — carry over cleanly.
  - `host/helper-macos/tests/tests.swift` — update default Action 1 test to `examples/new-agent-session.sh` + add unit tests for OwO Mux-first Hop (`owoMuxLive` + `owoMuxHasAttention` true/false + fallback to iTerm2/Ghostty when `owoMuxLive == false`).
  - `host/helper-macos/README.md` & root `README.md` — document OwO Helper build, install, DMG, and optional relationship to OwO Studio.
- **Archive `constdecimalserrno/3-key-claude` (separate follow-up PR/step after `TERM-03` + `TERM-04` merge):**
  - Replace `3-key-claude/README.md` with a clear deprecation & redirect notice pointing to `https://github.com/OwO-Workshop/owo-hardware/tree/main/host/helper-macos`, then archive the GitHub repository.

## Acceptance Criteria

- [ ] `docs/adr/0013-owo-helper-macos-companion.md` cleanly reconciles `ADR-0004`.
- [ ] `./host/helper-macos/install.sh build` produces `OwO Helper.app` (`OwOHelper`, Bundle ID `dev.constdecimalserrno.owo-helper`, OwO face icon) and `./host/helper-macos/install.sh test` passes all unit tests.
- [ ] Pure `core.swift` tests prove Hop routes to `.owoMuxNextAttention` / `.owoMuxCycleNext` whenever `owoMuxLive == true` and falls back to iTerm2/Ghostty when `owoMuxLive == false`.
- [ ] First launch auto-migrates `~/.config/uwu/actions.json` -> `~/.config/owo/actions.json` non-destructively and retires any running `dev.constdecimalserrno.uwu` process.
- [ ] `examples/new-agent-session.sh` works with any `$AGENT_CMD` and targets `owo-mux ctl` first when live.
- [ ] `3-key-claude` archive redirect README is prepared and queued for repo archival once `TERM-04` merges.

## Verification Commands

```bash
./host/helper-macos/install.sh test
./host/helper-macos/install.sh build
bash -n host/helper-macos/install.sh host/helper-macos/examples/*.sh
grep -rnE "3-key Claude|3KeyClaude|dev\.constdecimalserrno\.uwu|new-claude-session" host/helper-macos/src/ host/helper-macos/Info.plist host/helper-macos/actions.json | grep -v -E "migrate|legacy|retire" || true
```
