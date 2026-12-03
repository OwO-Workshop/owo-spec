# TERM-04 — Fix Blocking `F13` + `LT()` Keymap Collision, OwO Studio 1-Click Preset & OwO Helper Keypad Profiles

- **ID:** `TERM-04`
- **Repo:** `OwO-Workshop/owo-hardware`
- **Tier:** `M`
- **Depends On:** `TERM-03`

## Goal

Eliminate the blocking **F13 + `LT()` collision** between **OwO Pad**'s stock QMK/Vial keymap (`Left = LT(LAYER_MEDIA, KC_F13)`) and **OwO Helper** (`F13` = Hop, `Right Ctrl` = Talk), add a 1-click **"Talk / Hop / Confirm"** Vial preset in **OwO Studio**, make **OwO Helper**'s hotkeys configurable, and branch Setup Step 2 to support **OwO Pad (3-key)**, **Wooting UwU (6-key)**, and **Custom Keypad** profiles.

## Exact File Targets

- **OwO Pad QMK/Vial Firmware (`firmware/owo-pad/`):**
  - `firmware/owo-pad/keyboards/owo_pad/keymaps/vial/keymap.c:10-41` — replace colliding keymap with the locked conflict-free 4-layer **Talk / Hop / Confirm** layout (keeping `DYNAMIC_KEYMAP_LAYER_COUNT 4` and 100% physical 3-key reachability):
    - `LAYER_BASE (0)`: `KC_RCTL` *(unwrapped Talk — zero `LT()` modifier delay!)*, `LT(LAYER_MACROS, KC_F13)` *(Tap = Hop `F13`, Hold = Macros)*, `LT(LAYER_RGB, KC_ENT)` *(Tap = Confirm `Enter`, Hold = RGB/Macro 3)*.
    - `LAYER_MACROS (1)` *(Hold Middle)*: `KC_F16` *(Macro 1)*, `KC_TRNS`, `KC_F17` *(Macro 2)*.
    - `LAYER_RGB (2)` *(Hold Right)*: `KC_F18` *(Macro 3)*, `LT(LAYER_UTILITY, RGB_MOD)` *(Tap = Next RGB effect, Hold = Utility)*, `KC_TRNS`.
    - `LAYER_UTILITY (3)` *(Hold Right -> Hold Middle)*: `QK_BOOT`, `KC_TRNS`, `EE_CLR`.
  - `firmware/owo-pad/tests/qmk_stubs/quantum.h:19-28` — add stub keycode constants: `KC_RCTL (0x00E4u)`, `KC_F16 (0x006Bu)`, `KC_F17 (0x006Cu)`, `KC_F18 (0x006Du)`.
  - `firmware/owo-pad/tests/test_owo_pad_qmk_integration.c:13-16,241-259` — update layer enum constants and `test_compiled_vial_keymap_matches_locked_four_layer_layout` assertions; explicitly assert Key 0 on `LAYER_BASE` is unwrapped `KC_RCTL` (not `LT(...)`) and Key 1 tap is `KC_F13`.
  - `firmware/owo-pad/README.md:38-45` — update documented default 4-layer table.
