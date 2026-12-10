#!/usr/bin/env python3
"""Zero-dependency validator for protocols/owo-ctl/v1 Draft 2020-12 schemas and wire fixtures.

Validates:
1. Required protocol spec, 10 Draft 2020-12 schemas, and golden valid/invalid fixtures.
2. Schema metadata ($schema, $id, title, description) and cross-file $ref resolution.
3. Exact theme preset parity between themes/themes.json and theme-config.schema.json.
4. Wire framing (u32 BE length 1..=262_144, exact byte count, UTF-8, no trailing CR/LF, depth <= 64).
5. Golden valid-frames.json vectors (exact frame_hex, framing, envelope + payload schemas).
6. Golden invalid-frames.json adversarial vectors (every case rejected with its expected error).
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import struct
import sys
from typing import Any

DRAFT_2020_12 = "https://json-schema.org/draft/2020-12/schema"
SCHEMA_ID_PREFIX = "https://owo-workshop.github.io/owo-spec/protocols/owo-ctl/v1/schemas/"

MAX_FRAME_BYTES = 262_144
MAX_EVENT_PAYLOAD_BYTES = 4_096
MAX_STATE_PAYLOAD_BYTES = 4_096
MAX_JSON_DEPTH = 64
SEMVER_PATTERN = r"^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$"

EXPECTED_SCHEMAS = [
    "abilities.schema.json",
    "approval.schema.json",
    "artifact.schema.json",
    "command.schema.json",
    "component.schema.json",
    "envelope.schema.json",
    "error.schema.json",
    "event.schema.json",
    "health.schema.json",
    "hello.schema.json",
    "job.schema.json",
    "lifecycle.schema.json",
    "state.schema.json",
    "theme-config.schema.json",
    "ui.schema.json",
    "update.schema.json",
]


class ValidationError(Exception):
    """Structured validation failure with machine-readable code."""

    def __init__(self, code: str, message: str) -> None:
        super().__init__(f"{code}: {message}")
        self.code = code
        self.message = message


def json_equal(a: Any, b: Any) -> bool:
    """RFC 8259 JSON equality without Python's True == 1 / False == 0 pitfall."""
    if isinstance(a, bool) or isinstance(b, bool):
        return isinstance(a, bool) and isinstance(b, bool) and a is b
    if isinstance(a, dict) and isinstance(b, dict):
        return a.keys() == b.keys() and all(json_equal(a[k], b[k]) for k in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(json_equal(x, y) for x, y in zip(a, b))
    return a == b


def _reject_json_constant(token: str) -> Any:
    raise ValueError(f"non-RFC-8259 JSON constant: {token}")


def _ecma_regex_matches(pattern: str, value: str) -> bool:
    """Match JSON Schema regex pattern without Python's $ matching before trailing newline."""
    anchored = pattern[:-1] + r"\Z" if pattern.endswith("$") and not pattern.endswith(r"\$") else pattern
    return re.search(anchored, value) is not None


def check_json_depth(raw: bytes, max_depth: int = MAX_JSON_DEPTH) -> None:
    """Iterative O(n) JSON nesting depth check over raw UTF-8 bytes before json.loads."""
    depth = 0
    in_string = False
    escaped = False
    for byte in raw:
        if in_string:
            if escaped:
                escaped = False
            elif byte == 0x5C:
                escaped = True
            elif byte == 0x22:
                in_string = False
            continue
        if byte == 0x22:
            in_string = True
        elif byte in (0x7B, 0x5B):
            depth += 1
            if depth > max_depth:
                raise ValidationError(
                    "JSON_DEPTH_EXCEEDED",
                    f"JSON nesting depth exceeded {max_depth}",
                )
        elif byte in (0x7D, 0x5D):
            depth = max(0, depth - 1)


def decode_wire_frame(
    frame_bytes: bytes, max_frame_bytes: int = MAX_FRAME_BYTES
) -> Any:
    """Decode and validate a single u32 BE length-prefixed UTF-8 JSON frame."""
    if len(frame_bytes) < 4:
        raise ValidationError(
            "INVALID_FRAME",
            f"frame shorter than 4-byte length prefix ({len(frame_bytes)} B)",
        )
    declared_len = struct.unpack("!I", frame_bytes[:4])[0]
    if declared_len == 0:
        raise ValidationError("INVALID_FRAME", "zero-length frame is forbidden")
    if declared_len > max_frame_bytes:
        raise ValidationError(
            "FRAME_TOO_LARGE",
            f"declared frame length {declared_len} exceeds cap {max_frame_bytes}",
        )
    payload = frame_bytes[4:]
    if len(payload) != declared_len:
        raise ValidationError(
            "INVALID_FRAME",
            f"declared length {declared_len} does not match actual payload length {len(payload)}",
        )
    if payload.endswith((b"\n", b"\r")):
        raise ValidationError("INVALID_FRAME", "trailing CR/LF is forbidden on wire frames")
    try:
        text = payload.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise ValidationError("INVALID_UTF8", f"invalid UTF-8 payload: {exc}") from exc
    check_json_depth(payload, MAX_JSON_DEPTH)
    try:
        return json.loads(text, parse_constant=_reject_json_constant)
    except (json.JSONDecodeError, ValueError) as exc:
        raise ValidationError("INVALID_FRAME", f"malformed JSON: {exc}") from exc


def encode_wire_frame(obj: Any) -> bytes:
    """Encode a JSON value as a canonical compact u32 BE length-prefixed UTF-8 frame."""
    payload = json.dumps(obj, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    return struct.pack("!I", len(payload)) + payload


class SchemaRegistry:
    """Loads protocols/owo-ctl/v1/schemas/*.schema.json and validates the Draft 2020-12 subset used."""

    def __init__(self, schemas_dir: pathlib.Path) -> None:
        self.schemas_dir = schemas_dir
        self.by_name: dict[str, dict[str, Any]] = {}
        self.by_id: dict[str, dict[str, Any]] = {}
        for path in sorted(schemas_dir.glob("*.schema.json")):
            doc = json.loads(path.read_text(encoding="utf-8"), parse_constant=_reject_json_constant)
            self.by_name[path.name] = doc
            schema_id = doc.get("$id")
            if isinstance(schema_id, str):
                self.by_id[schema_id] = doc

    def resolve_ref(
        self, ref: str, current_doc: dict[str, Any]
    ) -> tuple[dict[str, Any], dict[str, Any]]:
        """Resolve local (#/...) or sibling-file (foo.schema.json#/...) JSON Pointer $ref."""
        if "#" in ref:
            doc_part, pointer = ref.split("#", 1)
        else:
            doc_part, pointer = ref, ""

        if not doc_part:
            target_doc = current_doc
        elif doc_part in self.by_id:
            target_doc = self.by_id[doc_part]
        elif doc_part in self.by_name:
            target_doc = self.by_name[doc_part]
        else:
            raise ValidationError("UNRESOLVED_REF", f"unknown schema reference: {ref}")

        node: Any = target_doc
        if pointer:
            if not pointer.startswith("/"):
                raise ValidationError("UNRESOLVED_REF", f"unsupported pointer in {ref}")
            for raw_part in pointer[1:].split("/"):
                part = raw_part.replace("~1", "/").replace("~0", "~")
                if not isinstance(node, dict) or part not in node:
                    raise ValidationError(
                        "UNRESOLVED_REF", f"pointer segment '{part}' not found in {ref}"
                    )
                node = node[part]
        if not isinstance(node, dict):
            raise ValidationError("UNRESOLVED_REF", f"target of {ref} is not a schema object")
        return target_doc, node

    def check_all_refs(self) -> None:
        """Walk every schema and verify every $ref resolves."""

        def walk(node: Any, doc: dict[str, Any], where: str) -> None:
            if isinstance(node, dict):
                if "$ref" in node:
                    ref = node["$ref"]
                    if not isinstance(ref, str):
                        raise ValidationError("UNRESOLVED_REF", f"non-string $ref at {where}")
                    self.resolve_ref(ref, doc)
                for key, val in node.items():
                    walk(val, doc, f"{where}.{key}")
            elif isinstance(node, list):
                for idx, val in enumerate(node):
                    walk(val, doc, f"{where}[{idx}]")

        for name, doc in self.by_name.items():
            walk(doc, doc, name)

    def validate(
        self,
        instance: Any,
        schema_ref: str,
        path: str = "$",
    ) -> list[str]:
        """Validate an instance against a schema name or schema_name#/$defs/foo ref."""
        if "#" in schema_ref:
            doc_name, _ = schema_ref.split("#", 1)
            base_doc = self.by_name[doc_name]
            target_doc, target_schema = self.resolve_ref(schema_ref, base_doc)
        else:
            target_doc = self.by_name[schema_ref]
            target_schema = target_doc
        return self._validate_node(instance, target_schema, target_doc, path)

    def _matches_type(self, instance: Any, expected: str) -> bool:
        if expected == "object":
            return isinstance(instance, dict)
        if expected == "array":
            return isinstance(instance, list)
        if expected == "string":
            return isinstance(instance, str)
        if expected == "boolean":
            return isinstance(instance, bool)
        if expected == "null":
            return instance is None
        if expected == "integer":
            return isinstance(instance, int) and not isinstance(instance, bool)
        if expected == "number":
            return isinstance(instance, (int, float)) and not isinstance(instance, bool)
        return False

    def _validate_node(
        self,
        instance: Any,
        schema: dict[str, Any],
        doc: dict[str, Any],
        path: str,
    ) -> list[str]:
        errors: list[str] = []

        if "$ref" in schema:
            ref_doc, ref_schema = self.resolve_ref(schema["$ref"], doc)
            errors.extend(self._validate_node(instance, ref_schema, ref_doc, path))

        if "const" in schema and not json_equal(instance, schema["const"]):
            errors.append(f"{path}: expected const {schema['const']!r}, got {instance!r}")

        if "enum" in schema and not any(json_equal(instance, v) for v in schema["enum"]):
            errors.append(f"{path}: value {instance!r} not in enum {schema['enum']!r}")

        if "type" in schema:
            expected_types = schema["type"]
            if isinstance(expected_types, str):
                expected_types = [expected_types]
            if not any(self._matches_type(instance, t) for t in expected_types):
                errors.append(
                    f"{path}: expected type {expected_types}, got {type(instance).__name__}"
                )
                return errors

        if isinstance(instance, str):
            if "minLength" in schema and len(instance) < schema["minLength"]:
                errors.append(f"{path}: string length {len(instance)} < minLength {schema['minLength']}")
            if "maxLength" in schema and len(instance) > schema["maxLength"]:
                errors.append(f"{path}: string length {len(instance)} > maxLength {schema['maxLength']}")
            if "pattern" in schema and not _ecma_regex_matches(schema["pattern"], instance):
                errors.append(f"{path}: string {instance!r} failed pattern {schema['pattern']!r}")

        if isinstance(instance, (int, float)) and not isinstance(instance, bool):
            if "minimum" in schema and instance < schema["minimum"]:
                errors.append(f"{path}: {instance} < minimum {schema['minimum']}")
            if "maximum" in schema and instance > schema["maximum"]:
                errors.append(f"{path}: {instance} > maximum {schema['maximum']}")

        if isinstance(instance, list):
            if "minItems" in schema and len(instance) < schema["minItems"]:
                errors.append(f"{path}: array len {len(instance)} < minItems {schema['minItems']}")
            if "maxItems" in schema and len(instance) > schema["maxItems"]:
                errors.append(f"{path}: array len {len(instance)} > maxItems {schema['maxItems']}")
            if schema.get("uniqueItems"):
                for i, item in enumerate(instance):
                    if any(json_equal(item, other) for other in instance[i + 1 :]):
                        errors.append(f"{path}: array items are not unique")
                        break
            if "items" in schema and isinstance(schema["items"], dict):
                for idx, item in enumerate(instance):
                    errors.extend(self._validate_node(item, schema["items"], doc, f"{path}[{idx}]"))

        if isinstance(instance, dict):
            if "maxProperties" in schema and len(instance) > schema["maxProperties"]:
                errors.append(
                    f"{path}: object has {len(instance)} properties > maxProperties {schema['maxProperties']}"
                )
            prop_names = schema.get("propertyNames")
            if isinstance(prop_names, dict):
                for key in instance:
                    errors.extend(self._validate_node(key, prop_names, doc, f"{path}.<key:{key}>"))

            for req_key in schema.get("required", []):
                if req_key not in instance:
                    errors.append(f"{path}: missing required property '{req_key}'")

            props = schema.get("properties", {})
            addl = schema.get("additionalProperties", True)

            for key, val in instance.items():
                if key in props:
                    errors.extend(self._validate_node(val, props[key], doc, f"{path}.{key}"))
                elif addl is False:
                    errors.append(f"{path}: additional property '{key}' is not allowed")
                elif isinstance(addl, dict):
                    errors.extend(self._validate_node(val, addl, doc, f"{path}.{key}"))

        if "oneOf" in schema:
            matches = sum(
                1
                for sub in schema["oneOf"]
                if len(self._validate_node(instance, sub, doc, path)) == 0
            )
            if matches != 1:
                errors.append(f"{path}: expected exactly 1 oneOf match, got {matches}")

        if "anyOf" in schema:
            matches = sum(
                1
                for sub in schema["anyOf"]
                if len(self._validate_node(instance, sub, doc, path)) == 0
            )
            if matches < 1:
                errors.append(f"{path}: expected >= 1 anyOf match, got 0")

        return errors


def build_adversarial_frame(spec: dict[str, Any]) -> bytes:
    """Materialize a wire frame from either frame_hex or a compact synthetic spec."""
    if "frame_hex" in spec:
        return bytes.fromhex(spec["frame_hex"])
    if "declared_length" in spec:
        payload = spec.get("payload_utf8", "").encode("utf-8")
        return struct.pack("!I", int(spec["declared_length"])) + payload
    if "nested_depth" in spec:
        depth = int(spec["nested_depth"])
        payload = (b"[" * depth) + b"0" + (b"]" * depth)
        return struct.pack("!I", len(payload)) + payload
    if "raw_utf8" in spec:
        return spec["raw_utf8"].encode("utf-8")
    raise ValueError(f"unsupported adversarial frame spec: {spec}")


def _payload_size_violation(envelope: dict[str, Any]) -> tuple[str, int, int] | None:
    """Return (label, actual_bytes, limit_bytes) if an event/state payload exceeds its 4 KiB cap."""
    msg_type = envelope.get("type")
    method = envelope.get("method")
    params = envelope.get("params")
    if not isinstance(params, dict) or "payload" not in params:
        return None
    if msg_type == "notify" and method == "event.emit":
        limit = MAX_EVENT_PAYLOAD_BYTES
        label = "event"
    elif msg_type in ("req", "notify") and method in ("state.publish", "state.delta"):
        limit = MAX_STATE_PAYLOAD_BYTES
        label = "state"
    else:
        return None
    raw = json.dumps(params["payload"], separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    if len(raw) > limit:
        return (label, len(raw), limit)
    return None


def check_semver_parity_and_compat_policy(repo_root: pathlib.Path, registry: SchemaRegistry) -> None:
    """Enforce SemVer 2.0.0 parity across crates/owo-ctl, schemas, and component-manifest."""
    lib_rs = (repo_root / "crates" / "owo-ctl" / "src" / "lib.rs").read_text(encoding="utf-8")
    cargo_toml = (repo_root / "crates" / "owo-ctl" / "Cargo.toml").read_text(encoding="utf-8")

    m_proto = re.search(r'pub const PROTOCOL_VERSION_STR:\s*&str\s*=\s*"([^"]+)";', lib_rs)
    m_min = re.search(r'pub const MIN_PROTOCOL_VERSION_STR:\s*&str\s*=\s*"([^"]+)";', lib_rs)
    m_proto_const = re.search(
        r"pub const PROTOCOL_VERSION:\s*ProtocolVersion\s*=\s*ProtocolVersion::new\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\);",
        lib_rs,
    )
    m_min_const = re.search(
        r"pub const MIN_PROTOCOL_VERSION:\s*ProtocolVersion\s*=\s*ProtocolVersion::new\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\);",
        lib_rs,
    )
    m_cargo = re.search(r'^version\s*=\s*"([^"]+)"', cargo_toml, re.MULTILINE)
    if not m_proto or not m_min or not m_proto_const or not m_min_const or not m_cargo:
        raise ValidationError(
            "SEMVER_PARITY",
            "missing PROTOCOL_VERSION(_STR), MIN_PROTOCOL_VERSION(_STR), or Cargo.toml version",
        )
    proto_ver, min_ver, cargo_ver = m_proto.group(1), m_min.group(1), m_cargo.group(1)
    for label, val in (
        ("PROTOCOL_VERSION_STR", proto_ver),
        ("MIN_PROTOCOL_VERSION_STR", min_ver),
        ("Cargo.toml version", cargo_ver),
    ):
        if not _ecma_regex_matches(SEMVER_PATTERN, val):
            raise ValidationError("SEMVER_PARITY", f"{label} '{val}' is not strict SemVer")
    proto_const_str = f"{m_proto_const.group(1)}.{m_proto_const.group(2)}.{m_proto_const.group(3)}"
    min_const_str = f"{m_min_const.group(1)}.{m_min_const.group(2)}.{m_min_const.group(3)}"
    if proto_const_str != proto_ver:
        raise ValidationError(
            "SEMVER_PARITY",
            f"PROTOCOL_VERSION ({proto_const_str}) != PROTOCOL_VERSION_STR ({proto_ver})",
        )
    if min_const_str != min_ver:
        raise ValidationError(
            "SEMVER_PARITY",
            f"MIN_PROTOCOL_VERSION ({min_const_str}) != MIN_PROTOCOL_VERSION_STR ({min_ver})",
        )
    proto_tuple = tuple(int(x) for x in proto_ver.split("."))
    min_tuple = tuple(int(x) for x in min_ver.split("."))
    if min_tuple > proto_tuple:
        raise ValidationError(
            "SEMVER_PARITY",
            f"MIN_PROTOCOL_VERSION ({min_ver}) > PROTOCOL_VERSION ({proto_ver})",
        )
    if cargo_ver != proto_ver:
        raise ValidationError(
            "SEMVER_PARITY",
            f"Cargo.toml version '{cargo_ver}' != PROTOCOL_VERSION_STR '{proto_ver}'",
        )

    hello_schema = registry.by_name["hello.schema.json"]
    semver_def = hello_schema.get("$defs", {}).get("semver", {})
    if semver_def.get("pattern") != SEMVER_PATTERN:
        raise ValidationError(
            "SEMVER_PARITY",
            f"hello.schema.json#/$defs/semver pattern mismatch: {semver_def.get('pattern')!r}",
        )
    hello_res_props = hello_schema["$defs"]["helloResult"]["properties"]
    if "const" in hello_res_props.get("negotiated_protocol_version", {}):
        raise ValidationError(
            "SEMVER_PARITY",
            "hello.schema.json helloResult.negotiated_protocol_version must not hardcode const",
        )

    # Security-critical outer envelopes and auth payloads MUST keep additionalProperties: false.
    env_schema = registry.by_name["envelope.schema.json"]
    for def_name in (
        "reqEnvelope",
        "resOkEnvelope",
        "resErrEnvelope",
        "notifyEnvelope",
        "pingEnvelope",
        "pongEnvelope",
    ):
        if env_schema["$defs"][def_name].get("additionalProperties") is not False:
            raise ValidationError(
                "COMPAT_POLICY",
                f"envelope.schema.json#/$defs/{def_name} must enforce additionalProperties: false",
            )
    if registry.by_name["error.schema.json"].get("additionalProperties") is not False:
        raise ValidationError("COMPAT_POLICY", "error.schema.json must enforce additionalProperties: false")
    if (
        registry.by_name["command.schema.json"]["$defs"]["commandInvokeParams"].get("additionalProperties")
        is not False
    ):
        raise ValidationError(
            "COMPAT_POLICY",
            "command.schema.json#/$defs/commandInvokeParams must enforce additionalProperties: false",
        )

    # Evolving metadata/result payloads MUST tolerate unknown optional minor fields.
    evolving_nodes = [
        ("hello.schema.json#/$defs/helloResult", hello_schema["$defs"]["helloResult"]),
        ("hello.schema.json#/$defs/registerParams", hello_schema["$defs"]["registerParams"]),
        ("abilities.schema.json", registry.by_name["abilities.schema.json"]),
        (
            "abilities.schema.json#/$defs/commandAbility",
            registry.by_name["abilities.schema.json"]["$defs"]["commandAbility"],
        ),
        (
            "abilities.schema.json#/$defs/productAbilitiesRecord",
            registry.by_name["abilities.schema.json"]["$defs"]["productAbilitiesRecord"],
        ),
        (
            "health.schema.json#/$defs/fleetHealthEntry",
            registry.by_name["health.schema.json"]["$defs"]["fleetHealthEntry"],
        ),
        (
            "health.schema.json#/$defs/healthGetResult",
            registry.by_name["health.schema.json"]["$defs"]["healthGetResult"],
        ),
        (
            "job.schema.json#/$defs/jobStatusResult",
            registry.by_name["job.schema.json"]["$defs"]["jobStatusResult"],
        ),
        (
            "job.schema.json#/$defs/jobProgressParams",
            registry.by_name["job.schema.json"]["$defs"]["jobProgressParams"],
        ),
        (
            "ui.schema.json#/$defs/uiOpenResult",
            registry.by_name["ui.schema.json"]["$defs"]["uiOpenResult"],
        ),
        (
            "ui.schema.json#/$defs/uiCloseResult",
            registry.by_name["ui.schema.json"]["$defs"]["uiCloseResult"],
        ),
        (
            "ui.schema.json#/$defs/uiActiveSurfaceResult",
            registry.by_name["ui.schema.json"]["$defs"]["uiActiveSurfaceResult"],
        ),
        (
            "lifecycle.schema.json#/$defs/lifecycleCloseWindowsResult",
            registry.by_name["lifecycle.schema.json"]["$defs"]["lifecycleCloseWindowsResult"],
        ),
        (
            "lifecycle.schema.json#/$defs/lifecycleQuitResult",
            registry.by_name["lifecycle.schema.json"]["$defs"]["lifecycleQuitResult"],
        ),
        (
            "component.schema.json#/$defs/componentListResult",
            registry.by_name["component.schema.json"]["$defs"]["componentListResult"],
        ),
        (
            "approval.schema.json#/$defs/approvalStatusResult",
            registry.by_name["approval.schema.json"]["$defs"]["approvalStatusResult"],
        ),
    ]
    for label, node in evolving_nodes:
        if node.get("additionalProperties") is False:
            raise ValidationError(
                "COMPAT_POLICY",
                f"evolving payload {label} must not set additionalProperties: false",
            )

    # Component manifest schema must carry SemVer protocol_version + min_protocol_version + spec_version.
    cm_path = repo_root / "schemas" / "v1" / "component-manifest.schema.json"
    cm_doc = json.loads(cm_path.read_text(encoding="utf-8"))
    cm_props = cm_doc.get("properties", {})
    for field in ("protocol_version", "min_protocol_version"):
        if cm_props.get(field, {}).get("pattern") != SEMVER_PATTERN:
            raise ValidationError(
                "SEMVER_PARITY",
                f"component-manifest.schema.json property '{field}' must enforce strict SemVer pattern",
            )
    if "spec_version" not in cm_props:
        raise ValidationError(
            "SEMVER_PARITY",
            "component-manifest.schema.json missing optional 'spec_version' property",
        )
    # Validate sample valid/invalid protocol_version values against component-manifest schema.
    cm_reg = SchemaRegistry(cm_path.parent)
    base_cm = {
        "schema_version": 1,
        "service_id": "mux",
        "display_name": "OwO Mux",
        "binary_path": "libexec/owo-muxd",
        "default_policy_tier": "read-only",
        "purge_metadata": {"runtime_dir": "mux"},
    }
    ok_cm = {
        **base_cm,
        "protocol_version": proto_ver,
        "min_protocol_version": min_ver,
        "spec_version": "2.0.0",
    }
    errs = cm_reg.validate(ok_cm, "component-manifest.schema.json")
    if errs:
        raise ValidationError("SEMVER_PARITY", f"valid component-manifest failed: {errs}")
    for bad_ver in ("02.0.0", "2.0.0-alpha", "", "2.0", 2):
        bad_cm = {**base_cm, "protocol_version": bad_ver}
        if not cm_reg.validate(bad_cm, "component-manifest.schema.json"):
            raise ValidationError(
                "SEMVER_PARITY",
                f"invalid component-manifest protocol_version {bad_ver!r} unexpectedly passed",
            )


def validate_repo(repo_root: pathlib.Path) -> None:
    proto_root = repo_root / "protocols" / "owo-ctl" / "v1"
    spec_md = proto_root / "SPEC.md"
    schemas_dir = proto_root / "schemas"
    fixtures_dir = proto_root / "fixtures"

    if not spec_md.is_file() or spec_md.stat().st_size == 0:
        raise ValidationError("MISSING_SPEC", f"missing or empty {spec_md}")

    actual_schemas = sorted(p.name for p in schemas_dir.glob("*.schema.json"))
    if actual_schemas != EXPECTED_SCHEMAS:
        raise ValidationError(
            "SCHEMA_SET_MISMATCH",
            f"expected {EXPECTED_SCHEMAS}, got {actual_schemas}",
        )

    registry = SchemaRegistry(schemas_dir)
    for name, doc in registry.by_name.items():
        if doc.get("$schema") != DRAFT_2020_12:
            raise ValidationError("BAD_SCHEMA_META", f"{name}: $schema must be {DRAFT_2020_12}")
        expected_id = f"{SCHEMA_ID_PREFIX}{name}"
        if doc.get("$id") != expected_id:
            raise ValidationError("BAD_SCHEMA_META", f"{name}: $id must be {expected_id}")
        if not doc.get("title") or not doc.get("description"):
            raise ValidationError("BAD_SCHEMA_META", f"{name}: missing title or description")
    registry.check_all_refs()
    check_semver_parity_and_compat_policy(repo_root, registry)

    themes_doc = json.loads((repo_root / "themes" / "themes.json").read_text(encoding="utf-8"))
    canonical_presets = [p["id"] for p in themes_doc["presets"]]
    theme_schema = registry.by_name["theme-config.schema.json"]
    schema_presets = theme_schema["$defs"]["themePreset"]["enum"]
    if schema_presets != canonical_presets:
        raise ValidationError(
            "THEME_DRIFT",
            f"theme-config.schema.json presets {schema_presets} != themes.json {canonical_presets}",
        )

    valid_path = fixtures_dir / "valid-frames.json"
    invalid_path = fixtures_dir / "invalid-frames.json"
    valid_doc = json.loads(valid_path.read_text(encoding="utf-8"), parse_constant=_reject_json_constant)
    invalid_doc = json.loads(invalid_path.read_text(encoding="utf-8"), parse_constant=_reject_json_constant)

    valid_vectors = valid_doc.get("vectors", [])
    invalid_vectors = invalid_doc.get("vectors", [])
    if len(valid_vectors) < 12:
        raise ValidationError(
            "INSUFFICIENT_VECTORS", f"expected >= 12 valid vectors, got {len(valid_vectors)}"
        )
    if len(invalid_vectors) < 10:
        raise ValidationError(
            "INSUFFICIENT_VECTORS", f"expected >= 10 invalid vectors, got {len(invalid_vectors)}"
        )

    for vec in valid_vectors:
        vid = vec["id"]
        envelope = vec["envelope"]
        expected_wire = encode_wire_frame(envelope)
        if "frame_hex" in vec:
            actual_wire = bytes.fromhex(vec["frame_hex"])
            if actual_wire != expected_wire:
                raise ValidationError(
                    "FRAME_HEX_MISMATCH",
                    f"valid vector '{vid}': frame_hex does not match canonical wire encoding",
                )
        decoded = decode_wire_frame(expected_wire)
        if not json_equal(decoded, envelope):
            raise ValidationError("DECODE_MISMATCH", f"valid vector '{vid}': roundtrip mismatch")

        env_errors = registry.validate(decoded, "envelope.schema.json")
        if env_errors:
            raise ValidationError(
                "VALID_VECTOR_FAILED",
                f"valid vector '{vid}' failed envelope.schema.json: {env_errors}",
            )

        payload_schema = vec.get("payload_schema")
        payload_field = vec.get("payload_field", "params")
        if payload_schema:
            target_val = decoded[payload_field]
            p_errors = registry.validate(target_val, payload_schema)
            if p_errors:
                raise ValidationError(
                    "VALID_VECTOR_FAILED",
                    f"valid vector '{vid}' failed {payload_schema}: {p_errors}",
                )

        violation = _payload_size_violation(decoded)
        if violation is not None:
            label, actual_len, limit = violation
            raise ValidationError(
                "FRAME_TOO_LARGE",
                f"valid vector '{vid}' {label} payload ({actual_len} B) exceeds {limit} B",
            )

    for vec in invalid_vectors:
        vid = vec["id"]
        kind = vec["kind"]
        expected_error = vec["expected_error"]

        if kind == "wire":
            raw_frame = build_adversarial_frame(vec)
            try:
                decode_wire_frame(raw_frame)
            except ValidationError as exc:
                if exc.code != expected_error:
                    raise ValidationError(
                        "WRONG_REJECTION_CODE",
                        f"invalid wire vector '{vid}': expected {expected_error}, got {exc.code}",
                    ) from exc
            else:
                raise ValidationError(
                    "INVALID_VECTOR_ACCEPTED",
                    f"invalid wire vector '{vid}' unexpectedly passed framing!",
                )
        elif kind == "schema":
            envelope = vec["envelope"]
            env_errors = registry.validate(envelope, "envelope.schema.json")
            payload_errors: list[str] = []
            if not env_errors and "payload_schema" in vec:
                field = vec.get("payload_field", "params")
                if field in envelope:
                    payload_errors = registry.validate(envelope[field], vec["payload_schema"])
                else:
                    payload_errors = [f"missing field '{field}'"]

            violation = (
                _payload_size_violation(envelope)
                if (not env_errors and not payload_errors)
                else None
            )

            if expected_error == "FRAME_TOO_LARGE":
                if violation is None:
                    raise ValidationError(
                        "INVALID_VECTOR_ACCEPTED",
                        f"invalid vector '{vid}' did not exceed its 4096 B payload cap",
                    )
            elif expected_error == "SCHEMA_VIOLATION":
                if not env_errors and not payload_errors:
                    raise ValidationError(
                        "INVALID_VECTOR_ACCEPTED",
                        f"invalid schema vector '{vid}' unexpectedly passed validation!",
                    )
            else:
                raise ValidationError(
                    "BAD_EXPECTED_ERROR",
                    f"unexpected expected_error '{expected_error}' for schema vector '{vid}'",
                )
        else:
            raise ValidationError("BAD_FIXTURE_KIND", f"unknown kind '{kind}' in vector '{vid}'")

    print(
        f"Validated protocols/owo-ctl/v1: {len(EXPECTED_SCHEMAS)} Draft 2020-12 schemas, "
        f"{len(canonical_presets)} theme presets in sync, "
        f"{len(valid_vectors)} valid wire vectors, "
        f"{len(invalid_vectors)} adversarial/invalid vectors."
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root directory",
    )
    args = parser.parse_args()
    try:
        validate_repo(args.root)
    except (ValidationError, FileNotFoundError, KeyError, ValueError, struct.error, UnicodeDecodeError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
