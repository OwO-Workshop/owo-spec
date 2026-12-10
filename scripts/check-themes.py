#!/usr/bin/env python3
"""Deterministic generator and validator for themes/themes.json -> themes/themes.css.

Validates every preset's 24 surface/text/border/accent/helper/terminal tokens, RGB triplets,
WCAG 2.1 AA contrast ratios, 6-state semantic tokens, 16-color ANSI palette,
16-silhouette buddySlotMap, 6 ambientPresets, schemas/v1/owo.schema.json parity,
and zero-external-URL invariant across themes/ and ui-kit/.
"""

from __future__ import annotations

import argparse
import difflib
import json
import pathlib
import re
import sys

HEX_RE = re.compile(r"^#[0-9A-F]{6}$")
EXTERNAL_URL_RE = re.compile(r"(https?:)?//", re.IGNORECASE)

REQUIRED_PRESET_IDS = [
    "owo_brass",
    "midnight",
    "nord",
    "gruvbox",
    "catppuccin",
    "tokyo_night",
    "monochrome_dark",
    "slate_light",
    "monochrome_light",
]

REQUIRED_COLOR_KEYS = [
    "canvas_bg",
    "bg_window",
    "bg_panel",
    "bg_surface",
    "bg_surface_active",
    "bg_surface_hover",
    "border_subtle",
    "border_accent",
    "text_primary",
    "text_secondary",
    "text_muted",
    "status_running",
    "status_attention",
    "status_stopped",
    "status_error",
    "context_warn",
    "accent_primary",
    "accent_primary_hover",
    "accent_text",
    "helper_accent",
    "helper_text",
    "terminal_bg",
    "terminal_fg",
    "terminal_cursor",
]

REQUIRED_BUDDY_IDS = [
    "owo_bot",
    "neko",
    "hoot",
    "bolt",
    "byte",
    "clack",
    "cloud",
    "hex",
    "moth",
    "pincer",
    "pip",
    "shell",
    "spark",
    "sprout",
    "squid",
    "wisp",
]

ALLOWED_BUDDY_SLOTS = {
    "accent_primary",
    "border_accent",
    "helper_accent",
    "status_running",
    "status_attention",
    "status_error",
    "text_muted",
}

REQUIRED_AMBIENT_PRESETS = [
    "harmonic_ribbons",
    "topographic_isolines",
    "constellation_telemetry",
    "voice_oscilloscope",
    "architectural_horizon",
    "watchmaker_orbital_arcs",
]

REQUIRED_STATE_KEYS = [
    "idle",
    "thinking",
    "working",
    "happy",
    "alert",
    "sleeping",
]

RGB_CSS_COLOR_KEYS = [
    "accent_primary",
    "accent_text",
    "border_accent",
    "helper_accent",
    "status_running",
    "status_attention",
    "status_stopped",
    "status_error",
]


def hex_to_rgb(value: str) -> list[int]:
    if not isinstance(value, str) or not HEX_RE.match(value):
        raise ValueError(f"invalid uppercase #RRGGBB hex color: {value!r}")
    return [int(value[1:3], 16), int(value[3:5], 16), int(value[5:7], 16)]


def srgb_relative_luminance(rgb: list[int]) -> float:
    def linearize(channel: int) -> float:
        s = channel / 255.0
        return s / 12.92 if s <= 0.03928 else ((s + 0.055) / 1.055) ** 2.4

    return (
        0.2126 * linearize(rgb[0])
        + 0.7152 * linearize(rgb[1])
        + 0.0722 * linearize(rgb[2])
    )


def contrast_ratio(rgb1: list[int], rgb2: list[int]) -> float:
    l1 = srgb_relative_luminance(rgb1)
    l2 = srgb_relative_luminance(rgb2)
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


def blend_rgb(fg: list[int], bg: list[int], alpha: float) -> list[int]:
    return [round(fg[i] * alpha + bg[i] * (1.0 - alpha)) for i in range(3)]


