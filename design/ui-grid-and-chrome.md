# The OwO Line — UI Grid, Chrome & Embedded Session Spec

Canonical layout, window chrome, session navigation, and embedded WebView contract for **OwO Mux** and every product surface in **The OwO Line**.

Everything here inherits the hardware-first visual identity in [BRAND-KIT.md](../BRAND-KIT.md) and the shared theme/token definitions in [themes/themes.json](../themes/themes.json) and [ui-kit/owo-ui.css](../ui-kit/owo-ui.css).

> **Design Philosophy — Simple, Clean, Fun · Agent-First Walled Garden:** The entire OwO Line is a cohesive, opinionated **walled-garden ecosystem** built for AI agents to operate — simple, clean, and fun.
> - **Minimal Human Friction:** Human interaction is reduced to **voice dictation (`⌘O` double-tap)**, **2-keystroke context switching (`⌘K` with `s:`/`t:`/`a:`/`>` prefixes, `⌘↑↓`)**, and **approvals**. Every UI view is a calm visualization of what the agent is doing, surfacing concise telemetry (*Last updated*, clickable `OwO Monitor ↗`) in the bottom bars.
> - **100% Customizable Color Slots, Walled-Garden Chrome:** Every distinct visual element has its own configurable color slot in [themes/themes.json](../themes/themes.json) (default: **OwO Brass**). No custom third-party icon packs, no per-app chrome overrides, and **MCP servers MUST NOT alter the look or layout** of OwO Mux or embedded sessions.
> - **Unified Agent & Model Defaults (OwO Control → Config):** Both the **Global OwO Helper** and **coupled session drivers** inherit one canonical **Default Coding Agent / Command** and **Default Model** setting (local model or hosted coding CLI). All terminals (center PTY, coupled Agent Terminal, Global Helper) are pure terminals with no synthetic bottom enter/dictate box.

> **Figma Source of Truth (16 Pages · 54 Frames):** [OwO Ecosystem — Inset Canvas Grid & Cross-Product UI Mockups](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-2)
> · [01 Before/After/Spec](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-2)
> · [02 Coupled Driver](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-3)
> · [03 Sidebar & Icons](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-4)
> · [04 Manage & Drawers](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-5)
> · [05–15 Product Pages](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-6)
> · [16 Vector Art Buddies & Ambient](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-17)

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
| | ◈ Sessions  + Mng  | | ◆ <Session> •     [↗ ↻ × | ∅] | | ✦ OwO Helper + OC | |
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

Every Row 2 card begins with an identical `40px` sub-bar (`padding: 0 12px`, `border-bottom: 1px solid var(--border-subtle)`, `--bg-panel` fill) so all three columns share one continuous horizontal baseline.

| Column | Left Slot (Glyph + Title) | Right Slot (Actions) | Rule |
|---|---|---|---|
| **Col 1 — Sessions** | `◈ Sessions` (`--accent` glyph) | `+` (new session) · `Manage` | Compact `24px` buttons (`6px` radius). |
| **Col 2 — Active Session** | `◆ <Session>` + `6px` status dot | **View / WebView sessions:** `↗` (pop out) · `↻` (reload) · `×` (close)<br>**Native PTY terminals:** *empty* | Never render `↗ ↻ ×` on native PTY terminal sessions. Terminals close via PTY exit or `⌘W`/sidebar actions; reload/pop-out do not apply. |
| **Col 3 — OwO Helper** | `✦ OwO Helper` (`--purple` glyph) | `+` (new thread) · `Open Control` | Uses `--purple` / `--purple-soft` accents for primary helper actions. |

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

1. **Hide `.owo-topbar`:** `html[data-owo-embedded="true"] .owo-topbar { display: none; }`. OwO Mux's `40px` Session sub-bar already owns the session title, status dot, and `↗ ↻ ×` controls.
2. **Collapse `.owo-sidebar` into a `32px` inline sub-nav strip:** Convert vertical left navigation into a single compact `32px` horizontal tab/segmented strip pinned at the top of the embedded viewport (`border-bottom: 1px solid var(--border-subtle)`, `padding: 0 12px`).
3. **Inherit active theme CSS variables:** Consume `--bg-window`, `--bg-panel`, `--bg-surface`, `--border-subtle`, `--text-*`, `--accent*`, and `--status-*` directly from the host theme injection. Never hardcode dark/light hexes or render a redundant theme switcher (only **OwO Control** exposes the canonical 9-theme picker).
4. **Zero duplicate chrome:** Never render macOS stoplights, window drag regions, standalone close buttons, outer drop shadows, or extra page margins inside the embedded frame.

### Per-Product Embedded Session Matrix (All 12 Products)

