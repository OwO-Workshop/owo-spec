# The OwO Line — UI Grid, Chrome & Embedded Session Spec

Canonical layout, window chrome, session navigation, and embedded WebView contract for **OwO Mux** and every product surface in **The OwO Line**.

Everything here inherits the hardware-first visual identity in [BRAND-KIT.md](../BRAND-KIT.md) and the shared theme/token definitions in [themes/themes.json](../themes/themes.json) and [ui-kit/owo-ui.css](../ui-kit/owo-ui.css).

> **Design Philosophy — Simple, Clean, Fun · Agent-First Walled Garden:** The entire OwO Line is a cohesive, opinionated **walled-garden ecosystem** built for AI agents to operate — simple, clean, and fun.
> - **Minimal Human Friction:** Human interaction is reduced to **voice dictation (`⌘O` double-tap)**, **2-keystroke context switching (`⌘K` with `s:`/`t:`/`a:`/`>` prefixes, `⌘↑↓`)**, and **approvals**. Every UI view is a calm visualization of what the agent is doing, surfacing concise telemetry (*Last updated*, clickable `OwO Monitor ↗`) in the bottom bars.
> - **100% Customizable Color Slots, Walled-Garden Chrome:** Every distinct visual element has its own configurable color slot in [themes/themes.json](../themes/themes.json) (default: **OwO Brass**). No custom third-party icon packs, no per-app chrome overrides, and **MCP servers MUST NOT alter the look or layout** of OwO Mux or embedded sessions.
> - **Unified Agent & Model Defaults (OwO Control → Config):** Both the **Global OwO Helper** and **coupled session drivers** inherit one canonical **Default Coding Agent / Command** and **Default Model** setting (local model or hosted coding CLI). All terminals (center PTY, coupled Agent Terminal, Global Helper) are pure terminals with no synthetic bottom enter/dictate box.

> **Figma Source of Truth (20 Pages · 68 Frames):** [OwO Ecosystem — Inset Canvas Grid & Cross-Product UI Mockups](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-2) · [Offline Frame Archive](figma/README.md)
> · [01 Before/After/Spec](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-2)
> · [02 Coupled Driver](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-3)
> · [03 Sidebar & Icons](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-4)
> · [04 Manage & Drawers](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-5)
> · [05–15 Product Pages](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-6)
> · [16 Vector Art Buddies & Ambient](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-17)
> · [17 Iconography, Flourishes & Design Rules](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=78-2)
> · [18 Bottom Bar Contexts](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=157-93)
> · [19 Tickets & Kanban Board](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=160-93)
> · [20 Installed Product Dock](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=164-93)

---

## 1. Inset Canvas Grid Architecture

OwO Mux uses a locked **3×3 Inset Canvas Grid** seated on a recessed outer canvas (`--canvas-bg`). Every primary region is an inset card with a `10px` radius and a `1px` border, separated by uniform `8px` gutters.

```css
.grid-inset {
  display: grid;
  grid-template-columns: 268px minmax(0, 1fr) 304px;
  grid-template-rows: 56px minmax(0, 1fr) 26px;
  gap: 8px;
  padding: 8px;
  background: var(--canvas-bg); /* #090A0D (dark) | #E2E8F0 (light) */
}

.card {
  min-width: 0;
  min-height: 0;
  border-radius: 10px;
  border: 1px solid var(--border-subtle);
  background: var(--bg-panel);
  overflow: hidden;
  display: flex;
  flex-direction: column;
}
```

### Grid Schematic

```text
+---------------------------------------------------------------------------------+
| Canvas: --canvas-bg (#090A0D dark / #E2E8F0 light), padding: 8px, gap: 8px      |
|                                                                                 |
|  268px                  minmax(0, 1fr)                     304px                |
| +--------------------+ +--------------------------------+ +-------------------+ |
| | Row 1 (56px)       | | Row 1 (56px)                   | | Row 1 (56px)      | |
| | Brand Card         | | Live Ambient Bar               | | Right Drawer      | |
| | OwO Mux (no dots)  | | (canvas only, 2px accent bar)  | | 4-up Plugin Tiles | |
| +--------------------+ +--------------------------------+ +-------------------+ |
| +--------------------+ +--------------------------------+ +-------------------+ |
| | Row 2 (1fr)        | | Row 2 (1fr)                    | | Row 2 (1fr)       | |
| | --sidebar-border   | | --accent-border                | | --purple-border   | |
| |--------------------| |--------------------------------| |-------------------| |
| | 40px Sub-Bar       | | 40px Sub-Bar                   | | 40px Sub-Bar      | |
| | ◈ Sessions      +  | | ◆ <Session>       [↗ ↻ × | ∅] | | ✦ OwO Helper    + | |
| |--------------------| |--------------------------------| |-------------------| |
| | Unified Sessions   | | Active Session Viewport        | | OwO Helper        | |
| | (Treatment A tree) | | (Native PTY or Embedded UI)    | | Stream / Drawer   | |
| +--------------------+ +--------------------------------+ +-------------------+ |
| +--------------------+ +--------------------------------+ +-------------------+ |
| | Row 3 (26px)       | | Row 3 (26px)                   | | Row 3 (26px)      | |
| | [⌘↑↓][⌘N][⌘K][⌘B][⌘R]| Quiet monospace footer         | | Quiet mono footer | |
| +--------------------+ +--------------------------------+ +-------------------+ |
+---------------------------------------------------------------------------------+
```

### Structural Invariants

| Property | Value | Rule |
|---|---|---|
| Columns | `268px \| minmax(0, 1fr) \| 304px` | Fixed navigation and helper rails; fluid center session viewport. |
| Rows | `56px \| minmax(0, 1fr) \| 26px` | Locked top chrome band, fluid workspace band, compact footer/command band. |
| Canvas gap & padding | `8px` / `8px` | Uniform breathing room between all cards and outer window edge. |
| Canvas backdrop | `#090A0D` (dark) / `#E2E8F0` (light) | Sits one step deeper than `--bg-window` so inset cards read clearly. |
| Card radius | `10px` | Applied consistently to all Row 1 and Row 2 cards (`overflow: hidden`). |

