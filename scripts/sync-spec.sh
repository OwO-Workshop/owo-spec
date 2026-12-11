#!/usr/bin/env bash
# Sync canonical OwO-Workshop/owo-spec files into a target repository's .owo-spec/
# directory, or verify zero drift with --check.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
DEFAULT_SPEC_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd -P)"

SPEC_DIR="$DEFAULT_SPEC_DIR"
TARGET_DIR=""
MODE="sync"
IGNORE_VERSION="0"
SPEC_VERSION_OVERRIDE=""

STAGE_DIR=""
BACKUP_DIR=""

usage() {
  cat <<'EOF'
Usage: sync-spec.sh [OPTIONS] --target <repo-dir>

Syncs CHARTER.md, policies/, products/, protocols/owo-ctl/v1/, schemas/,
tokens/, themes/, ui-kit/, templates/, crates/owo-ctl/ (Cargo.toml + src/),
runtime assets/owo-buddies/ (sheet, markers, manifest, SVGs),
assets/product-icons/ (manifest, SVGs, macOS app PNGs),
assets/ui-icons/ (manifest, UI chrome & action SVGs), and SPEC_VERSION from
OwO-Workshop/owo-spec into <repo-dir>/.owo-spec/.

Options:
  --target <dir>          Target repository directory (required)
  --spec-dir <dir>        Source owo-spec directory (default: parent of this script)
  --check                 Check for drift without modifying <repo-dir>
  --ignore-version        In --check mode, compare synced file contents only (ignore SPEC_VERSION)
  --spec-version <value>  Override SPEC_VERSION value instead of resolving from git
  -h, --help              Show this help
EOF
}

die() {
  printf 'sync-spec.sh: error: %s\n' "$1" >&2
  exit 1
}

cleanup() {
  if [ -n "$STAGE_DIR" ] && [ -e "$STAGE_DIR" ]; then
    rm -rf -- "$STAGE_DIR"
  fi
  if [ -n "$BACKUP_DIR" ] && [ -e "$BACKUP_DIR" ]; then
    rm -rf -- "$BACKUP_DIR"
  fi
}
trap cleanup EXIT INT TERM

reject_traversal() {
  local label="$1"
  local path="$2"
  if [ -z "$path" ]; then
    die "${label} must not be empty"
  fi
  case "$path" in
    *".."*)
      # Allow filenames like foo..bar, reject any actual .. path component
      if printf '%s\n' "$path" | grep -qE '(^|/)\.\.(/|$)'; then
        die "${label} contains disallowed path traversal ('..'): ${path}"
      fi
      ;;
  esac
}

assert_no_symlinks_in_tree() {
  local label="$1"
  local path="$2"
  if [ -L "$path" ]; then
    die "refusing symlink for ${label}: ${path}"
  fi
  if [ -d "$path" ]; then
    local found=""
    found="$(find "$path" -type l -print 2>/dev/null | head -n 1 || true)"
    if [ -n "$found" ]; then
      die "refusing symlink inside ${label}: ${found}"
    fi
  fi
}

write_file_atomic() {
  local src_file="$1"
  local dst_file="$2"
  local dst_parent=""
  local tmp_file=""

  dst_parent="$(dirname -- "$dst_file")"
  mkdir -p -- "$dst_parent"

  tmp_file="$(mktemp "${dst_parent}/.owo-tmp.XXXXXX")"
  chmod 600 "$tmp_file"
  cat -- "$src_file" > "$tmp_file"
  mv -f -- "$tmp_file" "$dst_file"
}

write_string_atomic() {
  local content="$1"
  local dst_file="$2"
  local dst_parent=""
  local tmp_file=""

  dst_parent="$(dirname -- "$dst_file")"
  mkdir -p -- "$dst_parent"

  tmp_file="$(mktemp "${dst_parent}/.owo-tmp.XXXXXX")"
  chmod 600 "$tmp_file"
  printf '%s\n' "$content" > "$tmp_file"
  mv -f -- "$tmp_file" "$dst_file"
}

