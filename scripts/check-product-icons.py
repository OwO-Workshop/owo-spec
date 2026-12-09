#!/usr/bin/env python3
"""Validate canonical product-icon SVGs and 1024x1024 RGBA PNGs.

Pure Python stdlib checker (zero external dependencies):
- Parses every SVG in assets/product-icons/manifest.json and rejects painted
  backdrop <rect> elements outside <defs> (#04050A, #E5E5E5, or covering (0, 0)).
- Decodes every PNG in assets/product-icons/manifest.json (zlib + struct,
  filter types 0-4) and verifies 1024x1024 8-bit RGBA, alpha == 0 at corners
  and outer margins, and alpha == 255 at center (512, 512).
"""

from __future__ import annotations

import argparse
import json
import math
import pathlib
import re
import struct
import sys
import tempfile
import xml.etree.ElementTree as ET
import zlib

PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
BANNED_BACKDROP_FILLS = {"#04050A", "#E5E5E5"}
NUM_PAT = r"[-+]?\d*\.?\d+(?:[eE][-+]?\d+)?"
TRANSFORM_RE = re.compile(r"([a-zA-Z]+)\s*\(([^)]*)\)")
NUM_RE = re.compile(NUM_PAT)

TRANSPARENT_PROBES = (
    (0, 0),
    (1023, 0),
    (0, 1023),
    (1023, 1023),
    (50, 50),
    (973, 50),
    (50, 973),
    (973, 973),
    (512, 10),
)
OPAQUE_CENTER_PROBE = (512, 512)


def local_tag(tag: str) -> str:
    return tag.rsplit("}", 1)[-1] if "}" in tag else tag


def parse_style(style_attr: str | None) -> dict[str, str]:
    props: dict[str, str] = {}
    if not style_attr:
        return props
    for decl in style_attr.split(";"):
        if ":" in decl:
            key, val = decl.split(":", 1)
            key = key.strip().lower()
            if key:
                props[key] = val.strip()
    return props


def parse_length(raw: str | None, ref_size: float, default: float = 0.0) -> float:
    if raw is None or not raw.strip():
        return default
    cleaned = raw.strip()
    if cleaned.endswith("%"):
        val = float(cleaned[:-1].strip())
        if not math.isfinite(val):
            raise ValueError(f"non-finite length {raw!r}")
        return (val / 100.0) * ref_size
    if cleaned.endswith("px"):
        cleaned = cleaned[:-2].strip()
    val = float(cleaned)
    if not math.isfinite(val):
        raise ValueError(f"non-finite length {raw!r}")
    return val


def parse_opacity(raw: str) -> float:
    cleaned = raw.strip()
    if cleaned.endswith("%"):
        val = float(cleaned[:-1].strip()) / 100.0
    else:
        val = float(cleaned)
    if not math.isfinite(val):
        raise ValueError(f"non-finite opacity {raw!r}")
    return val


def parse_translate_offset(transform: str | None) -> tuple[float, float]:
    if not transform:
        return (0.0, 0.0)
    tx, ty = 0.0, 0.0
    for match in TRANSFORM_RE.finditer(transform):
        fn = match.group(1).lower()
        nums = [float(n) for n in NUM_RE.findall(match.group(2))]
        if fn == "translate" and len(nums) >= 1:
            tx += nums[0]
            ty += nums[1] if len(nums) >= 2 else 0.0
        elif fn == "matrix" and len(nums) == 6:
            tx += nums[4]
            ty += nums[5]
    return (tx, ty)


def parse_viewbox_size(root: ET.Element) -> tuple[float, float]:
    vb = root.attrib.get("viewBox")
    if vb:
        nums = [float(n) for n in NUM_RE.findall(vb)]
        if len(nums) == 4 and nums[2] > 0 and nums[3] > 0:
            return (nums[2], nums[3])
    return (256.0, 256.0)


