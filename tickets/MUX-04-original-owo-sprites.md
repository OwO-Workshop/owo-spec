# MUX-04 — Replace Fitness Frenzy Pack with the 8-Character Minimal 2-Color OwO Standard Kit (`IconPackId::OwOStandard`)

- **ID:** `MUX-04`
- **Repo:** `OwO-Workshop/owo-mux`
- **Tier:** `M`
- **Depends On:** `BK-01`, `MUX-03`

## Goal

Delete `IconPackId::FitnessFrenzy` (all 13 Fitness Frenzy pets, `assets/fitness-frenzy/*.png`, and the purple chroma-key workaround) completely from **OwO Mux**, and rebrand `IconPackId::CodeBuddyStandard` to **`IconPackId::OwOStandard`** (`#[default]`, slug `"owo_standard"`, label `"OwO"`) backed by the clean-room Apache-2.0 **v2 Minimal 2-Color Pincer-Family Character Kit** — chunky `16×16` logical critters upscaled `4×` nearest-neighbor to `64×64` Retina RGBA using **strictly 2 opaque colors per frame** (1 flat signature color from `tokens.json` + Pure White `#FFFFFF` for eyes, `w` mouth, and floating pose text `!`, `?`, `z`). Keep `IconPackId::Agent` (`"Agent (Auto)"`) as the second pack, extended to open CLI agents alongside Claude Code, Codex, Gemini/Antigravity, and Shell.

## Canonical Spec (v2 Minimal 2-Color Pincer-Family)

### Visual & Invariant Rules
- **Strict 2-color rule (enforced by automated test):** Every character frame uses **strictly 2 opaque colors: 1 flat signature color (from `tokens.json`) + Pure White (`#FFFFFF`)** for eyes, `w` mouth, and floating pose text (`!`, `?`, `z`). Zero outlines, zero gradients, zero multi-tone shading, zero screen bezels.
- **Chunky `16×16` logical pixel grid:** Upscaled `4×` via nearest-neighbor to `64×64` Retina BGRA8/RGBA on a transparent background (zero purple chroma-key hack), modeled directly on **Pincer** (Space Invaders / pocket critter simplicity).
- **SVG masters:** `viewBox="0 0 16 16"` with `shape-rendering="crispEdges"`, strictly 2 colors.

### Icon Packs (`icon_packs.rs`)
- **Delete:** `IconPackId::FitnessFrenzy` (and `BuddyIconId::FitnessFrenzy`, `FITNESS_FRENZY_ICONS`, `as_fitness_frenzy()`).
- **Default Pack (Pack 1):** Rebrand `IconPackId::CodeBuddyStandard` → **`IconPackId::OwOStandard`** (`#[default]`, slug `"owo_standard"`, label `"OwO"`).
  - Keep legacy parse aliases `"codebuddystandard" | "codebuddy" | "standard"` in `IconPackId::parse` so existing configs and MCP scripts migrate without breaking.
  - Legacy `"fitnessfrenzy"` pack or species entries in old `sessions.json` / `settings.json` files degrade deterministically to `IconPackId::OwOStandard` instead of failing restore.
- **Auto Pack (Pack 2):** Keep `IconPackId::Agent` (`"Agent (Auto)"`) and extend it to support open CLI agents alongside Claude Code, Codex, Gemini/Antigravity, and Shell.

### 8 Default `OwOStandard` Characters (Replacing `StandardBuddy::ALL` 1:1 — `pincer` #1 Flagship, `spark` Replaces `orb`)

| # | Slug | Label | Signature Color + White | Silhouette (`16×16` Logical) |
|---|---|---|---|---|
| 1 | `pincer` | **Pincer** | Alert Coral `#FF6A5C` + `#FFFFFF` | Flagship blocky pixel crab with raised claws & 4 legs |
| 2 | `owo_bot` | **Owo** | Starlight Blue `#8DB4FF` + `#FFFFFF` | Blocky invader-bot with 2 antenna nubs & 2 feet |
| 3 | `neko` | **Neko** | Idle Violet `#7C5CFF` + `#FFFFFF` | Blocky pixel cat with 2 triangle ears & tiny tail |
| 4 | `clack` | **Clack** | Satin Brass `#C8A86B` + `#FFFFFF` | Blocky keycap-critter with top switch stem & 2 feet |
| 5 | `pip` | **Pip** | Status Green `#56D364` + `#FFFFFF` | Blocky blob/frog-bot with tiny arms & 2 feet |
| 6 | `hex` | **Hex** | Telemetry Cyan `#39C5CF` + `#FFFFFF` | Blocky hex chip-critter with 2 feelers & 3 pin-feet |
| 7 | `spark` | **Spark** | Working Amber `#E3B341` + `#FFFFFF` | Blocky axolotl/star-tuft critter with side frills & 2 feet |
| 8 | `wisp` | **Wisp** | Keycap Gray `#949494` + `#FFFFFF` | Blocky 3-bump wavy pixel ghost |

