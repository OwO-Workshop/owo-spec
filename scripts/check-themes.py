#!/usr/bin/env python3
"""Deterministic generator and validator for themes/themes.json -> themes/themes.css.

Validates every preset's 20 surface/text/border/accent/terminal tokens, RGB triplets,
6-state semantic tokens, 16-color ANSI palette, schemas/v1/owo.schema.json enum parity,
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
    "terminal_bg",
    "terminal_fg",
    "terminal_cursor",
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
    "border_accent",
    "status_running",
    "status_attention",
    "status_stopped",
    "status_error",
]


def hex_to_rgb(value: str) -> list[int]:
    if not isinstance(value, str) or not HEX_RE.match(value):
        raise ValueError(f"invalid uppercase #RRGGBB hex color: {value!r}")
    return [int(value[1:3], 16), int(value[3:5], 16), int(value[5:7], 16)]


def is_rgb_light(rgb: list[int]) -> bool:
    return (299 * rgb[0] + 587 * rgb[1] + 114 * rgb[2]) > 127_500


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

    if owo_schema is not None:
        theme_def = owo_schema.get("$defs", {}).get("theme", {}).get("properties", {}).get("preset", {})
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

        accent_ink = "#101113" if is_rgb_light(rgb_map["accent_primary"]) else "#ECEAE4"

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
