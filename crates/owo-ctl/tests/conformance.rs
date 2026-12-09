//! Conformance, security, transport, and simulation tests for `owo-ctl`.
//!
//! Strictly adheres to `RULE-025`: zero `unwrap()`, `expect()`, or `panic!()`.

use std::fs;
use std::io::Write;
use std::os::fd::AsRawFd;
use std::os::unix::fs::PermissionsExt;
use std::path::{Component, Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};
use std::thread;
use std::time::Duration;

use owo_ctl::{
    AbilitiesGetParams, AbilitiesGetResult, AbilityManifest, AuditToken, BackoffConfig,
    ClientIdentity, CommandInvokeParams, CommandInvokeResult, CommandSpec, ConfigChangedParams,
    ConfigGetParams, ConfigGetResult, CtlClient, CtlError, CtlServerSession, CtlUnixListener,
    DirWatcher, Envelope, ErrorCode, ErrorObject, EventEmitParams, EventSubscribeParams,
    FrameDecoder, HealthGetParams, HealthGetResult, HealthReportParams, HelloParams, HelloResult,
    HelloSnapshot, HubDrainingParams, HubDrainingReason, HubHandoffMode, INVALID_AUDIT_TOKEN,
    MAX_FRAME_BYTES, MAX_JSON_DEPTH, MAX_STATE_PAYLOAD_BYTES, MAX_SUN_PATH_BYTES, PeerAuthPolicy,
    PeerCodeSigningIdentity, PeerRole, PollInterest, ProductAbilitiesRecord, ReconnectMachine,
    ReconnectState, RegisterParams, RiskTier, ServerConfig, SplitStream, StateDeltaParams,
    StateEntry, StateGetParams, StateGetResult, StatePublishParams, StateWatchParams,
    StateWatchResult, SummaryState, ThemePreset, ThemeSetParams, UpdateApplyParams,
    UpdateApplyResult, UpdateChannel, UpdateCheckMode, UpdateCheckParams, UpdateCheckResult,
    UpdateDrainParams, UpdateDrainResult, UpdatePrepareParams, UpdatePrepareResult,
    UpdateServiceDiff, check_json_depth, decode_frame, encode_frame, ensure_socket_dir,
    event_topic_matches_service, is_pid_descendant_of, is_valid_config_file, is_valid_event_topic,
    is_valid_state_key, is_valid_surface_id, resolve_socket_path_with, validate_audit_token_fields,
    validate_peer_code_signing, validate_socket_path, verify_socket_file, wait_ready,
};
use serde_json::{Map, Value};

type TestResult = Result<(), Box<dyn std::error::Error>>;

static TEST_DIR_COUNTER: AtomicU64 = AtomicU64::new(1);

struct TempTestDir {
    path: PathBuf,
}

fn is_forbidden_temp_path(path: &Path) -> bool {
    path.starts_with(Path::new("/tmp")) || path.starts_with(Path::new("/private/tmp"))
}

fn reject_forbidden_temp_base(base: &Path) -> TestResult {
    if base
        .components()
        .any(|comp| matches!(comp, Component::ParentDir))
    {
        return Err(
            format!("refusing temp directory with '..' traversal: {}", base.display()).into(),
        );
    }
    let resolved = if base.is_absolute() {
        base.to_path_buf()
    } else {
        std::env::current_dir()?.join(base)
    };
    if is_forbidden_temp_path(&resolved) {
        return Err(format!("refusing shared temp directory: {}", base.display()).into());
    }
    for ancestor in resolved.ancestors() {
        if let Ok(canon) = fs::canonicalize(ancestor) {
            if is_forbidden_temp_path(&canon) {
                return Err(format!(
                    "refusing temp directory resolving under shared tmp: {} -> {}",
                    base.display(),
                    canon.display()
                )
                .into());
            }
            break;
        }
    }
    Ok(())
}

fn resolve_test_temp_base(
    owo_test_tmpdir: Option<PathBuf>,
    darwin_user_tmpdir: Option<PathBuf>,
    tmpdir: Option<PathBuf>,
) -> Result<PathBuf, Box<dyn std::error::Error>> {
    owo_test_tmpdir
        .filter(|p| !p.as_os_str().is_empty())
        .or_else(|| darwin_user_tmpdir.filter(|p| !p.as_os_str().is_empty()))
        .or_else(|| tmpdir.filter(|p| !p.as_os_str().is_empty()))
        .ok_or_else(|| {
            "none of OWO_TEST_TMPDIR, _CS_DARWIN_USER_TEMP_DIR, or TMPDIR is set".into()
        })
}

impl TempTestDir {
    fn create(prefix: &str) -> Result<Self, Box<dyn std::error::Error>> {
        let base = resolve_test_temp_base(
            std::env::var_os("OWO_TEST_TMPDIR").map(PathBuf::from),
            owo_ctl::darwin_user_temp_dir(),
            std::env::var_os("TMPDIR").map(PathBuf::from),
        )?;
        Self::create_in(&base, prefix)
    }

    fn create_in(base: &Path, prefix: &str) -> Result<Self, Box<dyn std::error::Error>> {
        reject_forbidden_temp_base(base)?;
        fs::create_dir_all(base)?;
        if is_forbidden_temp_path(&fs::canonicalize(base)?) {
            return Err(
                format!("refusing canonical shared temp directory: {}", base.display()).into(),
            );
        }
        let n = TEST_DIR_COUNTER.fetch_add(1, Ordering::Relaxed);
        let dir = base.join(format!("{prefix}-{}-{n}", std::process::id()));
        fs::create_dir_all(&dir)?;
        fs::set_permissions(&dir, fs::Permissions::from_mode(0o700))?;
        Ok(Self { path: dir })
    }

    fn path(&self) -> &Path {
        &self.path
    }
}

impl Drop for TempTestDir {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.path);
    }
}

fn fixtures_dir() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("..")
        .join("..")
        .join("protocols")
        .join("owo-ctl")
        .join("v1")
        .join("fixtures")
}