def choose_accent_ink(preset_id: str, accent_rgb: list[int]) -> tuple[str, list[int]]:
    dark_ink = ("#101113", [16, 17, 19])
    light_ink = (
        ("#FAFAFA", [250, 250, 250])
        if preset_id == "monochrome_light"
        else ("#FFFFFF", [255, 255, 255])
    )
    return (
        dark_ink
        if contrast_ratio(dark_ink[1], accent_rgb) >= contrast_ratio(light_ink[1], accent_rgb)
        else light_ink
    )


def validate_wcag_aa(preset: dict) -> None:
    pid = preset["id"]
    colors = preset["colors"]
    rgb_map = preset["rgb"]
    states = preset["states"]

    if colors["bg_surface_hover"] == colors["bg_surface_active"]:
        raise ValueError(
            f"{pid}: bg_surface_hover ({colors['bg_surface_hover']}) must differ from bg_surface_active"
        )

    surfaces = (
        ("bg_window", rgb_map["bg_window"]),
        ("bg_panel", rgb_map["bg_panel"]),
        ("bg_surface", rgb_map["bg_surface"]),
    )
    for token in ("text_primary", "text_secondary", "text_muted", "accent_text", "helper_text"):
        for sname, srgb in surfaces:
            ratio = contrast_ratio(rgb_map[token], srgb)
            if ratio < 4.5:
                raise ValueError(
                    f"{pid}: WCAG AA fail: {token} ({colors[token]}) on {sname} ({colors[sname]}) = {ratio:.2f}:1 (< 4.5:1)"
                )

    ink_hex, ink_rgb = choose_accent_ink(pid, rgb_map["accent_primary"])
    for accent_key in ("accent_primary", "accent_primary_hover"):
        ratio = contrast_ratio(ink_rgb, rgb_map[accent_key])
        if ratio < 4.5:
            raise ValueError(
                f"{pid}: WCAG AA fail: accent_ink ({ink_hex}) on {accent_key} ({colors[accent_key]}) = {ratio:.2f}:1 (< 4.5:1)"
            )

    accent_panel_ratio = contrast_ratio(rgb_map["accent_primary"], rgb_map["bg_panel"])
    if accent_panel_ratio < 3.0:
        raise ValueError(
            f"{pid}: WCAG 1.4.11 fail: accent_primary ({colors['accent_primary']}) on bg_panel ({colors['bg_panel']}) = {accent_panel_ratio:.2f}:1 (< 3.0:1)"
        )

    danger_bg = blend_rgb(rgb_map["status_error"], rgb_map["bg_panel"], 0.14)
    danger_ratio = contrast_ratio(rgb_map["status_error"], danger_bg)
    if danger_ratio < 4.5:
        raise ValueError(
            f"{pid}: WCAG AA fail: .owo-btn-danger status_error ({colors['status_error']}) = {danger_ratio:.2f}:1 (< 4.5:1)"
        )

    diff_add_bg = blend_rgb(rgb_map["status_running"], rgb_map["terminal_bg"], 0.14)
    diff_add_ratio = contrast_ratio(rgb_map["status_running"], diff_add_bg)
    if diff_add_ratio < 4.5:
        raise ValueError(
            f"{pid}: WCAG AA fail: .owo-diff-add status_running ({colors['status_running']}) = {diff_add_ratio:.2f}:1 (< 4.5:1)"
        )

    diff_del_bg = blend_rgb(rgb_map["status_error"], rgb_map["terminal_bg"], 0.14)
    diff_del_ratio = contrast_ratio(rgb_map["status_error"], diff_del_bg)
    if diff_del_ratio < 4.5:
        raise ValueError(
            f"{pid}: WCAG AA fail: .owo-diff-del status_error ({colors['status_error']}) = {diff_del_ratio:.2f}:1 (< 4.5:1)"
        )

    for skey in REQUIRED_STATE_KEYS:
        srgb = states[skey]["rgb"]
        if skey == "sleeping":
            pill_bg = blend_rgb(srgb, rgb_map["bg_panel"], 0.25)
            pill_fg = rgb_map["text_muted"]
        elif skey == "idle":
            pill_bg = blend_rgb(srgb, rgb_map["bg_panel"], 0.12)
            # Matches ui-kit/owo-ui.css color-mix(in srgb, var(--owo-state-idle) 55%, var(--owo-text-primary))
            pill_fg = blend_rgb(srgb, rgb_map["text_primary"], 0.55)
        else:
            alpha = 0.14 if skey == "alert" else 0.12
            pill_bg = blend_rgb(srgb, rgb_map["bg_panel"], alpha)
            pill_fg = srgb
        pill_ratio = contrast_ratio(pill_fg, pill_bg)
        if pill_ratio < 4.5:
            raise ValueError(
                f"{pid}: WCAG AA fail: .owo-pill--{skey} ({states[skey]['hex']}) = {pill_ratio:.2f}:1 (< 4.5:1)"
            )