---

## 2. Row 1 — 56px Top Cards

All three Row 1 cards are locked to `56px` height and align strictly to the three grid columns.

### Col 1 (`268px`) — Brand Card
- Displays the `24×24px` framed OwO emblem (`border-radius: 6px`, `--bg-surface`, `1px solid var(--accent-border)`) and the `OwO Mux` wordmark (`13px` semibold, `-0.01em` tracking).
- **No macOS stoplights:** Never render red/yellow/green window traffic lights inside the Brand Card. Window controls belong solely to the OS titlebar layer or borderless window hit-region, never duplicated inside card chrome.

### Col 2 (`minmax(0, 1fr)`) — Live Ambient Bar
- Full-bleed live animation surface (`--bg-window` base) reflecting the active agent's 6-state ambient telemetry (`idle`, `thinking`, `working`, `happy`, `alert`, `sleeping`).
- **No text or session-name overlay:** Keep the ambient surface completely clean—never superimpose session titles, badges, or status labels over the animation.
- **Active indicator:** When ambient focus/playback is active (`.ambient-bar.active-ambient::after`), render a crisp `2px` bottom bar in `var(--accent)` spanning the full width of the card.

### Col 3 (`304px`) — Right Drawer Plugin Tiles
- A `4-up` equal-width grid (`grid-template-columns: repeat(4, 1fr)`, `gap: 6px`, `padding: 0 10px`) vertically centered inside the `56px` card.
- Each tile is `30px` tall (`border-radius: 7px`, `1px solid var(--border-subtle)`, `--bg-surface`).
- The active **OwO Helper** tile adopts the helper role tint: `--purple-border`, `--purple-soft`, and `--purple-text`.

---

## 3. Row 2 — Role-Tinted Inset Cards & 40px Mirrored Sub-Bars

Row 2 houses the three primary workspace cards. Each card carries a **role-tinted `1px` border** so the eye can separate navigation, active work, and assistant state at a glance without heavy background color shifts.

### Role-Tinted Card Borders

| Column | Card Role | Border Token | Default Value (OwO Brass) |
|---|---|---|---|
| Col 1 (`268px`) | Sessions Sidebar | `--sidebar-border` | `rgba(141, 180, 255, 0.36)` |
| Col 2 (`1fr`) | Active Session | `--accent-border` | `rgba(200, 168, 107, 0.42)` |
| Col 3 (`304px`) | OwO Helper | `--purple-border` | `rgba(155, 107, 255, 0.44)` |

### Identical 40px Mirrored Sub-Bars

Every Row 2 card begins with an identical `40px` sub-bar (`padding: 0 12px`, `border-bottom: 1px solid var(--border-subtle)`, `--bg-panel` fill) so all three columns share one continuous horizontal baseline. **Zero status dots in Row 2 sub-bar headers:** never render green/red status dots next to Col 2 (`◆ <Session>`) or Col 3 (`✦ OwO Helper`, `Agent Terminal`, `Dictation`) titles — live state is already visible directly in the open pane.

| Column | Left Slot (Glyph + Title) | Right Slot (Actions) | Rule |
|---|---|---|---|
| **Col 1 — Sessions** | `◈ Sessions` (`--accent` glyph) | `+` (new session) | Compact `24px` button (`6px` radius). **No `Manage` button** — open Manage (Workspaces, Commands, History) via `⌘K`. |
| **Col 2 — Active Session** | `◆ <Session>` (no status dot) | **View / WebView sessions:** `↗` (pop out) · `↻` (reload) · `×` (close)<br>**Native PTY terminals:** *empty* | Never render `↗ ↻ ×` on native PTY terminal sessions, and never render a status dot next to the title. Terminals close via PTY exit or `⌘W`/sidebar actions; reload/pop-out do not apply. |
| **Col 3 — OwO Helper / Coupled Driver / Dictation** | `✦ OwO Helper` (`--purple` glyph) / `Agent Terminal` / `Dictation` (no status dot) | `+` (new thread on Global Helper) | Uses `--purple` / `--purple-soft` accents for Global Helper & Utility Drawers, or `--accent` Brass for Coupled `Agent Terminal`. **No status dot** and **no `Open Control` button** — open OwO Control via `⌘K` (or the Installed Product Dock). |

---

## 4. Unified Sessions List & Treatment A

### Unified Sessions Model
There is **no separate "Surfaces" section**. Native PTY terminals, 3D model viewers, artifacts, and every embedded OwO product WebView (`owo ui <product>`) are first-class **Sessions** inside the single `◈ Sessions` tree.

### Treatment A Anatomy (Locked Default)

Treatment A pairs collapsible folders, a `1px` vertical tree rail, and `OwO Buddy` sprites with a `13×13px` corner kind pip so users can identify *who* (which Buddy/agent) and *what* (which tool/product kind) in one glance.

```text
▾ OwO-Workshop                                4
  │  +------+
  │  | [B]  |  owo-mux                         ●
  │  |   >_ |  main · claude · 12m
  │  +------+
  │  +------+
  │  | [B]  |  OwO Print — H2C                 ●
  │  |   Pr |  bed 60°C · layer 42/180
  │  +------+
```

| Element | Spec |
|---|---|
| **Folder Header** | `display: flex; align-items: center; gap: 6px; padding: 5px 7px; border-radius: 6px;` — `10px` chevron (`▾` / `▸`), `11.5px` semibold `--text-secondary` label, right-aligned monospace count (`10px`, `--text-muted`). |
| **Tree Rail** | `margin-left: 11px; padding-left: 9px; border-left: 1px solid var(--border-subtle); gap: 3px;` — aligns directly under the folder chevron. |
| **Session Row** | `padding: 6px 8px; border-radius: 8px; gap: 9px; border: 1px solid transparent;` — active state applies `background: var(--accent-soft); border-color: var(--accent-border);`. |
| **Buddy Icon Container** | `30×30px`, `border-radius: 7px`, `background: var(--bg-surface)`, `border: 1px solid var(--border-subtle)`, `position: relative`, hosts the `IconPackId::OwOStandard` Buddy sprite. |
| **Corner Kind Pip** | `13×13px`, `position: absolute; right: -3px; bottom: -3px; border-radius: 4px; background: var(--bg-panel); border: 1px solid var(--border-subtle); font: 700 8px/1 var(--mono);` — displays the 1–2 char kind glyph (`>_`, `3D`, `◫`, `⚙`, etc.). |
| **Status & Metadata** | `12px` semibold title (`--text-primary`, single-line ellipsis) paired with a `6px` semantic status dot (`--status-running`, `--status-attention`, `--status-stopped`, `--status-error`) and a compact `10.5px` `--text-muted` metadata line. |

