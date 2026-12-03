---
id: BK-01
title: Create unified macOS app icons, favicons, and original OwO Buddy pixel sprites
repo: owo-mux, owo-terminal (cross-repo brand assets)
priority: P1
depends_on:
  - Brand Kit sign-off (BRAND-KIT.md)
---

# BK-01: Brand Assets, App Icons & Open-Licensed OwO Buddy Sprites

## Problem

Three visual gaps block a cohesive public launch of **The OwO Line**:

1. **`OwO Mux.app`** has no unified macOS `.icns` icon matching the anodized black + satin brass + glowing `O w O` aesthetic.
2. **`OwO Helper.app`** (migrating from `3-key-claude` into `owo-terminal/host/helper-macos/`) still draws a `UwU` face in `helper/icon.swift` and `helper/menubar.swift` instead of the `OwO` face with the Satin Brass hairline accent.
3. **`owo-mux`** embeds three sprite sheets copied from the private Fitness Frenzy repo (`assets/fitness-frenzy/pets.png`, `robot_spritesheet_full.png`, `misc_sprite_sheet.png`). Those assets cannot ship in a public Apache-2.0 repository and must be replaced with clean-room, original open-licensed **OwO Buddy** sprites.

## Scope & Deliverables

### 1. Procedural macOS `.icns` App Icons + Menu-Bar Icon
- **`OwO Helper.app` (`owo-terminal/host/helper-macos/`):**
  - Update the vector icon generator (`icon.swift`) to draw an Anodized Black (`#101113`) Apple squircle (`824/1024`, `n=5`) with a crisp Satin Brass (`#C8A86B`) bottom hairline accent, a Keycap Gray (`#949494`) `OwO` face (open round `O` eyes + clean `w` mouth), and three 3D XDA keycaps (`#949494` top, `#5E5E5E` skirt).
  - Keep dedicated pixel-snapped variants at `16 px` and `32 px` so small Finder/Spotlight sizes stay crisp.
  - Update the `18x18` pt (`36x36` px `@2x`) monochrome `isTemplate = true` menu-bar icon in `menubar.swift` from `UwU` to `OwO`.
  - Update the `.dmg` drag-to-Applications background (`640x400` `@1x`/`@2x`) to use `#101113` + `#C8A86B` arc/chevron.
- **`OwO Mux.app` (`owo-mux/scripts/` + app bundle resources):**
  - Add a deterministic vector icon generator producing `AppIcon.iconset` -> `AppIcon.icns` (`16` to `1024` px): Anodized Black (`#101113`) squircle, subtle 2x2 milled terminal grid, glowing `O w O` eyes (`#7C5CFF` / `#39C5CF`), and a Satin Brass (`#C8A86B`) base hairline bar.
  - Export a `512x512` PNG mark for README/docs usage.

### 2. Web Favicons (OwO Studio & Docs)
- Create a crisp inline SVG favicon (`favicon.svg`, under `1 kB`) showing the `O w O` mark on `#101113` with a `#C8A86B` accent border, plus a `180x180` `apple-touch-icon.png` for `owo-terminal/host/web/`.

