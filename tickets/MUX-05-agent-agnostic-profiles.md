# MUX-05 — Agent-Agnostic Dispatch Profiles (`[agents.*]` in `mux.toml`)

- **ID:** `MUX-05`
- **Repo:** `OwO-Workshop/owo-mux`
- **Tier:** `M`
- **Depends On:** `MUX-03`

## Goal

Make **OwO Mux** genuinely agent-agnostic by moving hardcoded dispatch presets, prompt CLI flags, parent-env scrubs, and footer telemetry keywords into a declarative `[agents.<id>]` configuration registry in `~/.config/owo/mux.toml` with built-in profiles for `agy`, `claude`, `codex`, `opencode`, `goose`, `crush`, `aider`, and `zsh`.

## Exact File Targets

- `crates/owo-mux-core/src/agents.rs` *(create)* & `crates/owo-mux-core/src/lib.rs`:
  - Define `AgentProfile`:
    - `id: String` (e.g., `"claude"`, `"codex"`, `"agy"`, `"opencode"`, `"goose"`, `"crush"`, `"aider"`, `"zsh"`)
    - `command: String` (executable name or path, validated with `is_valid_agent_command`)
    - `prompt_args: Vec<String>` (e.g., `["-i", "{prompt}"]` for `agy`, `["{prompt}"]` for `claude`/`codex`, `["--message", "{prompt}"]` for `aider`, `[]` for `zsh`)
    - `scrub_env: Vec<String>` (per-agent parent env vars to unset, e.g., `["CLAUDECODE"]` for `claude`)
    - `telemetry_keywords: Vec<String>` (extra footer statusline keywords merged into `telemetry.rs`)
  - Define `AgentRegistry` seeded with all 8 built-in profiles (`agy`, `claude`, `codex`, `opencode`, `goose`, `crush`, `aider`, `zsh`), merged with `[agents.<id>]` tables from `~/.config/owo/mux.toml` (user overrides/additions win; unknown keys fail loudly per `PROG-075`).
  - Provide pure `resolve_default_agent(configured: Option<&str>, installed_on_path: &[&str]) -> String` that picks configured `[dispatch].default_agent` if set, otherwise first installed built-in agent, falling back to `"zsh"`.
- `crates/owo-mux-core/src/tickets.rs:16-17,442,468-650,1160-1172`:
  - Replace hardcoded `DEFAULT_DISPATCH_AGENT = "agy"` with neutral fallback (`"zsh"` or resolved profile).
  - Replace hardcoded `match binary_name { "agy" => ... }` in `build_agent_invocation` with `AgentRegistry::build_invocation(agent_id_or_cmd, initial_prompt)`.
  - Ensure `parse_tickets_config` ignores `[agents.*]` tables cleanly (or shares a unified `mux.toml` parser).
- `crates/owo-mux-app/src/panels/tickets.rs:16,265,843` — remove `const DISPATCH_AGENT_PRESETS: [&str; 4] = ["agy", "claude", "codex", "zsh"];`; populate launcher agent pills dynamically from `AgentRegistry` (highlighting installed/configured agents).
- `crates/owo-mux-app/src/local_pty.rs:53-59` — split `SCRUBBED_PARENT_ENV_VARS` into universal base vars (`TMUX`, `TMUX_PANE`, `TERM_PROGRAM_VERSION`, `ITERM_SESSION_ID`) plus union of configured `AgentProfile::scrub_env` entries so nested launches of any agent stay clean without hardcoding Claude in the PTY layer.
- `crates/owo-mux-core/src/telemetry.rs:19-34` — expand `STATUSLINE_KEYWORDS` (or accept profile keywords) to recognize `opencode`, `goose`, `crush`, `aider` in addition to `claude`, `codex`, `agy`.
- `crates/owo-mux-app/src/control_socket.rs:147` & `crates/owo-mux-core/src/control.rs:1126,1159,4687,4723` — update CLI usage & MCP tool schema descriptions to reference any configured `[agents.*]` profile rather than only `agy|claude|codex`.
- `crates/owo-mux-core/tests/agents.rs` *(create)* & update `crates/owo-mux-core/tests/tickets.rs`, `crates/owo-mux-app/tests/gh_tickets.rs`, `crates/owo-mux-app/tests/control_socket.rs`.

## Acceptance Criteria

- [ ] Built-in `AgentRegistry` ships validated defaults for all 8 profiles: `agy`, `claude`, `codex`, `opencode`, `goose`, `crush`, `aider`, and `zsh`.
- [ ] Users can define a brand-new custom agent `[agents.mybot]` in `~/.config/owo/mux.toml` (with `command`, `prompt_args`, `scrub_env`, `telemetry_keywords`) and dispatch tickets with `--agent mybot` or the Tickets Panel launcher without recompiling.
- [ ] Invalid `[agents.<id>]` keys or empty commands fail config validation loudly with line numbers (`PROG-075`).
- [ ] `local_pty.rs` applies base env scrubs plus configured profile `scrub_env` entries.
- [ ] `panels/tickets.rs` contains zero hardcoded `DISPATCH_AGENT_PRESETS` arrays.
- [ ] All unit/integration tests and `./scripts/ci.sh check` pass (including updating `scripts/comment-ceiling.json` if new Rust files are added).

## Verification Commands

```bash
cargo test --workspace -- agents
cargo test --workspace -- tickets
./scripts/ci.sh check
```