def check_svg_text(svg_text: str, label: str) -> list[str]:
    try:
        root = ET.fromstring(svg_text)
    except ET.ParseError as exc:
        return [f"{label}: invalid XML ({exc})"]

    if local_tag(root.tag) != "svg":
        return [f"{label}: root element is <{local_tag(root.tag)}>, expected <svg>"]

    vb = root.attrib.get("viewBox")
    vb_nums = [float(n) for n in NUM_RE.findall(vb)] if vb else []
    errors: list[str] = []
    if len(vb_nums) != 4 or vb_nums != [0.0, 0.0, 256.0, 256.0]:
        errors.append(f"{label}: expected viewBox='0 0 256 256', got {vb!r}")

    vb_w, vb_h = parse_viewbox_size(root)

    def walk(
        node: ET.Element,
        offset: tuple[float, float],
        inherited_fill: str,
        hidden: bool,
    ) -> None:
        tag = local_tag(node.tag)
        if tag in ("defs", "clipPath", "mask"):
            return

        style = parse_style(node.attrib.get("style"))
        fill = style.get("fill") or node.attrib.get("fill") or inherited_fill
        display = (style.get("display") or node.attrib.get("display") or "").strip().lower()
        visibility = (style.get("visibility") or node.attrib.get("visibility") or "").strip().lower()

        node_hidden = hidden or display == "none" or visibility in ("hidden", "collapse")
        for attr in ("opacity", "fill-opacity"):
            raw_op = style.get(attr) or node.attrib.get(attr)
            if raw_op is not None:
                try:
                    if parse_opacity(raw_op) <= 0.0:
                        node_hidden = True
                except ValueError as exc:
                    errors.append(f"{label}: invalid {attr}={raw_op!r} on <{tag}> ({exc})")

        dx, dy = parse_translate_offset(node.attrib.get("transform"))
        cur_offset = (offset[0] + dx, offset[1] + dy)

        if tag == "rect" and not node_hidden:
            fill_norm = fill.strip().lower()
            if fill_norm not in ("none", "transparent"):
                fill_upper = fill.strip().upper()
                if fill_upper in BANNED_BACKDROP_FILLS:
                    errors.append(
                        f"{label}: banned backdrop <rect> outside <defs> with fill={fill_upper}"
                    )
                else:
                    try:
                        x = parse_length(node.attrib.get("x"), vb_w, 0.0) + cur_offset[0]
                        y = parse_length(node.attrib.get("y"), vb_h, 0.0) + cur_offset[1]
                        w = parse_length(node.attrib.get("width"), vb_w, 0.0)
                        h = parse_length(node.attrib.get("height"), vb_h, 0.0)
                    except ValueError as exc:
                        errors.append(f"{label}: unparseable <rect> geometry ({exc})")
                    else:
                        if w > 0.0 and h > 0.0 and x <= 0.0 < x + w and y <= 0.0 < y + h:
                            errors.append(
                                f"{label}: painted <rect> outside <defs> covers (0, 0) (fill={fill_upper or 'default'})"
                            )

        for child in node:
            walk(child, cur_offset, fill, node_hidden)

    walk(root, (0.0, 0.0), "black", False)
    return errors


def paeth_predictor(a: int, b: int, c: int) -> int:
    p = a + b - c
    pa = abs(p - a)
    pb = abs(p - b)
    pc = abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    if pb <= pc:
        return b
    return c