---

## 5. Row 3 — Command Bar & Quiet Footers

Row 3 is locked to `26px` height across all three columns.

### Col 1 (`268px`) — Full-Width 5-Column Command Bar
- Sits **underneath** the Sessions card in Row 3, flush with the `268px` column width.
- Uses an equal 5-column grid (`grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 5px;`).
- Each button is `24px` tall, `border-radius: 6px`, `1px solid var(--border-subtle)`, `--bg-panel`, `10.5px` monospace (`--text-muted`, highlighted state uses `--accent` + `--accent-soft` + `--accent-border`).

| Slot | Shortcut | Action |
|---|---|---|
| 1 | `⌘↑↓` | Cycle active session up/down |
| 2 | `⌘N` | New session |
| 3 | `⌘K` | Command palette / quick jump |
| 4 | `⌘B` | Toggle Sessions sidebar |
| 5 | `⌘R` | Reload active view session / refresh |

### Col 2 (`1fr`) & Col 3 (`304px`) — Quiet Monospace Footers
- Borderless, low-contrast `10.5px` monospace telemetry strips (`--text-muted`) aligned to the `26px` row.
- **Col 2 (Session footer):** Passive session context (e.g., host/transport, shell or `owo-ui://` socket, git branch, dimensions).
- **Col 3 (Helper footer):** Passive helper status (e.g., model/route, MCP connection count, approval gate state).
- Never place primary CTAs or competing borders in Row 3 footers.

---

## 6. Embedded Product Chrome Contract (`[data-owo-embedded="true"]`)

When OwO Mux hosts any OwO product inside a Session (`WKWebView` over `owo-ui://` -> `0600` `AF_UNIX` socket), it injects `data-owo-embedded="true"` on the document root (`<html>`). Every product UI built on `ui-kit/owo-ui.css` **must** obey four rules:

1. **Hide `.owo-topbar`:** `html[data-owo-embedded="true"] .owo-topbar { display: none; }`. OwO Mux's `40px` Session sub-bar already owns the session title and `↗ ↻ ×` controls (with zero status dot).
2. **Collapse `.owo-sidebar` into a `32px` inline sub-nav strip:** Convert vertical left navigation into a single compact `32px` horizontal tab/segmented strip pinned at the top of the embedded viewport (`border-bottom: 1px solid var(--border-subtle)`, `padding: 0 12px`).
3. **Inherit active theme CSS variables:** Consume `--bg-window`, `--bg-panel`, `--bg-surface`, `--border-subtle`, `--text-*`, `--accent*`, and `--status-*` directly from the host theme injection. Never hardcode dark/light hexes or render a redundant theme switcher (only **OwO Control** exposes the canonical 9-theme picker).
4. **Zero duplicate chrome:** Never render macOS stoplights, window drag regions, standalone close buttons, outer drop shadows, or extra page margins inside the embedded frame.

### Per-Product Embedded Session Matrix (All 12 Products)

| # | Product | Session Kind | Pip Glyph | Sub-Bar Actions | Embedded Layout Pattern (`[data-owo-embedded="true"]`) | Figma |
|---|---|---|---|---|---|---|
| 1 | **OwO Mux Terminal** | Native PTY | — | *none* | Full-bleed native terminal surface (`--terminal-bg`, `--terminal-fg`, `--terminal-cursor`); clickable `OwO Monitor ↗` pill in Row 3 footer; zero WebView chrome. | [Page 05](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-6) |
| 2 | **OwO Print** | WebView (`owo ui print`) | — | `↗ ↻ ×` | `32px` inline strip (`Live Printer · 3D Plate · Queue · AMS / Vortek`); info-serving layout, action buttons at bottom, Plate-Cleared safety gate. | [Page 06](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-7) |
| 3 | **OwO Control** | WebView (`owo ui control`) | — | `↗ ↻ ×` | `32px` inline strip (`Overview · Config · Approvals · Install · Setup · Console`) + live 9-theme picker + 100% color slots + Default Coding Agent/Model + central Pillar 5 Approvals. | [Page 07](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-8) |
| 4 | **OwO Speak** | WebView (`owo ui speak`) | — | `↗ ↻ ×` | `32px` inline strip starting on `Transcript` (`Transcript · Overview · Settings · Permissions`) + clean calm transcript lines (no colored left border bars). | [Page 08](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-9) |
| 5 | **OwO Maker** | WebView (`owo ui maker`) | — | `↗ ↻ ×` | `32px` inline strip (`Runs · Health · Config`) — no Approvals tab (all approvals live in OwO Control) + 1-click Send to OwO Print. | [Page 09](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-10) |
| 6 | **OwO Pixel** | WebView (`owo ui pixel`) | — | `↗ ↻ ×` | Single unified studio view: compact `32px` tool strip + `🔒 Human Takeover Lock`, center Canvas2D, bottom Animation Timeline (`idle`/`walk`/`blink` + frame strip), right Layers + Palette + Color Picker. | [Page 10](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-11) |
| 7 | **OwO Engine** | WebView (`owo ui engine`) | — | `↗ ↻ ×` | Single clean tab bar (`3D Viewport · Scripts · Shaders · WASM`) — no Hierarchy, no Inspector, no double tab bar; clean visual viewport + quiet replay scrubber. | [Page 11](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-12) |
| 8 | **OwO Room** | WebView (`owo ui room`) | — | `↗ ↻ ×` | `32px` inline strip (`Active Room · People & Settings · Recordings`); visual meeting room with live camera/avatar tiles + glowing speaking ring + `● REC` badge + Knocking Queue. | [Page 12](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-13) |
| 9 | **OwO Hardware** | WebView (`owo ui hardware`) | — | `↗ ↻ ×` | `32px` inline strip (`OwO Terminal · OwO Pad · Firmware`); AMOLED 6-State, RGB sync, Foley, and clean standard firmware update controls (no scary red lock button). | [Page 13](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-14) |
| 10 | **OwO Macros** | WebView (`owo ui macros`) | — | `↗ ↻ ×` | `32px` inline switcher (`Keymap · Setup`); system-wide custom key/hotkey/HID intercept + visual keypad (`owo-pad` / `wooting-uwu` / `custom`) + Macro Slot Action Editor. | [Page 14](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-15) |
| 11 | **OwO Harness** | WebView (`owo ui harness`) | — | `↗ ↻ ×` | `32px` inline strip (`Core Principles & Workflow · Doctor & Setup`); visual learning guide with workflow diagrams + 8-point Doctor. | [Page 15](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-16) |
| 12 | **OwO Monitor** | Native PTY (TUI) | — | *none* | Native Rust TUI (`owo-monitor`) launched from Row 3 `OwO Monitor ↗` pill; CPU/GPU/MEM/Daemons/Tailnet inheriting terminal ANSI + `--terminal-*` tokens. | [Page 05](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-6) |