copy_dir_checked() {
  local src_root="$1"
  local dst_root="$2"
  local rel=""
  local src_path=""
  local dst_path=""

  assert_no_symlinks_in_tree "source directory" "$src_root"
  mkdir -p -- "$dst_root"

  while IFS= read -r src_path; do
    [ -z "$src_path" ] && continue
    if [ -L "$src_path" ]; then
      die "refusing symlink in spec source: ${src_path}"
    fi
    rel="${src_path#"${src_root}/"}"
    dst_path="${dst_root}/${rel}"
    if [ -d "$src_path" ]; then
      mkdir -p -- "$dst_path"
    elif [ -f "$src_path" ]; then
      write_file_atomic "$src_path" "$dst_path"
    else
      die "refusing non-regular file in spec source: ${src_path}"
    fi
  done < <(find "$src_root" -mindepth 1 \( -type d -o -type f -o -type l \) | LC_ALL=C sort)
}

resolve_spec_version() {
  local spec_root="$1"
  local version=""

  if [ -n "$SPEC_VERSION_OVERRIDE" ]; then
    if ! printf '%s\n' "$SPEC_VERSION_OVERRIDE" | grep -qE '^[A-Za-z0-9._-]+$'; then
      die "invalid --spec-version value: ${SPEC_VERSION_OVERRIDE}"
    fi
    printf '%s\n' "$SPEC_VERSION_OVERRIDE"
    return 0
  fi

  if git -C "$spec_root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    version="$(git -C "$spec_root" log -n 1 --format=%H -- \
      CHARTER.md policies products protocols/owo-ctl/v1 schemas tokens themes ui-kit templates \
      crates/owo-ctl/Cargo.toml \
      crates/owo-ctl/src \
      assets/owo-buddies/owo-buddies-sheet.png \
      assets/owo-buddies/markers.png \
      assets/owo-buddies/owo-buddies.json \
      assets/owo-buddies/svg \
      assets/product-icons \
      assets/ui-icons 2>/dev/null || true)"
    if [ -z "$version" ]; then
      version="$(git -C "$spec_root" rev-parse HEAD 2>/dev/null || true)"
    fi
  fi

  if [ -z "$version" ]; then
    version="uncommitted"
  fi
  printf '%s\n' "$version"
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --target)
      [ "$#" -ge 2 ] || die "--target requires a directory argument"
      TARGET_DIR="$2"
      shift 2
      ;;
    --spec-dir)
      [ "$#" -ge 2 ] || die "--spec-dir requires a directory argument"
      SPEC_DIR="$2"
      shift 2
      ;;
    --check)
      MODE="check"
      shift
      ;;
    --ignore-version)
      IGNORE_VERSION="1"
      shift
      ;;
    --spec-version)
      [ "$#" -ge 2 ] || die "--spec-version requires a value"
      SPEC_VERSION_OVERRIDE="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown argument: $1"
      ;;
  esac
done

[ -n "$TARGET_DIR" ] || die "missing required --target <repo-dir>"

reject_traversal "--target" "$TARGET_DIR"
reject_traversal "--spec-dir" "$SPEC_DIR"

# Strip trailing slashes (except root '/') so symlink tests (-L) inspect the directory itself
if [ "$TARGET_DIR" != "/" ]; then
  TARGET_DIR="${TARGET_DIR%/}"
fi
if [ "$SPEC_DIR" != "/" ]; then
  SPEC_DIR="${SPEC_DIR%/}"
fi

if [ -L "$TARGET_DIR" ]; then
  die "refusing symlink target directory: ${TARGET_DIR}"
fi
if [ ! -d "$TARGET_DIR" ]; then
  die "target directory does not exist: ${TARGET_DIR}"
fi

if [ -L "$SPEC_DIR" ]; then
  die "refusing symlink spec directory: ${SPEC_DIR}"
fi
if [ ! -d "$SPEC_DIR" ]; then
  die "spec directory does not exist: ${SPEC_DIR}"
fi

# Verify required canonical source entries exist and are not symlinks
if [ -L "${SPEC_DIR}/CHARTER.md" ] || [ ! -f "${SPEC_DIR}/CHARTER.md" ]; then
  die "spec directory missing regular file CHARTER.md: ${SPEC_DIR}"