fn decode_hex(hex: &str) -> Result<Vec<u8>, Box<dyn std::error::Error>> {
    if !hex.len().is_multiple_of(2) {
        return Err("odd hex length".into());
    }
    let bytes = hex.as_bytes();
    let mut out = Vec::with_capacity(bytes.len() / 2);
    for idx in (0..bytes.len()).step_by(2) {
        let s = std::str::from_utf8(&bytes[idx..idx + 2])?;
        out.push(u8::from_str_radix(s, 16)?);
    }
    Ok(out)
}

#[test]
fn golden_valid_frames_roundtrip_and_typed_models() -> TestResult {
    let raw = fs::read_to_string(fixtures_dir().join("valid-frames.json"))?;
    let doc: Value = serde_json::from_str(&raw)?;
    let vectors = doc
        .get("vectors")
        .and_then(Value::as_array)
        .ok_or("missing vectors array")?;
    if vectors.len() < 12 {
        return Err(format!("expected >= 12 valid vectors, got {}", vectors.len()).into());
    }

    for vec in vectors {
        let id = vec
            .get("id")
            .and_then(Value::as_str)
            .ok_or("vector missing id")?;
        let frame_hex = vec
            .get("frame_hex")
            .and_then(Value::as_str)
            .ok_or("vector missing frame_hex")?;
        let expected_env_val = vec.get("envelope").ok_or("vector missing envelope")?;

        let wire = decode_hex(frame_hex)?;
        let decoded = decode_frame(&wire, MAX_FRAME_BYTES)?;
        let re_encoded = encode_frame(&decoded, MAX_FRAME_BYTES)?;
        let re_decoded = decode_frame(&re_encoded, MAX_FRAME_BYTES)?;
        if decoded != re_decoded {
            return Err(format!("vector '{id}' roundtrip mismatch").into());
        }

        let roundtrip_val = serde_json::to_value(&decoded)?;
        if &roundtrip_val != expected_env_val {
            return Err(format!("vector '{id}' JSON mismatch").into());
        }

        // Validate strongly typed payload models for each vector.
        if let Some(schema) = vec.get("payload_schema").and_then(Value::as_str) {
            let field = vec
                .get("payload_field")
                .and_then(Value::as_str)
                .unwrap_or("params");
            let payload_val = expected_env_val
                .get(field)
                .ok_or("missing payload_field")?
                .clone();
            match schema {
                "hello.schema.json#/$defs/helloParams" => {
                    let parsed: HelloParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "hello.schema.json#/$defs/helloResult" => {
                    let parsed: HelloResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "hello.schema.json#/$defs/registerParams" => {
                    let parsed: RegisterParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "abilities.schema.json#/$defs/abilitiesGetParams" => {
                    let parsed: AbilitiesGetParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "abilities.schema.json#/$defs/abilitiesGetResult" => {
                    let parsed: AbilitiesGetResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "command.schema.json#/$defs/commandInvokeParams" => {
                    let parsed: CommandInvokeParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "command.schema.json#/$defs/commandInvokeResult" => {
                    let parsed: CommandInvokeResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "error.schema.json" => {
                    let parsed: ErrorObject = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "health.schema.json#/$defs/healthReportParams" => {
                    let parsed: HealthReportParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "health.schema.json#/$defs/healthGetResult" => {
                    let _parsed: HealthGetResult = serde_json::from_value(payload_val)?;
                }
                "theme-config.schema.json#/$defs/themeSetParams" => {
                    let parsed: ThemeSetParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "theme-config.schema.json#/$defs/configGetParams" => {
                    let parsed: ConfigGetParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "theme-config.schema.json#/$defs/configGetResult" => {
                    let parsed: ConfigGetResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "theme-config.schema.json#/$defs/configChangedParams" => {
                    let parsed: ConfigChangedParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "state.schema.json#/$defs/statePublishParams" => {
                    let parsed: StatePublishParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "state.schema.json#/$defs/stateGetParams" => {
                    let parsed: StateGetParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "state.schema.json#/$defs/stateGetResult" => {
                    let parsed: StateGetResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "state.schema.json#/$defs/stateWatchParams" => {
                    let parsed: StateWatchParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "state.schema.json#/$defs/stateWatchResult" => {
                    let parsed: StateWatchResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "state.schema.json#/$defs/stateDeltaParams" => {
                    let parsed: StateDeltaParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/updateCheckParams" => {
                    let parsed: UpdateCheckParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/updateCheckResult" => {
                    let parsed: UpdateCheckResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/updatePrepareParams" => {
                    let parsed: UpdatePrepareParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/updatePrepareResult" => {
                    let parsed: UpdatePrepareResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/updateDrainParams" => {
                    let parsed: UpdateDrainParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/updateDrainResult" => {
                    let parsed: UpdateDrainResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/updateApplyParams" => {
                    let parsed: UpdateApplyParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/updateApplyResult" => {
                    let parsed: UpdateApplyResult = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "update.schema.json#/$defs/hubDrainingParams" => {
                    let parsed: HubDrainingParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "event.schema.json#/$defs/eventSubscribeParams" => {
                    let parsed: EventSubscribeParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                "event.schema.json#/$defs/eventEmitParams" => {
                    let parsed: EventEmitParams = serde_json::from_value(payload_val)?;
                    parsed.validate()?;
                }
                other => return Err(format!("unhandled payload_schema '{other}'").into()),
            }
        }
    }
    Ok(())
}

#[test]
fn golden_invalid_frames_all_rejected() -> TestResult {
    let raw = fs::read_to_string(fixtures_dir().join("invalid-frames.json"))?;
    let doc: Value = serde_json::from_str(&raw)?;
    let vectors = doc
        .get("vectors")
        .and_then(Value::as_array)
        .ok_or("missing vectors array")?;
    if vectors.len() < 10 {
        return Err(format!("expected >= 10 invalid vectors, got {}", vectors.len()).into());
    }

    for vec in vectors {
        let id = vec
            .get("id")
            .and_then(Value::as_str)
            .ok_or("vector missing id")?;
        let kind = vec
            .get("kind")
            .and_then(Value::as_str)
            .ok_or("vector missing kind")?;
        let expected_error = vec
            .get("expected_error")
            .and_then(Value::as_str)
            .ok_or("vector missing expected_error")?;

        match kind {
            "wire" => {
                let bytes = if let Some(hex) = vec.get("frame_hex").and_then(Value::as_str) {
                    decode_hex(hex)?
                } else if let Some(decl) = vec.get("declared_length").and_then(Value::as_u64) {
                    let decl_u32 = u32::try_from(decl)?;
                    let payload = vec
                        .get("payload_utf8")
                        .and_then(Value::as_str)
                        .unwrap_or("");
                    let mut buf = Vec::with_capacity(4 + payload.len());
                    buf.extend_from_slice(&decl_u32.to_be_bytes());
                    buf.extend_from_slice(payload.as_bytes());
                    buf
                } else if let Some(depth) = vec.get("nested_depth").and_then(Value::as_u64) {
                    let d = usize::try_from(depth)?;
                    let mut payload = Vec::with_capacity(d * 2 + 1);
                    payload.resize(d, b'[');
                    payload.push(b'0');
                    payload.resize(d * 2 + 1, b']');
                    let mut buf = Vec::with_capacity(4 + payload.len());
                    buf.extend_from_slice(&u32::try_from(payload.len())?.to_be_bytes());
                    buf.extend_from_slice(&payload);
                    buf
                } else if let Some(raw_utf8) = vec.get("raw_utf8").and_then(Value::as_str) {
                    raw_utf8.as_bytes().to_vec()
                } else {
                    return Err(format!("unsupported wire vector '{id}'").into());
                };

                match decode_frame(&bytes, MAX_FRAME_BYTES) {
                    Ok(_) => return Err(format!("wire vector '{id}' unexpectedly passed").into()),
                    Err(err) => {
                        if err.error_code().as_str() != expected_error {
                            return Err(format!(
                                "wire vector '{id}': expected {expected_error}, got {}",
                                err.error_code()
                            )
                            .into());
                        }
                    }
                }
            }
            "schema" => {
                let env_val = vec.get("envelope").ok_or("missing envelope")?.clone();
                let env_res = serde_json::from_value::<Envelope>(env_val.clone());

                if let Some(payload_schema) = vec.get("payload_schema").and_then(Value::as_str) {
                    let field = vec
                        .get("payload_field")
                        .and_then(Value::as_str)
                        .unwrap_or("params");
                    let payload_val = env_val.get(field).ok_or("missing payload_field")?.clone();
                    let payload_res: Result<(), CtlError> = match payload_schema {
                        "hello.schema.json#/$defs/registerParams" => {
                            serde_json::from_value::<RegisterParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "abilities.schema.json#/$defs/abilitiesGetResult" => {
                            serde_json::from_value::<AbilitiesGetResult>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "command.schema.json#/$defs/commandInvokeParams" => {
                            serde_json::from_value::<CommandInvokeParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "health.schema.json#/$defs/healthGetParams" => {
                            serde_json::from_value::<HealthGetParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "theme-config.schema.json#/$defs/themeSetParams" => {
                            serde_json::from_value::<ThemeSetParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "theme-config.schema.json#/$defs/configGetParams" => {
                            serde_json::from_value::<ConfigGetParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "theme-config.schema.json#/$defs/configChangedParams" => {
                            serde_json::from_value::<ConfigChangedParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "state.schema.json#/$defs/statePublishParams" => {
                            serde_json::from_value::<StatePublishParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "state.schema.json#/$defs/stateDeltaParams" => {
                            serde_json::from_value::<StateDeltaParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "event.schema.json#/$defs/eventEmitParams" => {
                            serde_json::from_value::<EventEmitParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "update.schema.json#/$defs/updateCheckParams" => {
                            serde_json::from_value::<UpdateCheckParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "update.schema.json#/$defs/updateCheckResult" => {
                            serde_json::from_value::<UpdateCheckResult>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "update.schema.json#/$defs/updateDrainParams" => {
                            serde_json::from_value::<UpdateDrainParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "update.schema.json#/$defs/updateApplyParams" => {
                            serde_json::from_value::<UpdateApplyParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        "update.schema.json#/$defs/hubDrainingParams" => {
                            serde_json::from_value::<HubDrainingParams>(payload_val)
                                .map_err(|e| CtlError::InvalidParams(e.to_string()))
                                .and_then(|p| p.validate())
                        }
                        other => return Err(format!("unhandled schema '{other}'").into()),
                    };

                    match payload_res {
                        Ok(()) => {
                            return Err(format!(
                                "schema vector '{id}' unexpectedly passed payload validation"
                            )
                            .into());
                        }
                        Err(err) if expected_error == "FRAME_TOO_LARGE" => {
                            if err.error_code() != ErrorCode::FrameTooLarge {
                                return Err(format!(
                                    "schema vector '{id}': expected FRAME_TOO_LARGE, got {}",
                                    err.error_code()
                                )
                                .into());
                            }
                        }
                        Err(_) => {}
                    }
                } else if env_res.is_ok() {
                    return Err(format!("schema vector '{id}' unexpectedly parsed as Envelope").into());
                }
            }
            other => return Err(format!("unknown kind '{other}'").into()),
        }
    }
    Ok(())
}

#[test]
fn incremental_decoder_handles_chunking_and_prealloc_rejection() -> TestResult {
    let f1 = encode_frame(&Envelope::Ping { ts_ms: 10 }, MAX_FRAME_BYTES)?;
    let f2 = encode_frame(&Envelope::Pong { ts_ms: 20 }, MAX_FRAME_BYTES)?;
    let mut combined = Vec::new();
    combined.extend_from_slice(&f1);
    combined.extend_from_slice(&f2);

    let mut dec = FrameDecoder::new(MAX_FRAME_BYTES);
    let mut out = Vec::new();
    for byte in combined {
        dec.push(&[byte])?;
        while let Some(env) = dec.next_frame()? {
            out.push(env);
        }
    }
    if out != vec![Envelope::Ping { ts_ms: 10 }, Envelope::Pong { ts_ms: 20 }] {
        return Err("unexpected incremental decode output".into());
    }

    // Oversized header rejected immediately before buffering payload.
    let mut bad_dec = FrameDecoder::new(MAX_FRAME_BYTES);
    let oversized_hdr = ((MAX_FRAME_BYTES as u32) + 1).to_be_bytes();
    match bad_dec.push(&oversized_hdr) {
        Err(CtlError::FrameTooLarge { .. }) => {}
        other => return Err(format!("expected FrameTooLarge, got {other:?}").into()),
    }
    // Poisoned decoder refuses subsequent pushes.
    if bad_dec.push(&f1).is_ok() {
        return Err("poisoned decoder must fail closed".into());
    }
    Ok(())
}

#[test]
fn json_depth_boundary_and_string_escapes() -> TestResult {
    let mut depth_64 = Vec::new();
    depth_64.resize(MAX_JSON_DEPTH, b'[');
    depth_64.push(b'0');
    depth_64.resize(MAX_JSON_DEPTH * 2 + 1, b']');
    check_json_depth(&depth_64, MAX_JSON_DEPTH)?;

    let mut depth_65 = Vec::new();
    depth_65.resize(MAX_JSON_DEPTH + 1, b'[');
    depth_65.push(b'0');
    depth_65.resize((MAX_JSON_DEPTH + 1) * 2 + 1, b']');
    match check_json_depth(&depth_65, MAX_JSON_DEPTH) {
        Err(CtlError::JsonDepthExceeded { max_depth: 64 }) => {}
        other => return Err(format!("expected JsonDepthExceeded, got {other:?}").into()),
    }

    // Brackets inside quoted strings (including escaped quotes) must not count toward depth.
    let quoted = format!(r#"{{"text":"{}\\\"\\\\"}}"#, "[".repeat(100));
    check_json_depth(quoted.as_bytes(), MAX_JSON_DEPTH)?;
    Ok(())
}

#[test]
fn sun_len_and_socket_path_resolution() -> TestResult {
    let exact_103 = format!("/{}", "a".repeat(MAX_SUN_PATH_BYTES - 1));
    validate_socket_path(Path::new(&exact_103))?;

    let over_104 = format!("/{}", "a".repeat(MAX_SUN_PATH_BYTES));
    if validate_socket_path(Path::new(&over_104)).is_ok() {
        return Err("104-byte sun_path must be rejected".into());
    }
    if validate_socket_path(Path::new("/var/run/../owod.sock")).is_ok() {
        return Err(".. traversal must be rejected".into());
    }
    if validate_socket_path(Path::new("/var/run/bad\n.sock")).is_ok() {
        return Err("control character must be rejected".into());
    }

    // Explicit OWO_CTL_SOCK wins.
    let explicit = resolve_socket_path_with(
        Some(Path::new("/var/run/custom.sock")),
        Some(Path::new("/var/run/owo")),
        Some(Path::new("/home/short")),
        Some(Path::new("/var/folders/xx/T")),
    )?;
    if explicit != Path::new("/var/run/custom.sock") {
        return Err(format!("unexpected explicit path: {}", explicit.display()).into());
    }

    // Long HOME overflows 103 bytes -> falls back to _CS_DARWIN_USER_TEMP_DIR.
    let long_home = PathBuf::from(format!("/home/{}", "u".repeat(80)));
    let fallback = resolve_socket_path_with(
        None,
        None,
        Some(&long_home),
        Some(Path::new("/var/folders/ab/cd/T")),
    )?;
    if fallback != Path::new("/var/folders/ab/cd/T/owo/owod.sock") {
        return Err(format!("unexpected fallback path: {}", fallback.display()).into());
    }

    // Without fallback, long HOME fails closed.
    if resolve_socket_path_with(None, None, Some(&long_home), None).is_ok() {
        return Err("expected failure when HOME overflows and no darwin temp dir exists".into());
    }
    Ok(())
}

#[test]
fn peer_auth_audit_token_and_code_signing_validators() -> TestResult {
    // Reject all-zero and INVALID_AUDIT_TOKEN ([u32::MAX; 8]).
    if validate_audit_token_fields(&[0u32; 8], 501, Some(20), Some(100)).is_ok() {
        return Err("all-zero audit token must fail".into());
    }
    if validate_audit_token_fields(&INVALID_AUDIT_TOKEN, 501, Some(20), Some(100)).is_ok() {
        return Err("INVALID_AUDIT_TOKEN must fail".into());
    }

    let valid: AuditToken = [501, 501, 20, 501, 20, 4242, 1, 7];
    validate_audit_token_fields(&valid, 501, Some(20), Some(4242))?;
    if validate_audit_token_fields(&valid, 502, Some(20), Some(4242)).is_ok() {
        return Err("euid mismatch must fail".into());
    }
    if validate_audit_token_fields(&valid, 501, Some(20), Some(9999)).is_ok() {
        return Err("pid mismatch must fail".into());
    }

    let dev_self = PeerCodeSigningIdentity {
        signing_identifier: Some("dev.owo.owod".into()),
        team_identifier: Some("TEAM123456".into()),
        is_adhoc: false,
        is_valid: true,
    };
    let matching_peer = PeerCodeSigningIdentity {
        signing_identifier: Some("dev.owo.mux".into()),
        team_identifier: Some("TEAM123456".into()),
        is_adhoc: false,
        is_valid: true,
    };
    let adhoc_peer = PeerCodeSigningIdentity {
        signing_identifier: Some("dev.owo.mux".into()),
        team_identifier: None,
        is_adhoc: true,
        is_valid: true,
    };
    validate_peer_code_signing(&dev_self, &matching_peer, Some("TEAM123456"))?;
    if validate_peer_code_signing(&dev_self, &adhoc_peer, Some("TEAM123456")).is_ok() {
        return Err("ad-hoc peer must be rejected against Developer ID build".into());
    }

    let my_pid = i32::try_from(std::process::id())?;
    if !is_pid_descendant_of(my_pid, my_pid)? {
        return Err("process must be descendant of itself".into());
    }
    Ok(())
}

#[test]
fn uds_hardened_listener_handshake_and_bidirectional_flow() -> TestResult {
    let dir = TempTestDir::create("ctl")?;
    // Verify 0755 dir is auto-tightened to 0700 by ensure_socket_dir.
    fs::set_permissions(dir.path(), fs::Permissions::from_mode(0o755))?;
    ensure_socket_dir(dir.path())?;
    let tightened_mode = fs::symlink_metadata(dir.path())?.permissions().mode() & 0o777;
    if tightened_mode != 0o700 {
        return Err(format!("expected 0700 after tighten, got {tightened_mode:#o}").into());
    }

    let sock_path = dir.path().join("owod.sock");
    let listener = CtlUnixListener::bind(&sock_path)?;
    verify_socket_file(&sock_path)?;

    // Second bind on active socket must fail closed (flock + live check).
    if CtlUnixListener::bind(&sock_path).is_ok() {
        return Err("second bind on live socket must fail".into());
    }

    let server_handle = thread::spawn(move || -> Result<(), String> {
        let (stream, peer) = listener.accept_verified().map_err(|e| e.to_string())?;
        let mut session = CtlServerSession::new(stream, peer);
        let cfg = ServerConfig::default();
        let snap = HelloSnapshot {
            theme_preset: ThemePreset::OwoBrass,
            config_rev: 3,
        };
        let hello = session
            .accept_hello(&cfg, "ses_0123456789abcdef".into(), snap)
            .map_err(|e| e.to_string())?;
        if hello.role != PeerRole::Product {
            return Err("unexpected peer role".into());
        }
        // Receive client ping, reply with pong.
        match session.recv_envelope().map_err(|e| e.to_string())? {
            Envelope::Ping { ts_ms } => {
                session.send_pong(ts_ms).map_err(|e| e.to_string())?;
            }
            other => return Err(format!("expected ping, got {other:?}")),
        }
        // Send daemon-initiated request (even ID = 2).
        let daemon_req_id = session
            .send_request("update.drain", Map::new())
            .map_err(|e| e.to_string())?;
        if daemon_req_id != 2 {
            return Err(format!("expected even daemon id 2, got {daemon_req_id}"));
        }
        Ok(())
    });

    let mut client = CtlClient::connect_with_policy(
        &sock_path,
        Duration::from_secs(2),
        &PeerAuthPolicy::default(),
    )?;
    let hello_res = client.handshake(&HelloParams {
        protocol: "owo-ctl".into(),
        protocol_version: 1,
        min_version: 1,
        max_frame_bytes: 131_072,
        role: PeerRole::Product,
        client: ClientIdentity {
            service_id: Some("mux".into()),
            version: "0.4.0".into(),
            pid: std::process::id(),
            instance_id: "mux-test".into(),
        },
        capabilities: vec!["theme.apply".into()],
    })?;
    if hello_res.negotiated_version != 1 || hello_res.max_frame_bytes != 131_072 {
        return Err(format!("unexpected hello result: {hello_res:?}").into());
    }

    client.send_ping(42_000)?;
    let pong = client.recv_envelope()?;
    if pong != (Envelope::Pong { ts_ms: 42_000 }) {
        return Err(format!("expected pong 42000, got {pong:?}").into());
    }

    // Verify readiness helper + SplitStream on connected stream.
    let split = SplitStream::split(client.into_inner())?;
    let ready = wait_ready(
        split.reader.as_raw_fd(),
        PollInterest::Readable,
        Duration::from_secs(2),
    )?;
    if !ready.readable {
        return Err("expected readable daemon request on split stream".into());
    }
    let mut reader = split.reader;
    let daemon_env = owo_ctl::read_frame(&mut reader, 131_072)?;
    match daemon_env {
        Envelope::Req { id: 2, method, .. } if method == "update.drain" => {}
        other => return Err(format!("unexpected daemon frame: {other:?}").into()),
    }

    server_handle
        .join()
        .map_err(|_| "server thread panicked")?
        .map_err(|e| -> Box<dyn std::error::Error> { e.into() })?;

    // Verify to_error_object truncates multi-byte UTF-8 safely without panicking.
    let multibyte = "é".repeat(600);
    let err_obj = CtlError::InvalidFrame(multibyte).to_error_object();
    if err_obj.message.len() > 1024 {
        return Err("truncated error message exceeded 1024 bytes".into());
    }

    // Verify broken symlink at dir returns SymlinkRefused.
    let broken_link = dir.path().join("broken-link");
    std::os::unix::fs::symlink(dir.path().join("nonexistent-target"), &broken_link)?;
    if !matches!(
        ensure_socket_dir(&broken_link),
        Err(CtlError::SymlinkRefused(_))
    ) {
        return Err("broken symlink dir must return SymlinkRefused".into());
    }
    let _ = fs::remove_file(&broken_link);

    Ok(())
}

#[test]
fn centralized_update_models_enforce_validation_boundaries() -> TestResult {
    // UpdateCheckResult validates nested sha256 and service_id.
    let valid_diff = UpdateServiceDiff {
        service_id: "speak".into(),
        current_version: "0.3.1".into(),
        target_version: "0.4.0".into(),
        channel: UpdateChannel::Release,
        sha256: "a".repeat(64),
        requires_restart: true,
        blocked_reason: None,
    };
    valid_diff.validate()?;
    let bad_diff = UpdateServiceDiff {
        sha256: "A".repeat(64),
        ..valid_diff.clone()
    };
    if bad_diff.validate().is_ok() {
        return Err("uppercase sha256 must be rejected".into());
    }
    let check_res = UpdateCheckResult {
        mode: UpdateCheckMode::ExplicitUser,
        checked_at_unix_ms: 1_765_225_220_000,
        updates_available: 1,
        channel: Some(UpdateChannel::Dev),
        components: Vec::new(),
        diffs: vec![valid_diff],
    };
    check_res.validate()?;

    // UpdatePrepareResult enforces retry_after_ms bounds.
    let busy_prepare = UpdatePrepareResult {
        ready: false,
        busy_reason: Some("active_dictation".into()),
        retry_after_ms: Some(100),
    };
    busy_prepare.validate()?;
    let too_fast_retry = UpdatePrepareResult {
        ready: false,
        busy_reason: Some("active_dictation".into()),
        retry_after_ms: Some(99),
    };
    if too_fast_retry.validate().is_ok() {
        return Err("retry_after_ms < 100 must be rejected".into());
    }

    // UpdateDrainParams enforces exactly one of deadline_ms or timeout_ms in 500..=60000.
    let drain_deadline = UpdateDrainParams {
        target_version: "0.4.0".into(),
        deadline_ms: Some(500),
        timeout_ms: None,
        force: Some(false),
    };
    drain_deadline.validate()?;
    if drain_deadline.effective_deadline_ms() != Some(500) {
        return Err("effective_deadline_ms mismatch".into());
    }
    let drain_both = UpdateDrainParams {
        target_version: "0.4.0".into(),
        deadline_ms: Some(5000),
        timeout_ms: Some(5000),
        force: None,
    };
    if drain_both.validate().is_ok() {
        return Err("update.drain with both deadline_ms and timeout_ms must be rejected".into());
    }
    let drain_neither = UpdateDrainParams {
        target_version: "0.4.0".into(),
        deadline_ms: None,
        timeout_ms: None,
        force: None,
    };
    if drain_neither.validate().is_ok() {
        return Err("update.drain with neither deadline_ms nor timeout_ms must be rejected".into());
    }

    // UpdateApplyParams enforces unique valid components and approval_token format.
    let dup_apply = UpdateApplyParams {
        components: Some(vec!["speak".into(), "speak".into()]),
        ..UpdateApplyParams::default()
    };
    if dup_apply.validate().is_ok() {
        return Err("duplicate components in update.apply must be rejected".into());
    }
    let bad_token_apply = UpdateApplyParams {
        approval_token: Some("apr_short".into()),
        ..UpdateApplyParams::default()
    };
    if bad_token_apply.validate().is_ok() {
        return Err("short approval_token in update.apply must be rejected".into());
    }

    // HubDrainingParams enforces deadline_ms (500..=30000) and reconnect_after_ms (50..=10000).
    let hub_drain = HubDrainingParams {
        target_version: "0.2.0".into(),
        reason: HubDrainingReason::SelfUpdate,
        deadline_ms: 2_000,
        reconnect_after_ms: 150,
        handoff_mode: HubHandoffMode::LaunchdFd,
    };
    hub_drain.validate()?;
    let bad_hub_drain = HubDrainingParams {
        reconnect_after_ms: 49,
        ..hub_drain
    };
    if bad_hub_drain.validate().is_ok() {
        return Err("hub.draining reconnect_after_ms < 50 must be rejected".into());
    }

    Ok(())
}

#[test]
fn one_cli_abilities_and_command_invoke_validation_boundaries() -> TestResult {
    let valid_cmd = CommandSpec {
        name: "print.slice_model".into(),
        description: "Slice a local 3D model into printer-ready G-code.".into(),
        input_schema: serde_json::from_value(serde_json::json!({
            "type": "object",
            "additionalProperties": false,
            "required": ["input_path"],
            "properties": {
                "input_path": { "type": "string", "minLength": 1 },
                "supports_enabled": { "type": "boolean", "default": false }
            }
        }))?,
        output_schema: Map::new(),
        risk_tier: RiskTier::ReadOnly,
        requires_approval: false,
    };
    let valid_record = ProductAbilitiesRecord {
        service_id: "print".into(),
        version: "0.2.0".into(),
        online: true,
        pid: Some(6120),
        capabilities: vec!["commands".into()],
        abilities: AbilityManifest {
            commands: vec![valid_cmd.clone()],
            events: Vec::new(),
            surfaces: Vec::new(),
        },
    };
    AbilitiesGetResult {
        products: vec![valid_record.clone()],
    }
    .validate()?;

    let empty_desc = CommandSpec {
        description: String::new(),
        ..valid_cmd.clone()
    };
    if (AbilityManifest {
        commands: vec![empty_desc],
        events: Vec::new(),
        surfaces: Vec::new(),
    })
    .validate()
    .is_ok()
    {
        return Err("empty CommandSpec.description must be rejected".into());
    }

    let oversized_desc = CommandSpec {
        description: "a".repeat(513),
        ..valid_cmd
    };
    if (AbilityManifest {
        commands: vec![oversized_desc],
        events: Vec::new(),
        surfaces: Vec::new(),
    })
    .validate()
    .is_ok()
    {
        return Err("CommandSpec.description > 512 chars must be rejected".into());
    }

    let zero_pid = ProductAbilitiesRecord {
        pid: Some(0),
        ..valid_record
    };
    if zero_pid.validate().is_ok() {
        return Err("ProductAbilitiesRecord pid == 0 must be rejected".into());
    }

    let valid_res = CommandInvokeResult {
        command: "print.slice_model".into(),
        service_id: "print".into(),
        duration_ms: Some(420),
        output: Map::new(),
    };
    valid_res.validate()?;

    let bad_res_cmd = CommandInvokeResult {
        command: "slice_model".into(),
        ..valid_res.clone()
    };
    if bad_res_cmd.validate().is_ok() {
        return Err("CommandInvokeResult with un-namespaced command must be rejected".into());
    }

    let bad_res_svc = CommandInvokeResult {
        service_id: "../etc".into(),
        ..valid_res
    };
    if bad_res_svc.validate().is_ok() {
        return Err("CommandInvokeResult with invalid service_id must be rejected".into());
    }

    Ok(())
}

#[test]
fn reconnect_backoff_determinism_bounds_and_dir_watcher() -> TestResult {
    let cfg = BackoffConfig::default();
    let mut m1 = ReconnectMachine::new(cfg, 0xDEAD_BEEF);
    let mut m2 = ReconnectMachine::new(cfg, 0xDEAD_BEEF);

    for _ in 0..16 {
        let d1 = m1.on_failure();
        let d2 = m2.on_failure();
        if d1 != d2 {
            return Err("same seed must produce identical backoff sequence".into());
        }
        if d1 < Duration::from_millis(1) || d1 > Duration::from_millis(cfg.max_ms) {
            return Err(format!("backoff out of bounds: {d1:?}").into());
        }
    }
    m1.on_dir_event();
    if m1.state() != ReconnectState::Disconnected {
        return Err("dir event must cancel backoff wait".into());
    }
    m1.on_handshake_complete();
    if m1.attempt() != 0 || m1.state() != ReconnectState::Connected {
        return Err("handshake complete must reset attempt counter".into());
    }

    // Smoke test DirWatcher detecting a new file in the watched directory.
    let dir = TempTestDir::create("watch")?;
    let mut watcher = DirWatcher::new(dir.path())?;
    let trigger_path = dir.path().join("owod.sock");
    let writer = thread::spawn(move || {
        thread::sleep(Duration::from_millis(20));
        if let Ok(mut f) = fs::File::create(&trigger_path) {
            let _ = f.write_all(b"x");
        }
    });
    let changed = watcher.wait_change(Duration::from_secs(2))?;
    let _ = writer.join();
    if !changed {
        return Err("expected DirWatcher to report directory mutation".into());
    }
    Ok(())
}

#[cfg(feature = "sim")]
#[test]
fn sim_traits_and_handshake_error_paths() -> TestResult {
    use owo_ctl::sim::{Clock, CtlListener, InMemoryListener, PeerAuth, SimClock, SimPeerAuth};
    use owo_ctl::{CallerOrigin, negotiate_hello};

    let clock = SimClock::new(1_000);
    clock.sleep(Duration::from_millis(250));
    if clock.now_ms() != 1_250 {
        return Err("SimClock did not advance deterministically".into());
    }

    let peer = SimPeerAuth::synthetic_peer(501, 1000, CallerOrigin::LocalCli);
    let allow = SimPeerAuth::allow(peer.clone());
    if allow.verify(1)? != peer {
        return Err("SimPeerAuth::allow mismatch".into());
    }
    let deny = SimPeerAuth::deny("blocked");
    if deny.verify(1).is_ok() {
        return Err("SimPeerAuth::deny must fail closed".into());
    }

    // Test HANDSHAKE_REQUIRED when client sends non-hello frame #1 over InMemoryListener.
    let mut listener = InMemoryListener::new();
    let client_end = listener.connect(peer.clone());
    let (server_end, accepted_peer) = listener.accept()?;

    let mut client = CtlClient::from_stream(client_end, peer);
    let mut server = CtlServerSession::new(server_end, accepted_peer);

    let req_id = client.send_request("health.get", Map::new())?;
    if req_id != 1 {
        return Err(format!("expected first client id 1, got {req_id}").into());
    }
    let err = server.accept_hello(
        &ServerConfig::default(),
        "ses_aaaaaaaaaaaaaaaa".into(),
        HelloSnapshot {
            theme_preset: ThemePreset::OwoBrass,
            config_rev: 0,
        },
    );
    if !matches!(err, Err(CtlError::HandshakeRequired)) {
        return Err(format!("expected HandshakeRequired, got {err:?}").into());
    }
    match client.recv_envelope()? {
        Envelope::ResErr { id: 1, error } if error.code == ErrorCode::HandshakeRequired => {}
        other => return Err(format!("expected ResErr HANDSHAKE_REQUIRED, got {other:?}").into()),
    }

    // Test UNSUPPORTED_VERSION negotiation failure.
    let cfg = ServerConfig {
        protocol_version: 2,
        min_version: 2,
        ..ServerConfig::default()
    };
    let old_hello = HelloParams {
        protocol: "owo-ctl".into(),
        protocol_version: 1,
        min_version: 1,
        max_frame_bytes: 65_536,
        role: PeerRole::Client,
        client: ClientIdentity {
            service_id: None,
            version: "0.1.0".into(),
            pid: 42,
            instance_id: "cli-42".into(),
        },
        capabilities: Vec::new(),
    };
    match negotiate_hello(
        &cfg,
        &old_hello,
        "ses_bbbbbbbbbbbbbbbb".into(),
        HelloSnapshot {
            theme_preset: ThemePreset::OwoBrass,
            config_rev: 0,
        },
    ) {
        Err(CtlError::UnsupportedVersion { .. }) => {}
        other => return Err(format!("expected UnsupportedVersion, got {other:?}").into()),
    }
    Ok(())
}

#[test]
fn open_world_validators_accept_valid_and_reject_adversarial_inputs() -> TestResult {
    for good in ["owo.toml", "mcp-policy.toml", "synth.toml", "a.toml", "a_b-1.toml"] {
        if !is_valid_config_file(good) {
            return Err(format!("expected valid config file '{good}'").into());
        }
    }
    for bad in [
        "",
        ".toml",
        "../etc/passwd",
        "foo.json",
        "Owo.toml",
        "-bad.toml",
        "a/b.toml",
        &format!("{}.toml", "a".repeat(33)),
    ] {
        if is_valid_config_file(bad) {
            return Err(format!("expected invalid config file '{bad}'").into());
        }
    }

    for good in [
        "synth.state.changed",
        "ctl.evicted",
        "registry.changed",
        "config.synth.changed",
        "a.b.c.d",
    ] {
        if !is_valid_event_topic(good) {
            return Err(format!("expected valid event topic '{good}'").into());
        }
    }
    for bad in [
        "",
        "single",
        "a.b.c.d.e",
        "Mux.Bad-Topic",
        "speak.*",
        "1num.topic",
        &format!("a.{}", "b".repeat(63)),
    ] {
        if is_valid_event_topic(bad) {
            return Err(format!("expected invalid event topic '{bad}'").into());
        }
    }

    for good in ["config", "synth", "my_plugin-2", "0surface"] {
        if !is_valid_surface_id(good) {
            return Err(format!("expected valid surface_id '{good}'").into());
        }
    }
    for bad in ["", "../bad", "Bad", "-dash", "a/b", &"s".repeat(33)] {
        if is_valid_surface_id(bad) {
            return Err(format!("expected invalid surface_id '{bad}'").into());
        }
    }

    for good in ["engine.status", "job-1_state", "a", &"k".repeat(64)] {
        if !is_valid_state_key(good) {
            return Err(format!("expected valid state key '{good}'").into());
        }
    }
    for bad in ["", ".leading", "-leading", "Upper.Key", "a/b", &"k".repeat(65)] {
        if is_valid_state_key(bad) {
            return Err(format!("expected invalid state key '{bad}'").into());
        }
    }

    // Namespace ownership: product X may only emit X.*; hub (owod/control) may emit ctl.*, registry.*, config.*.
    for (topic, svc) in [
        ("synth.state.changed", "synth"),
        ("ctl.evicted", "owod"),
        ("registry.changed", "owod"),
        ("config.synth.changed", "owod"),
        ("ctl.evicted", "control"),
        ("registry.changed", "control"),
        ("config.owo.changed", "control"),
    ] {
        if !event_topic_matches_service(topic, svc) {
            return Err(format!("expected '{svc}' to own topic '{topic}'").into());
        }
    }
    for (topic, svc) in [
        ("speak.state.changed", "synth"),
        ("ctl.evicted", "synth"),
        ("registry.changed", "mux"),
        ("config.synth.changed", "synth"),
        ("Mux.Bad-Topic", "mux"),
        ("synth.state.changed", "../bad"),
    ] {
        if event_topic_matches_service(topic, svc) {
            return Err(format!("expected '{svc}' NOT to own topic '{topic}'").into());
        }
    }
    Ok(())
}

#[test]
fn state_publish_and_delta_enforce_4kib_payload_cap() -> TestResult {
    // Exact 4_096 B serialized payload: {"k":"<4088 bytes>"} => 6 + 4088 + 2 = 4096 bytes.
    let mut exact_payload = Map::new();
    exact_payload.insert("k".into(), Value::String("a".repeat(MAX_STATE_PAYLOAD_BYTES - 8)));
    let ok_publish = StatePublishParams {
        service_id: "synth".into(),
        key: "engine.status".into(),
        summary_state: Some(SummaryState::Working),
        payload: exact_payload.clone(),
    };
    ok_publish.validate()?;

    let mut over_payload = Map::new();
    over_payload.insert("k".into(), Value::String("a".repeat(MAX_STATE_PAYLOAD_BYTES - 7)));
    let bad_publish = StatePublishParams {
        service_id: "synth".into(),
        key: "engine.status".into(),
        summary_state: Some(SummaryState::Alert),
        payload: over_payload.clone(),
    };
    match bad_publish.validate() {
        Err(CtlError::FrameTooLarge { len, max })
            if len == MAX_STATE_PAYLOAD_BYTES + 1 && max == MAX_STATE_PAYLOAD_BYTES => {}
        other => return Err(format!("expected FrameTooLarge on state.publish, got {other:?}").into()),
    }

    let bad_delta = StateDeltaParams {
        service_id: "synth".into(),
        key: "engine.status".into(),
        removed: false,
        summary_state: Some(SummaryState::Thinking),
        payload: Some(over_payload),
        updated_at_unix_ms: 1_765_225_260_000,
    };
    match bad_delta.validate() {
        Err(CtlError::FrameTooLarge { .. }) => {}
        other => return Err(format!("expected FrameTooLarge on state.delta, got {other:?}").into()),
    }

    let removed_delta = StateDeltaParams {
        service_id: "synth".into(),
        key: "engine.status".into(),
        removed: true,
        summary_state: None,
        payload: None,
        updated_at_unix_ms: 1_765_225_261_000,
    };
    removed_delta.validate()?;

    let entry = StateEntry {
        service_id: "synth".into(),
        key: "engine.status".into(),
        summary_state: Some(SummaryState::Sleeping),
        payload: exact_payload,
        updated_at_unix_ms: 1_765_225_262_000,
    };
    entry.validate()?;

    let too_many_entries = StateGetResult {
        entries: vec![entry; 257],
    };
    if too_many_entries.validate().is_ok() {
        return Err("expected StateGetResult with 257 entries to fail validation".into());
    }
    Ok(())
}

#[test]
fn temp_test_dir_prefers_darwin_user_temp_dir_and_refuses_shared_tmp() -> TestResult {
    let owo = PathBuf::from("/var/folders/aa/bb/T/owo-override");
    let darwin = PathBuf::from("/var/folders/aa/bb/T");
    let tmpdir = PathBuf::from("/var/folders/cc/dd/T");

    if resolve_test_temp_base(Some(owo.clone()), Some(darwin.clone()), Some(tmpdir.clone()))? != owo
    {
        return Err("expected OWO_TEST_TMPDIR to take precedence".into());
    }
    if resolve_test_temp_base(None, Some(darwin.clone()), Some(tmpdir.clone()))? != darwin {
        return Err("expected darwin_user_temp_dir() to take precedence over TMPDIR".into());
    }
    if resolve_test_temp_base(None, None, Some(tmpdir.clone()))? != tmpdir {
        return Err("expected TMPDIR fallback when OWO_TEST_TMPDIR and darwin_user_temp_dir() are unset".into());
    }
    if resolve_test_temp_base(None, None, None).is_ok() {
        return Err("expected error when no temp base is available".into());
    }

    for forbidden in ["/tmp", "/tmp/owo-test", "/private/tmp", "/private/tmp/owo-test"] {
        if TempTestDir::create_in(Path::new(forbidden), "forbidden").is_ok() {
            return Err(format!("expected TempTestDir to refuse '{forbidden}'").into());
        }
    }

    let safe = TempTestDir::create("symlink-guard")?;
    let link_to_tmp = safe.path().join("tmp-link");
    std::os::unix::fs::symlink("/tmp", &link_to_tmp)?;
    if TempTestDir::create_in(&link_to_tmp, "symlink").is_ok() {
        return Err("expected TempTestDir to refuse symlink resolving to /tmp".into());
    }
    if TempTestDir::create_in(&link_to_tmp.join("nested"), "symlink-nested").is_ok() {
        return Err("expected TempTestDir to refuse nested path under symlink to /tmp".into());
    }
    let traversal = safe.path().join("nonexistent/../../../../tmp/owo-escape");
    if TempTestDir::create_in(&traversal, "traversal").is_ok() {
        return Err("expected TempTestDir to refuse '..' parent traversal".into());
    }

    Ok(())
}