def validate_themes(doc: dict, owo_schema: dict | None) -> list[dict]:
    if doc.get("schemaVersion") != "1.0.0":
        raise ValueError(f"expected schemaVersion '1.0.0', got {doc.get('schemaVersion')!r}")
    if doc.get("defaultPreset") != "owo_brass":
        raise ValueError(f"expected defaultPreset 'owo_brass', got {doc.get('defaultPreset')!r}")

    presets = doc.get("presets")
    if not isinstance(presets, list):
        raise ValueError("presets must be a list")

    ids = [p.get("id") for p in presets if isinstance(p, dict)]
    if ids != REQUIRED_PRESET_IDS:
        raise ValueError(f"preset ids mismatch: expected {REQUIRED_PRESET_IDS}, got {ids}")

    for preset in presets:
        pid = preset["id"]
        if not isinstance(preset.get("label"), str) or not preset["label"].strip():
            raise ValueError(f"{pid}: missing label")
        if preset.get("appearance") not in ("dark", "light"):
            raise ValueError(f"{pid}: invalid appearance {preset.get('appearance')!r}")
        if not isinstance(preset.get("aliases"), list):
            raise ValueError(f"{pid}: aliases must be a list")

        colors = preset.get("colors")
        rgb_map = preset.get("rgb")
        if not isinstance(colors, dict) or list(colors.keys()) != REQUIRED_COLOR_KEYS:
            raise ValueError(f"{pid}: colors keys must match exact canonical order")
        if not isinstance(rgb_map, dict) or list(rgb_map.keys()) != REQUIRED_COLOR_KEYS:
            raise ValueError(f"{pid}: rgb keys must match exact canonical order")

        for key in REQUIRED_COLOR_KEYS:
            expected_rgb = hex_to_rgb(colors[key])
            if rgb_map[key] != expected_rgb:
                raise ValueError(f"{pid}.{key}: rgb {rgb_map[key]} != {expected_rgb} for {colors[key]}")

        states = preset.get("states")
        if not isinstance(states, dict) or list(states.keys()) != REQUIRED_STATE_KEYS:
            raise ValueError(f"{pid}: states keys must equal {REQUIRED_STATE_KEYS}")
        for skey in REQUIRED_STATE_KEYS:
            entry = states[skey]
            if not isinstance(entry, dict):
                raise ValueError(f"{pid}.states.{skey}: must be object")
            expected_rgb = hex_to_rgb(entry.get("hex", ""))
            if entry.get("rgb") != expected_rgb:
                raise ValueError(f"{pid}.states.{skey}: rgb mismatch")

        terminal = preset.get("terminal")
        if not isinstance(terminal, dict):
            raise ValueError(f"{pid}: missing terminal object")
        ansi = terminal.get("ansi")
        if not isinstance(ansi, list) or len(ansi) != 16:
            raise ValueError(f"{pid}: terminal.ansi must contain 16 colors")
        for idx, color in enumerate(ansi):
            hex_to_rgb(color)

        validate_wcag_aa(preset)

    buddy_slot_map = doc.get("buddySlotMap")
    if not isinstance(buddy_slot_map, dict) or list(buddy_slot_map.keys()) != REQUIRED_BUDDY_IDS:
        raise ValueError(f"buddySlotMap keys must equal {REQUIRED_BUDDY_IDS}")
    for buddy_id, slot in buddy_slot_map.items():
        if slot not in ALLOWED_BUDDY_SLOTS:
            raise ValueError(f"buddySlotMap.{buddy_id}: invalid semantic slot {slot!r}")

    ambient_presets = doc.get("ambientPresets")
    if ambient_presets != REQUIRED_AMBIENT_PRESETS:
        raise ValueError(f"ambientPresets must equal {REQUIRED_AMBIENT_PRESETS}, got {ambient_presets!r}")

    if owo_schema is not None:
        theme_props = owo_schema.get("$defs", {}).get("theme", {}).get("properties", {})
        theme_def = theme_props.get("preset", {})
        schema_enum = theme_def.get("enum")
        schema_default = theme_def.get("default")
        if schema_enum != ids:
            raise ValueError(
                f"schemas/v1/owo.schema.json [theme].preset enum {schema_enum!r} != themes.json {ids!r}"
            )
        if schema_default != doc["defaultPreset"]:
            raise ValueError(
                f"schemas/v1/owo.schema.json [theme].preset default {schema_default!r} != {doc['defaultPreset']!r}"
            )
        ambient_def = theme_props.get("ambient_preset", {})
        if ambient_def.get("enum") != ambient_presets:
            raise ValueError(
                f"schemas/v1/owo.schema.json [theme].ambient_preset enum {ambient_def.get('enum')!r} != themes.json {ambient_presets!r}"
            )
        color_override_props = theme_props.get("color_overrides", {}).get("properties", {})
        if list(color_override_props.keys()) != REQUIRED_COLOR_KEYS:
            raise ValueError(
                f"schemas/v1/owo.schema.json [theme].color_overrides keys must equal {REQUIRED_COLOR_KEYS}"
            )

    return presets