*(Generic non-product views—such as standalone `.glb`/`.stl` 3D Model viewers using pip `3D` and Markdown/HTML Artifacts using pip `◫`—follow the same WebView rules with `↗ ↻ ×` sub-bar actions.)*

---

## 7. Canonical Color Tokens & 9 Themes

All theme values are sourced from [themes/themes.json](../themes/themes.json) (`schemaVersion: 1.0.0`, `defaultPreset: "owo_brass"`).

### Default Theme: OwO Brass (`owo_brass`)

| CSS Variable | JSON Token | Hex / Value | Role |
|---|---|---|---|
| `--owo-canvas-bg` (`--canvas-bg`) | `canvas_bg` | `#090A0D` | Recessed outer canvas behind inset cards (dark themes; `#E2E8F0` for `slate_light`, `#E5E5E5` for `monochrome_light`) |
| `--owo-bg-window` (`--bg-window`) | `bg_window` | `#101113` | Primary window/ambient base (Anodized Black) |
| `--owo-bg-panel` (`--bg-panel`) | `bg_panel` | `#17191D` | Inset cards, `40px` sub-bars, Row 3 command buttons (Milled Panel) |
| `--owo-bg-surface` (`--bg-surface`) | `bg_surface` | `#121417` | Recessed wells, buttons, plugin tiles |
| `--owo-bg-surface-active` (`--bg-surface-active`) | `bg_surface_active` | `#1F2228` | Active tabs and pressed controls |
| `--owo-bg-surface-hover` (`--bg-surface-hover`) | `bg_surface_hover` | `#262A32` | Row and button hover fill |
| `--owo-border-subtle` (`--border-subtle`) | `border_subtle` | `#262930` | Default card dividers, tree rail, button outlines |
| `--owo-border-accent` (`--border-accent`) | `border_accent` | `#8DB4FF` | Starlight Blue focus ring / sidebar base hue |
| `--owo-sidebar-border` (`--sidebar-border`) | *(derived from `border_accent`)* | `rgba(141, 180, 255, 0.36)` | Row 2 Col 1 Sessions card border |
| `--owo-accent-primary` (`--accent`) | `accent_primary` | `#C8A86B` | Satin Brass primary accent, active ambient indicator |
| `--owo-accent-primary-hover` (`--accent-hover`) | `accent_primary_hover` | `#DEC084` | Brass highlight hover |
| `--owo-accent-soft` (`--accent-soft`) | *(derived from `accent_primary`)* | `rgba(200, 168, 107, 0.13)` | Active session row and accent button fill |
| `--owo-accent-border` (`--accent-border`) | *(derived from `accent_primary`)* | `rgba(200, 168, 107, 0.42)` | Row 2 Col 2 Active Session (and coupled Browser Driver) card border |
| `--owo-helper-accent` / `--owo-purple` (`--purple`) | `helper_accent` | `#9B6BFF` | OwO Helper glyph and active accent |
| `--owo-purple-soft` (`--purple-soft`) | *(derived from `helper_accent`)* | `rgba(155, 107, 255, 0.14)` | Active Helper plugin tile and button fill |
| `--owo-purple-border` (`--purple-border`) | *(derived from `helper_accent`)* | `rgba(155, 107, 255, 0.44)` | Row 2 Col 3 Global OwO Helper card border |
| `--owo-helper-text` / `--owo-purple-text` (`--purple-text`) | `helper_text` | `#C9B2FF` | Helper accent text (WCAG 2.1 AA >= 4.5:1 across all surfaces) |
| `--owo-text-primary` (`--text-primary`) | `text_primary` | `#ECEAE4` | Warm Ink headings, session titles, primary copy |
| `--owo-text-secondary` (`--text-secondary`) | `text_secondary` | `#B8B6B0` | Folder headers, button labels |
| `--owo-text-muted` (`--text-muted`) | `text_muted` | `#8C8F96` | Metadata lines, counts, Row 3 footers, command shortcuts |
| `--owo-status-running` (`--status-running`) | `status_running` | `#56D364` | Active / healthy / `happy` state |
| `--owo-status-attention` (`--status-attention`) | `status_attention` | `#E3B341` | Waiting on input / `working` / `context_warn` |
| `--owo-status-stopped` (`--status-stopped`) | `status_stopped` | `#7C5CFF` | Calm / stopped / `idle` state |
| `--owo-status-error` (`--status-error`) | `status_error` | `#FF6A5C` | Error / failed / `alert` state |
| `--owo-terminal-bg` (`--terminal-bg`) | `terminal_bg` | `#101113` | Native PTY background |
| `--owo-terminal-fg` (`--terminal-fg`) | `terminal_fg` | `#ECEAE4` | Native PTY foreground |
| `--owo-terminal-cursor` (`--terminal-cursor`) | `terminal_cursor` | `#8DB4FF` | Native PTY cursor |