def decode_rgba_png(raw: bytes, label: str) -> tuple[int, int, bytearray]:
    if len(raw) < 33 or raw[:8] != PNG_SIGNATURE:
        raise ValueError(f"{label}: missing or truncated PNG signature")

    pos = 8
    width = height = bit_depth = color_type = compression = filter_method = interlace = -1
    idat_chunks: list[bytes] = []
    saw_ihdr = False
    saw_iend = False

    while pos + 12 <= len(raw):
        length, chunk_type = struct.unpack(">I4s", raw[pos : pos + 8])
        data_start = pos + 8
        data_end = data_start + length
        crc_end = data_end + 4
        if crc_end > len(raw):
            raise ValueError(f"{label}: truncated PNG chunk {chunk_type!r}")
        chunk_data = raw[data_start:data_end]
        expected_crc = struct.unpack(">I", raw[data_end:crc_end])[0]
        actual_crc = zlib.crc32(chunk_type + chunk_data) & 0xFFFFFFFF
        if actual_crc != expected_crc:
            raise ValueError(f"{label}: CRC mismatch in chunk {chunk_type!r}")

        if chunk_type == b"IHDR":
            if saw_ihdr or pos != 8:
                raise ValueError(f"{label}: duplicate or misplaced IHDR chunk")
            if length != 13:
                raise ValueError(f"{label}: invalid IHDR length {length}")
            width, height, bit_depth, color_type, compression, filter_method, interlace = (
                struct.unpack(">IIBBBBB", chunk_data)
            )
            saw_ihdr = True
        elif chunk_type == b"IDAT":
            if not saw_ihdr:
                raise ValueError(f"{label}: IDAT before IHDR")
            idat_chunks.append(chunk_data)
        elif chunk_type == b"IEND":
            if length != 0:
                raise ValueError(f"{label}: non-zero IEND length {length}")
            if crc_end != len(raw):
                raise ValueError(f"{label}: trailing bytes after IEND")
            saw_iend = True
            break
        pos = crc_end

    if not saw_ihdr or not saw_iend or not idat_chunks:
        raise ValueError(f"{label}: incomplete PNG structure (IHDR/IDAT/IEND)")
    if width <= 0 or height <= 0:
        raise ValueError(f"{label}: invalid PNG dimensions {width}x{height}")
    if bit_depth != 8 or color_type != 6:
        raise ValueError(
            f"{label}: expected 8-bit RGBA (bit_depth=8, ct=6), got bit_depth={bit_depth}, ct={color_type}"
        )
    if compression != 0 or filter_method != 0 or interlace != 0:
        raise ValueError(
            f"{label}: unsupported PNG params compression={compression} filter={filter_method} interlace={interlace}"
        )

    try:
        inflated = zlib.decompress(b"".join(idat_chunks))
    except zlib.error as exc:
        raise ValueError(f"{label}: zlib decompression failed ({exc})") from exc

    bpp = 4
    stride = width * bpp
    expected_len = height * (1 + stride)
    if len(inflated) != expected_len:
        raise ValueError(
            f"{label}: unexpected decompressed size {len(inflated)} != {expected_len}"
        )

    pixels = bytearray(height * stride)
    prev_row = bytes(stride)
    in_pos = 0
    for y in range(height):
        filt = inflated[in_pos]
        in_pos += 1
        row = bytearray(inflated[in_pos : in_pos + stride])
        in_pos += stride
        if filt == 0:
            pass
        elif filt == 1:
            for i in range(bpp, stride):
                row[i] = (row[i] + row[i - bpp]) & 0xFF
        elif filt == 2:
            for i in range(stride):
                row[i] = (row[i] + prev_row[i]) & 0xFF
        elif filt == 3:
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + ((left + prev_row[i]) >> 1)) & 0xFF
        elif filt == 4:
            for i in range(stride):
                a = row[i - bpp] if i >= bpp else 0
                b = prev_row[i]
                c = prev_row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + paeth_predictor(a, b, c)) & 0xFF
        else:
            raise ValueError(f"{label}: invalid PNG filter type {filt} on row {y}")
        out_off = y * stride
        pixels[out_off : out_off + stride] = row
        prev_row = bytes(row)

    return (width, height, pixels)


def pixel_rgba(pixels: bytearray, width: int, x: int, y: int) -> tuple[int, int, int, int]:
    off = (y * width + x) * 4
    return (pixels[off], pixels[off + 1], pixels[off + 2], pixels[off + 3])


def check_png_bytes(raw: bytes, label: str) -> list[str]:
    try:
        width, height, pixels = decode_rgba_png(raw, label)
    except ValueError as exc:
        return [str(exc)]

    if (width, height) != (1024, 1024):
        return [f"{label}: expected 1024x1024, got {width}x{height}"]

    errors: list[str] = []
    for x, y in TRANSPARENT_PROBES:
        r, g, b, a = pixel_rgba(pixels, width, x, y)
        if a != 0:
            errors.append(
                f"{label}: probe ({x},{y}) expected alpha==0, got RGBA({r},{g},{b},{a})"
            )

    cx, cy = OPAQUE_CENTER_PROBE
    r, g, b, a = pixel_rgba(pixels, width, cx, cy)
    if a != 255:
        errors.append(
            f"{label}: center ({cx},{cy}) expected alpha==255, got RGBA({r},{g},{b},{a})"
        )
    return errors