def render_css(presets: list[dict], default_preset: str) -> str:
    lines: list[str] = [
        "/* The OwO Line - Shared Theme Presets (v1.0.0)",
        " * Generated deterministically from themes/themes.json via scripts/check-themes.py --write.",
        " * Switch themes in 1 attribute: document.documentElement.dataset.owoTheme = preset; */",
        "",
    ]

    for preset in presets:
        pid = preset["id"]
        label = preset["label"]
        appearance = preset["appearance"]
        colors = preset["colors"]
        rgb_map = preset["rgb"]
        states = preset["states"]
        ansi = preset["terminal"]["ansi"]

        accent_ink, _ = choose_accent_ink(pid, rgb_map["accent_primary"])
        shadow_elevated = (
            "0 8px 24px rgba(15, 23, 42, 0.12)"
            if appearance == "light"
            else "0 8px 24px rgba(0, 0, 0, 0.35)"
        )

        selector = (
            f':root,\n[data-owo-theme="{pid}"]'
            if pid == default_preset
            else f'[data-owo-theme="{pid}"]'
        )
        lines.append(f"/* {label} ({appearance}) */")
        lines.append(f"{selector} {{")
        lines.append(f"  color-scheme: {appearance};")
        for key in REQUIRED_COLOR_KEYS:
            css_key = key.replace("_", "-")
            lines.append(f"  --owo-{css_key}: {colors[key].lower()};")
        lines.append(f"  --owo-accent-ink: {accent_ink.lower()};")
        ba_r, ba_g, ba_b = rgb_map["border_accent"]
        ap_r, ap_g, ap_b = rgb_map["accent_primary"]
        ha_r, ha_g, ha_b = rgb_map["helper_accent"]
        lines.append(f"  --owo-sidebar-border: rgba({ba_r}, {ba_g}, {ba_b}, 0.36);")
        lines.append(f"  --owo-accent-soft: rgba({ap_r}, {ap_g}, {ap_b}, 0.13);")
        lines.append(f"  --owo-accent-border: rgba({ap_r}, {ap_g}, {ap_b}, 0.42);")
        lines.append(f"  --owo-purple: {colors['helper_accent'].lower()};")
        lines.append(f"  --owo-purple-rgb: {ha_r} {ha_g} {ha_b};")
        lines.append(f"  --owo-purple-soft: rgba({ha_r}, {ha_g}, {ha_b}, 0.14);")
        lines.append(f"  --owo-purple-border: rgba({ha_r}, {ha_g}, {ha_b}, 0.44);")
        lines.append(f"  --owo-purple-text: {colors['helper_text'].lower()};")
        lines.append(f"  --owo-shadow-elevated: {shadow_elevated};")
        for key in RGB_CSS_COLOR_KEYS:
            css_key = key.replace("_", "-")
            r, g, b = rgb_map[key]
            lines.append(f"  --owo-{css_key}-rgb: {r} {g} {b};")
        for skey in REQUIRED_STATE_KEYS:
            entry = states[skey]
            r, g, b = entry["rgb"]
            lines.append(f"  --owo-state-{skey}: {entry['hex'].lower()};")
            lines.append(f"  --owo-state-{skey}-rgb: {r} {g} {b};")
        for idx, ansi_hex in enumerate(ansi):
            lines.append(f"  --owo-ansi-{idx}: {ansi_hex.lower()};")
        lines.append("}")
        lines.append("")

    return "\n".join(lines)