fi
for required_dir in policies products protocols protocols/owo-ctl protocols/owo-ctl/v1 protocols/owo-ctl/v1/schemas protocols/owo-ctl/v1/fixtures schemas schemas/v1 tokens themes ui-kit ui-kit/fonts templates crates crates/owo-ctl crates/owo-ctl/src assets assets/owo-buddies assets/owo-buddies/svg assets/product-icons assets/product-icons/svg assets/product-icons/png assets/ui-icons assets/ui-icons/svg; do
  if [ -L "${SPEC_DIR}/${required_dir}" ] || [ ! -d "${SPEC_DIR}/${required_dir}" ]; then
    die "spec directory missing regular directory ${required_dir}/: ${SPEC_DIR}"
  fi
done
for required_product in README.md owo-harness.md owo-control.md owo-mux.md owo-speak.md owo-hardware.md owo-macros.md owo-print.md owo-maker.md owo-engine.md owo-pixel.md owo-room.md; do
  if [ -L "${SPEC_DIR}/products/${required_product}" ] || [ ! -f "${SPEC_DIR}/products/${required_product}" ]; then
    die "spec directory missing regular file products/${required_product}: ${SPEC_DIR}"
  fi
done
for required_schema in owo mux speak hardware hardware-viewer-state macros print maker harness mcp-policy component-manifest engine pixel room; do
  if [ -L "${SPEC_DIR}/schemas/v1/${required_schema}.schema.json" ] || [ ! -f "${SPEC_DIR}/schemas/v1/${required_schema}.schema.json" ]; then
    die "spec directory missing regular file schemas/v1/${required_schema}.schema.json: ${SPEC_DIR}"
  fi
done
for required_asset in owo-buddies-sheet.png markers.png owo-buddies.json; do
  if [ -L "${SPEC_DIR}/assets/owo-buddies/${required_asset}" ] || [ ! -f "${SPEC_DIR}/assets/owo-buddies/${required_asset}" ]; then
    die "spec directory missing regular file assets/owo-buddies/${required_asset}: ${SPEC_DIR}"
  fi
done
if [ -L "${SPEC_DIR}/assets/product-icons/manifest.json" ] || [ ! -f "${SPEC_DIR}/assets/product-icons/manifest.json" ]; then
  die "spec directory missing regular file assets/product-icons/manifest.json: ${SPEC_DIR}"
fi
for required_icon_svg in owo-line owo-mux owo-control owo-speak owo-terminal owo-pad owo-studio owo-macros owo-maker owo-print owo-engine owo-pixel owo-room owo-harness owo-monitor; do
  if [ -L "${SPEC_DIR}/assets/product-icons/svg/${required_icon_svg}.svg" ] || [ ! -f "${SPEC_DIR}/assets/product-icons/svg/${required_icon_svg}.svg" ]; then
    die "spec directory missing regular file assets/product-icons/svg/${required_icon_svg}.svg: ${SPEC_DIR}"
  fi
done
if [ -L "${SPEC_DIR}/templates/README.md" ] || [ ! -f "${SPEC_DIR}/templates/README.md" ]; then
  die "spec directory missing regular file templates/README.md: ${SPEC_DIR}"
fi
for required_icon_png in owo-mux owo-speak owo-macros; do
  if [ -L "${SPEC_DIR}/assets/product-icons/png/${required_icon_png}.png" ] || [ ! -f "${SPEC_DIR}/assets/product-icons/png/${required_icon_png}.png" ]; then
    die "spec directory missing regular file assets/product-icons/png/${required_icon_png}.png: ${SPEC_DIR}"
  fi
done
if [ -L "${SPEC_DIR}/assets/ui-icons/manifest.json" ] || [ ! -f "${SPEC_DIR}/assets/ui-icons/manifest.json" ]; then
  die "spec directory missing regular file assets/ui-icons/manifest.json: ${SPEC_DIR}"
fi
for required_ui_icon in tickets artifacts dictation helper close refresh external-link link sessions session-terminal session-remote session-browser session-app; do
  if [ -L "${SPEC_DIR}/assets/ui-icons/svg/${required_ui_icon}.svg" ] || [ ! -f "${SPEC_DIR}/assets/ui-icons/svg/${required_ui_icon}.svg" ]; then
    die "spec directory missing regular file assets/ui-icons/svg/${required_ui_icon}.svg: ${SPEC_DIR}"
  fi
