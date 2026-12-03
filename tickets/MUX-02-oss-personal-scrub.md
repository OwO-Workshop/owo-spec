# MUX-02 — Open-Source Personal Defaults & Private Workflow Scrub

- **ID:** `MUX-02`
- **Repo:** `OwO-Workshop/owo-mux` (migrated from `code-buddy`)
- **Tier:** `M`
- **Depends On:** `MUX-01`

## Goal

Remove all personal workstation defaults, private drive mounts, and two-Mac assumptions (`/Volumes/Tabletop/.tmp`, `~/Documents/Countertop`, `mbp`, `MacBook Pro`, `mini`, `ssh mini`) from production code, scripts, docs, tests, and benchmarks so any contributor or end user gets clean, neutral open-source defaults out of the box.

## Exact File Targets

- `crates/code-buddy-app/src/file_drop.rs:15-16,249-270` — delete `DEFAULT_TABLETOP_TMP_DIR = "/Volumes/Tabletop/.tmp"` and the `if [ -d '/Volumes/Tabletop/.tmp' ]` remote shell branch; default remote staging strictly to `${TMPDIR:-/tmp}/<drop-subdir>` unless `[hosts.<id>].drop_staging_dir` is explicitly configured.
- `crates/code-buddy-core/src/host_config.rs:11-14,98,173,310-311,462` — change `DEFAULT_LOCAL_HOST_ID` from `"mbp"` to `"local"` and `DEFAULT_LOCAL_HOST_LABEL` from `"MacBook Pro"` to `"Local"`; neutralize doc comments.
- `crates/code-buddy-core/src/tickets.rs:13-14` — change `DEFAULT_DISPATCH_HOST` from `"mini"` to `"local"`.
- `crates/code-buddy-core/src/power.rs:342-379` — replace `"MacBook lid"`, `"MacBook Pro lid"`, `"such as mini"`, and `"for example ssh mini"` in `build_keep_alive_summary` with neutral copy (`"laptop lid"`, `"a remote SSH Host"`).
- `crates/code-buddy-core/src/domain.rs:3,28,30` & `crates/code-buddy-core/src/session_persistence.rs:35` — neutralize `mbp` / `MacBook Pro` / `mini` doc comments to `local` / `devbox`.
- `scripts/ship.sh:2-3,99-107,191` — remove `/Volumes/Tabletop` mount requirement and `mini`/`mbp`/`update-mbp.sh` references; default `TMPDIR` to `${TMPDIR:-/tmp}` (respecting optional override env var).
- `scripts/update-mbp.sh` — remove private `mini:/Volumes/Tabletop/...` -> `~/Documents/Countertop/...` script from the public repo (or replace with generic `scripts/update-from-remote.sh` requiring explicit `--source` and defaulting `--dest` to `~/.local/share/owo-mux`).
- `scripts/mini-aqua-tmux-bootstrap.sh` -> rename to `scripts/macos-aqua-tmux-bootstrap.sh` — remove `mini` and `/Volumes/Tabletop` defaults at lines `14-16,98-99,121`; require explicit `<ssh-alias>` and default check dir to `$HOME`.
- `scripts/restore-sessions.sh:27` — change default local host from `"mbp"` to `"local"`.
- `scripts/bench-runtime-macos.sh:15,73-80` & `scripts/test-ship-and-update.sh:5-9` — replace `/Volumes/Tabletop/.tmp` defaults/guards with `${TMPDIR:-/tmp}`.
- `docs/remote-mini-host.md` -> rename to `docs/remote-ssh-hosts.md` — replace `mbp`, `mini`, `Mac Mini`, `MacBook Pro`, and `/Volumes/Tabletop/Office` with neutral `local` / `devbox` / `~/projects` examples.
- `AGENTS.md:3,27`, `README.md`, `GLOSSARY.md` — remove `mbp`/`mini`/`Tabletop` references.
- `crates/code-buddy-app/tests/{file_drop,gh_tickets,remote_tmux,backends}.rs`, `crates/code-buddy-app/benches/buddy_sprites_bench.rs`, `crates/code-buddy-core/tests/{host_config,tickets,power}.rs` — update unit/integration tests and benchmarks for new neutral defaults (`"local"`, `"Local"`, `"devbox"`, `"/workspace/..."`).

## Acceptance Criteria

- [ ] `DEFAULT_TABLETOP_TMP_DIR` is deleted; `build_remote_staging_script(_, None)` uses `${TMPDIR:-/tmp}` cleanly and still honors explicit `drop_staging_dir`.
- [ ] Default local host is `HostId::new("local")` with label `"Local"`; `DEFAULT_DISPATCH_HOST` is `"local"`.
- [ ] `power.rs` UI warnings and remote persistence notes contain zero references to `mini`, `ssh mini`, or `MacBook Pro`.
- [ ] All shell scripts run cleanly on a fresh macOS machine without `/Volumes/Tabletop` or `~/Documents/Countertop`.
- [ ] `grep -rnE "/Volumes/Tabletop|Countertop|update-mbp|ssh mini|\"mbp\"|\"mini\"" crates/ scripts/ docs/ README.md AGENTS.md` returns zero matches.
- [ ] All tests, clippy lints, comment-ceiling checks, and script tests pass.

## Verification Commands

```bash
grep -rnE "/Volumes/Tabletop|Countertop|update-mbp|ssh mini" crates/ scripts/ docs/ README.md AGENTS.md || true
./scripts/ci.sh check
bash -n scripts/*.sh
./scripts/test-ship-and-update.sh
```