### All 9 Canonical Themes (`themes/themes.json`)

| Theme | Preset ID | Appearance | `bg_window` | `bg_panel` | `bg_surface` | `border_subtle` | `accent_primary` | `text_primary` |
|---|---|---|---|---|---|---|---|---|
| **OwO Brass** *(default)* | `owo_brass` | `dark` | `#101113` | `#17191D` | `#121417` | `#262930` | `#C8A86B` | `#ECEAE4` |
| **Midnight** | `midnight` | `dark` | `#0B0E14` | `#11151F` | `#181E2C` | `#242D40` | `#60A5FA` | `#E6EBF5` |
| **Nord** | `nord` | `dark` | `#242933` | `#2E3440` | `#3B4252` | `#434C5E` | `#88C0D0` | `#ECEFF4` |
| **Gruvbox** | `gruvbox` | `dark` | `#1D2021` | `#282828` | `#32302F` | `#504945` | `#FABD2F` | `#EBDBB2` |
| **Catppuccin** | `catppuccin` | `dark` | `#11111B` | `#181825` | `#1E1E2E` | `#313244` | `#89B4FA` | `#CDD6F4` |
| **Tokyo Night** | `tokyo_night` | `dark` | `#16161E` | `#1A1B26` | `#24283B` | `#333A52` | `#7AA2F7` | `#C0CAF5` |
| **Monochrome Dark** | `monochrome_dark` | `dark` | `#0A0A0A` | `#121212` | `#1C1C1C` | `#2E2E2E` | `#E5E5E5` | `#F5F5F5` |
| **Slate Light** | `slate_light` | `light` | `#F8FAFC` | `#F1F5F9` | `#FFFFFF` | `#CBD5E1` | `#2563EB` | `#0F172A` |
| **Monochrome Light** | `monochrome_light` | `light` | `#FAFAFA` | `#F2F2F2` | `#FFFFFF` | `#D4D4D4` | `#171717` | `#111111` |

---

## 8. Figma Reference Index (20 Pages · 68 Frames — One Page Per Product)

Master file: **[OwO Ecosystem — Inset Canvas Grid & Cross-Product UI Mockups](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-2)** · Offline frame archive: [`design/figma/README.md`](figma/README.md) (`design/figma/manifest.json`)

| Page | Frames | Page ID | Link |
|---|---|---|---|
| **01 — Before, After & Spec** *(100% customizable color slots)* | 4 | `46:2` | [Open Page 01](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-2) |
| **02 — Coupled Driver & Live Artifacts** *(Pure terminal + WASM Browser)* | 5 | `46:3` | [Open Page 02](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-3) |
| **03 — Sidebar UX & OwO Iconography** *(Centered × ring, Pixel + Vector states)* | 3 | `46:4` | [Open Page 03](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-4) |
| **04 — Manage, Right Drawers & ⌘K** *(Workspaces/History, `⌘O` Dictation, `s:`/`t:`/`a:`/`>`)* | 6 | `46:5` | [Open Page 04](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-5) |
| **05 — OwO Mux (PTY & Monitor)** *(Bottom-bar Monitor trigger)* | 2 | `46:6` | [Open Page 05](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-6) |
| **06 — OwO Print** *(Live, 3D Plate, Queue, AMS)* | 4 | `46:7` | [Open Page 06](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-7) |
| **07 — OwO Control** *(Overview, Config/9 Themes/Default Agent, Approvals, Install, Setup, Console)* | 6 | `46:8` | [Open Page 07](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-8) |
| **08 — OwO Speak** *(Transcript first & clean lines, Overview, Settings, Permissions, Floating Pill All 11 States)* | 5 | `46:9` | [Open Page 08](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-9) |
| **09 — OwO Maker** *(Runs, Health, Config — approvals in Control)* | 3 | `46:10` | [Open Page 09](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-10) |
| **10 — OwO Pixel** *(Unified single studio: Canvas + bottom Timeline + right Layers/Palette/Picker)* | 1 | `46:11` | [Open Page 10](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-11) |
| **11 — OwO Engine** *(Single tab bar: 3D Viewport, Scripts, Shaders & WASM)* | 3 | `46:12` | [Open Page 11](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-12) |
| **12 — OwO Room** *(Visual meeting room + speaking ring, People & Settings, Recordings)* | 3 | `46:13` | [Open Page 12](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-13) |
| **13 — OwO Hardware** *(OwO Terminal AMOLED, OwO Pad, Firmware)* | 3 | `46:14` | [Open Page 13](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-14) |
| **14 — OwO Macros** *(System-wide key/HID intercept: Keymap, Setup)* | 2 | `46:15` | [Open Page 14](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-15) |
| **15 — OwO Harness** *(Visual Core Principles & Workflow diagrams, Doctor & Setup)* | 2 | `46:16` | [Open Page 15](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-16) |
| **16 — Vector Art Buddies & Ambient** *(Pixel→Vector all 16, 6 variations, 6 theme palettes)* | 3 | `46:17` | [Open Page 16](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-17) |
| **17 — Iconography, Flourishes & Design Rules** *(24 canonical components: 8 chrome/action icons + 16 Vector Buddies)* | 4 | `78:2` | [Open Page 17](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=78-2) |
| **18 — Bottom Bar Contexts (Row 3 · 26px)** *(Col 1 command rail states, Col 2 all 5 contexts, Col 3 all 5 contexts)* | 3 | `157:93` | [Open Page 18](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=157-93) |
| **19 — Tickets & Kanban Board** *(Full Center Stage Kanban view, 4-surface Ticket Anatomy, 6 states & micro-flourishes)* | 3 | `160:93` | [Open Page 19](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=160-93) |
| **20 — Installed Product Dock (Sessions Panel Footer)** *(In-context footer, 5 vs. 10 layouts, 4 states, `owod` discovery)* | 3 | `164:93` | [Open Page 20](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=164-93) |