done
for required_theme in themes.json themes.css; do
  if [ -L "${SPEC_DIR}/themes/${required_theme}" ] || [ ! -f "${SPEC_DIR}/themes/${required_theme}" ]; then
    die "spec directory missing regular file themes/${required_theme}: ${SPEC_DIR}"
  fi
done
for required_uikit in owo-ui.css owo-ui.js README.md fonts/sub-SpaceGrotesk-700.woff2 fonts/sub-JetBrainsMono-400.woff2 fonts/OFL-SpaceGrotesk.txt fonts/OFL-JetBrainsMono.txt; do
  if [ -L "${SPEC_DIR}/ui-kit/${required_uikit}" ] || [ ! -f "${SPEC_DIR}/ui-kit/${required_uikit}" ]; then
    die "spec directory missing regular file ui-kit/${required_uikit}: ${SPEC_DIR}"
  fi
done
for required_proto in SPEC.md fixtures/valid-frames.json fixtures/invalid-frames.json schemas/abilities.schema.json schemas/approval.schema.json schemas/artifact.schema.json schemas/command.schema.json schemas/component.schema.json schemas/envelope.schema.json schemas/error.schema.json schemas/event.schema.json schemas/health.schema.json schemas/hello.schema.json schemas/job.schema.json schemas/lifecycle.schema.json schemas/state.schema.json schemas/theme-config.schema.json schemas/ui.schema.json schemas/update.schema.json; do
  if [ -L "${SPEC_DIR}/protocols/owo-ctl/v1/${required_proto}" ] || [ ! -f "${SPEC_DIR}/protocols/owo-ctl/v1/${required_proto}" ]; then
    die "spec directory missing regular file protocols/owo-ctl/v1/${required_proto}: ${SPEC_DIR}"
  fi
done
for required_crate_file in Cargo.toml src/lib.rs; do
  if [ -L "${SPEC_DIR}/crates/owo-ctl/${required_crate_file}" ] || [ ! -f "${SPEC_DIR}/crates/owo-ctl/${required_crate_file}" ]; then
    die "spec directory missing regular file crates/owo-ctl/${required_crate_file}: ${SPEC_DIR}"
  fi
done

DEST_DIR="${TARGET_DIR}/.owo-spec"
if [ -L "$DEST_DIR" ]; then
  die "refusing symlink destination: ${DEST_DIR}"
fi
if [ -e "$DEST_DIR" ]; then
  if [ ! -d "$DEST_DIR" ]; then
    die "destination exists and is not a directory: ${DEST_DIR}"
  fi
  assert_no_symlinks_in_tree "destination .owo-spec" "$DEST_DIR"
fi

# Build canonical staged tree inside a 0700 temp directory
umask 077
if [ "$MODE" = "sync" ]; then
  STAGE_DIR="$(mktemp -d "${TARGET_DIR}/.owo-spec.stage.XXXXXX")"
else
  TMP_PARENT="${OWO_SPEC_TMPDIR:-${RUNNER_TEMP:-${TMPDIR:-/var/tmp}}}"
  if [ ! -d "$TMP_PARENT" ]; then
    mkdir -p -- "$TMP_PARENT"
  fi
  STAGE_DIR="$(mktemp -d "${TMP_PARENT%/}/.owo-spec.check.XXXXXX")"
fi
chmod 700 "$STAGE_DIR"