| # | Product | Session Kind | Pip Glyph | Sub-Bar Actions | Embedded Layout Pattern (`[data-owo-embedded="true"]`) | Figma |
|---|---|---|---|---|---|---|
| 1 | **OwO Mux Terminal** | Native PTY | `>_` | *none* | Full-bleed native terminal surface (`--terminal-bg`, `--terminal-fg`, `--terminal-cursor`); zero WebView chrome. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=2-2) |
| 2 | **OwO Print** | WebView (`owo ui print`) | `Pr` | `↗ ↻ ×` | 2-column split: Live Bed Camera + 3D Plate Preview + Job Controls \| AMS/Vortek trays + Queue + Plate-Cleared gate. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=2-236) |
| 3 | **OwO Control** | WebView (`owo ui control`) | `⚙` | `↗ ↻ ×` | `32px` inline strip (`Overview · Config · Approvals · Install · Setup · Console`) + live 9-theme picker + MCP policy. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=2-587) |
| 4 | **OwO Speak** | WebView (`owo ui speak`) | `Sp` | `↗ ↻ ×` | `32px` inline strip (`Overview · Transcript · Settings · Permissions`) + live dual-stream `Me` / `Others` transcript. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=2-990) |
| 5 | **OwO Maker** | WebView (`owo ui maker`) | `Mk` | `↗ ↻ ×` | `32px` inline strip (`Runs · Health · Config · Approvals`) + `.step`/`.stl`/`.glb` DFM runs + 1-click Print handoff. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=2-1302) |
| 6 | **OwO Pixel** | WebView (`owo ui pixel`) | `Px` | `↗ ↻ ×` | Compact `32px` tool strip + Canvas2D pixel viewport + Instant Human Takeover Lock + collapsible tool/layer rails. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=2-1619) |
| 7 | **OwO Engine** | WebView (`owo ui engine`) | `En` | `↗ ↻ ×` | `32px` transport strip + 3-pane Hierarchy \| 3D PS1/N64 Viewport + Replay Scrubber \| Inspector. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=3-2) |
| 8 | **OwO Room** | WebView (`owo ui room`) | `Rm` | `↗ ↻ ×` | 2-column split: Active Room bar + visible `REC` badge + Knocking Queue \| Peer Roster + Terminal Co-Working. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=3-334) |
| 9 | **OwO Hardware** | WebView (`owo ui hardware`) | `Hw` | `↗ ↻ ×` | `32px` segmented bar (`OwO Terminal · OwO Pad`) + AMOLED 6-State / RGB / Foley / 3-key macro slots. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=3-660) |
| 10 | **OwO Macros** | WebView (`owo ui macros`) | `Mc` | `↗ ↻ ×` | `32px` inline switcher (`Keymap · Setup`) + visual keypad (`owo-pad` / `wooting-uwu` / `custom`) + Macro Slot Action Editor. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=3-983) |
| 11 | **OwO Harness** | WebView (`owo ui harness`) | `Hn` | `↗ ↻ ×` | `32px` inline strip (`Panel · Update · Doctor · Setup`) + rule/skill status and health diagnostics. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=3-1297) |
| 12 | **OwO Monitor** | Native PTY (TUI) | `>_` | *none* | Native Rust TUI (`owo-monitor`) inside a standard PTY session; inherits terminal ANSI + `--terminal-*` tokens. | [Frame](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=3-1603) |

*(Generic non-product views—such as standalone `.glb`/`.stl` 3D Model viewers using pip `3D` and Markdown/HTML Artifacts using pip `◫`—follow the same WebView rules with `↗ ↻ ×` sub-bar actions.)*

---

## 7. Canonical Color Tokens & 9 Themes

All theme values are sourced from [themes/themes.json](../themes/themes.json) (`schemaVersion: 1.0.0`, `defaultPreset: "owo_brass"`).

### Default Theme: OwO Brass (`owo_brass`)