### Canonical Page 17 Component Set (24 Components)
- **8 Chrome / Action Icons:** `icon/tickets` (fanned Admit One), `icon/artifacts` (folded document), `icon/dictation` (capsule mic w/ grille), `icon/helper` (Sparkle Terminal `>_✦`), `icon/close`, `icon/refresh`, `icon/external-link`, `icon/link`.
- **16 `#4 Anodized Duo-Tone` Vector Buddies:** All 16 theme-adaptive silhouettes bound to semantic color slots in `themes/themes.json` `buddySlotMap` (`currentColor` matte fill + subtle white top specular overlay, warm-white eyes).

### Baseline Snapshot Archive ("Old Design UI")
Archived in the `OwO-Workshop/old-design-ui` baseline archive (25 PNGs incl. 13 live headless Metal captures + exact Git SHAs: `owo-mux@1eaf8a8fef`, `owo-spec@b7c6a412c5`).

---

## 9. Locked Session Iconography, Right-Panel Context Switching & Sidebar Mechanics

### Borderless OwO Buddies (No Icon Box, No Kind Pip) & Theme-Adaptive Color Slots
- Every session in the sidebar is treated identically — **no box around the Buddy character** and **no bottom-right kind pip**.
- Render the chosen OwO Buddy bare at `24×24px`, with the **status dot (`9×9px` with `2px` panel cutout)** anchored at the Buddy's bottom-right corner.
- Session identity comes purely from the **Session Name** and **chosen OwO Buddy**; only the center viewport changes.
- **Theme-Adaptive Color Slots (Zero Hardcoded Hexes):** Every Buddy SVG binds its body fill to one of the active theme's **6 canonical semantic color slots** (`--accent`, `--border-accent`, `--purple`, `--status-running`, `--status-attention`, `--status-error`, plus `--text-muted` for neutrals), while eyes always stay **warm white (`#FFFFFF` / `#ECEAE4`, never black)**. Switching themes in `themes.json` automatically re-harmonizes all 16 Buddies and all Vector Ambient Top Bars.
- **Locked Vector Buddy Style — `#4 Anodized Duo-Tone (Matte + Specular Top)`** (Figma Page 16 [`46:17`](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-17)): Machined hardware feel using CSS `currentColor` matte body fill + subtle white top specular overlay — zero per-theme hex tables needed. Original Pixel Buddies remain archived and admired alongside the theme-adaptive Vector Buddies.
- **Canonical 16-Buddy Semantic Slot Map (`themes/themes.json` `buddySlotMap`):**

| Buddy | Semantic Slot | CSS Token | Buddy | Semantic Slot | CSS Token |
|---|---|---|---|---|---|
| `owo_bot` | `accent_primary` | `--owo-accent-primary` | `moth` | `helper_accent` | `--owo-helper-accent` |
| `neko` | `accent_primary` | `--owo-accent-primary` | `pincer` | `status_error` | `--owo-status-error` |
| `hoot` | `border_accent` | `--owo-border-accent` | `pip` | `status_running` | `--owo-status-running` |
| `bolt` | `status_attention` | `--owo-status-attention` | `shell` | `text_muted` | `--owo-text-muted` |
| `byte` | `border_accent` | `--owo-border-accent` | `spark` | `status_attention` | `--owo-status-attention` |
| `clack` | `text_muted` | `--owo-text-muted` | `sprout` | `status_running` | `--owo-status-running` |
| `cloud` | `border_accent` | `--owo-border-accent` | `squid` | `helper_accent` | `--owo-helper-accent` |
| `hex` | `helper_accent` | `--owo-helper-accent` | `wisp` | `status_running` | `--owo-status-running` |

- **Canonical 6 Vector Ambient Top Bar Presets (`themes/themes.json` `ambientPresets` / `owo.toml` `theme.ambient_preset`):**
  1. `harmonic_ribbons` *(default)* — Harmonic Ribbons
  2. `topographic_isolines` — Topographic Isolines
  3. `constellation_telemetry` — Constellation Telemetry
  4. `voice_oscilloscope` — Voice Oscilloscope
  5. `architectural_horizon` — Architectural Horizon
  6. `watchmaker_orbital_arcs` — Watchmaker Orbital Arcs

### Context-Driven Right Panel & Two Session Primitives (Terminal + Unified Browser)
- **Two Fundamental Primitives:** OwO Mux has only two session types under the hood:
  1. **Terminal (`PTY`)** — native `libghostty-vt` terminal (`owo-mux`, `owo-spec`, `owo-monitor`). The right column displays the 4 Workspace Utility Drawers (`☑ Tickets · ◫ Artifacts · 🎙 Dictation · ⚙ Helper`) with the **Purple (`--purple-border`)** Global Helper.
  2. **Unified Browser (`WKWebView`)** — one browser engine hosting **everything visual**: Artifacts, compiled WASM games, arbitrary local/remote URLs, and all 10 OwO product UIs. The **entire right column** switches to that session's paired **Agent Driver Terminal** wearing the same **Brass (`--accent-border`)** outline as the center card.
