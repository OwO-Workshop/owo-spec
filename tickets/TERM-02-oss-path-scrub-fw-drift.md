# TERM-02 — Open-Source Path Scrub, Root `.gitignore` & `ADR-0012` Firmware Drift Audit

- **ID:** `TERM-02`
- **Repo:** `OwO-Workshop/owo-hardware`
- **Tier:** `M`
- **Depends On:** `TERM-01`

## Goal

Scrub all hardcoded local machine paths (`/Users/constdecimalserrno/Documents/Tabletop/Office/uwu-terminal` and `/Volumes/Tabletop/.tmp/uwu-terminal`) and legacy `uwu-terminal` repo references across hardware scripts and docs, add a root `.gitignore` removing `__pycache__` artifacts, and verify `ADR-0012` resistive pogo dock-detect sync across firmware and docs.

## Exact File Targets

- **Hardcoded path scrub (34 files currently match `/Users/constdecimalserrno/Documents/Tabletop/Office/uwu-terminal`):**
  - `hardware/blowout/*/build_blowout.py` (`r01-cyberdeck-wedge-pro`, `r01-lego-wedge-pro`, `r02-slim-pedestal-pro`, `s01-final`, etc.)
  - `hardware/buildable/*/build_render.py` (`r01-*`, `r02-*`, `r03-*`, etc.)
  - Remaining Blender/ECAD Python scripts under `hardware/` returned by `grep -rl "/Users/constdecimalserrno/Documents/Tabletop/Office/uwu-terminal"`.
  - Replace hardcoded `REPO_ROOT = "/Users/constdecimalserrno/Documents/Tabletop/Office/uwu-terminal"` with `REPO_ROOT = str(Path(__file__).resolve().parents[N])` (exact parent depth per file).
  - Replace hardcoded `TMP_DIR = "/Volumes/Tabletop/.tmp/uwu-terminal/..."` and `HAND_BLEND = "/Volumes/Tabletop/.tmp/uwu-terminal/assets/..."` with `os.environ.get("OWO_TMP_DIR", tempfile.gettempdir())` and `os.environ.get("OWO_ASSET_DIR", ...)` helpers.
- **Legacy `uwu-terminal` slug scrub (193 hits across repo):**
  - Update repo-slug/path strings `uwu-terminal` -> `owo-terminal` in `hardware/**/*.py` and `docs/**/*.md` (e.g., `docs/mockups/00-wooting-uwu-stealth-reference/NOTES.md:12`).
  - **Do NOT touch** intentional references to the third-party **Wooting UwU** keypad or locked Wire Protocol v1 enum token `uwu_match` in `docs/PROTOCOL.md` / `host/protocol/`.
- **Root `.gitignore` & `__pycache__` cleanup:**
  - `.gitignore` *(create at repo root)* — ignore `__pycache__/`, `*.py[cod]`, `.DS_Store`, `node_modules/`, `firmware/build_host/`, `firmware/owo-pad/build_host/`, `host/helper-macos/.build/`, `*.blend1`.
  - Remove `hardware/ecad/libraries/__pycache__/` and `hardware/ecad/owo-terminal/__pycache__/` (and untrack with `git rm -r --cached` if tracked).
- **`ADR-0012` dock-detect ADC verification (edge case caught on `main`):**
  - **Note:** Commit `66369ba` (`feat(firmware): sync Terminal V3 pinout & resistive POGO_DOCK_ID to ADR-0012 (#46)`) ALREADY updated `firmware/main/app_main.c` and `firmware/components/owo_drivers/src/pogo_dock_drv.c` to GPIO5 ADC median-of-3 dock detection. **Do NOT overwrite `app_main.c:32`** (which is now `rt_now_ms`).
  - Audit remaining firmware comments/docs for stale pre-`ADR-0012` `DRV5032` Hall-sensor dock-detect claims (e.g., `docs/adr/0004-github-pages-webserial-and-mini-mcp.md:14` still mentions `DRV5032 Hall event` — add a brief `[Superseded by ADR-0012: resistive POGO_DOCK_ID]` note or update live specs).

## Acceptance Criteria

- [ ] `grep -rl "/Users/constdecimalserrno/Documents/Tabletop" hardware/ firmware/ host/ docs/ README.md AGENTS.md` returns **0 files**.
- [ ] `grep -rn "uwu-terminal" hardware/ firmware/ host/ docs/ README.md AGENTS.md` returns **0 matches** (while keeping legitimate Wooting UwU references intact).
- [ ] Root `.gitignore` exists and `find . -name "__pycache__" -not -path './.git/*' -not -path '*/node_modules/*'` returns **0 directories**.
- [ ] Python syntax check (`python3 -m py_compile`) passes on every edited script under `hardware/`.
- [ ] `firmware/main/app_main.c` and `pogo_dock_drv.c` remain synced to `ADR-0012` (`66369ba`), stale `DRV5032` Hall-sensor doc drift is noted/cleaned, and `make -C firmware test` passes on both `terminal_v3` and `waveshare_241`.

## Verification Commands

```bash
grep -rnE "/Users/constdecimalserrno/Documents/Tabletop|/Volumes/Tabletop|uwu-terminal" \
  hardware/ firmware/ host/ docs/ README.md AGENTS.md --exclude-dir=node_modules --exclude-dir=dist || true
find . -name "__pycache__" -not -path './.git/*' -not -path '*/node_modules/*'
find hardware -name "*.py" -print0 | xargs -0 python3 -m py_compile
make -C firmware test
make -C firmware/owo-pad test
npm --prefix host run ci
```