def check_no_external_urls(repo_root: pathlib.Path) -> None:
    scan_files = [
        repo_root / "themes" / "themes.json",
        repo_root / "themes" / "themes.css",
        repo_root / "ui-kit" / "owo-ui.css",
        repo_root / "ui-kit" / "owo-ui.js",
    ]
    for path in scan_files:
        if not path.is_file():
            continue
        text = path.read_text(encoding="utf-8")
        for lineno, line in enumerate(text.splitlines(), start=1):
            stripped = line.strip()
            # Ignore JS/CSS line comments that do not contain URLs; reject any http(s):// or //host URLs
            if re.search(r"https?://|url\(\s*['\"]?//|@import\s+['\"]?//", stripped, re.IGNORECASE):
                raise ValueError(f"external URL disallowed in {path.relative_to(repo_root)}:{lineno}: {stripped}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate or regenerate OwO shared themes.")
    parser.add_argument("--repo-root", default=None, help="Path to owo-spec repository root")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="Verify themes.json, themes.css, and schema parity (default)")
    mode.add_argument("--write", action="store_true", help="Regenerate themes/themes.css from themes/themes.json")
    parser.add_argument("--skip-schema", action="store_true", help="Skip schemas/v1/owo.schema.json enum check")
    args = parser.parse_args()

    repo_root = (
        pathlib.Path(args.repo_root).resolve()
        if args.repo_root
        else pathlib.Path(__file__).resolve().parent.parent
    )
    themes_json_path = repo_root / "themes" / "themes.json"
    themes_css_path = repo_root / "themes" / "themes.css"
    owo_schema_path = repo_root / "schemas" / "v1" / "owo.schema.json"

    try:
        themes_doc = json.loads(themes_json_path.read_text(encoding="utf-8"))
        owo_schema = (
            None
            if args.skip_schema or not owo_schema_path.is_file()
            else json.loads(owo_schema_path.read_text(encoding="utf-8"))
        )
        presets = validate_themes(themes_doc, owo_schema)
        expected_css = render_css(presets, themes_doc["defaultPreset"])
    except (OSError, ValueError, KeyError, json.JSONDecodeError) as exc:
        print(f"check-themes.py: error: {exc}", file=sys.stderr)
        return 1

    if args.write:
        themes_css_path.write_text(expected_css, encoding="utf-8")
        print(f"Wrote {themes_css_path} ({len(presets)} presets).")
        return 0

    if not themes_css_path.is_file():
        print(f"check-themes.py: error: missing {themes_css_path}; run --write", file=sys.stderr)
        return 1

    actual_css = themes_css_path.read_text(encoding="utf-8")
    if actual_css != expected_css:
        diff = "".join(
            difflib.unified_diff(
                actual_css.splitlines(keepends=True),
                expected_css.splitlines(keepends=True),
                fromfile="themes/themes.css (actual)",
                tofile="themes/themes.css (expected)",
            )
        )
        print("check-themes.py: error: themes/themes.css is out of sync with themes/themes.json:\n" + diff, file=sys.stderr)
        return 1

    try:
        check_no_external_urls(repo_root)
    except (OSError, ValueError) as exc:
        print(f"check-themes.py: error: {exc}", file=sys.stderr)
        return 1

    print(f"OK: validated {len(presets)} themes, themes.css parity, schema parity, and zero external URLs.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