- **Two-Tier Inherited Tool Surface** (tracked in [OwO-Workshop/owo-mux#675](https://github.com/OwO-Workshop/owo-mux/issues/675), mocked in [21:2](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=21-2) & [21:586](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=21-586)):
  - **Tier 1 — Base `browser.*` Tools (inherited by every Browser session):** `browser.navigate`, `browser.click`, `browser.type`/`key`, `browser.screenshot`, `browser.dom_snapshot`, `browser.console_logs`, `browser.network_log`, and `browser.eval_js` — built into `owo-mux` so any coupled agent can drive and debug Artifacts, compiled WASM games, or dev URLs out of the box.
  - **Tier 2 — Product MCP Extensions:** Known OwO apps (`Engine`, `Pixel`, `Print`, `Maker`, `Artifacts`, etc.) layer typed MCP tools on top of Tier 1.

### Sidebar Mechanics: Quick-Open & Suites, Lazy Coupled Drivers, Hold-to-Close (`600ms`) & Drag-to-Reorder
- **Quick-Open & Suites:**
  - **`⌘K` (`>` Actions):** `> Open OwO <Tool>` opens or focuses any installed OwO product WebView session; `> Launch Suite` spawns a named multi-tool workspace suite from `owo.toml` `[suites.<slug>]` (or built-in defaults `game`, `hardware`, `print`).
  - **`+` Sub-Bar Picker:** Clicking `+` in `◈ Sessions` opens a compact Quick-Open picker for New Terminal, installed OwO Tools, and Suites.
  - **CLI & MCP Parity:** `owo open <tool|suite>` and `owo_mux_open_suite` (`mux.open_suite`) group the suite's sessions inside a single sidebar folder (creating or focusing idempotently).
- **Lazy Coupled Drivers (`defaults.lazy_start_coupled_driver = true`):** Opening a Unified Browser session does not eagerly spawn an idle Agent Terminal process; the coupled Agent Terminal starts lazily on first interaction or explicit activation. When a Unified Browser session lives in a suite/folder that already has an active Terminal PTY, the right column binds to that folder's driver instead of spawning a duplicate agent.
- **Hold-to-Close:** Hover reveals `×`. Single-clicking never closes; holding `×` for `600ms` fills a crimson radial ring and sweeps crimson across the row (releasing early cancels cleanly).
- **Drag-to-Reorder:** Hover reveals `⋮⋮`. Dragging lifts a `1.5px` brass-bordered ghost card and draws a `2px` brass insertion rail (`●───`); hovering a folder highlights it in dashed brass and auto-expands collapsed folders after `400ms`.

---

## 10. Bottom Bar Contexts — Row 3 · 26px (Page 18)

Normative Figma reference: [Page 18 (`157:93`)](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=157-93) — Frames `18.1` (`157:94`), `18.2` (`157:198`), `18.3` (`157:279`). Row 3 sits flush under the 3×3 Inset Canvas cards (`268px | 8px gap | minmax(0, 1fr) | 8px gap | 304px`) at a strict `26px` height.

### Col 1 (`268px`) — Persistent Command Rail States (Frame `18.1`)
- **State 1 — Default (`268×26px`):** 5 equal-width command buttons (`⌘↑↓`, `⌘N`, `⌘K`, `⌘B`, `⌘R`), `6px` radius, `#14161B` fill, `1px` `--border-subtle` (`#262930`) border, always anchored flush below the Sessions sidebar.
- **State 2 — Hover / Active (Brass):** Hovered key shifts to OwO Brass `--accent-soft` fill + `1px --accent-border` and displays a Level 2 floating tooltip above (e.g., `Omni-Search (⌘K)`).
- **State 3 — Compact / Narrow (`< 230px` sidebar width, e.g. `200×26px`):** Keys collapse cleanly to crisp single glyphs and canonical Page 17 icons (`↕`, `+`, `⌘K`, sidebar toggle, refresh) with zero clipping or wrap.

### Col 2 (`minmax(0, 1fr) × 26px`) — Center Stage Contexts (Frame `18.2`)

| Context | Surface | Left Telemetry | Right Action / Confirmation |
|---|---|---|---|
| **A** | **Native PTY Terminal** (`libghostty-vt`) | Green dot + `<host> · <branch> · <cols>×<rows> · <refresh>Hz` | Clickable Brass-bordered **`OwO Monitor ↗`** pill (`owo-monitor` TUI) |
| **B** | **Embedded OwO Product** (Unified Browser) | Green dot + `Live · owod v<ver> · Last updated <rel>` | Active theme + mode confirmation (`<Theme> · Embedded`) |
| **C** | **Web App / WASM Game / Dev Server** (Unified Browser) | Green dot + `<origin> · <n> console errors · <fps>fps` | `browser.* ready · Last updated <rel>` |
| **D** | **Active Recording / Shared Room** (`OwO Room` / `OwO Speak`) | Crimson `● REC <mm:ss>` timer pill + `SHARED: WATCH (<n> peers)` (or `SHARED: DRIVE`) | `Last updated <rel>` |
| **E** | **Offline / Reconnecting / Degraded** | Amber warning dot + calm reconnect status (e.g. `SSH reconnecting (<host>)...`) | 1-click **`Retry`** pill with canonical Page 17 `icon/refresh` |

### Col 3 (`304px × 26px`) — Right Panel Contexts (Frame `18.3`)

Col 3 pairs its border tint strictly with the Right Panel above it: **OwO Brass (`--accent-border`)** for Coupled Drivers and **Helper Purple (`--purple-border`)** for Global Helper & Utility Drawers.

| Context | Right Panel Mode | Border Tint | Left Telemetry | Right Telemetry |
|---|---|---|---|---|
| **A** | **Coupled Agent Terminal (Active)** | Brass (`--accent-border`) | Green dot + `Coupled · <Model>` | `Synced <rel>` |
| **B** | **Coupled Agent Terminal (Lazy / Standby)** | Brass (`--accent-border`) | Hollow brass dot + `Lazy driver · Click to wake` | `0 idle procs` |
| **C** | **Global OwO Helper** (Native PTY context) | Purple (`--purple-border`) | Purple dot + `Global Helper · <Model>` | `All workspaces` |
| **D** | **Tickets & Artifacts Drawers** | Purple (`--purple-border`) | `icon/tickets` `<n> open · <w> workspaces` / `icon/artifacts` `<n> artifacts · <w> workspaces` | `Updated <rel>` |
| **E** | **Dictation Drawer** (Idle & Listening) | Purple / Teal active | Idle: `icon/dictation` `⌘O double-tap · Parakeet ANE` · Listening: teal dot + `Listening · <mm:ss>` | Idle: `Ready` · Listening: `Live` |

---

## 11. Tickets & Kanban Board (Page 19)

Normative Figma reference: [Page 19 (`160:93`)](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=160-93) — Frames `19.1` (`160:94`), `19.2` (`161:154`), `19.3` (`162:174`).

### Full Center Stage Kanban Board (Frame `19.1`)
- **Top `32px` Workspace Strip:** Canonical Page 17 `icon/tickets` + workspace filter tabs (`All Workspaces` + per-repo pills) on the left; live agent badge (`● Live · <n> agents active`) on the right.
- **4 Status Columns:** **Ready** (purple dot), **In Progress** (amber dot), **In Review** (cyan/teal dot), and **Done** (emerald dot), each displaying a right-aligned count badge.
- **Kanban Card (`300px`):** `<repo> #<n>` + relative timestamp, bold title, compact priority/wave/label pills (`P0`/`P1`, `Wave 1`/`Wave 2`, topic label), bottom-left `#4 Anodized Duo-Tone` Vector Buddy + name, and bottom-right live PR/CI badge (`No PR yet`, `Draft PR · 4/6`, `PR #137 · 6/6 ✓`, `Merged · #680`).

### One Ticket, Four Cohesive Surfaces (Frame `19.2`)
Every issue renders consistently across four surfaces without duplicating chrome:
1. **Kanban Board Card (`300px`):** Full card with priority/wave pills, Vector Buddy, and PR/CI badge.
2. **Right Tickets Drawer (`280px`):** Collapsible workspace group (`▾ <org>/<repo>` + count) containing status dot + `#<n>` + relative timestamp + title — strictly obeying Page 04 (**zero search bar, zero `+ New`, zero filter pills**).
3. **`⌘K` Omni-Search Row (`t:` prefix):** Canonical Page 17 `icon/tickets` + `#<n> <title>` + `<repo> · <Status>` pill + `↵` hint.
4. **Ticket Detail / Runbook Sheet (`560px`):** `<org> / <repo> #<n>`, status pill, summary, **13-Step Ticket Runbook Progress** strip (`Plan → Test → Code → Review → PR → Close`), PR/CI/priority pills + Vector Buddy state (`<buddy> · working`), and footer actions (**`Open on GitHub`** with `icon/external-link` + **`Direct Agent`** with `icon/helper`).

### 6 Semantic Ticket States & Interactive Micro-Flourishes (Frame `19.3`)
- **6 Semantic States (Border Tint · Status Dot · Vector Buddy):**
  1. **Ready / Idle:** Neutral `#262930` (`--border-subtle`) border, purple `● READY` pill (`idle`).
  2. **Agent Working:** Subtle amber border tint (`--status-attention`), `● WORKING` pill (`working`).
  3. **Needs Human / Blocked:** OwO Brass border (`--accent-border`), `● NEEDS HUMAN` pill (`waiting`) for Pillar 5 approvals or human decisions.
  4. **CI Failing / Alert:** Crimson border tint (`--status-error`), `● CI FAILING` pill (`alert`).
  5. **PR Ready / Checks Green:** Cyan/emerald border tint, `● <n>/<n> GREEN` pill (`review`).
  6. **Merged / Closed:** Muted `85%` opacity, emerald `● MERGED` badge (`happy`).
- **Interactive Micro-Flourishes:**
  - **Hover Elevation (+1 step):** Card surface steps `#171A21 → #1C2028` with a `16%` white top hairline and `8px/24px` shadow.
  - **Dragging Ghost:** `⋮⋮` grip + `1.5px` OwO Brass border + Level 2 shadow + Brass glow paired with a `2px` Brass drop insertion rail (`●───`) in the target column.
  - **`550ms` Brass Change Pulse:** A `550ms` ease-out Brass tint fires whenever an agent updates ticket status, PR, or CI checks live.

---

## 12. Installed Product Dock — Sessions Panel Footer (Page 20)

Normative Figma reference: [Page 20 (`164:93`)](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=164-93) — Frames `20.1` (`164:94`), `20.2` (`165:128`), `20.3` (`165:402`).

### Placement & Adaptive Layouts (Frames `20.1` & `20.2`)
- **Pinned Footer:** Anchored to the bottom of the Col 1 `◈ Sessions` Inset Card (directly above Row 3), separated from scrollable session folders by a `1px #262930` (`--border-subtle`) hairline divider. Never scrolls out of view and never crowds the `26px` Row 3 command bar below it.
- **Icon Source & Well Geometry:** Canonical `.owo-spec/assets/product-icons/svg/owo-<slug>.svg` rendered at `20×20px` inside `42×30px` `6px`-radius button wells.
- **Adaptive Grid (Zero Horizontal Scroll):**
  - **1–5 Installed Products (Single Row):** `268×38px` centered single row.
  - **6–10 Installed Products (Compact `5×2` Grid):** `268×74px` two-row `5×2` grid so every installed product stays 1 click away.
- **4 Dock Button States:**
  1. **Idle (Installed, Closed):** `#171A21` well, `1px #262930` border, `80%` icon opacity.
  2. **Hover + Tooltip:** OwO Brass `--accent-soft` + `--accent-border` well with a Level 2 floating tooltip naming the product and exact click action (e.g., `OwO Print · Focus live session` or `OwO Macros · Open Keymap & Setup`).
  3. **Open / Active:** Crisp `5px` emerald dot at top-right corner indicating an open live session.
  4. **Needs Attention:** `5px` amber dot at top-right corner signaling a pending Pillar 5 Micro-Approval (`OwO Control`) or hardware safety gate (e.g., Plate-Cleared on `OwO Print`).

### Dynamic Discovery & Click Behavior (Frame `20.3`)
1. **100% Dynamic Discovery via `owod`:** OwO Mux queries `owod` over `0600` `AF_UNIX` `control.sock` (`owo_control_list_services → [installed]`) for installed component `AbilityManifest`s; ordering is deterministic and live-reloads on install/uninstall. **Zero uninstalled icons, zero greyed-out ads, zero placeholder ghosts.**
2. **1-Click Focus or Lazy Launch (`focus(session) || open(ui, lazy=true)`):** Clicking an open product focuses its existing session immediately; clicking a closed product opens a Unified Browser session with a standby Brass driver (`defaults.lazy_start_coupled_driver = true`, `0 idle procs`).
3. **Full Parity (`Dock ≡ ⌘K Quick-Open ≡ owo open`):** The Installed Product Dock, `⌘K` Quick-Open (`> Open OwO <Tool>`), and CLI `owo open <tool>` read from the exact same installed-service registry.