write_file_atomic "${SPEC_DIR}/CHARTER.md" "${STAGE_DIR}/CHARTER.md"
copy_dir_checked "${SPEC_DIR}/policies" "${STAGE_DIR}/policies"
copy_dir_checked "${SPEC_DIR}/products" "${STAGE_DIR}/products"
copy_dir_checked "${SPEC_DIR}/protocols/owo-ctl/v1" "${STAGE_DIR}/protocols/owo-ctl/v1"
copy_dir_checked "${SPEC_DIR}/schemas" "${STAGE_DIR}/schemas"
copy_dir_checked "${SPEC_DIR}/tokens" "${STAGE_DIR}/tokens"
copy_dir_checked "${SPEC_DIR}/themes" "${STAGE_DIR}/themes"
copy_dir_checked "${SPEC_DIR}/ui-kit" "${STAGE_DIR}/ui-kit"
copy_dir_checked "${SPEC_DIR}/templates" "${STAGE_DIR}/templates"
write_file_atomic "${SPEC_DIR}/crates/owo-ctl/Cargo.toml" "${STAGE_DIR}/crates/owo-ctl/Cargo.toml"
copy_dir_checked "${SPEC_DIR}/crates/owo-ctl/src" "${STAGE_DIR}/crates/owo-ctl/src"
write_file_atomic "${SPEC_DIR}/assets/owo-buddies/owo-buddies-sheet.png" "${STAGE_DIR}/assets/owo-buddies/owo-buddies-sheet.png"
write_file_atomic "${SPEC_DIR}/assets/owo-buddies/markers.png" "${STAGE_DIR}/assets/owo-buddies/markers.png"
write_file_atomic "${SPEC_DIR}/assets/owo-buddies/owo-buddies.json" "${STAGE_DIR}/assets/owo-buddies/owo-buddies.json"
copy_dir_checked "${SPEC_DIR}/assets/owo-buddies/svg" "${STAGE_DIR}/assets/owo-buddies/svg"
copy_dir_checked "${SPEC_DIR}/assets/product-icons" "${STAGE_DIR}/assets/product-icons"
copy_dir_checked "${SPEC_DIR}/assets/ui-icons" "${STAGE_DIR}/assets/ui-icons"

SPEC_VERSION="$(resolve_spec_version "$SPEC_DIR")"
write_string_atomic "$SPEC_VERSION" "${STAGE_DIR}/SPEC_VERSION"

if [ "$MODE" = "check" ]; then
  if [ ! -d "$DEST_DIR" ]; then
    printf 'DRIFT: missing %s\n' "$DEST_DIR" >&2
    printf 'Run: bash scripts/sync-spec.sh --target "%s"\n' "$TARGET_DIR" >&2
    exit 1
  fi

  DIFF_ARGS=(-ruN)
  if [ "$IGNORE_VERSION" = "1" ]; then
    DIFF_ARGS+=(-x SPEC_VERSION)
  fi

  DIFF_OUT=""
  DIFF_RC=0
  DIFF_OUT="$(diff "${DIFF_ARGS[@]}" -- "$DEST_DIR" "$STAGE_DIR" 2>&1)" || DIFF_RC=$?
  if [ "$DIFF_RC" -ne 0 ]; then
    printf 'DRIFT detected in %s:\n%s\n' "$DEST_DIR" "$DIFF_OUT" >&2
    printf '\nResync with: bash scripts/sync-spec.sh --target "%s"\n' "$TARGET_DIR" >&2
    exit 1
  fi

  printf 'OK: %s matches owo-spec (%s)\n' "$DEST_DIR" "$SPEC_VERSION"
  exit 0
fi

# Normalize tracked repository permissions on staged files right before atomic swap
find "$STAGE_DIR" -type d -exec chmod 755 {} +
find "$STAGE_DIR" -type f -exec chmod 644 {} +

if [ -d "$DEST_DIR" ]; then
  BACKUP_DIR="$(mktemp -d "${TARGET_DIR}/.owo-spec.backup.XXXXXX")"
  chmod 700 "$BACKUP_DIR"
  mv -- "$DEST_DIR" "${BACKUP_DIR}/prev"
  if ! mv -- "$STAGE_DIR" "$DEST_DIR"; then
    mv -- "${BACKUP_DIR}/prev" "$DEST_DIR" || true
    die "failed to atomically replace ${DEST_DIR}"
  fi
  STAGE_DIR=""
  rm -rf -- "$BACKUP_DIR"
  BACKUP_DIR=""
else
  mv -- "$STAGE_DIR" "$DEST_DIR"
  STAGE_DIR=""
fi

printf 'Synced %s to owo-spec (%s)\n' "$DEST_DIR" "$SPEC_VERSION"