| CSS Variable | JSON Token | Hex / Value | Role |
|---|---|---|---|
| `--canvas-bg` | *(grid shell)* | `#090A0D` | Recessed outer canvas behind inset cards (dark themes; `#E2E8F0` for light) |
| `--bg-window` | `bg_window` | `#101113` | Primary window/ambient base (Anodized Black) |
| `--bg-panel` | `bg_panel` | `#17191D` | Inset cards, `40px` sub-bars, Row 3 command buttons (Milled Panel) |
| `--bg-surface` | `bg_surface` | `#121417` | Recessed wells, Buddy containers, buttons, plugin tiles |
| `--bg-surface-active` | `bg_surface_active` | `#1F2228` | Active tabs and pressed controls |
| `--bg-surface-hover` | `bg_surface_hover` | `#262A32` | Row and button hover fill |
| `--border-subtle` | `border_subtle` | `#262930` | Default card dividers, tree rail, button outlines |
| `--border-accent` | `border_accent` | `#8DB4FF` | Starlight Blue focus ring / sidebar base hue |
| `--sidebar-border` | *(role tint)* | `rgba(141, 180, 255, 0.36)` | Row 2 Col 1 Sessions card border |
| `--accent` | `accent_primary` | `#C8A86B` | Satin Brass primary accent, active ambient indicator |
| `--accent-hover` | `accent_primary_hover` | `#DEC084` | Brass highlight hover |
| `--accent-soft` | *(role tint)* | `rgba(200, 168, 107, 0.13)` | Active session row and accent button fill |
| `--accent-border` | *(role tint)* | `rgba(200, 168, 107, 0.42)` | Row 2 Col 2 Active Session card border |
| `--purple` | *(helper role)* | `#9B6BFF` | OwO Helper glyph and active accent |
| `--purple-soft` | *(helper role)* | `rgba(155, 107, 255, 0.14)` | Active Helper plugin tile and button fill |
| `--purple-border` | *(helper role)* | `rgba(155, 107, 255, 0.44)` | Row 2 Col 3 OwO Helper card border |
| `--purple-text` | *(helper role)* | `#C9B2FF` | Helper accent text |
| `--text-primary` | `text_primary` | `#ECEAE4` | Warm Ink headings, session titles, primary copy |
| `--text-secondary` | `text_secondary` | `#B8B6B0` | Folder headers, button labels |
| `--text-muted` | `text_muted` | `#8C8F96` | Metadata lines, counts, Row 3 footers, command shortcuts |
| `--status-running` | `status_running` | `#56D364` | Active / healthy / `happy` state |
| `--status-attention` | `status_attention` | `#E3B341` | Waiting on input / `working` / `context_warn` |
| `--status-stopped` | `status_stopped` | `#7C5CFF` | Calm / stopped / `idle` state |
| `--status-error` | `status_error` | `#FF6A5C` | Error / failed / `alert` state |
| `--terminal-bg` | `terminal_bg` | `#101113` | Native PTY background |
| `--terminal-fg` | `terminal_fg` | `#ECEAE4` | Native PTY foreground |
| `--terminal-cursor` | `terminal_cursor` | `#8DB4FF` | Native PTY cursor |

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

## 8. Figma Reference Index (16 Pages · 54 Frames — One Page Per Product)

Master file: **[OwO Ecosystem — Inset Canvas Grid & Cross-Product UI Mockups](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-2)**

| Page | Frames | Page ID | Link |
|---|---|---|---|
| **01 — Before, After & Spec** *(100% customizable color slots)* | 4 | `46:2` | [Open Page 01](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-2) |
| **02 — Coupled Driver & Live Artifacts** *(Pure terminal + WASM Browser)* | 5 | `46:3` | [Open Page 02](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-3) |
| **03 — Sidebar UX & OwO Iconography** *(Centered × ring, Pixel + Vector states)* | 3 | `46:4` | [Open Page 03](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-4) |
| **04 — Manage, Right Drawers & ⌘K** *(Workspaces/History, `⌘O` Dictation, `s:`/`t:`/`a:`/`>`)* | 6 | `46:5` | [Open Page 04](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-5) |
| **05 — OwO Mux (PTY & Monitor)** *(Bottom-bar Monitor trigger)* | 2 | `46:6` | [Open Page 05](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-6) |
| **06 — OwO Print** *(Live, 3D Plate, Queue, AMS)* | 4 | `46:7` | [Open Page 06](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-7) |
| **07 — OwO Control** *(Overview, Config/9 Themes/Default Agent, Approvals, Install, Setup, Console)* | 6 | `46:8` | [Open Page 07](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-8) |
| **08 — OwO Speak** *(Transcript first & clean lines, Overview, Settings, Permissions)* | 4 | `46:9` | [Open Page 08](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-9) |
| **09 — OwO Maker** *(Runs, Health, Config — approvals in Control)* | 3 | `46:10` | [Open Page 09](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-10) |
| **10 — OwO Pixel** *(Unified single studio: Canvas + bottom Timeline + right Layers/Palette/Picker)* | 1 | `46:11` | [Open Page 10](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-11) |
| **11 — OwO Engine** *(Single tab bar: 3D Viewport, Scripts, Shaders & WASM)* | 3 | `46:12` | [Open Page 11](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-12) |
| **12 — OwO Room** *(Visual meeting room + speaking ring, People & Settings, Recordings)* | 3 | `46:13` | [Open Page 12](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-13) |
| **13 — OwO Hardware** *(OwO Terminal AMOLED, OwO Pad, Firmware)* | 3 | `46:14` | [Open Page 13](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-14) |
| **14 — OwO Macros** *(System-wide key/HID intercept: Keymap, Setup)* | 2 | `46:15` | [Open Page 14](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-15) |
| **15 — OwO Harness** *(Visual Core Principles & Workflow diagrams, Doctor & Setup)* | 2 | `46:16` | [Open Page 15](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-16) |
| **16 — Vector Art Buddies & Ambient** *(Pixel→Vector all 16, 6 variations, 6 theme palettes)* | 3 | `46:17` | [Open Page 16](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-17) |