- **OwO Studio Web Configurator (`host/web/`):**
  - `host/web/src/pad-controller.ts:56-138`:
    - Add `KC_RCTL: 0x00e4`, `KC_F16: 0x006b`, `KC_F17: 0x006c`, `KC_F18: 0x006d`, plus layer-tap encodings (`LT(1, KC_F13)`, `LT(2, KC_ENT)`, `LT(3, RGB_MOD)`) to `QMK_KEYCODE_MAP` and `PAD_COMMON_KEYCODES`.
    - Update `DEFAULT_LAYER_ZERO` and `DEFAULT_LAYERS` to match the locked 4-layer Talk / Hop / Confirm layout (`Talk`, `Hop`, `Confirm` on Layer 0; `Macro 1`/`Macro 2` on Layer 1; `Macro 3`/`RGB Next` on Layer 2; `UF2 Boot`/`EE Clear` on Layer 3).
    - Add `applyTalkHopConfirmPreset()` method writing all 4 layers (12 slots) over VIA `VIA_CMD_DYNAMIC_KEYMAP_SET_KEYCODE` packets when connected via Vial WebHID and updating virtual Twin state immediately.
    - Clean stale comments referencing deleted `firmware/owo-pad/core/owo_pad_keymap_logic.c`.
  - `host/web/index.html:309-348` & `host/web/src/main.ts` — add a **1-click "Apply Talk / Hop / Confirm Preset"** button in the OwO Pad tab with confirmation toast.
  - `host/web/tests/web.test.ts` — add Vitest assertions verifying `KC_RCTL` (`0x00e4`), `KC_F16`..`KC_F18`, `LT()` packet encoding, and `applyTalkHopConfirmPreset()` sending the exact 12 VIA packets.
- **OwO Helper macOS Companion (`host/helper-macos/`):**
  - `host/helper-macos/src/setup.swift:9,181-200,233-240`:
    - Branch Step 2 into a **Keypad Profile Selector** (`enum KeypadProfile: String, CaseIterable { case owoPad, wootingUwu, custom }`):
      1. **OwO Pad (3-key)** *(default)* — button to open **OwO Studio** (`#pad`) to apply the 1-click Talk / Hop / Confirm preset, explains hold-layer macros (`Hold Hop + Left = F16`, `Hold Hop + Right = F17`, `Hold Confirm + Left = F18`), and runs live key verification.
      2. **Wooting UwU (6-key)** — preserves the Wootility share code + onboard slot 1 instructions.
      3. **Custom Keypad / Keyboard** — lists the 6 keycodes (`Right Ctrl`, `F13`, `Return`, `F16`, `F17`, `F18`) + live key check + lets users remap hotkeys.
    - Persist selected `KeypadProfile` in `UserDefaults` so `MenuBarWindow` shows the matching 3-key or 6-key visual reference and links to OwO Studio vs Wootility appropriately.
  - `host/helper-macos/src/core.swift`, `main.swift`, `menubar.swift`, `tests.swift`:
    - Support configurable Hop + Macro 1–3 hotkeys via optional `~/.config/owo/hotkeys.json` (e.g., `{"hop": "F13", "macros": ["F16", "F17", "F18"]}`, defaulting to `F13` + `F16`–`F18` when absent) and re-register Carbon hotkeys cleanly on save without breaking plain-array `~/.config/owo/actions.json`.

## Acceptance Criteria

- [ ] `firmware/owo-pad/keyboards/owo_pad/keymaps/vial/keymap.c` assigns `KC_RCTL` (unwrapped) to Left, `LT(LAYER_MACROS, KC_F13)` to Middle, and `LT(LAYER_RGB, KC_ENT)` to Right, with `KC_F16`–`KC_F18`, `RGB_MOD`, `QK_BOOT`, and `EE_CLR` all physically reachable across Layers 1–3.
- [ ] `make -C firmware/owo-pad test` passes all C unit tests, QMK integration tests, and `validate_qmk_vial_json.py`.
- [ ] OwO Studio includes `KC_RCTL` and `KC_F16`–`KC_F18` in `QMK_KEYCODE_MAP`, defaults to Talk / Hop / Confirm, and exposes a 1-click **Apply Talk / Hop / Confirm Preset** button verified by Vitest.
- [ ] OwO Helper Setup Step 2 offers all 3 keypad profiles (**OwO Pad 3-key**, **Wooting UwU 6-key**, **Custom Keypad**) and supports configurable Hop/Macro hotkeys with pure unit tests in `tests.swift`.

## Verification Commands

```bash
make -C firmware/owo-pad test
npm --prefix host run ci
./host/helper-macos/install.sh test
./host/helper-macos/install.sh build
```