### 4-Pose × 8-Frame Animation Contract (`64×64` Retina, `512×256` Strips, `512×2048` Master Atlas)
- **`Typing`** (`125 ms` / 8 fps): 1 px limb/ear/claw wiggle, eye glance, blink `- w -` on frame 6.
- **`Waving`** (`125 ms` / 8 fps, `NeedsAttention`): 1–2 px hop, `^ w ^` happy eyes, crisp white `!` badge.
- **`Snoozing`** (`500 ms` / 2 fps, `Stopped`): uniformly dimmed ~62% luma (still strictly 2 colors), `u _ u` sleepy eyes, drifting white `z`.
- **`Alarmed`** (`110 ms` / ~9 fps, `Error`): ±1 px shake, `! w !` / `> w <` startled eyes, flashing white `?` badge.

## Exact File Targets

- **Delete:**
  - `crates/owo-mux-app/assets/fitness-frenzy/pets.png`
  - `crates/owo-mux-app/assets/fitness-frenzy/robot_spritesheet_full.png`
  - `crates/owo-mux-app/assets/fitness-frenzy/misc_sprite_sheet.png`
- **Add (copied from `owo-brand-kit/assets/owo-buddies/`):**
  - `crates/owo-mux-app/assets/owo-buddies/owo-buddies-sheet.png` — `512×2048` master atlas (8 chars × 4 poses × 8 frames @ `64×64` Retina, `16×16` logical @4x, transparent RGBA — zero purple chroma-key hack, strictly 2 opaque colors per frame).
  - `crates/owo-mux-app/assets/owo-buddies/strips/<slug>.png` — 8 per-character `512×256` strips (`pincer`, `owo_bot`, `neko`, `clack`, `pip`, `hex`, `spark`, `wisp`).
  - `crates/owo-mux-app/assets/owo-buddies/markers.png` — pure-white (`#FFFFFF`) floating pose text badge strip (`!`, `?`, `z`).
  - `crates/owo-mux-app/assets/owo-buddies/svg/<slug>.svg` — 8 crisp `viewBox="0 0 16 16"` (`shape-rendering="crispEdges"`) strictly 2-color vector masters.
  - `crates/owo-mux-app/assets/owo-buddies/owo-buddies.json` — machine-readable frame/pose/expression manifest.
  - `crates/owo-mux-app/assets/owo-buddies/generate_owo_buddies.py` — deterministic clean-room Apache-2.0 generator.
  - `crates/owo-mux-app/assets/owo-buddies/README.md` — asset provenance, Apache-2.0 license, `16×16` @4x grid geometry, and strict 2-color rule.
