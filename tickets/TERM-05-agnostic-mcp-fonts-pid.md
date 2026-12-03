# TERM-05 — Universal MCP Docs (6+ Clients), Self-Hosted OwO Studio Fonts & Official `pid.codes` USB PID

- **ID:** `TERM-05`
- **Repo:** `OwO-Workshop/owo-hardware`
- **Tier:** `M`
- **Depends On:** `TERM-01`, `TERM-02`

## Goal

Finish public-release polish for **OwO Terminal**, **OwO Studio**, and **OwO Pad**: make `@owo-workshop/mcp` explicitly universal across 6+ MCP clients, eliminate external Google Fonts CDN requests from OwO Studio by self-hosting `Space Grotesk` and `JetBrains Mono` (OFL-1.1), and replace the placeholder USB PID `0x0002` with an officially registered `pid.codes` PID under `VID 0x1209`.

## Exact File Targets

- **Universal MCP Documentation & Package Metadata:**
  - `host/mcp/package.json:4` — update `description` from `"One-line Claude Mini MCP server..."` to `"Agent-agnostic MCP server bridging AI coding sessions to OwO Terminal S1-Audio (V3) over the open USB Wire Protocol v1"`.
  - `host/mcp/README.md:1-55` — replace `"1-Line Claude Install"` framing with universal MCP setup sections covering at least **6 MCP clients**:
    1. **Claude Code** (`claude mcp add owo-terminal -- ...`)
    2. **Antigravity (`agy`)** (MCP server config JSON)
    3. **OpenAI Codex CLI** (`~/.codex/config.toml` `[mcp_servers.owo-terminal]`)
    4. **OpenCode** (`opencode.json` `mcp.owo-terminal`)
    5. **Cursor** (`.cursor/mcp.json`)
    6. **Windsurf / Zed / Goose** (standard stdio MCP entry)
  - `docs/adr/0004-github-pages-webserial-and-mini-mcp.md` & root `README.md` — ensure MCP copy is agent-agnostic.
- **Self-Hosted Fonts in OwO Studio (`host/web/`):**
  - `host/web/public/fonts/` *(create)* — commit subsetted OFL-1.1 `.woff2` files for `Space Grotesk` (`400`, `500`, `600`, `700`) and `JetBrains Mono` (`400`, `500`, `600`) + `OFL-1.1.txt` attribution file (matching `owo-brand-kit/tokens/tokens.json:148-166`).
  - `host/web/index.html:16-21` — remove `<link rel="preconnect" href="https://fonts.googleapis.com" />`, `<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />`, and the Google Fonts stylesheet `<link>`.
  - `host/web/src/styles.css:1-18` — declare `@font-face` rules loading `./fonts/*.woff2` with `font-display: swap`; align `--danger` (`#FF6A5C`) and `--ok` (`#56D364`) with `owo-brand-kit/tokens/tokens.json`.
  - `host/web/tests/web.test.ts` — add a test asserting `index.html` contains zero `fonts.googleapis.com` or `fonts.gstatic.com` URLs and all referenced local `.woff2` font files exist.
- **Official `pid.codes` USB PID for OwO Pad (replacing placeholder `0x0002`):**
  - **External step (requires GitHub PR by `constdecimalserrno`):** Open a PR to `https://github.com/pidcodes/pidcodes.github.com` registering **OwO Pad** (`OwO-Workshop/owo-hardware`, open-source hardware + firmware) under `VID 0x1209`.
  - Once merged and assigned `0xXXXX`, atomically replace `0x0002` across:
    - `firmware/owo-pad/keyboards/owo_pad/keyboard.json:10` (`"pid": "0xXXXX"`)
    - `firmware/owo-pad/keyboards/owo_pad/keymaps/vial/vial.json:4` (`"productId": "0xXXXX"`)
    - `firmware/owo-pad/README.md:72` (remove `"placeholder until pid.codes registration"`)
    - `host/protocol/src/constants.ts` & `host/web/src/pad-controller.ts` (update WebHID/PID constants if present)
    - `docs/SPEC.md` & `docs/PROTOCOL.md`
  - Add a guard in `firmware/owo-pad/tests/validate_qmk_vial_json.py` rejecting placeholder `"0x0002"` once the official PID is locked.

## Acceptance Criteria

- [ ] `host/mcp/package.json` and `host/mcp/README.md` are 100% agent-agnostic and include copy-paste install instructions for 6+ MCP clients (Claude Code, Antigravity, Codex CLI, OpenCode, Cursor, Windsurf/Zed/Goose).
- [ ] `host/web/index.html` has zero references to `fonts.googleapis.com` or `fonts.gstatic.com`; `npm --prefix host run build` bundles self-hosted `Space Grotesk` and `JetBrains Mono` `.woff2` files cleanly for offline GitHub Pages use.
- [ ] `pid.codes` PR is merged and the official `0xXXXX` PID replaces `0x0002` in `keyboard.json`, `vial.json`, `firmware/owo-pad/README.md`, host constants, and specs (`validate_qmk_vial_json.py` verifies `keyboard.json` and `vial.json` match and are not `0x0002`).
- [ ] All firmware, QMK/Vial, and host CI suites pass.

## Verification Commands

```bash
grep -rnE "fonts\.googleapis|fonts\.gstatic" host/web/ || true
grep -rn "0x0002" firmware/owo-pad/ host/ docs/ || true
make -C firmware/owo-pad test
npm --prefix host run ci
```