def check_manifest_assets(icons_dir: pathlib.Path) -> tuple[int, int, list[str]]:
    manifest_path = icons_dir / "manifest.json"
    if not manifest_path.is_file():
        return (0, 0, [f"missing manifest: {manifest_path}"])

    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
        return (0, 0, [f"failed to parse {manifest_path}: {exc}"])

    if not isinstance(manifest, dict):
        return (0, 0, [f"{manifest_path}: root must be a JSON object"])

    icons = manifest.get("icons")
    if not isinstance(icons, list) or not icons:
        return (0, 0, [f"{manifest_path}: 'icons' must be a non-empty list"])

    svg_count = 0
    png_count = 0
    errors: list[str] = []
    seen_slugs: set[str] = set()
    manifest_svgs: set[str] = set()

    for idx, entry in enumerate(icons):
        if not isinstance(entry, dict):
            errors.append(f"{manifest_path}: icons[{idx}] must be a JSON object")
            continue
        slug = entry.get("slug", f"icons[{idx}]")
        if isinstance(slug, str):
            if slug in seen_slugs:
                errors.append(f"{manifest_path}: duplicate icon slug {slug!r}")
            seen_slugs.add(slug)
        svg_rel = entry.get("svg")
        if not isinstance(svg_rel, str) or not svg_rel:
            errors.append(f"{slug}: missing svg path in manifest")
        else:
            manifest_svgs.add(svg_rel)
            svg_path = icons_dir / svg_rel
            if not svg_path.is_file():
                errors.append(f"{slug}: missing SVG file {svg_rel}")
            else:
                svg_count += 1
                try:
                    svg_text = svg_path.read_text(encoding="utf-8")
                except (OSError, UnicodeDecodeError) as exc:
                    errors.append(f"{svg_rel}: failed to read SVG ({exc})")
                else:
                    errors.extend(check_svg_text(svg_text, svg_rel))

        png_rel = entry.get("png")
        if png_rel is not None:
            if not isinstance(png_rel, str) or not png_rel:
                errors.append(f"{slug}: invalid png path in manifest")
            else:
                png_path = icons_dir / png_rel
                if not png_path.is_file():
                    errors.append(f"{slug}: missing PNG file {png_rel}")
                else:
                    png_count += 1
                    try:
                        png_bytes = png_path.read_bytes()
                    except OSError as exc:
                        errors.append(f"{png_rel}: failed to read PNG ({exc})")
                    else:
                        errors.extend(check_png_bytes(png_bytes, png_rel))

    svg_dir = icons_dir / "svg"
    if svg_dir.is_dir():
        for svg_file in sorted(svg_dir.glob("*.svg")):
            rel = f"svg/{svg_file.name}"
            if rel not in manifest_svgs:
                errors.append(f"{rel}: SVG file present on disk but missing from manifest.json")

    return (svg_count, png_count, errors)


def _make_test_png(width: int, height: int, rgba_rows: list[bytes], filter_type: int) -> bytes:
    def chunk(ctype: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(ctype + data) & 0xFFFFFFFF
        return struct.pack(">I4s", len(data), ctype) + data + struct.pack(">I", crc)

    bpp = 4
    stride = width * bpp
    raw_scanlines = bytearray()
    prev = bytes(stride)
    for row in rgba_rows:
        raw_scanlines.append(filter_type)
        if filter_type == 0:
            raw_scanlines.extend(row)
        elif filter_type == 1:
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                raw_scanlines.append((row[i] - left) & 0xFF)
        elif filter_type == 2:
            for i in range(stride):
                raw_scanlines.append((row[i] - prev[i]) & 0xFF)
        elif filter_type == 3:
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                raw_scanlines.append((row[i] - ((left + prev[i]) >> 1)) & 0xFF)
        elif filter_type == 4:
            for i in range(stride):
                a = row[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                raw_scanlines.append((row[i] - paeth_predictor(a, b, c)) & 0xFF)
        prev = row

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        PNG_SIGNATURE
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw_scanlines)))
        + chunk(b"IEND", b"")
    )


