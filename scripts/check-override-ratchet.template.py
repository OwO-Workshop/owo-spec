#!/usr/bin/env python3
"""Reusable structural override governance ratchet template for The OwO Line.

Stdlib-only Python 3 (runs in <15s on ubuntu-latest). Copy this file into a
product repository as `scripts/check-override-ratchet.py` alongside a repo-local
`scripts/override-ceiling.json` to enforce Standard 2 of
`policies/native-first-governance.md`:

1. Runtime swizzles / private SPI call sites and file allowlist.
2. `unsafe` token ceilings per tracked file (and optional repo-wide ceiling).
3. Coordinator / god-file total & production LOC ceilings (plus optional
   repo-wide max-any-file LOC ceiling).
4. Raw OS UI / Audio / GPU / Hardware handle file allowlist.

Strips line comments, nested block comments, string literals, raw strings, and
char literals before scanning so comments and error strings never false-positive.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import sys
import tempfile

DEFAULT_SWIZZLE_SYMBOLS = (
    "method_setImplementation",
    "method_exchangeImplementations",
    "class_replaceMethod",
    "class_addMethod",
)

DEFAULT_RAW_HANDLE_SYMBOLS = (
    "RawWindowHandle::AppKit",
    "NSWindow",
    "NSView",
    "CAMetalLayer",
    "MTLDevice",
    "MTLCommandBuffer",
    "MTLBlitCommandEncoder",
    "objc_msgSend",
    "NSCursor",
    "AudioObjectAddPropertyListener",
    "IOHIDManager",
)

UNSAFE_KW_RE = re.compile(r"\bunsafe\b")
CFG_TEST_RE = re.compile(r"^#\[cfg\(test\)\]$")
ATTR_RE = re.compile(r"^#\[.*\]$")
MOD_TESTS_RE = re.compile(r"^(?:pub(?:\([^)]*\))?\s+)?mod\s+tests\s*\{")


def is_ident_char(ch: str) -> bool:
    """Returns True for ASCII/Unicode identifier characters or underscore."""
    return ch.isalnum() or ch == "_"


def strip_comments_and_strings(source: str) -> str:
    """Replaces Rust/C/ObjC/Swift comments and literals with spaces while preserving line numbers."""
    n = len(source)
    i = 0
    out: list[str] = []

    if source.startswith("#!") and not source.startswith("#!["):
        newline = source.find("\n")
        if newline == -1:
            return ""
        out.append(" " * newline)
        out.append("\n")
        i = newline + 1

    while i < n:
        ch = source[i]

        # Rust raw string literals: r"...", r#"..."#, br#"..."#, cr#"..."#.
        if ch in ("r", "b", "c") and (i == 0 or not is_ident_char(source[i - 1])):
            j = i
            if ch in ("b", "c") and j + 1 < n and source[j + 1] == "r":
                j += 1
            if source[j] == "r":
                k = j + 1
                while k < n and source[k] == "#":
                    k += 1
                if k < n and source[k] == '"':
                    end_seq = '"' + "#" * (k - (j + 1))
                    i = k + 1
                    out.append(" ")
                    while i < n:
                        if source.startswith(end_seq, i):
                            i += len(end_seq)
                            break
                        if source[i] == "\n":
                            out.append("\n")
                        i += 1
                    continue

        # Byte or C string literals: b"...", c"...".
        if (
            ch in ("b", "c")
            and i + 1 < n
            and source[i + 1] == '"'
            and (i == 0 or not is_ident_char(source[i - 1]))
        ):
            i += 2
            out.append(" ")
            while i < n:
                if source[i] == "\\":
                    if i + 1 < n and source[i + 1] == "\n":
                        out.append("\n")
                    i += 2
                    continue
                if source[i] == "\n":
                    out.append("\n")
                if source[i] == '"':
                    i += 1
                    break
                i += 1
            continue

        # Normal string literals: "...".
        if ch == '"':
            i += 1
            out.append(" ")
            while i < n:
                if source[i] == "\\":
                    if i + 1 < n and source[i + 1] == "\n":
                        out.append("\n")
                    i += 2
                    continue
                if source[i] == "\n":
                    out.append("\n")
                if source[i] == '"':
                    i += 1
                    break
                i += 1
            continue

        # Char and byte-char literals ('x', '\n', '"', b'x') vs Rust lifetimes ('a).
        if ch == "'" or (
            ch == "b"
            and i + 1 < n
            and source[i + 1] == "'"
            and (i == 0 or not is_ident_char(source[i - 1]))
        ):
            quote_idx = i + 1 if ch == "b" else i
            if quote_idx + 2 < n and source[quote_idx + 1] == "\\":
                k = quote_idx + 3
                while k < n and source[k] not in ("'", "\n"):
                    k += 1
                if k < n and source[k] == "'":
                    out.append(" ")
                    i = k + 1
                    continue
            elif (
                quote_idx + 2 < n
                and source[quote_idx + 2] == "'"
                and source[quote_idx + 1] != "\n"
            ):
                out.append(" ")
                i = quote_idx + 3
                continue
            out.append(ch)
            i += 1
            continue

        # Line comments: //, ///, //!.
        if ch == "/" and i + 1 < n and source[i + 1] == "/":
            while i < n and source[i] != "\n":
                i += 1
            continue

        # Nested block comments: /* ... */.
        if ch == "/" and i + 1 < n and source[i + 1] == "*":
            depth = 1
            i += 2
            out.append(" ")
            while i < n and depth > 0:
                if source[i] == "/" and i + 1 < n and source[i + 1] == "*":
                    depth += 1
                    i += 2
                elif source[i] == "*" and i + 1 < n and source[i + 1] == "/":
                    depth -= 1
                    i += 2
                else:
                    if source[i] == "\n":
                        out.append("\n")
                    i += 1
            continue

        out.append(ch)
        i += 1

    return "".join(out)


def compile_symbol_patterns(
    swizzle_symbols: list[str], raw_handle_symbols: list[str]
) -> tuple[re.Pattern[str] | None, re.Pattern[str] | None, re.Pattern[str] | None]:
    """Builds regexes for swizzle calls, swizzle fn declarations, and raw OS handle symbols."""
    swizzle_call_re = None
    swizzle_decl_re = None
    if swizzle_symbols:
        joined = "|".join(re.escape(sym) for sym in swizzle_symbols)
        swizzle_call_re = re.compile(rf"(?<![A-Za-z0-9_])(?:{joined})\s*\(")
        swizzle_decl_re = re.compile(rf"\b(?:fn|func)\s+(?:{joined})\s*\(")

    raw_handle_re = None
    if raw_handle_symbols:
        joined = "|".join(re.escape(sym) for sym in raw_handle_symbols)
        raw_handle_re = re.compile(rf"(?<![A-Za-z0-9_])(?:{joined})(?![A-Za-z0-9_])")

    return swizzle_call_re, swizzle_decl_re, raw_handle_re


def find_swizzle_calls(
    stripped: str,
    call_re: re.Pattern[str] | None,
    decl_re: re.Pattern[str] | None,
) -> list[tuple[int, str]]:
    """Returns `(line_number, symbol)` for runtime swizzle call sites."""
    if call_re is None:
        return []
    matches: list[tuple[int, str]] = []
    for line_no, line in enumerate(stripped.splitlines(), start=1):
        decl_spans = [m.span() for m in decl_re.finditer(line)] if decl_re else []
        for match in call_re.finditer(line):
            pos = match.start()
            if any(start <= pos < end for start, end in decl_spans):
                continue
            matches.append((line_no, match.group(0).rstrip("(").strip()))
    return matches


def count_unsafe_keywords(stripped: str) -> list[int]:
    """Returns 1-based line numbers of `unsafe` tokens in stripped source."""
    lines: list[int] = []
    for line_no, line in enumerate(stripped.splitlines(), start=1):
        for _ in UNSAFE_KW_RE.finditer(line):
            lines.append(line_no)
    return lines


def find_raw_handles(
    stripped: str, raw_handle_re: re.Pattern[str] | None
) -> list[tuple[int, str]]:
    """Returns `(line_number, symbol)` for raw OS UI/Audio/GPU/Hardware handles."""
    if raw_handle_re is None:
        return []
    hits: list[tuple[int, str]] = []
    for line_no, line in enumerate(stripped.splitlines(), start=1):
        for match in raw_handle_re.finditer(line):
            hits.append((line_no, match.group(0)))
    return hits


def measure_file_loc(source: str, stripped: str) -> tuple[int, int]:
    """Returns `(total_loc, prod_loc)` where `prod_loc` excludes a trailing `#[cfg(test)] mod tests`."""
    total_loc = len(source.splitlines())
    stripped_lines = stripped.splitlines()
    for idx, raw_line in enumerate(stripped_lines):
        if CFG_TEST_RE.match(raw_line.strip()):
            look = idx + 1
            while look < len(stripped_lines):
                candidate = stripped_lines[look].strip()
                if not candidate or ATTR_RE.match(candidate):
                    look += 1
                    continue
                if MOD_TESTS_RE.match(candidate):
                    return total_loc, idx
                break
    return total_loc, total_loc


def validate_non_neg_int(value: object, label: str, config_path: pathlib.Path) -> int | None:
    """Validates a non-negative integer (excluding bool)."""
    if isinstance(value, bool) or not isinstance(value, int) or value < 0:
        print(
            f"error: invalid `{label}` in {config_path} (expected non-negative int)",
            file=sys.stderr,
        )
        return None
    return value


def validate_string_list(value: object, label: str, config_path: pathlib.Path) -> list[str] | None:
    """Validates a list of non-empty strings."""
    if not isinstance(value, list) or not all(isinstance(item, str) and item for item in value):
        print(
            f"error: invalid `{label}` in {config_path} (expected list of non-empty strings)",
            file=sys.stderr,
        )
        return None
    return value


def collect_source_files(
    repo_root: pathlib.Path, scan_dirs: list[str], extensions: set[str]
) -> list[pathlib.Path] | None:
    """Collects sorted source files matching `extensions` under `scan_dirs`."""
    seen: set[pathlib.Path] = set()
    files: list[pathlib.Path] = []
    for rel_dir in scan_dirs:
        base = repo_root / rel_dir
        if not base.is_dir():
            print(f"error: scan directory missing: {base}", file=sys.stderr)
            return None
        for path in sorted(base.rglob("*")):
            if path.is_file() and path.suffix in extensions and path not in seen:
                seen.add(path)
                files.append(path)
    return sorted(files)


def run_ratchet(repo_root: pathlib.Path, config_path: pathlib.Path) -> int:
    """Evaluates all configured structural ratchet ceilings against `repo_root`."""
    try:
        config = json.loads(config_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as err:
        print(f"error: failed to read {config_path}: {err}", file=sys.stderr)
        return 2

    if not isinstance(config, dict):
        print(f"error: {config_path} must contain a JSON object", file=sys.stderr)
        return 2

    scan_dirs = validate_string_list(config.get("scan_dirs", ["crates"]), "scan_dirs", config_path)
    extensions = validate_string_list(config.get("extensions", [".rs"]), "extensions", config_path)
    max_swizzles = validate_non_neg_int(
        config.get("max_swizzle_calls", 0), "max_swizzle_calls", config_path
    )
    swizzle_allowlist = validate_string_list(
        config.get("swizzle_allowlist", []), "swizzle_allowlist", config_path
    )
    swizzle_symbols = validate_string_list(
        config.get("swizzle_symbols", list(DEFAULT_SWIZZLE_SYMBOLS)),
        "swizzle_symbols",
        config_path,
    )
    raw_handle_allowlist = validate_string_list(
        config.get("raw_handle_allowlist", []), "raw_handle_allowlist", config_path
    )
    raw_handle_symbols = validate_string_list(
        config.get("raw_handle_symbols", list(DEFAULT_RAW_HANDLE_SYMBOLS)),
        "raw_handle_symbols",
        config_path,
    )
    file_loc_exemptions = validate_string_list(
        config.get("file_loc_exemptions", []), "file_loc_exemptions", config_path
    )

    if any(
        item is None
        for item in (
            scan_dirs,
            extensions,
            max_swizzles,
            swizzle_allowlist,
            swizzle_symbols,
            raw_handle_allowlist,
            raw_handle_symbols,
            file_loc_exemptions,
        )
    ):
        return 2

    assert scan_dirs is not None
    assert extensions is not None
    assert max_swizzles is not None
    assert swizzle_allowlist is not None
    assert swizzle_symbols is not None
    assert raw_handle_allowlist is not None
    assert raw_handle_symbols is not None
    assert file_loc_exemptions is not None

    max_total_unsafe: int | None = None
    if "max_total_unsafe" in config and config["max_total_unsafe"] is not None:
        max_total_unsafe = validate_non_neg_int(
            config["max_total_unsafe"], "max_total_unsafe", config_path
        )
        if max_total_unsafe is None:
            return 2

    max_any_file_loc: int | None = None
    if "max_any_file_loc" in config and config["max_any_file_loc"] is not None:
        max_any_file_loc = validate_non_neg_int(
            config["max_any_file_loc"], "max_any_file_loc", config_path
        )
        if max_any_file_loc is None:
            return 2

    raw_unsafe_ceilings = config.get("unsafe_ceilings", {})
    if not isinstance(raw_unsafe_ceilings, dict):
        print(f"error: invalid `unsafe_ceilings` in {config_path} (expected object)", file=sys.stderr)
        return 2
    unsafe_ceilings: dict[str, int] = {}
    for rel_path, limit in raw_unsafe_ceilings.items():
        if not isinstance(rel_path, str) or not rel_path:
            print(f"error: invalid key in `unsafe_ceilings` in {config_path}", file=sys.stderr)
            return 2
        checked = validate_non_neg_int(limit, f"unsafe_ceilings[{rel_path}]", config_path)
        if checked is None:
            return 2
        unsafe_ceilings[rel_path] = checked

    raw_file_loc = config.get("max_file_loc", {})
    if not isinstance(raw_file_loc, dict):
        print(f"error: invalid `max_file_loc` in {config_path} (expected object)", file=sys.stderr)
        return 2
    file_loc_ceilings: dict[str, tuple[int, int | None]] = {}
    for rel_path, spec in raw_file_loc.items():
        if not isinstance(rel_path, str) or not rel_path:
            print(f"error: invalid key in `max_file_loc` in {config_path}", file=sys.stderr)
            return 2
        if isinstance(spec, dict):
            total = validate_non_neg_int(
                spec.get("total"), f"max_file_loc[{rel_path}].total", config_path
            )
            if total is None:
                return 2
            prod: int | None = None
            if "prod" in spec and spec["prod"] is not None:
                prod = validate_non_neg_int(
                    spec["prod"], f"max_file_loc[{rel_path}].prod", config_path
                )
                if prod is None:
                    return 2
            file_loc_ceilings[rel_path] = (total, prod)
        else:
            total = validate_non_neg_int(spec, f"max_file_loc[{rel_path}]", config_path)
            if total is None:
                return 2
            file_loc_ceilings[rel_path] = (total, None)

    source_files = collect_source_files(repo_root, scan_dirs, set(extensions))
    if source_files is None:
        return 2

    swizzle_call_re, swizzle_decl_re, raw_handle_re = compile_symbol_patterns(
        swizzle_symbols, raw_handle_symbols
    )

    swizzle_allow_set = set(swizzle_allowlist)
    raw_handle_allow_set = set(raw_handle_allowlist)
    loc_exempt_set = set(file_loc_exemptions)

    swizzle_by_file: dict[str, list[tuple[int, str]]] = {}
    raw_handle_by_file: dict[str, list[tuple[int, str]]] = {}
    unsafe_by_file: dict[str, list[int]] = {}
    loc_by_file: dict[str, tuple[int, int]] = {}

    for full_path in source_files:
        rel_path = full_path.relative_to(repo_root).as_posix()
        try:
            source = full_path.read_text(encoding="utf-8")
        except OSError as err:
            print(f"error: failed to read {rel_path}: {err}", file=sys.stderr)
            return 2

        stripped = strip_comments_and_strings(source)
        loc_by_file[rel_path] = measure_file_loc(source, stripped)

        swizzles = find_swizzle_calls(stripped, swizzle_call_re, swizzle_decl_re)
        if swizzles:
            swizzle_by_file[rel_path] = swizzles

        handles = find_raw_handles(stripped, raw_handle_re)
        if handles:
            raw_handle_by_file[rel_path] = handles

        unsafe_lines = count_unsafe_keywords(stripped)
        if unsafe_lines:
            unsafe_by_file[rel_path] = unsafe_lines

    errors: list[str] = []
    hints: list[str] = []

    # 1. Runtime swizzles / private SPIs.
    total_swizzles = sum(len(hits) for hits in swizzle_by_file.values())
    for rel_path, hits in sorted(swizzle_by_file.items()):
        if rel_path not in swizzle_allow_set:
            for line_no, symbol in hits:
                errors.append(
                    f"swizzle allowlist breach: {rel_path}:{line_no} calls `{symbol}` "
                    f"(not in swizzle_allowlist)"
                )
    if total_swizzles > max_swizzles:
        errors.append(
            f"swizzle ceiling breach: {total_swizzles} call(s) exceed max_swizzle_calls ({max_swizzles})"
        )
    elif total_swizzles < max_swizzles:
        hints.append(
            f"ratchet-down hint: lower max_swizzle_calls from {max_swizzles} to {total_swizzles}"
        )
    for rel_path in swizzle_allowlist:
        if rel_path not in swizzle_by_file:
            hints.append(
                f"ratchet-down hint: remove `{rel_path}` from swizzle_allowlist (0 swizzle calls)"
            )

    # 2. `unsafe` ceilings (per tracked file and optional repo-wide ceiling).
    for rel_path, limit in sorted(unsafe_ceilings.items()):
        if not (repo_root / rel_path).is_file():
            errors.append(f"unsafe ceiling target missing: {rel_path}")
            continue
        lines = unsafe_by_file.get(rel_path, [])
        actual = len(lines)
        if actual > limit:
            lines_str = ", ".join(f"L{ln}" for ln in lines)
            errors.append(
                f"unsafe ceiling breach: {rel_path} has {actual} `unsafe` token(s) ({lines_str}), "
                f"exceeding ceiling ({limit})"
            )
        elif actual < limit:
            hints.append(
                f"ratchet-down hint: lower unsafe_ceilings[{rel_path}] from {limit} to {actual}"
            )

    total_unsafe = sum(len(lines) for lines in unsafe_by_file.values())
    if max_total_unsafe is not None:
        if total_unsafe > max_total_unsafe:
            errors.append(
                f"total unsafe ceiling breach: {total_unsafe} token(s) exceed max_total_unsafe ({max_total_unsafe})"
            )
        elif total_unsafe < max_total_unsafe:
            hints.append(
                f"ratchet-down hint: lower max_total_unsafe from {max_total_unsafe} to {total_unsafe}"
            )

    # 3. Coordinator / god-file LOC ceilings.
    for rel_path, (max_total, max_prod) in sorted(file_loc_ceilings.items()):
        if rel_path not in loc_by_file:
            errors.append(f"file LOC target missing from scanned files: {rel_path}")
            continue
        total_loc, prod_loc = loc_by_file[rel_path]
        if total_loc > max_total:
            errors.append(
                f"file total LOC breach: {rel_path} has {total_loc} lines, exceeding ceiling ({max_total})"
            )
        elif total_loc < max_total:
            hints.append(
                f"ratchet-down hint: lower max_file_loc[{rel_path}].total from {max_total} to {total_loc}"
            )
        if max_prod is not None:
            if prod_loc > max_prod:
                errors.append(
                    f"file prod LOC breach: {rel_path} has {prod_loc} prod lines, exceeding ceiling ({max_prod})"
                )
            elif prod_loc < max_prod:
                hints.append(
                    f"ratchet-down hint: lower max_file_loc[{rel_path}].prod from {max_prod} to {prod_loc}"
                )

    if max_any_file_loc is not None:
        for rel_path, (total_loc, _) in sorted(loc_by_file.items()):
            if rel_path in file_loc_ceilings or rel_path in loc_exempt_set:
                continue
            if total_loc > max_any_file_loc:
                errors.append(
                    f"max_any_file_loc breach: {rel_path} has {total_loc} lines, "
                    f"exceeding ceiling ({max_any_file_loc})"
                )

    # 4. Raw OS UI / Audio / GPU / Hardware handle allowlist.
    for rel_path, hits in sorted(raw_handle_by_file.items()):
        if rel_path not in raw_handle_allow_set:
            unique_syms = ", ".join(sorted({sym for _, sym in hits}))
            first_line = hits[0][0]
            errors.append(
                f"raw-handle allowlist breach: {rel_path}:{first_line} uses [{unique_syms}] "
                f"(not in raw_handle_allowlist)"
            )
    for rel_path in raw_handle_allowlist:
        if rel_path not in raw_handle_by_file:
            hints.append(
                f"ratchet-down hint: remove `{rel_path}` from raw_handle_allowlist (0 handle uses)"
            )

    if errors:
        print("override-ratchet failed (Native-First Governance Standard 2):", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print(
        f"override-ratchet ok: swizzles={total_swizzles}/{max_swizzles}, "
        f"unsafe_total={total_unsafe}, "
        f"raw_handle_files={len(raw_handle_by_file)}/{len(raw_handle_allowlist)} allowlisted "
        f"(scanned {len(source_files)} files)"
    )
    for hint in hints:
        print(f"  {hint}")
    return 0


def run_self_test() -> int:
    """Self-tests comment stripping, ceiling breaches, allowlists, LOC split, and error codes."""
    with tempfile.TemporaryDirectory(prefix="owo-ratchet-selftest-") as tmp:
        root = pathlib.Path(tmp)
        src_dir = root / "crates" / "demo" / "src"
        src_dir.mkdir(parents=True)
        cfg_path = root / "scripts" / "override-ceiling.json"
        cfg_path.parent.mkdir(parents=True)

        # Clean baseline: comments and string literals must not trigger false positives.
        (src_dir / "lib.rs").write_text(
            "// method_exchangeImplementations(a, b)\n"
            "/* unsafe { NSWindow } /* nested CAMetalLayer */ */\n"
            'const MSG: &str = "unsafe method_setImplementation(x) NSView";\n'
            'const RAW: &str = r#"unsafe { objc_msgSend() }"#;\n'
            "pub fn ok() -> i32 { 42 }\n"
            "#[cfg(test)]\n"
            "mod tests {\n"
            "    #[test]\n"
            "    fn works() { assert_eq!(super::ok(), 42); }\n"
            "}\n",
            encoding="utf-8",
        )
        base_cfg = {
            "scan_dirs": ["crates"],
            "extensions": [".rs"],
            "max_swizzle_calls": 0,
            "swizzle_allowlist": [],
            "unsafe_ceilings": {"crates/demo/src/lib.rs": 0},
            "max_total_unsafe": 0,
            "max_file_loc": {"crates/demo/src/lib.rs": {"total": 10, "prod": 5}},
            "max_any_file_loc": 50,
            "raw_handle_allowlist": [],
        }
        cfg_path.write_text(json.dumps(base_cfg), encoding="utf-8")
        assert run_ratchet(root, cfg_path) == 0, "expected clean baseline to pass"

        # Verify prod LOC split catches growth above prod ceiling while total stays under.
        (src_dir / "lib.rs").write_text(
            "pub fn a() {}\npub fn b() {}\npub fn c() {}\npub fn d() {}\npub fn e() {}\npub fn f() {}\n",
            encoding="utf-8",
        )
        assert run_ratchet(root, cfg_path) == 1, "expected prod LOC breach to fail"

        # Verify unsafe ceiling breach.
        (src_dir / "lib.rs").write_text("pub fn u() { unsafe {} }\n", encoding="utf-8")
        assert run_ratchet(root, cfg_path) == 1, "expected unsafe ceiling breach to fail"

        # Verify swizzle allowlist + count breach.
        (src_dir / "lib.rs").write_text(
            "pub fn s() { class_addMethod(a, b, c, d); }\n", encoding="utf-8"
        )
        assert run_ratchet(root, cfg_path) == 1, "expected swizzle breach to fail"

        # Verify raw OS handle allowlist breach.
        (src_dir / "lib.rs").write_text("pub fn h(_w: NSWindow) {}\n", encoding="utf-8")
        assert run_ratchet(root, cfg_path) == 1, "expected raw handle breach to fail"

        # Allowlisting raw handle passes.
        allow_cfg = {**base_cfg, "raw_handle_allowlist": ["crates/demo/src/lib.rs"]}
        cfg_path.write_text(json.dumps(allow_cfg), encoding="utf-8")
        assert run_ratchet(root, cfg_path) == 0, "expected allowlisted raw handle to pass"

        # Invalid config returns exit code 2.
        cfg_path.write_text('{"max_swizzle_calls": -1}', encoding="utf-8")
        assert run_ratchet(root, cfg_path) == 2, "expected invalid config to return exit code 2"

    print("check-override-ratchet.template.py --self-test passed (7/7 assertions).")
    return 0


def parse_args(argv: list[str]) -> argparse.Namespace:
    """Parses CLI flags for `--repo-root`, `--config`, and `--self-test`."""
    default_root = pathlib.Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(
        description="Reusable structural override governance ratchet (Native-First Governance Standard 2)."
    )
    parser.add_argument(
        "--repo-root",
        type=pathlib.Path,
        default=default_root,
        help="Repository root to scan.",
    )
    parser.add_argument(
        "--config",
        type=pathlib.Path,
        default=None,
        help="Path to override-ceiling.json (defaults to <repo-root>/scripts/override-ceiling.json).",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run built-in self-tests in an isolated temporary directory.",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    """Entry point."""
    args = parse_args(sys.argv[1:] if argv is None else argv)
    if args.self_test:
        return run_self_test()
    repo_root = args.repo_root.resolve()
    config_path = (
        args.config.resolve()
        if args.config is not None
        else (repo_root / "scripts" / "override-ceiling.json")
    )
    return run_ratchet(repo_root, config_path)


if __name__ == "__main__":
    raise SystemExit(main())