- **Update Core & App Code:**
  - `crates/owo-mux-core/src/icon_packs.rs` — remove `IconPackId::FitnessFrenzy` / `FITNESS_FRENZY_ICONS` / `BuddyIconId::FitnessFrenzy`; rebrand `IconPackId::CodeBuddyStandard` → `IconPackId::OwOStandard` (`#[default]`, slug `"owo_standard"`, label `"OwO"`, legacy aliases `"codebuddystandard" | "codebuddy" | "standard"`); replace `StandardBuddy::ALL` 1:1 with the 8 Pincer-family `OwOStandard` characters (`pincer`, `owo_bot`, `neko`, `clack`, `pip`, `hex`, `spark`, `wisp`); keep `IconPackId::Agent` (`"Agent (Auto)"`) as Pack 2 and extend it to open CLI agents alongside Claude Code, Codex, Gemini/Antigravity, and Shell.
  - `crates/owo-mux-core/src/domain.rs` — remove Fitness Frenzy `BuddySpecies` variants (`Mumbo`, `Crypto`, `LilCoach`, `Jumper`, `Shiney`, `MrMelts`, `Cake`, `Caky3`, `MiniCoach`, `Bronze`..`Diamond`), `PETS_SHEET_FRAME_COUNT`, and `ROBOT_SHEET_FRAME_COUNT`.
  - `crates/owo-mux-core/src/buddies.rs` — default `BuddyStateController` to `IconPackId::OwOStandard`; update docstrings, frame counts (`8` frames across all 4 poses), and persistence/restore logic so legacy Fitness Frenzy species or pack IDs in old `sessions.json` / `settings.json` fall back cleanly to deterministic `OwOStandard` rotation instead of failing restore.
  - `crates/owo-mux-app/src/buddy_sprites.rs` & `crates/owo-mux-app/src/standard_pack.rs` — delete `PETS_SHEET_PNG`/`ROBOT_SHEET_PNG`/`MISC_SHEET_PNG`, `FITNESS_FRENZY_SHEETS`, and `ROBOT_BACKGROUND_KEY_RGBA`; load `assets/owo-buddies/owo-buddies-sheet.png` (`512×2048`) and `assets/owo-buddies/markers.png` via `include_bytes!` (validating sheet dimensions and rendering `64×64` Retina BGRA8/RGBA frames for all 8 characters × 4 poses × 8 frames).
  - `crates/owo-mux-app/src/panels/buddies_sliver.rs`, picker/settings UI, `crates/owo-mux-app/tests/buddy_sprites.rs`, `crates/owo-mux-core/tests/buddies.rs`, `crates/owo-mux-app/benches/buddy_sprites_bench.rs` — update pack tabs (`OwO`, `Agent (Auto)`), character fixtures (`pincer` #1), automated strict 2-color pixel-count test per frame, assertions, and benchmarks.

## Acceptance Criteria

- [ ] `crates/owo-mux-app/assets/fitness-frenzy/` is completely removed from the repo.
- [ ] `IconPackId::FitnessFrenzy` is deleted; `IconPackId::OwOStandard` is `#[default]` (slug `"owo_standard"`, label `"OwO"`, parsing `"codebuddystandard" | "codebuddy" | "standard"` as legacy aliases); `IconPackId::Agent` (`"Agent (Auto)"`) remains Pack 2 with open CLI agent coverage.
- [ ] All 8 `OwOStandard` characters (`pincer`, `owo_bot`, `neko`, `clack`, `pip`, `hex`, `spark`, `wisp`) decode cleanly via `include_bytes!`, pass bounds validation against `owo-buddies-sheet.png` (`512×2048`), and render all 4 `BuddyPose` states (`Typing`, `Waving`, `Snoozing`, `Alarmed` × 8 frames) at `16×16` logical @4x (`64×64` Retina) with zero chroma-key artifacts.
- [ ] Automated test enforces the **strict 2-color invariant** across every character frame (every opaque pixel is either that character's single flat signature color — uniformly dimmed ~62% for `Snoozing` — or `#FFFFFF` / dimmed white; zero outlines, zero gradients, zero third colors).
- [ ] All 8 SVG masters use `viewBox="0 0 16 16"`, `shape-rendering="crispEdges"`, and strictly 2 colors.
- [ ] Old `sessions.json` / `settings.json` files referencing removed Fitness Frenzy packs or species names degrade gracefully to deterministic `OwOStandard` companions instead of failing session restore.
- [ ] Custom agent-supplied RGBA sprites (`set_buddy_sprite`) continue to work unchanged.
- [ ] `grep -rnE "fitness-frenzy|fitness_frenzy|Fitness Frenzy|FitnessFrenzy|CodeBuddyStandard|LilCoach|MrMelts" crates/ docs/ README.md` returns zero hits.

## Verification Commands

```bash
test ! -d crates/owo-mux-app/assets/fitness-frenzy
test -f crates/owo-mux-app/assets/owo-buddies/owo-buddies-sheet.png
test -f crates/owo-mux-app/assets/owo-buddies/markers.png
test -f crates/owo-mux-app/assets/owo-buddies/owo-buddies.json
grep -rnE "fitness-frenzy|fitness_frenzy|Fitness Frenzy|FitnessFrenzy|CodeBuddyStandard|LilCoach|MrMelts" crates/ docs/ README.md || true
cargo test --workspace -- buddy
./scripts/ci.sh check
```