def run_self_test() -> None:
    clean_svg = (
        '<svg width="256" height="256" viewBox="0 0 256 256" fill="none" xmlns="http://www.w3.org/2000/svg">'
        '<g clip-path="url(#clip0)"><path d="M25 25H231V231H25Z" fill="#7C5CFF"/></g>'
        '<defs><clipPath id="clip0"><rect width="256" height="256" fill="white"/></clipPath></defs>'
        "</svg>"
    )
    assert check_svg_text(clean_svg, "clean.svg") == [], "clean SVG should pass"

    inherited_none_svg = (
        '<svg width="256" height="256" viewBox="0 0 256 256" fill="none" xmlns="http://www.w3.org/2000/svg">'
        '<rect width="256" height="256"/></svg>'
    )
    assert check_svg_text(inherited_none_svg, "none.svg") == [], "fill=none inherited rect should pass"

    bad_e5 = (
        '<svg viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg">'
        '<rect width="256" height="256" fill="#E5E5E5"/></svg>'
    )
    e5_errs = check_svg_text(bad_e5, "e5.svg")
    assert e5_errs and "#E5E5E5" in e5_errs[0], "banned #E5E5E5 rect should fail"

    bad_04 = (
        '<svg viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg">'
        '<g><rect width="1736" height="1288" transform="translate(-376 -202)" fill="#04050A"/></g></svg>'
    )
    b04_errs = check_svg_text(bad_04, "04.svg")
    assert b04_errs and "#04050A" in b04_errs[0], "banned #04050A rect should fail"

    bad_style = (
        '<svg viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg">'
        '<rect x="1" width="256" height="256" style="fill:#04050A"/></svg>'
    )
    style_errs = check_svg_text(bad_style, "style.svg")
    assert style_errs and "#04050A" in style_errs[0], "style fill:#04050A rect should fail"

    bad_pct = (
        '<svg width="256" height="256" viewBox="0 0 256 256" xmlns="http://www.w3.org/2000/svg">'
        '<rect width="100%" height="100%" fill="#112233"/></svg>'
    )
    pct_errs = check_svg_text(bad_pct, "pct.svg")
    assert pct_errs and "covers (0, 0)" in pct_errs[0], "100% rect covering (0,0) should fail"

    bad_origin = (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">'
        '<rect x="0" y="0" width="256" height="256" fill="#112233"/></svg>'
    )
    orig_errs = check_svg_text(bad_origin, "origin.svg")
    assert orig_errs and "covers (0, 0)" in orig_errs[0], "painted rect covering (0,0) should fail"

    bad_viewbox = (
        '<svg width="128" height="128" viewBox="0 0 128 128" fill="none" xmlns="http://www.w3.org/2000/svg">'
        '<path d="M10 10H118V118H10Z" fill="#7C5CFF"/></svg>'
    )
    vb_errs = check_svg_text(bad_viewbox, "bad-vb.svg")
    assert vb_errs and "viewBox" in vb_errs[0], "wrong viewBox should fail"

    missing_viewbox = (
        '<svg width="256" height="256" fill="none" xmlns="http://www.w3.org/2000/svg">'
        '<path d="M25 25H231V231H25Z" fill="#7C5CFF"/></svg>'
    )
    mvb_errs = check_svg_text(missing_viewbox, "no-vb.svg")
    assert mvb_errs and "viewBox" in mvb_errs[0], "missing viewBox should fail"

    with tempfile.TemporaryDirectory() as tmp_dir:
        tmp_icons = pathlib.Path(tmp_dir)
        (tmp_icons / "svg").mkdir()
        (tmp_icons / "svg" / "a.svg").write_text(clean_svg, encoding="utf-8")
        (tmp_icons / "svg" / "orphan.svg").write_text(clean_svg, encoding="utf-8")
        (tmp_icons / "manifest.json").write_text(
            json.dumps({
                "icons": [
                    {"slug": "a", "svg": "svg/a.svg", "png": None},
                    {"slug": "a", "svg": "svg/a.svg", "png": None},
                ]
            }),
            encoding="utf-8",
        )
        _, _, manifest_errs = check_manifest_assets(tmp_icons)
        assert any("duplicate icon slug" in e for e in manifest_errs), "duplicate slug should fail"
        assert any("missing from manifest.json" in e for e in manifest_errs), "unregistered SVG should fail"

    # Verify all 5 PNG filter types decode identically on a 4x3 RGBA image
    test_rows = [
        bytes([10, 20, 30, 0, 40, 50, 60, 128, 70, 80, 90, 255, 100, 110, 120, 64]),
        bytes([15, 25, 35, 255, 45, 55, 65, 0, 75, 85, 95, 200, 105, 115, 125, 12]),
        bytes([0, 0, 0, 0, 255, 255, 255, 255, 12, 34, 56, 78, 90, 80, 70, 60]),
    ]
    expected_flat = b"".join(test_rows)
    for ftype in range(5):
        encoded = _make_test_png(4, 3, test_rows, ftype)
        w, h, decoded = decode_rgba_png(encoded, f"filter-{ftype}.png")
        assert (w, h) == (4, 3), f"wrong dims for filter {ftype}"
        assert bytes(decoded) == expected_flat, f"pixel mismatch for filter {ftype}"

    # Verify trailing bytes after IEND are rejected
    trailing_err = check_png_bytes(_make_test_png(4, 3, test_rows, 0) + b"\x00", "trailing.png")
    assert trailing_err and "trailing bytes" in trailing_err[0], "trailing bytes should fail"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--icons-dir",
        type=pathlib.Path,
        default=pathlib.Path("assets/product-icons"),
        help="Path to assets/product-icons directory (default: assets/product-icons)",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run built-in unit self-tests for SVG and PNG filter decoding",
    )
    args = parser.parse_args()

    if args.self_test:
        run_self_test()
        print("check-product-icons.py self-test passed (SVG rules + PNG filters 0-4).")
        return 0

    svg_count, png_count, errors = check_manifest_assets(args.icons_dir)
    if errors:
        for err in errors:
            print(f"FAIL: {err}", file=sys.stderr)
        print(
            f"Product icon transparency gate FAILED ({len(errors)} error(s) across {svg_count} SVGs, {png_count} PNGs).",
            file=sys.stderr,
        )
        return 1

    print(
        f"Verified {svg_count} product SVGs (zero opaque backdrop rects) and {png_count} 1024x1024 RGBA PNGs (transparent corners/margins, opaque center)."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