### Baseline Snapshot Archive ("Old Design UI")
Archived at `/Volumes/Tabletop/Office/OwO/old-design-ui/` (25 PNGs incl. 13 live headless Metal captures + exact Git SHAs: `owo-mux@1eaf8a8fef`, `owo-spec@b7c6a412c5`).

---

## 9. Locked Session Iconography, Right-Panel Context Switching & Sidebar Mechanics

### Borderless OwO Buddies (No Icon Box, No Kind Pip) & Theme-Adaptive Color Slots
- Every session in the sidebar is treated identically — **no box around the Buddy character** and **no bottom-right kind pip**.
- Render the chosen OwO Buddy bare at `24×24px`, with the **status dot (`9×9px` with `2px` panel cutout)** anchored at the Buddy's bottom-right corner.
- Session identity comes purely from the **Session Name** and **chosen OwO Buddy**; only the center viewport changes.
- **Theme-Adaptive Color Slots (Zero Hardcoded Hexes):** Every Buddy SVG binds its body fill to one of the active theme's **6 canonical semantic color slots** (`--accent`, `--border-accent`, `--purple`, `--status-running`, `--status-attention`, `--status-error`, plus `--text-muted` for neutrals), while eyes always stay **warm white (`#FFFFFF` / `#ECEAE4`, never black)**. Switching themes in `themes.json` automatically re-harmonizes all 16 Buddies and all Vector Ambient Top Bars.
- **Vector Buddy Finalists (Figma Page 16 [`46:17`](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=46-17)):** Moving from pixel art toward crisp vector Buddies preserving all 16 original silhouettes, narrowed to 3 finalists (all compatible with theme-adaptive `currentColor` + subtle white specular overlay):
  1. **#1 Tactile Soft-Gradient** (matches official `owo-mux.svg` squircle DNA)
  2. **#2 Flat High-Contrast Geometric** (maximum `24px` legibility)
  3. **#4 Anodized Duo-Tone (Matte + Specular Top)** (machined hardware feel)

### Context-Driven Right Panel & Two Session Primitives (Terminal + Unified Browser)
- **Two Fundamental Primitives:** OwO Mux has only two session types under the hood:
  1. **Terminal (`PTY`)** — native `libghostty-vt` terminal (`owo-mux`, `owo-spec`, `owo-monitor`). The right column displays the 4 Workspace Utility Drawers (`☑ Tickets · ◫ Artifacts · 🎙 Dictation · ⚙ Helper`) with the **Purple (`--purple-border`)** Global Helper.
  2. **Unified Browser (`WKWebView`)** — one browser engine hosting **everything visual**: Artifacts, compiled WASM games, arbitrary local/remote URLs, and all 10 OwO product UIs. The **entire right column** switches to that session's paired **Agent Driver Terminal** wearing the same **Brass (`--accent-border`)** outline as the center card.
- **Two-Tier Inherited Tool Surface** (tracked in [OwO-Workshop/owo-mux#675](https://github.com/OwO-Workshop/owo-mux/issues/675), mocked in [21:2](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=21-2) & [21:586](https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=21-586)):
  - **Tier 1 — Base `browser.*` Tools (inherited by every Browser session):** `browser.navigate`, `browser.click`, `browser.type`/`key`, `browser.screenshot`, `browser.dom_snapshot`, `browser.console_logs`, `browser.network_log`, and `browser.eval_js` — built into `owo-mux` so any coupled agent can drive and debug Artifacts, compiled WASM games, or dev URLs out of the box.
  - **Tier 2 — Product MCP Extensions:** Known OwO apps (`Engine`, `Pixel`, `Print`, `Maker`, `Artifacts`, etc.) layer typed MCP tools on top of Tier 1.

### Sidebar Mechanics: Hold-to-Close (`600ms`) & Drag-to-Reorder
- **Hold-to-Close:** Hover reveals `×`. Single-clicking never closes; holding `×` for `600ms` fills a crimson radial ring and sweeps crimson across the row (releasing early cancels cleanly).
- **Drag-to-Reorder:** Hover reveals `⋮⋮`. Dragging lifts a `1.5px` brass-bordered ghost card and draws a `2px` brass insertion rail (`●───`); hovering a folder highlights it in dashed brass and auto-expands collapsed folders after `400ms`.