### 3. Clean-Room 8-Character Minimal 2-Color OwO Standard Kit (`IconPackId::OwOStandard`, v2 Pincer-Family Spec)
- **Strict 2-Color Rule (enforced by automated test):** Every character frame uses **strictly 2 opaque colors: 1 flat signature color (from `tokens/tokens.json`) + Pure White (`#FFFFFF`)** for eyes, `w` mouth, and floating pose text (`!`, `?`, `z`). Zero outlines, zero gradients, zero multi-tone shading, zero screen bezels.
- **Chunky `16x16` Logical Pixel Grid:** Upscaled `4x` nearest-neighbor to `64x64` Retina RGBA (crisp, ultra-simple silhouettes modeled directly on **Pincer** - Space Invaders / pocket critter simplicity).
- Author the original Apache-2.0 character kit in `owo-brand-kit/assets/owo-buddies/` (ready to copy into `crates/owo-mux-app/assets/owo-buddies/` in `MUX-04`, deleting `IconPackId::FitnessFrenzy` and `assets/fitness-frenzy/` completely):
  - `assets/owo-buddies/owo-buddies-sheet.png`: `512x2048` master atlas (`64x64` Retina BGRA8/RGBA frames, `16x16` logical grid @4x, 8 characters × 4 poses × 8 frames, transparent RGBA - zero purple chroma-key workaround).
  - `assets/owo-buddies/strips/<slug>.png`: 8 per-character `512x256` strips.
  - `assets/owo-buddies/markers.png`: pure-white (`#FFFFFF`) floating pose text badge strip (`!`, `?`, `z`).
  - `assets/owo-buddies/svg/<slug>.svg`: 8 crisp vector masters (`viewBox="0 0 16 16"`, `shape-rendering="crispEdges"`, strictly 2 colors).
  - `assets/owo-buddies/owo-buddies.json`: machine-readable frame, pose, and expression manifest.
  - `assets/owo-buddies/generate_owo_buddies.py`: deterministic clean-room Apache-2.0 generator with automated 2-color invariant check.
  - `assets/owo-buddies/concepts/owo-characters-concept.jpg`: studio concept sheet reference (live Figma master: [The OwO Line — Mux Character Kit](https://www.figma.com/design/bzS5pV0RQojAI8gV93vyxj/The-OwO-Line-%E2%80%94-Mux-Character-Kit?node-id=12-3)).
- **8 Default `OwOStandard` Characters (rebranding `IconPackId::CodeBuddyStandard` → `IconPackId::OwOStandard` `#[default]`, slug `"owo_standard"`, label `"OwO"`, replacing `StandardBuddy::ALL` 1:1 with `pincer` #1 flagship and `spark` replacing `orb`, while keeping `IconPackId::Agent` `"Agent (Auto)"` as Pack 2):**
  1. `pincer` ("Pincer") - Alert Coral `#FF6A5C` + `#FFFFFF` (flagship blocky pixel crab with raised claws & 4 legs)
  2. `owo_bot` ("Owo") - Starlight Blue `#8DB4FF` + `#FFFFFF` (blocky invader-bot with 2 antenna nubs & 2 feet)
  3. `neko` ("Neko") - Idle Violet `#7C5CFF` + `#FFFFFF` (blocky pixel cat with 2 triangle ears & tiny tail)
  4. `clack` ("Clack") - Satin Brass `#C8A86B` + `#FFFFFF` (blocky keycap-critter with top switch stem & 2 feet)
  5. `pip` ("Pip") - Status Green `#56D364` + `#FFFFFF` (blocky blob/frog-bot with tiny arms & 2 feet)
  6. `hex` ("Hex") - Telemetry Cyan `#39C5CF` + `#FFFFFF` (blocky hex chip-critter with 2 feelers & 3 pin-feet)
  7. `spark` ("Spark") - Working Amber `#E3B341` + `#FFFFFF` (blocky axolotl/star-tuft critter with side frills & 2 feet)
  8. `wisp` ("Wisp") - Keycap Gray `#949494` + `#FFFFFF` (blocky 3-bump wavy pixel ghost)
- **4-Pose × 8-Frame Animation Contract (`64x64` Retina, `512x256` strips, `512x2048` atlas):**
  - `Typing` (`125 ms` / 8 fps): 1 px limb/ear/claw wiggle, eye glance, blink `- w -` on frame 6.
  - `Waving` (`125 ms` / 8 fps, Needs Attention): 1–2 px hop, `^ w ^` happy eyes, crisp white `!` badge.
  - `Snoozing` (`500 ms` / 2 fps, Stopped): uniformly dimmed ~62% luma (still strictly 2 colors), `u _ u` sleepy eyes, drifting white `z`.
  - `Alarmed` (`110 ms` / ~9 fps, Error): ±1 px shake, `! w !` / `> w <` startled eyes, flashing white `?` badge.
- In `MUX-04`, wire `buddy_sprites.rs`, `standard_pack.rs`, and `icon_packs.rs` to load from `assets/owo-buddies/` and drop the Fitness Frenzy pack and purple chroma-key constant.

## Acceptance Criteria

- [ ] `OwO Mux.app` and `OwO Helper.app` both ship deterministic vector-generated `.icns` icons passing `iconutil -c icns` with all 10 macOS iconset sizes (`16x16` through `512x512@2x`).
- [ ] `OwO Helper.app` menu-bar icon renders as a crisp `18x18` pt monochrome `OwO` template image in both macOS Light and Dark menu bars.
- [ ] `owo-terminal/host/web/` uses the unified `favicon.svg` and `apple-touch-icon.png`.
- [ ] Zero files remain under `assets/fitness-frenzy/` in `owo-mux`, and `git grep -E "fitness-frenzy|fitness_frenzy|Fitness Frenzy|FitnessFrenzy|CodeBuddyStandard|LilCoach|lilcoach"` returns zero hits in `owo-mux`.
- [ ] All 8 Pincer-family `OwOStandard` companions (`pincer`, `owo_bot`, `neko`, `clack`, `pip`, `hex`, `spark`, `wisp`), the `512x2048` master atlas (`owo-buddies-sheet.png`), 8 `512x256` strips, 8 `viewBox="0 0 16 16"` (`shape-rendering="crispEdges"`) SVGs, `markers.png`, `owo-buddies.json`, and `generate_owo_buddies.py` are authored clean-room under Apache-2.0, pass the automated strict 2-color invariant check (1 flat signature color + `#FFFFFF`, zero outlines/gradients/bezels), render at `16x16` logical @4x (`64x64` Retina) without blur or chroma-key artifacts, and pass `buddy_sprites.rs` tests and `buddy_sprites_bench`.
- [ ] Every icon and sprite color matches `tokens/tokens.json`.

## Verification

```bash
# OwO Helper iconset & Swift tests (inside owo-terminal/host/helper-macos)
swift icon.swift ./build/icon-test && iconutil -c icns ./build/icon-test/AppIcon.iconset

# Brand Kit OwO Standard Character Kit sanity check (inside owo-brand-kit)
python3 assets/owo-buddies/generate_owo_buddies.py
test -f assets/owo-buddies/owo-buddies-sheet.png
test -f assets/owo-buddies/markers.png
test -f assets/owo-buddies/owo-buddies.json

# OwO Mux iconset, sprite tests & clean-room check (inside owo-mux)
./scripts/ci.sh check
cargo test -p owo-mux-app buddy_sprites
! git grep -E "fitness-frenzy|fitness_frenzy|Fitness Frenzy|FitnessFrenzy|CodeBuddyStandard|LilCoach|lilcoach"
```
