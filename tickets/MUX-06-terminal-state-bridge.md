# MUX-06 — Optional OwO Terminal Hardware State Bridge

- **ID:** `MUX-06`
- **Repo:** `OwO-Workshop/owo-mux`
- **Tier:** `L`
- **Depends On:** `MUX-03`, `MUX-05`

## Goal

Add a strictly opt-in, zero-overhead-when-disabled hardware bridge that mirrors aggregated **OwO Mux** session state (`idle` / `thinking` / `working` / `happy` / `alert` / `sleeping`) onto a connected **OwO Terminal S1-Audio (V3)** (AMOLED avatar + subtitle, paired Foley cues, and coplanar SK6812MINI-E RGB glow) over the open USB Wire Protocol v1.

## Exact File Targets

- `crates/owo-mux-core/src/terminal_bridge.rs` *(create)* & `crates/owo-mux-core/src/lib.rs`:
  - Define `TerminalBridgeConfig` parsed from optional `[terminal_bridge]` in `~/.config/owo/mux.toml`:
    - `enabled: bool` (default `false`)
    - `serial_port: Option<String>` (auto-discover Espressif native USB CDC `VID 0x303A` when `None`, never touching CP2102N `0x10C4` Port 3!)
    - `foley_enabled: bool` (default `true`)
    - `rgb_sync: bool` (default `true`)
    - `sleep_after_secs: u64` (default `600`)
  - Define pure state-aggregation & edge-deduplication function `derive_terminal_bridge_state(sessions: &[Session], active_id: Option<SessionId>, now_ms: u64, prev: &TerminalBridgeSnapshot) -> Option<TerminalBridgeUpdate>`:
    - Priority order: any `Error` -> `alert` (`tone_alert`, `#FF6A5C`) > any `NeedsAttention` -> `alert` (`chime_soft` / `tone_alert`, `#E3B341`) > active `Running` with recent burst -> `working` (`#E3B341`) > active `Running` in post-Enter grace -> `thinking` (`pulse_think`, `#39C5CF`) > clean `Running -> Stopped` transition -> transient `happy` (`ding_happy`, `#56D364`) > all idle -> `idle` (`#7C5CFF`) > idle > `sleep_after_secs` -> `sleeping` (`whoosh_sleep`, `#282A5C`).
    - Emit compact subtitle (`<= 64` bytes, e.g., `"2 working · 1 needs attention"` or active session title).
    - Deduplicate identical consecutive updates so idle sessions emit `0` USB frames.
  - Define `TerminalBridgePort` trait + in-memory `SimTerminalBridge` behind `#[cfg(any(test, feature = "sim"))]` (`PROG-045`).
  - Include minimal pure-Rust Wire Protocol v1 COBS + CRC-16/CCITT-FALSE frame encoder for `avatar.set`, `foley.play`, and `rgb.set` (matching `owo-terminal/docs/PROTOCOL.md` without pulling external crates into `owo-mux-core`).
- `crates/owo-mux-app/src/terminal_bridge.rs` *(create)* & `crates/owo-mux-app/src/cockpit_shell.rs`:
  - Dedicated low-priority background worker thread (`QOS_CLASS_UTILITY`) reading bounded channel updates from `CockpitShell`, auto-reconnecting silently when OwO Terminal is plugged/unplugged, and never blocking the GPUI UI thread.
  - Zero threads spawned and zero serial probing performed when `[terminal_bridge].enabled = false`.
- `crates/owo-mux-core/tests/terminal_bridge.rs` *(create)* — TDD tests covering state priority, COBS+CRC-16 wire frame parity against `owo-terminal/docs/PROTOCOL.md` test vectors, subtitle 64-byte truncation, deduplication, and `SimTerminalBridge` error recovery.
- `scripts/comment-ceiling.json` — add new `terminal_bridge.rs` files to keep `scripts/check-comments.py` passing.

## Acceptance Criteria

- [ ] Disabled by default (`enabled = false`): zero background threads, zero serial/IOKit calls, and zero idle wakeups added when unconfigured.
- [ ] Pure `derive_terminal_bridge_state` maps all 6 OwO Terminal avatar states (`idle`, `thinking`, `working`, `happy`, `alert`, `sleeping`) with deterministic priority and zero duplicate frames on steady state.
- [ ] COBS + CRC-16/CCITT-FALSE encoder matches `owo-terminal` Wire Protocol v1 test vectors byte-for-byte.
- [ ] Auto-discovery strictly filters Espressif USB CDC (`VID 0x303A`) and skips CP2102N (`VID 0x10C4`) so DTR/RTS auto-reset is never triggered.
- [ ] Unplugging or re-plugging OwO Terminal while OwO Mux is running produces no crashes, no panics, and no main-thread stalls.
- [ ] `./scripts/ci.sh check` and `cargo test -p owo-mux-core --features sim` pass.

## Verification Commands

```bash
cargo test --workspace -- terminal_bridge
cargo test -p owo-mux-core --features sim -- terminal_bridge
./scripts/ci.sh check
```
