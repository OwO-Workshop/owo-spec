#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd -P)"
SYNC_SCRIPT="${SCRIPT_DIR}/sync-spec.sh"

TMP_PARENT="${OWO_TEST_TMPDIR:-${RUNNER_TEMP:-${TMPDIR:-/var/tmp}}}"
if [ ! -d "$TMP_PARENT" ]; then
  mkdir -p -- "$TMP_PARENT"
fi

umask 077
TEST_ROOT="$(mktemp -d "${TMP_PARENT%/}/owo-spec-test.XXXXXX")"
chmod 700 "$TEST_ROOT"

cleanup() {
  rm -rf -- "$TEST_ROOT"
}
trap cleanup EXIT INT TERM

PASS_COUNT=0
FAIL_COUNT=0

pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf 'PASS: %s\n' "$1"
}

fail() {
  FAIL_COUNT=$((FAIL_COUNT + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

assert_eq() {
  local expected="$1"
  local actual="$2"
  local msg="$3"
  if [ "$expected" = "$actual" ]; then
    pass "$msg"
  else
    fail "${msg} (expected='${expected}', actual='${actual}')"
  fi
}

assert_file_exists() {
  local path="$1"
  local msg="$2"
  if [ -f "$path" ] && [ ! -L "$path" ]; then
    pass "$msg"
  else
    fail "${msg} (missing or symlink: ${path})"
  fi
}

assert_not_exists() {
  local path="$1"
  local msg="$2"
  if [ ! -e "$path" ] && [ ! -L "$path" ]; then
    pass "$msg"
  else
    fail "${msg} (unexpectedly exists: ${path})"
  fi
}

assert_fails_matching() {
  local pattern="$1"
  local msg="$2"
  shift 2
  local out=""
  local rc=0
  out="$("$@" 2>&1)" || rc=$?
  if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -qiE "$pattern"; then
    pass "$msg"
  else
    fail "${msg} (rc=${rc}, expected pattern='${pattern}', output='${out}')"
  fi
}

# Build a deterministic mock owo-spec git repository for isolated tests
MOCK_SPEC="${TEST_ROOT}/mock-spec"
mkdir -p -- \
  "${MOCK_SPEC}/policies" \
  "${MOCK_SPEC}/products" \
  "${MOCK_SPEC}/protocols/owo-ctl/v1/schemas" \
  "${MOCK_SPEC}/protocols/owo-ctl/v1/fixtures" \
  "${MOCK_SPEC}/schemas/v1" \
  "${MOCK_SPEC}/tokens" \
  "${MOCK_SPEC}/themes" \
  "${MOCK_SPEC}/ui-kit/fonts" \
  "${MOCK_SPEC}/templates" \
  "${MOCK_SPEC}/crates/owo-ctl/src" \
  "${MOCK_SPEC}/crates/owo-ctl/target" \
  "${MOCK_SPEC}/assets/owo-buddies/svg" \
  "${MOCK_SPEC}/assets/owo-buddies/strips" \
  "${MOCK_SPEC}/assets/owo-buddies/concepts" \
  "${MOCK_SPEC}/assets/product-icons/svg" \
  "${MOCK_SPEC}/assets/product-icons/png" \
  "${MOCK_SPEC}/assets/ui-icons/svg"
printf '# Mock Charter\n' > "${MOCK_SPEC}/CHARTER.md"
printf '# Security Policy\n' > "${MOCK_SPEC}/policies/security.md"
printf '# Apple Silicon Policy\n' > "${MOCK_SPEC}/policies/apple-silicon-performance.md"
printf '# Product Catalog\n' > "${MOCK_SPEC}/products/README.md"
printf '# OwO Harness\n' > "${MOCK_SPEC}/products/owo-harness.md"
printf '# OwO Control\n' > "${MOCK_SPEC}/products/owo-control.md"
printf '# OwO Mux\n' > "${MOCK_SPEC}/products/owo-mux.md"
printf '# OwO Speak\n' > "${MOCK_SPEC}/products/owo-speak.md"
printf '# OwO Hardware\n' > "${MOCK_SPEC}/products/owo-hardware.md"
printf '# OwO Macros\n' > "${MOCK_SPEC}/products/owo-macros.md"
printf '# OwO Print\n' > "${MOCK_SPEC}/products/owo-print.md"
printf '# OwO Maker\n' > "${MOCK_SPEC}/products/owo-maker.md"
printf '# OwO Engine\n' > "${MOCK_SPEC}/products/owo-engine.md"
printf '# OwO Pixel\n' > "${MOCK_SPEC}/products/owo-pixel.md"
printf '# OwO Room\n' > "${MOCK_SPEC}/products/owo-room.md"
for schema_name in owo mux speak hardware hardware-viewer-state macros print maker harness mcp-policy component-manifest engine pixel room; do
  printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://owo-workshop.github.io/owo-spec/schemas/v1/%s.schema.json","title":"%s","type":"object","additionalProperties":false,"properties":{"schema_version":{"const":1}}}\n' "$schema_name" "$schema_name" > "${MOCK_SPEC}/schemas/v1/${schema_name}.schema.json"
done
printf '{"meta":{"version":"1.0.0"}}\n' > "${MOCK_SPEC}/tokens/tokens.json"
printf ':root { --brand-brass: #C8A86B; }\n' > "${MOCK_SPEC}/tokens/tokens.css"
printf '{"schemaVersion":"1.0.0","defaultPreset":"owo_brass","presets":[{"id":"owo_brass"}]}\n' > "${MOCK_SPEC}/themes/themes.json"
printf ':root, [data-owo-theme="owo_brass"] { --owo-bg-window: #101113; }\n' > "${MOCK_SPEC}/themes/themes.css"
printf 'body { background: var(--owo-bg-window, #101113); }\n' > "${MOCK_SPEC}/ui-kit/owo-ui.css"
printf '(function(){ globalThis.OwOUI = { applyTheme: function(p){ return p; } }; })();\n' > "${MOCK_SPEC}/ui-kit/owo-ui.js"
printf '# Mock UI Kit\n' > "${MOCK_SPEC}/ui-kit/README.md"
printf 'wOF2-mock-space-grotesk' > "${MOCK_SPEC}/ui-kit/fonts/sub-SpaceGrotesk-700.woff2"
printf 'wOF2-mock-jetbrains-mono' > "${MOCK_SPEC}/ui-kit/fonts/sub-JetBrainsMono-400.woff2"
printf 'SIL OFL 1.1\n' > "${MOCK_SPEC}/ui-kit/fonts/OFL-SpaceGrotesk.txt"
printf 'SIL OFL 1.1\n' > "${MOCK_SPEC}/ui-kit/fonts/OFL-JetBrainsMono.txt"
printf '# Contributing\n' > "${MOCK_SPEC}/templates/CONTRIBUTING.md"
printf '# Security\n' > "${MOCK_SPEC}/templates/SECURITY.md"
printf '# Trademark\n' > "${MOCK_SPEC}/templates/TRADEMARK.md"
printf '# Mock README Template\n' > "${MOCK_SPEC}/templates/README.md"
printf '# Mock owo-ctl/v1 Spec\n' > "${MOCK_SPEC}/protocols/owo-ctl/v1/SPEC.md"
printf '{"vectors":[]}\n' > "${MOCK_SPEC}/protocols/owo-ctl/v1/fixtures/valid-frames.json"
printf '{"vectors":[]}\n' > "${MOCK_SPEC}/protocols/owo-ctl/v1/fixtures/invalid-frames.json"
for proto_schema in abilities approval artifact command component envelope error event health hello job lifecycle state theme-config ui update; do
  printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","title":"%s"}\n' "$proto_schema" > "${MOCK_SPEC}/protocols/owo-ctl/v1/schemas/${proto_schema}.schema.json"
done
printf '[package]\nname = "owo-ctl"\nversion = "0.1.0"\nedition = "2024"\n' > "${MOCK_SPEC}/crates/owo-ctl/Cargo.toml"
printf 'pub const PROTOCOL_VERSION: u32 = 1;\n' > "${MOCK_SPEC}/crates/owo-ctl/src/lib.rs"
printf '# hub-only lockfile\n' > "${MOCK_SPEC}/crates/owo-ctl/Cargo.lock"
printf 'hub-only target artifact\n' > "${MOCK_SPEC}/crates/owo-ctl/target/dummy.rlib"
printf 'Apache-2.0\n' > "${MOCK_SPEC}/templates/LICENSE-APACHE-2.0"
printf 'MIT\n' > "${MOCK_SPEC}/templates/LICENSE-MIT"
printf '\211PNG\r\n\032\n\000\000\000\rIHDR-mock-sheet-v1' > "${MOCK_SPEC}/assets/owo-buddies/owo-buddies-sheet.png"
printf '\211PNG\r\n\032\n\000\000\000\rIHDR-mock-markers-v1' > "${MOCK_SPEC}/assets/owo-buddies/markers.png"
printf '{"schemaVersion":"2.1.0","characters":[{"slug":"pincer"},{"slug":"cloud"}]}\n' > "${MOCK_SPEC}/assets/owo-buddies/owo-buddies.json"
printf '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"/>\n' > "${MOCK_SPEC}/assets/owo-buddies/svg/pincer.svg"
printf '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"/>\n' > "${MOCK_SPEC}/assets/owo-buddies/svg/cloud.svg"
printf 'hub-only-strip-bytes' > "${MOCK_SPEC}/assets/owo-buddies/strips/pincer.png"
printf 'hub-only-concept-jpg-bytes' > "${MOCK_SPEC}/assets/owo-buddies/concepts/raw-concept.jpg"
printf '#!/usr/bin/env python3\n' > "${MOCK_SPEC}/assets/owo-buddies/generate_owo_buddies.py"
printf '{"schemaVersion":"1.0.0","figma":{"fileKey":"QxpkEf3wXU7xgzUz5RWovq"},"icons":[{"slug":"owo-mux","nodeId":"4:119","svg":"svg/owo-mux.svg","png":"png/owo-mux.png"}]}\n' > "${MOCK_SPEC}/assets/product-icons/manifest.json"
for icon_slug in owo-line owo-mux owo-control owo-speak owo-terminal owo-pad owo-studio owo-macros owo-maker owo-print owo-engine owo-pixel owo-room owo-harness owo-monitor; do
  printf '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256"></svg>\n' > "${MOCK_SPEC}/assets/product-icons/svg/${icon_slug}.svg"
done
for app_slug in owo-mux owo-speak owo-macros; do
  printf '\211PNG\r\n\032\n\000\000\000\rIHDR-mock-%s-v1' "$app_slug" > "${MOCK_SPEC}/assets/product-icons/png/${app_slug}.png"
done
printf '{"schemaVersion":"1.0.0","brand":"The OwO Line","figma":{"fileKey":"vEAXvPK7qIWqYlbe8EB2Zc","pageNodeId":"78:2","frameNodeId":"80:2","url":"https://www.figma.com/design/vEAXvPK7qIWqYlbe8EB2Zc?node-id=80-2"},"icons":[{"slug":"tickets","name":"icon/tickets","fileKey":"vEAXvPK7qIWqYlbe8EB2Zc","nodeId":"111:2","svg":"svg/tickets.svg"}]}\n' > "${MOCK_SPEC}/assets/ui-icons/manifest.json"
for ui_icon_slug in tickets artifacts dictation helper close refresh external-link link sessions session-terminal session-remote session-browser session-app; do
  printf '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><g id="icon/%s"><path d="M4 4L20 20" stroke="currentColor"/></g></svg>\n' "$ui_icon_slug" > "${MOCK_SPEC}/assets/ui-icons/svg/${ui_icon_slug}.svg"
done
printf '# Hub-only README\n' > "${MOCK_SPEC}/README.md"

git -C "$MOCK_SPEC" init -q
git -C "$MOCK_SPEC" config user.name "constdecimalserrno"
git -C "$MOCK_SPEC" config user.email "constdecimalserrno@users.noreply.github.com"
git -C "$MOCK_SPEC" add .
git -C "$MOCK_SPEC" commit -q -m "seed mock spec"
SPEC_SHA="$(git -C "$MOCK_SPEC" rev-parse HEAD)"

export OWO_SPEC_TMPDIR="${TEST_ROOT}/stage-tmp"
mkdir -p -- "$OWO_SPEC_TMPDIR"
chmod 700 "$OWO_SPEC_TMPDIR"

# Test 1: Initial sync populates .owo-spec/ and SPEC_VERSION without hub-only files
TARGET_1="${TEST_ROOT}/target-basic"
mkdir -p -- "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"

assert_file_exists "${TARGET_1}/.owo-spec/CHARTER.md" "sync copies CHARTER.md"
assert_file_exists "${TARGET_1}/.owo-spec/policies/security.md" "sync copies policies/security.md"
assert_file_exists "${TARGET_1}/.owo-spec/policies/apple-silicon-performance.md" "sync copies policies/apple-silicon-performance.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/README.md" "sync copies products/README.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-harness.md" "sync copies products/owo-harness.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-control.md" "sync copies products/owo-control.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-mux.md" "sync copies products/owo-mux.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-speak.md" "sync copies products/owo-speak.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-hardware.md" "sync copies products/owo-hardware.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-macros.md" "sync copies products/owo-macros.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-print.md" "sync copies products/owo-print.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-maker.md" "sync copies products/owo-maker.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-engine.md" "sync copies products/owo-engine.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-pixel.md" "sync copies products/owo-pixel.md"
assert_file_exists "${TARGET_1}/.owo-spec/products/owo-room.md" "sync copies products/owo-room.md"
for schema_name in owo mux speak hardware hardware-viewer-state macros print maker harness mcp-policy component-manifest engine pixel room; do
  assert_file_exists "${TARGET_1}/.owo-spec/schemas/v1/${schema_name}.schema.json" "sync copies schemas/v1/${schema_name}.schema.json"
done
assert_file_exists "${TARGET_1}/.owo-spec/tokens/tokens.json" "sync copies tokens/tokens.json"
assert_file_exists "${TARGET_1}/.owo-spec/tokens/tokens.css" "sync copies tokens/tokens.css"
assert_file_exists "${TARGET_1}/.owo-spec/themes/themes.json" "sync copies themes/themes.json"
assert_file_exists "${TARGET_1}/.owo-spec/themes/themes.css" "sync copies themes/themes.css"
assert_file_exists "${TARGET_1}/.owo-spec/ui-kit/owo-ui.css" "sync copies ui-kit/owo-ui.css"
assert_file_exists "${TARGET_1}/.owo-spec/ui-kit/owo-ui.js" "sync copies ui-kit/owo-ui.js"
assert_file_exists "${TARGET_1}/.owo-spec/ui-kit/README.md" "sync copies ui-kit/README.md"
assert_file_exists "${TARGET_1}/.owo-spec/ui-kit/fonts/sub-SpaceGrotesk-700.woff2" "sync copies ui-kit/fonts/sub-SpaceGrotesk-700.woff2"
assert_file_exists "${TARGET_1}/.owo-spec/ui-kit/fonts/sub-JetBrainsMono-400.woff2" "sync copies ui-kit/fonts/sub-JetBrainsMono-400.woff2"
assert_file_exists "${TARGET_1}/.owo-spec/ui-kit/fonts/OFL-SpaceGrotesk.txt" "sync copies ui-kit/fonts/OFL-SpaceGrotesk.txt"
assert_file_exists "${TARGET_1}/.owo-spec/ui-kit/fonts/OFL-JetBrainsMono.txt" "sync copies ui-kit/fonts/OFL-JetBrainsMono.txt"
assert_file_exists "${TARGET_1}/.owo-spec/templates/CONTRIBUTING.md" "sync copies templates/CONTRIBUTING.md"
assert_file_exists "${TARGET_1}/.owo-spec/templates/README.md" "sync copies templates/README.md"
assert_file_exists "${TARGET_1}/.owo-spec/protocols/owo-ctl/v1/SPEC.md" "sync copies protocols/owo-ctl/v1/SPEC.md"
assert_file_exists "${TARGET_1}/.owo-spec/protocols/owo-ctl/v1/fixtures/valid-frames.json" "sync copies protocols/owo-ctl/v1/fixtures/valid-frames.json"
assert_file_exists "${TARGET_1}/.owo-spec/protocols/owo-ctl/v1/schemas/envelope.schema.json" "sync copies protocols/owo-ctl/v1/schemas/envelope.schema.json"
assert_file_exists "${TARGET_1}/.owo-spec/protocols/owo-ctl/v1/schemas/lifecycle.schema.json" "sync copies protocols/owo-ctl/v1/schemas/lifecycle.schema.json"
assert_file_exists "${TARGET_1}/.owo-spec/crates/owo-ctl/Cargo.toml" "sync copies crates/owo-ctl/Cargo.toml"
assert_file_exists "${TARGET_1}/.owo-spec/crates/owo-ctl/src/lib.rs" "sync copies crates/owo-ctl/src/lib.rs"
assert_not_exists "${TARGET_1}/.owo-spec/crates/owo-ctl/Cargo.lock" "sync excludes hub-only crates/owo-ctl/Cargo.lock"
assert_not_exists "${TARGET_1}/.owo-spec/crates/owo-ctl/target" "sync excludes hub-only crates/owo-ctl/target/"
assert_file_exists "${TARGET_1}/.owo-spec/assets/owo-buddies/owo-buddies-sheet.png" "sync copies assets/owo-buddies/owo-buddies-sheet.png"
assert_file_exists "${TARGET_1}/.owo-spec/assets/owo-buddies/markers.png" "sync copies assets/owo-buddies/markers.png"
assert_file_exists "${TARGET_1}/.owo-spec/assets/owo-buddies/owo-buddies.json" "sync copies assets/owo-buddies/owo-buddies.json"
assert_file_exists "${TARGET_1}/.owo-spec/assets/owo-buddies/svg/pincer.svg" "sync copies assets/owo-buddies/svg/pincer.svg"
assert_file_exists "${TARGET_1}/.owo-spec/assets/owo-buddies/svg/cloud.svg" "sync copies assets/owo-buddies/svg/cloud.svg"
assert_not_exists "${TARGET_1}/.owo-spec/assets/owo-buddies/concepts" "sync skips hub-only assets/owo-buddies/concepts/"
assert_not_exists "${TARGET_1}/.owo-spec/assets/owo-buddies/strips" "sync skips hub-only assets/owo-buddies/strips/"
assert_not_exists "${TARGET_1}/.owo-spec/assets/owo-buddies/generate_owo_buddies.py" "sync skips hub-only generate_owo_buddies.py"
assert_file_exists "${TARGET_1}/.owo-spec/assets/product-icons/manifest.json" "sync copies assets/product-icons/manifest.json"
for icon_slug in owo-line owo-mux owo-control owo-speak owo-terminal owo-pad owo-studio owo-macros owo-maker owo-print owo-engine owo-pixel owo-room owo-harness owo-monitor; do
  assert_file_exists "${TARGET_1}/.owo-spec/assets/product-icons/svg/${icon_slug}.svg" "sync copies assets/product-icons/svg/${icon_slug}.svg"
done
for app_slug in owo-mux owo-speak owo-macros; do
  assert_file_exists "${TARGET_1}/.owo-spec/assets/product-icons/png/${app_slug}.png" "sync copies assets/product-icons/png/${app_slug}.png"
done
assert_file_exists "${TARGET_1}/.owo-spec/assets/ui-icons/manifest.json" "sync copies assets/ui-icons/manifest.json"
for ui_icon_slug in tickets artifacts dictation helper close refresh external-link link sessions session-terminal session-remote session-browser session-app; do
  assert_file_exists "${TARGET_1}/.owo-spec/assets/ui-icons/svg/${ui_icon_slug}.svg" "sync copies assets/ui-icons/svg/${ui_icon_slug}.svg"
done
assert_file_exists "${TARGET_1}/.owo-spec/SPEC_VERSION" "sync writes SPEC_VERSION"
assert_not_exists "${TARGET_1}/.owo-spec/README.md" "sync excludes hub-only README.md"
assert_eq "$SPEC_SHA" "$(cat -- "${TARGET_1}/.owo-spec/SPEC_VERSION")" "SPEC_VERSION matches synced spec commit"

# Confirm zero leftover staging directories
LEFTOVER_STAGES="$(find "$TARGET_1" -maxdepth 1 -name '.owo-spec.stage.*' | wc -l | tr -d ' ')"
assert_eq "0" "$LEFTOVER_STAGES" "sync leaves no leftover staging dirs"

# Test 2: --check passes on synced target and re-sync is idempotent
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "--check succeeds on cleanly synced repo"

bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "re-sync is idempotent"

# Test 3: Hub-only commit (README.md) does not trigger false SPEC_VERSION drift
printf '# Hub-only README updated\n' > "${MOCK_SPEC}/README.md"
git -C "$MOCK_SPEC" add README.md
git -C "$MOCK_SPEC" commit -q -m "docs: hub-only readme edit"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "hub-only commit does not cause SPEC_VERSION drift"

# Test 3b: Commit touching products/ updates SPEC_VERSION and triggers drift until synced
printf '# Product Catalog v2\n' > "${MOCK_SPEC}/products/README.md"
git -C "$MOCK_SPEC" add products/README.md
git -C "$MOCK_SPEC" commit -q -m "docs(products): update catalog"
SPEC_SHA_PRODUCTS="$(git -C "$MOCK_SPEC" rev-parse HEAD)"
assert_fails_matching "products/README\.md|SPEC_VERSION" \
  "--check detects products/ commit drift" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
assert_eq "$SPEC_SHA_PRODUCTS" "$(cat -- "${TARGET_1}/.owo-spec/SPEC_VERSION")" "SPEC_VERSION updates on products/ commit"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync clears products/ drift"

# Test 3c: Commit touching schemas/ updates SPEC_VERSION and triggers drift until synced
printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://owo-workshop.github.io/owo-spec/schemas/v1/owo.schema.json","title":"owo-v2","type":"object","additionalProperties":false,"properties":{"schema_version":{"const":1}}}\n' > "${MOCK_SPEC}/schemas/v1/owo.schema.json"
git -C "$MOCK_SPEC" add schemas/v1/owo.schema.json
git -C "$MOCK_SPEC" commit -q -m "feat(schemas): update owo schema"
SPEC_SHA_SCHEMAS="$(git -C "$MOCK_SPEC" rev-parse HEAD)"
assert_fails_matching "schemas/v1/owo\.schema\.json|SPEC_VERSION" \
  "--check detects schemas/ commit drift" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
assert_eq "$SPEC_SHA_SCHEMAS" "$(cat -- "${TARGET_1}/.owo-spec/SPEC_VERSION")" "SPEC_VERSION updates on schemas/ commit"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync clears schemas/ drift"

# Test 3d: Commit touching hub-only assets/owo-buddies/concepts/ does NOT trigger SPEC_VERSION drift,
# while commit touching synced assets/owo-buddies/owo-buddies.json DOES update SPEC_VERSION
printf 'hub-only-concept-v2' > "${MOCK_SPEC}/assets/owo-buddies/concepts/raw-concept.jpg"
git -C "$MOCK_SPEC" add assets/owo-buddies/concepts/raw-concept.jpg
git -C "$MOCK_SPEC" commit -q -m "docs(assets): update hub-only concept jpg"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "hub-only concepts/ commit does not cause SPEC_VERSION drift"

printf '{"schemaVersion":"2.1.0","characters":[{"slug":"pincer"},{"slug":"cloud"}],"rev":2}\n' > "${MOCK_SPEC}/assets/owo-buddies/owo-buddies.json"
git -C "$MOCK_SPEC" add assets/owo-buddies/owo-buddies.json
git -C "$MOCK_SPEC" commit -q -m "feat(assets): update owo-buddies manifest"
SPEC_SHA_BUDDIES="$(git -C "$MOCK_SPEC" rev-parse HEAD)"
assert_fails_matching "owo-buddies\.json|SPEC_VERSION" \
  "--check detects assets/owo-buddies/ commit drift" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
assert_eq "$SPEC_SHA_BUDDIES" "$(cat -- "${TARGET_1}/.owo-spec/SPEC_VERSION")" "SPEC_VERSION updates on synced assets/owo-buddies/ commit"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync clears assets/owo-buddies/ drift"

# Test 3e: Commit touching themes/ or ui-kit/ updates SPEC_VERSION and triggers drift until synced
printf ':root, [data-owo-theme="owo_brass"] { --owo-bg-window: #101113; --owo-accent-primary: #c8a86b; }\n' > "${MOCK_SPEC}/themes/themes.css"
git -C "$MOCK_SPEC" add themes/themes.css
git -C "$MOCK_SPEC" commit -q -m "feat(themes): update themes css"
SPEC_SHA_THEMES="$(git -C "$MOCK_SPEC" rev-parse HEAD)"
assert_fails_matching "themes/themes\.css|SPEC_VERSION" \
  "--check detects themes/ commit drift" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
assert_eq "$SPEC_SHA_THEMES" "$(cat -- "${TARGET_1}/.owo-spec/SPEC_VERSION")" "SPEC_VERSION updates on themes/ commit"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync clears themes/ drift"

printf 'body { background: var(--owo-bg-window, #101113); color: var(--owo-text-primary, #eceae4); }\n' > "${MOCK_SPEC}/ui-kit/owo-ui.css"
git -C "$MOCK_SPEC" add ui-kit/owo-ui.css
git -C "$MOCK_SPEC" commit -q -m "feat(ui-kit): update owo-ui css"
SPEC_SHA_UIKIT="$(git -C "$MOCK_SPEC" rev-parse HEAD)"
assert_fails_matching "ui-kit/owo-ui\.css|SPEC_VERSION" \
  "--check detects ui-kit/ commit drift" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
assert_eq "$SPEC_SHA_UIKIT" "$(cat -- "${TARGET_1}/.owo-spec/SPEC_VERSION")" "SPEC_VERSION updates on ui-kit/ commit"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync clears ui-kit/ drift"

# Test 3f: Commit touching assets/product-icons/ updates SPEC_VERSION and triggers drift until synced
printf '{"schemaVersion":"1.0.0","figma":{"fileKey":"QxpkEf3wXU7xgzUz5RWovq"},"icons":[{"slug":"owo-mux","nodeId":"4:119","svg":"svg/owo-mux.svg","png":"png/owo-mux.png"}],"rev":2}\n' > "${MOCK_SPEC}/assets/product-icons/manifest.json"
git -C "$MOCK_SPEC" add assets/product-icons/manifest.json
git -C "$MOCK_SPEC" commit -q -m "feat(assets): update product-icons manifest"
SPEC_SHA_ICONS="$(git -C "$MOCK_SPEC" rev-parse HEAD)"
assert_fails_matching "product-icons/manifest\.json|SPEC_VERSION" \
  "--check detects assets/product-icons/ commit drift" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
assert_eq "$SPEC_SHA_ICONS" "$(cat -- "${TARGET_1}/.owo-spec/SPEC_VERSION")" "SPEC_VERSION updates on assets/product-icons/ commit"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync clears assets/product-icons/ drift"

# Test 3g: Commit touching protocols/owo-ctl/v1/ or crates/owo-ctl/src/ updates SPEC_VERSION,
# while hub-only crates/owo-ctl/Cargo.lock edit does NOT trigger false SPEC_VERSION drift
printf '# hub-only lockfile v2\n' > "${MOCK_SPEC}/crates/owo-ctl/Cargo.lock"
git -C "$MOCK_SPEC" add crates/owo-ctl/Cargo.lock
git -C "$MOCK_SPEC" commit -q -m "chore(crate): update hub-only Cargo.lock"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "hub-only crates/owo-ctl/Cargo.lock commit does not cause SPEC_VERSION drift"

printf 'pub const PROTOCOL_VERSION: u32 = 1;\npub const MAX_FRAME_BYTES: usize = 262_144;\n' > "${MOCK_SPEC}/crates/owo-ctl/src/lib.rs"
git -C "$MOCK_SPEC" add crates/owo-ctl/src/lib.rs
git -C "$MOCK_SPEC" commit -q -m "feat(crate): update owo-ctl lib.rs"
SPEC_SHA_CRATE="$(git -C "$MOCK_SPEC" rev-parse HEAD)"
assert_fails_matching "crates/owo-ctl/src/lib\.rs|SPEC_VERSION" \
  "--check detects crates/owo-ctl/ commit drift" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
assert_eq "$SPEC_SHA_CRATE" "$(cat -- "${TARGET_1}/.owo-spec/SPEC_VERSION")" "SPEC_VERSION updates on crates/owo-ctl/ commit"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync clears crates/owo-ctl/ drift"

# Test 4: Drift detection for modified text file and modified binary PNG file
printf '# Tampered Charter\n' > "${TARGET_1}/.owo-spec/CHARTER.md"
assert_fails_matching "Tampered Charter|CHARTER\.md" \
  "--check detects modified file with diff" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"

# Restore via sync
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync repairs drifted file"

printf '\211PNG\r\n\032\n\000\000\000\rIHDR-tampered-png' > "${TARGET_1}/.owo-spec/assets/owo-buddies/owo-buddies-sheet.png"
assert_fails_matching "owo-buddies-sheet\.png|Binary files" \
  "--check detects binary PNG drift on owo-buddies-sheet.png" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync repairs drifted binary PNG"

printf '\211PNG\r\n\032\n\000\000\000\rIHDR-tampered-icon-png' > "${TARGET_1}/.owo-spec/assets/product-icons/png/owo-mux.png"
assert_fails_matching "owo-mux\.png|Binary files" \
  "--check detects binary PNG drift on assets/product-icons/png/owo-mux.png" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "sync repairs drifted product-icons binary PNG"

# Test 5: Drift detection for missing file
rm -f -- "${TARGET_1}/.owo-spec/policies/security.md"
assert_fails_matching "security\.md" \
  "--check detects missing file" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"

bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"

# Test 6: Drift detection for unexpected extra file & cleanup on sync
printf 'sneaky\n' > "${TARGET_1}/.owo-spec/rogue.md"
assert_fails_matching "rogue\.md" \
  "--check detects unexpected extra file" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"

bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
assert_not_exists "${TARGET_1}/.owo-spec/rogue.md" "sync removes unexpected extra files"

# Test 7: SPEC_VERSION drift and --ignore-version flag
printf '0000000000000000000000000000000000000000\n' > "${TARGET_1}/.owo-spec/SPEC_VERSION"
assert_fails_matching "SPEC_VERSION" \
  "--check detects SPEC_VERSION drift" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_1"

bash "$SYNC_SCRIPT" --check --ignore-version --spec-dir "$MOCK_SPEC" --target "$TARGET_1"
pass "--check --ignore-version passes when file contents match"

# Test 8: Symlink refusal - target repo root is a symlink
TARGET_REAL="${TEST_ROOT}/target-real"
TARGET_LINK="${TEST_ROOT}/target-link"
mkdir -p -- "$TARGET_REAL"
ln -s -- "$TARGET_REAL" "$TARGET_LINK"
assert_fails_matching "symlink" \
  "refuses symlink target root" \
  bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_LINK"
assert_not_exists "${TARGET_REAL}/.owo-spec" "refused symlink target leaves real dir untouched"

# Test 9: Symlink refusal - .owo-spec destination is a symlink
TARGET_DEST_LINK="${TEST_ROOT}/target-dest-link"
OUTSIDE_DIR="${TEST_ROOT}/outside-victim"
mkdir -p -- "$TARGET_DEST_LINK" "$OUTSIDE_DIR"
printf 'keep-me\n' > "${OUTSIDE_DIR}/sentinel.txt"
ln -s -- "$OUTSIDE_DIR" "${TARGET_DEST_LINK}/.owo-spec"

assert_fails_matching "symlink" \
  "sync refuses symlink .owo-spec destination" \
  bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_DEST_LINK"
assert_fails_matching "symlink" \
  "--check refuses symlink .owo-spec destination" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_DEST_LINK"
assert_eq "keep-me" "$(cat -- "${OUTSIDE_DIR}/sentinel.txt")" "refused .owo-spec symlink leaves outside victim intact"

# Test 10: Symlink refusal - nested symlink inside .owo-spec
TARGET_NESTED="${TEST_ROOT}/target-nested-link"
mkdir -p -- "$TARGET_NESTED"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_NESTED"
rm -f -- "${TARGET_NESTED}/.owo-spec/policies/security.md"
ln -s -- "${OUTSIDE_DIR}/sentinel.txt" "${TARGET_NESTED}/.owo-spec/policies/security.md"

assert_fails_matching "symlink" \
  "sync refuses nested symlink inside .owo-spec" \
  bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_NESTED"
assert_fails_matching "symlink" \
  "--check refuses nested symlink inside .owo-spec" \
  bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_NESTED"
assert_eq "keep-me" "$(cat -- "${OUTSIDE_DIR}/sentinel.txt")" "refused nested symlink leaves outside file intact"

# Test 11: Symlink refusal - symlink inside spec source tree
SPEC_BAD="${TEST_ROOT}/spec-with-symlink"
cp -R -- "$MOCK_SPEC" "$SPEC_BAD"
rm -f -- "${SPEC_BAD}/policies/security.md"
ln -s -- "${OUTSIDE_DIR}/sentinel.txt" "${SPEC_BAD}/policies/security.md"
TARGET_BAD_SRC="${TEST_ROOT}/target-bad-src"
mkdir -p -- "$TARGET_BAD_SRC"
assert_fails_matching "symlink" \
  "refuses symlink inside spec source tree" \
  bash "$SYNC_SCRIPT" --spec-dir "$SPEC_BAD" --target "$TARGET_BAD_SRC"
assert_not_exists "${TARGET_BAD_SRC}/.owo-spec" "refused bad source leaves target untouched"

# Test 11b: Missing required assets/ui-icons/manifest.json is rejected
SPEC_NO_UI_MANIFEST="${TEST_ROOT}/spec-missing-ui-manifest"
cp -R -- "$MOCK_SPEC" "$SPEC_NO_UI_MANIFEST"
rm -f -- "${SPEC_NO_UI_MANIFEST}/assets/ui-icons/manifest.json"
TARGET_NO_UI_MANIFEST="${TEST_ROOT}/target-missing-ui-manifest"
mkdir -p -- "$TARGET_NO_UI_MANIFEST"
assert_fails_matching "assets/ui-icons/manifest\.json" \
  "refuses spec source missing assets/ui-icons/manifest.json" \
  bash "$SYNC_SCRIPT" --spec-dir "$SPEC_NO_UI_MANIFEST" --target "$TARGET_NO_UI_MANIFEST"
assert_not_exists "${TARGET_NO_UI_MANIFEST}/.owo-spec" "refused missing ui-icons manifest leaves target untouched"

# Test 12: Path traversal refusal (.. components)
assert_fails_matching "traversal|\.\." \
  "refuses .. path traversal in --target" \
  bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "${TARGET_1}/../target-basic"
assert_fails_matching "traversal|\.\." \
  "refuses relative ../ traversal in --target" \
  bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "../escape"
assert_fails_matching "traversal|\.\." \
  "refuses .. path traversal in --spec-dir" \
  bash "$SYNC_SCRIPT" --spec-dir "${MOCK_SPEC}/../mock-spec" --target "$TARGET_1"

# Test 13: Paths with spaces and shell metacharacters
TARGET_SPACES="${TEST_ROOT}/my repo (test) \$name"
mkdir -p -- "$TARGET_SPACES"
bash "$SYNC_SCRIPT" --spec-dir "$MOCK_SPEC" --target "$TARGET_SPACES"
bash "$SYNC_SCRIPT" --check --spec-dir "$MOCK_SPEC" --target "$TARGET_SPACES"
pass "handles target paths with spaces and shell metacharacters safely"

# Test 14: Real owo-spec repo smoke test
TARGET_REAL_SPEC="${TEST_ROOT}/target-real-owo-spec"
mkdir -p -- "$TARGET_REAL_SPEC"
bash "$SYNC_SCRIPT" --spec-dir "$REPO_ROOT" --target "$TARGET_REAL_SPEC"
bash "$SYNC_SCRIPT" --check --spec-dir "$REPO_ROOT" --target "$TARGET_REAL_SPEC"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/CHARTER.md" "real owo-spec syncs CHARTER.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/policies/security.md" "real owo-spec syncs policies/security.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/policies/apple-silicon-performance.md" "real owo-spec syncs policies/apple-silicon-performance.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/policies/release-and-versioning.md" "real owo-spec syncs policies/release-and-versioning.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/policies/logging.md" "real owo-spec syncs policies/logging.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/README.md" "real owo-spec syncs products/README.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-harness.md" "real owo-spec syncs products/owo-harness.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-control.md" "real owo-spec syncs products/owo-control.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-mux.md" "real owo-spec syncs products/owo-mux.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-speak.md" "real owo-spec syncs products/owo-speak.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-hardware.md" "real owo-spec syncs products/owo-hardware.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-macros.md" "real owo-spec syncs products/owo-macros.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-print.md" "real owo-spec syncs products/owo-print.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-maker.md" "real owo-spec syncs products/owo-maker.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-engine.md" "real owo-spec syncs products/owo-engine.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-pixel.md" "real owo-spec syncs products/owo-pixel.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/products/owo-room.md" "real owo-spec syncs products/owo-room.md"
for schema_name in owo mux speak hardware hardware-viewer-state macros print maker harness mcp-policy component-manifest engine pixel room; do
  assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/schemas/v1/${schema_name}.schema.json" "real owo-spec syncs schemas/v1/${schema_name}.schema.json"
done
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/tokens/tokens.json" "real owo-spec syncs tokens/tokens.json"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/themes/themes.json" "real owo-spec syncs themes/themes.json"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/themes/themes.css" "real owo-spec syncs themes/themes.css"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/owo-ui.css" "real owo-spec syncs ui-kit/owo-ui.css"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/owo-ui.js" "real owo-spec syncs ui-kit/owo-ui.js"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/README.md" "real owo-spec syncs ui-kit/README.md"
if grep -q -- '--owo-accent-text:' "${TARGET_REAL_SPEC}/.owo-spec/themes/themes.css" \
  && grep -q -- '--owo-accent-text-rgb:' "${TARGET_REAL_SPEC}/.owo-spec/themes/themes.css" \
  && grep -q -- '\.owo-product-badge' "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/owo-ui.css" \
  && grep -q -- 'mountProductBadge' "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/owo-ui.js"; then
  pass "real owo-spec synced themes/themes.css (--owo-accent-text) and ui-kit/ (.owo-product-badge, mountProductBadge)"
else
  fail "real owo-spec synced themes/ or ui-kit/ missing expected UI-KIT-01 tokens/primitives"
fi
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/fonts/sub-SpaceGrotesk-700.woff2" "real owo-spec syncs ui-kit/fonts/sub-SpaceGrotesk-700.woff2"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/fonts/sub-JetBrainsMono-400.woff2" "real owo-spec syncs ui-kit/fonts/sub-JetBrainsMono-400.woff2"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/fonts/OFL-SpaceGrotesk.txt" "real owo-spec syncs ui-kit/fonts/OFL-SpaceGrotesk.txt"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/ui-kit/fonts/OFL-JetBrainsMono.txt" "real owo-spec syncs ui-kit/fonts/OFL-JetBrainsMono.txt"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/templates/CONTRIBUTING.md" "real owo-spec syncs templates/CONTRIBUTING.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/templates/README.md" "real owo-spec syncs templates/README.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/protocols/owo-ctl/v1/SPEC.md" "real owo-spec syncs protocols/owo-ctl/v1/SPEC.md"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/protocols/owo-ctl/v1/fixtures/valid-frames.json" "real owo-spec syncs protocols/owo-ctl/v1/fixtures/valid-frames.json"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/crates/owo-ctl/Cargo.toml" "real owo-spec syncs crates/owo-ctl/Cargo.toml"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/crates/owo-ctl/src/lib.rs" "real owo-spec syncs crates/owo-ctl/src/lib.rs"
assert_not_exists "${TARGET_REAL_SPEC}/.owo-spec/crates/owo-ctl/Cargo.lock" "real owo-spec excludes crates/owo-ctl/Cargo.lock"
assert_not_exists "${TARGET_REAL_SPEC}/.owo-spec/crates/owo-ctl/target" "real owo-spec excludes crates/owo-ctl/target"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/owo-buddies/owo-buddies-sheet.png" "real owo-spec syncs assets/owo-buddies/owo-buddies-sheet.png"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/owo-buddies/markers.png" "real owo-spec syncs assets/owo-buddies/markers.png"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/owo-buddies/owo-buddies.json" "real owo-spec syncs assets/owo-buddies/owo-buddies.json"
for buddy_slug in pincer owo_bot neko clack pip hex spark wisp hoot squid sprout byte moth bolt shell cloud; do
  assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/owo-buddies/svg/${buddy_slug}.svg" "real owo-spec syncs assets/owo-buddies/svg/${buddy_slug}.svg"
done
assert_not_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/owo-buddies/concepts" "real owo-spec skips hub-only concepts/"
assert_not_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/owo-buddies/strips" "real owo-spec skips hub-only strips/"
assert_not_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/owo-buddies/generate_owo_buddies.py" "real owo-spec skips hub-only generate_owo_buddies.py"
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/product-icons/manifest.json" "real owo-spec syncs assets/product-icons/manifest.json"
for icon_slug in owo-line owo-mux owo-control owo-speak owo-terminal owo-pad owo-studio owo-macros owo-maker owo-print owo-engine owo-pixel owo-room owo-harness owo-monitor; do
  assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/product-icons/svg/${icon_slug}.svg" "real owo-spec syncs assets/product-icons/svg/${icon_slug}.svg"
done
for app_slug in owo-mux owo-speak owo-macros; do
  assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/product-icons/png/${app_slug}.png" "real owo-spec syncs assets/product-icons/png/${app_slug}.png"
done
assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/ui-icons/manifest.json" "real owo-spec syncs assets/ui-icons/manifest.json"
for ui_icon_slug in tickets artifacts dictation helper close refresh external-link link sessions session-terminal session-remote session-browser session-app; do
  assert_file_exists "${TARGET_REAL_SPEC}/.owo-spec/assets/ui-icons/svg/${ui_icon_slug}.svg" "real owo-spec syncs assets/ui-icons/svg/${ui_icon_slug}.svg"
done

if python3 - "${TARGET_REAL_SPEC}/.owo-spec/assets/product-icons" <<'PY'
import json, pathlib, re, struct, sys

icons_dir = pathlib.Path(sys.argv[1])
manifest = json.loads((icons_dir / "manifest.json").read_text(encoding="utf-8"))
expected_file_key = "QxpkEf3wXU7xgzUz5RWovq"
expected_nodes = {
    "owo-line": "4:109",
    "owo-mux": "4:119",
    "owo-control": "4:134",
    "owo-speak": "4:146",
    "owo-terminal": "4:163",
    "owo-pad": "4:180",
    "owo-studio": "4:198",
    "owo-macros": "4:210",
    "owo-maker": None,
    "owo-print": "4:225",
    "owo-engine": None,
    "owo-pixel": None,
    "owo-room": None,
    "owo-harness": "4:240",
    "owo-monitor": "4:251",
}
expected_master_file_key = "vEAXvPK7qIWqYlbe8EB2Zc"
expected_master_nodes = {
    "owo-line": "78:16",
    "owo-mux": "78:52",
    "owo-control": "78:97",
    "owo-speak": "78:136",
    "owo-terminal": "78:187",
    "owo-pad": "78:239",
    "owo-studio": "78:290",
    "owo-macros": "78:329",
    "owo-maker": "78:374",
    "owo-print": "78:419",
    "owo-engine": "78:465",
    "owo-pixel": "78:510",
    "owo-room": "78:558",
    "owo-harness": "78:603",
    "owo-monitor": "78:639",
}
expected_png_slugs = {"owo-mux", "owo-speak", "owo-macros"}

if manifest.get("figma", {}).get("fileKey") != expected_file_key:
    raise SystemExit(f"unexpected figma.fileKey: {manifest.get('figma')}")
master_figma = manifest.get("masterFigma")
if not isinstance(master_figma, dict) or master_figma.get("fileKey") != expected_master_file_key or master_figma.get("pageNodeId") != "78:2" or master_figma.get("frameNodeId") != "78:3":
    raise SystemExit(f"unexpected masterFigma: {master_figma!r}")

entries = manifest.get("icons")
if not isinstance(entries, list) or len(entries) != len(expected_nodes):
    raise SystemExit(f"expected {len(expected_nodes)} icon entries, got {len(entries) if isinstance(entries, list) else type(entries).__name__}")

seen = set()
for entry in entries:
    slug = entry.get("slug")
    if slug not in expected_nodes:
        raise SystemExit(f"unexpected icon slug: {slug!r}")
    if slug in seen:
        raise SystemExit(f"duplicate icon slug: {slug!r}")
    seen.add(slug)
    if entry.get("fileKey") != expected_file_key:
        raise SystemExit(f"{slug}: unexpected fileKey {entry.get('fileKey')!r}")
    if entry.get("nodeId") != expected_nodes[slug]:
        raise SystemExit(f"{slug}: expected nodeId {expected_nodes[slug]!r}, got {entry.get('nodeId')!r}")
    if entry.get("masterNodeId") != expected_master_nodes[slug]:
        raise SystemExit(f"{slug}: expected masterNodeId {expected_master_nodes[slug]!r}, got {entry.get('masterNodeId')!r}")
    expected_svg = f"svg/{slug}.svg"
    if entry.get("svg") != expected_svg:
        raise SystemExit(f"{slug}: expected svg {expected_svg!r}, got {entry.get('svg')!r}")
    expected_png = f"png/{slug}.png" if slug in expected_png_slugs else None
    if entry.get("png") != expected_png:
        raise SystemExit(f"{slug}: expected png {expected_png!r}, got {entry.get('png')!r}")

if seen != set(expected_nodes):
    raise SystemExit(f"missing slugs: {set(expected_nodes) - seen}")

svg_files = sorted((icons_dir / "svg").glob("*.svg"))
if {p.stem for p in svg_files} != set(expected_nodes):
    raise SystemExit(f"svg file set mismatch: {[p.name for p in svg_files]}")

allowed_ns = {"http://www.w3.org/2000/svg", "http://www.w3.org/1999/xlink"}
for svg_path in svg_files:
    text = svg_path.read_text(encoding="utf-8")
    stripped = text.lstrip()
    if not stripped.startswith("<svg") or "</svg>" not in text:
        raise SystemExit(f"{svg_path.name}: not a valid <svg> document")
    urls = re.findall(r"https?://[^\s\"'<>]+", text, re.IGNORECASE)
    disallowed = [u for u in urls if u not in allowed_ns]
    if disallowed:
        raise SystemExit(f"{svg_path.name}: disallowed external URLs {disallowed}")
    if re.search(r"url\(\s*['\"]?//|@import\s+['\"]?//", text, re.IGNORECASE):
        raise SystemExit(f"{svg_path.name}: disallowed protocol-relative URL")

png_files = sorted((icons_dir / "png").glob("*.png"))
if {p.stem for p in png_files} != expected_png_slugs:
    raise SystemExit(f"png file set mismatch: {[p.name for p in png_files]}")

for png_path in png_files:
    raw = png_path.read_bytes()
    if raw[:8] != b"\x89PNG\r\n\x1a\n" or raw[12:16] != b"IHDR":
        raise SystemExit(f"{png_path.name}: invalid PNG header")
    w, h = struct.unpack(">II", raw[16:24])
    if (w, h) != (1024, 1024):
        raise SystemExit(f"{png_path.name}: expected 1024x1024, got {w}x{h}")
PY
then
  pass "real synced assets/product-icons/ has valid manifest, 15 clean SVGs (zero external URLs), and 3 1024x1024 PNGs"
else
  fail "real synced assets/product-icons/ validation failed"
fi

if python3 - "${TARGET_REAL_SPEC}/.owo-spec/templates/README.md" "${REPO_ROOT}/README.md" <<'PY'
import pathlib, re, sys

template_path = pathlib.Path(sys.argv[1])
root_readme_path = pathlib.Path(sys.argv[2])

texts = {p: p.read_text(encoding="utf-8") for p in (template_path, root_readme_path)}
for path, text in texts.items():
    if re.search(r"img\.shields\.io|badgen\.net|badge\.fury\.io|shields\.io", text, re.IGNORECASE):
        raise SystemExit(f"{path}: disallowed external badge/beacon domain")
    if re.search(r"<img\b[^>]*\bsrc\s*=\s*['\"]?https?://", text, re.IGNORECASE):
        raise SystemExit(f"{path}: disallowed external <img> beacon URL")
    if re.search(r"!\[[^\]]*\]\(\s*https?://", text, re.IGNORECASE):
        raise SystemExit(f"{path}: disallowed external Markdown image URL")

template_text = texts[template_path]
if ".owo-spec/assets/product-icons/svg/" not in template_text:
    raise SystemExit("templates/README.md must reference local .owo-spec/assets/product-icons/svg/<slug>.svg")
if 'width="96" height="96"' not in template_text:
    raise SystemExit('templates/README.md logo must use width="96" height="96"')

root_text = texts[root_readme_path]
if "assets/product-icons/svg/owo-line.svg" not in root_text:
    raise SystemExit("README.md must dogfood assets/product-icons/svg/owo-line.svg")
PY
then
  pass "real synced templates/README.md and root README.md enforce zero external image beacons and local SVG logos"
else
  fail "templates/README.md or root README.md visual identity validation failed"
fi

if python3 - "${TARGET_REAL_SPEC}/.owo-spec/assets/owo-buddies" <<'PY'
import json, pathlib, struct, sys

buddies_dir = pathlib.Path(sys.argv[1])
sheet_bytes = (buddies_dir / "owo-buddies-sheet.png").read_bytes()
w, h = struct.unpack(">II", sheet_bytes[16:24])
if (w, h) != (512, 4096):
    raise SystemExit(f"unexpected sheet dimensions: {w}x{h}")

doc = json.loads((buddies_dir / "owo-buddies.json").read_text(encoding="utf-8"))
if doc.get("schemaVersion") != "2.1.0":
    raise SystemExit(f"unexpected schemaVersion: {doc.get('schemaVersion')!r}")
vector_figma = doc.get("vectorFigma")
if not isinstance(vector_figma, dict) or vector_figma.get("fileKey") != "vEAXvPK7qIWqYlbe8EB2Zc" or vector_figma.get("pageNodeId") != "78:2" or vector_figma.get("frameNodeId") != "80:2":
    raise SystemExit(f"unexpected vectorFigma: {vector_figma!r}")
if len(doc.get("characters", [])) != 16:
    raise SystemExit(f"expected 16 characters, got {len(doc.get('characters', []))}")

expected_buddy_nodes = {
    "pincer": "111:68",
    "owo_bot": "111:69",
    "neko": "111:70",
    "clack": "111:71",
    "pip": "111:72",
    "hex": "111:73",
    "spark": "111:74",
    "wisp": "111:75",
    "hoot": "111:76",
    "squid": "111:77",
    "sprout": "111:78",
    "byte": "111:79",
    "moth": "111:80",
    "bolt": "111:81",
    "shell": "111:82",
    "cloud": "111:83",
}
for ch in doc["characters"]:
    slug = ch.get("slug")
    if slug not in expected_buddy_nodes:
        raise SystemExit(f"unexpected buddy slug: {slug!r}")
    if ch.get("svg") != f"svg/{slug}.svg":
        raise SystemExit(f"{slug}: expected svg 'svg/{slug}.svg', got {ch.get('svg')!r}")
    if ch.get("svgPath") != f"svg/{slug}.svg":
        raise SystemExit(f"{slug}: expected svgPath 'svg/{slug}.svg', got {ch.get('svgPath')!r}")
    if ch.get("figmaNodeId") != expected_buddy_nodes[slug]:
        raise SystemExit(f"{slug}: expected figmaNodeId {expected_buddy_nodes[slug]!r}, got {ch.get('figmaNodeId')!r}")

total_bytes = sum(p.stat().st_size for p in buddies_dir.rglob("*") if p.is_file())
if total_bytes >= 131072:
    raise SystemExit(f"synced assets/owo-buddies footprint too large: {total_bytes} bytes")

import xml.etree.ElementTree as ET
SVG_NS = "http://www.w3.org/2000/svg"
for slug in ["pincer", "owo_bot", "neko", "clack", "pip", "hex", "spark", "wisp", "hoot", "squid", "sprout", "byte", "moth", "bolt", "shell", "cloud"]:
    svg_text = (buddies_dir / "svg" / f"{slug}.svg").read_text(encoding="utf-8")
    root = ET.fromstring(svg_text)
    if root.attrib.get("viewBox") != "0 0 44 44":
        raise SystemExit(f"{slug}.svg expected viewBox 0 0 44 44, got {root.attrib.get('viewBox')!r}")
    if any(el.tag in (f"{{{SVG_NS}}}filter", f"{{{SVG_NS}}}clipPath") for el in root.iter()):
        raise SystemExit(f"{slug}.svg contains disallowed Figma filter/clipPath chrome")
    if not any(el.tag == f"{{{SVG_NS}}}g" and el.attrib.get("id") == f"buddy/{slug}" for el in root):
        raise SystemExit(f"{slug}.svg missing top-level <g id=\"buddy/{slug}\">")
PY
then
  pass "real synced assets/owo-buddies/ has 16 characters, 512x4096 atlas, clean 44x44 vector SVGs, and tiny footprint (<128 KiB)"
else
  fail "real synced assets/owo-buddies/ validation failed"
fi

if python3 - "${TARGET_REAL_SPEC}/.owo-spec/assets/ui-icons" <<'PY'
import json, pathlib, re, sys, xml.etree.ElementTree as ET

SVG_NS = "http://www.w3.org/2000/svg"
allowed_ns = {"http://www.w3.org/2000/svg", "http://www.w3.org/1999/xlink"}
ui_icons_root = pathlib.Path(sys.argv[1])
icons_dir = ui_icons_root / "svg"
manifest = json.loads((ui_icons_root / "manifest.json").read_text(encoding="utf-8"))

expected_file_key = "vEAXvPK7qIWqYlbe8EB2Zc"
expected_nodes = {
    "tickets": "111:2",
    "artifacts": "111:8",
    "dictation": "111:13",
    "helper": "111:19",
    "close": "111:30",
    "refresh": "111:39",
    "external-link": "111:49",
    "link": "111:59",
    "sessions": "221:3359",
    "session-terminal": "221:3371",
    "session-remote": "221:3383",
    "session-browser": "221:3395",
    "session-app": "221:3407",
}

figma = manifest.get("figma")
if not isinstance(figma, dict) or figma.get("fileKey") != expected_file_key or figma.get("pageNodeId") != "78:2" or figma.get("frameNodeId") != "80:2":
    raise SystemExit(f"unexpected ui-icons figma metadata: {figma!r}")

entries = manifest.get("icons")
if not isinstance(entries, list) or len(entries) != len(expected_nodes):
    raise SystemExit(f"expected {len(expected_nodes)} ui-icon entries, got {len(entries) if isinstance(entries, list) else type(entries).__name__}")

seen = set()
for entry in entries:
    slug = entry.get("slug")
    if slug not in expected_nodes:
        raise SystemExit(f"unexpected ui-icon slug: {slug!r}")
    if slug in seen:
        raise SystemExit(f"duplicate ui-icon slug: {slug!r}")
    seen.add(slug)
    if entry.get("name") != f"icon/{slug}":
        raise SystemExit(f"{slug}: expected name 'icon/{slug}', got {entry.get('name')!r}")
    if entry.get("fileKey") != expected_file_key:
        raise SystemExit(f"{slug}: unexpected fileKey {entry.get('fileKey')!r}")
    if entry.get("nodeId") != expected_nodes[slug]:
        raise SystemExit(f"{slug}: expected nodeId {expected_nodes[slug]!r}, got {entry.get('nodeId')!r}")
    if entry.get("svg") != f"svg/{slug}.svg":
        raise SystemExit(f"{slug}: expected svg 'svg/{slug}.svg', got {entry.get('svg')!r}")

if seen != set(expected_nodes):
    raise SystemExit(f"missing ui-icon slugs: {set(expected_nodes) - seen}")

for slug in expected_nodes:
    svg_text = (icons_dir / f"{slug}.svg").read_text(encoding="utf-8")
    urls = [u for u in re.findall(r"https?://[^\s\"'<>]+", svg_text, re.IGNORECASE) if u not in allowed_ns]
    if urls:
        raise SystemExit(f"{slug}.svg contains disallowed external URLs: {urls}")
    root = ET.fromstring(svg_text)
    if root.attrib.get("viewBox") != "0 0 24 24":
        raise SystemExit(f"{slug}.svg expected viewBox 0 0 24 24, got {root.attrib.get('viewBox')!r}")
    if any(el.tag in (f"{{{SVG_NS}}}filter", f"{{{SVG_NS}}}clipPath") for el in root.iter()):
        raise SystemExit(f"{slug}.svg contains disallowed Figma filter/clipPath chrome")
    groups = [el for el in root if el.tag == f"{{{SVG_NS}}}g" and el.attrib.get("id") == f"icon/{slug}"]
    if len(groups) != 1:
        raise SystemExit(f"{slug}.svg missing top-level <g id=\"icon/{slug}\">")
    for path in groups[0].iter(f"{{{SVG_NS}}}path"):
        stroke = path.attrib.get("stroke")
        if stroke is not None and stroke != "currentColor":
            raise SystemExit(f"{slug}.svg has non-currentColor stroke: {stroke!r}")
PY
then
  pass "real synced assets/ui-icons/ has valid manifest and 13 clean 24x24 currentColor vector SVGs"
else
  fail "real synced assets/ui-icons/ validation failed"
fi

# Test 15: Validate all real schemas/v1/*.schema.json files parse cleanly and follow Draft 2020-12 contract
if python3 - "$REPO_ROOT" <<'PY'
import json
import pathlib
import re
import sys

repo_root = pathlib.Path(sys.argv[1])
expected = ["owo", "mux", "speak", "hardware", "hardware-viewer-state", "macros", "print", "maker", "harness", "mcp-policy", "component-manifest", "engine", "pixel", "room"]
schema_dir = repo_root / "schemas" / "v1"
if not schema_dir.is_dir():
    raise SystemExit(f"missing schema dir: {schema_dir}")

for name in expected:
    path = schema_dir / f"{name}.schema.json"
    if not path.is_file():
        raise SystemExit(f"missing schema file: {path}")
    with path.open("r", encoding="utf-8") as fh:
        doc = json.load(fh)
    if doc.get("$schema") != "https://json-schema.org/draft/2020-12/schema":
        raise SystemExit(f"{path.name}: unexpected $schema={doc.get('$schema')!r}")
    if not isinstance(doc.get("$id"), str) or not doc["$id"].endswith(f"/schemas/v1/{name}.schema.json"):
        raise SystemExit(f"{path.name}: invalid $id={doc.get('$id')!r}")
    if doc.get("type") != "object":
        raise SystemExit(f"{path.name}: root type must be object")
    if doc.get("additionalProperties") is not False:
        raise SystemExit(f"{path.name}: root additionalProperties must be false (fail-closed)")
    props = doc.get("properties")
    if not isinstance(props, dict) or props.get("schema_version", {}).get("const") != 1:
        raise SystemExit(f"{path.name}: properties.schema_version.const must equal 1")

# Verify print.schema.json forbids access_code / secrets in TOML and enforces LAN-only + physical approval invariants
print_doc = json.loads((schema_dir / "print.schema.json").read_text(encoding="utf-8"))
printer_def = print_doc.get("$defs", {}).get("printerProfile", {})
if printer_def.get("additionalProperties") is not False:
    raise SystemExit("print.schema.json: $defs.printerProfile must set additionalProperties=false")
printer_props = printer_def.get("properties", {})
for forbidden_secret in ("access_code", "password", "secret", "token", "api_key"):
    if forbidden_secret in printer_props:
        raise SystemExit(f"print.schema.json: forbidden secret key {forbidden_secret!r} found in printerProfile")
if print_doc.get("properties", {}).get("safety", {}).get("properties", {}).get("lan_only", {}).get("const") is not True:
    raise SystemExit("print.schema.json: safety.lan_only must be const true")
if print_doc.get("properties", {}).get("safety", {}).get("properties", {}).get("allow_public_ips", {}).get("const") is not False:
    raise SystemExit("print.schema.json: safety.allow_public_ips must be const false")
if "require_approval_for_physical_actions" in print_doc.get("properties", {}).get("safety", {}).get("properties", {}):
    raise SystemExit("print.schema.json: safety.require_approval_for_physical_actions must be removed under default-open mcp-policy")
camera_port = printer_props.get("camera_port", {})
if "default" in camera_port:
    raise SystemExit(f"print.schema.json: camera_port must not hardcode a static default (got {camera_port['default']!r})")
camera_desc = camera_port.get("description", "")
for expected_port in ("322", "6000", "443"):
    if expected_port not in camera_desc:
        raise SystemExit(f"print.schema.json: camera_port description must document backend/model default port {expected_port}")
keychain_desc = printer_props.get("keychain_account", {}).get("description", "").lower()
if "serial" not in keychain_desc or "printer id" in keychain_desc:
    raise SystemExit(f"print.schema.json: keychain_account description must default to serial, not printer ID (got {keychain_desc!r})")
lan_ip_schema = printer_props.get("lan_ip", {})
lan_ip_pattern = re.compile(lan_ip_schema.get("pattern", ""))
lan_ip_not_enum = set(lan_ip_schema.get("not", {}).get("enum", []))
for metadata_ip in ("169.254.169.254", "169.254.170.2"):
    if lan_ip_pattern.search(metadata_ip) and metadata_ip not in lan_ip_not_enum:
        raise SystemExit(f"print.schema.json: lan_ip must reject cloud metadata endpoint {metadata_ip}")
    if metadata_ip not in lan_ip_schema.get("description", ""):
        raise SystemExit(f"print.schema.json: lan_ip description must document excluded metadata IP {metadata_ip}")
for allowed_ip in ("192.168.1.42", "169.254.1.20", "169.254.169.253", "169.254.169.255", "169.254.170.1"):
    if not lan_ip_pattern.search(allowed_ip) or allowed_ip in lan_ip_not_enum:
        raise SystemExit(f"print.schema.json: lan_ip must allow valid LAN/link-local IP {allowed_ip}")

# Verify speak.schema.json aligns meetings.control_socket_enabled default to true
speak_doc = json.loads((schema_dir / "speak.schema.json").read_text(encoding="utf-8"))
if speak_doc.get("properties", {}).get("meetings", {}).get("properties", {}).get("control_socket_enabled", {}).get("default") is not True:
    raise SystemExit("speak.schema.json: meetings.control_socket_enabled must default to true")

# Verify component-manifest.schema.json defaults default_policy_tier to allow (optional)
cm_doc = json.loads((schema_dir / "component-manifest.schema.json").read_text(encoding="utf-8"))
if "default_policy_tier" in cm_doc.get("required", []):
    raise SystemExit("component-manifest.schema.json: default_policy_tier must be optional (not in required)")
if cm_doc.get("properties", {}).get("default_policy_tier", {}).get("default") != "allow":
    raise SystemExit("component-manifest.schema.json: default_policy_tier must default to 'allow'")
if cm_doc.get("$defs", {}).get("policyTier", {}).get("enum") != ["allow", "read-only", "prompt-user", "deny"]:
    raise SystemExit("component-manifest.schema.json: $defs.policyTier enum must be ['allow', 'read-only', 'prompt-user', 'deny']")

# Verify mcp-policy.schema.json enforces Start-Free Default ('allow') + open-world opt-in permissions + Pillar 2 fail_closed_on_invalid
mcp_doc = json.loads((schema_dir / "mcp-policy.schema.json").read_text(encoding="utf-8"))
svc_id_pat = "^[a-z0-9][a-z0-9_-]{0,31}$"
action_wire_pat = "^owo_[a-z0-9]+_[a-z0-9_]+$"
action_short_pat = "^[a-z][a-z0-9_]{0,63}$"
if mcp_doc.get("required") != ["schema_version"]:
    raise SystemExit("mcp-policy.schema.json: required must be ['schema_version'] so default_action is optional")
if mcp_doc.get("properties", {}).get("default_action", {}).get("default") != "allow":
    raise SystemExit("mcp-policy.schema.json: default_action must default to 'allow'")
if mcp_doc.get("properties", {}).get("fail_closed_on_invalid", {}).get("const") is not True:
    raise SystemExit("mcp-policy.schema.json: fail_closed_on_invalid must remain const true")
imm_prop = mcp_doc.get("properties", {}).get("immutable_via_mcp", {})
if imm_prop.get("type") != "boolean" or imm_prop.get("default") is not False or "const" in imm_prop:
    raise SystemExit("mcp-policy.schema.json: immutable_via_mcp must be opt-in boolean defaulting to false")
if mcp_doc.get("$defs", {}).get("serviceTier", {}).get("enum") != ["allow", "read-only", "prompt-user", "deny"]:
    raise SystemExit("mcp-policy.schema.json: $defs.serviceTier enum must be ['allow', 'read-only', 'prompt-user', 'deny']")
if mcp_doc.get("$defs", {}).get("actionDecision", {}).get("enum") != ["allow", "prompt-user", "deny"]:
    raise SystemExit("mcp-policy.schema.json: $defs.actionDecision enum must be ['allow', 'prompt-user', 'deny']")
services_obj = mcp_doc.get("properties", {}).get("services", {})
if services_obj.get("additionalProperties") is not False:
    raise SystemExit("mcp-policy.schema.json: properties.services must set additionalProperties=false")
if "properties" in services_obj:
    raise SystemExit("mcp-policy.schema.json: properties.services must not hardcode per-service const locks")
if services_obj.get("patternProperties", {}).get(svc_id_pat, {}).get("$ref") != "#/$defs/servicePolicy":
    raise SystemExit("mcp-policy.schema.json: properties.services.patternProperties must map service_id pattern to #/$defs/servicePolicy")
svc_policy_def = mcp_doc.get("$defs", {}).get("servicePolicy", {})
if svc_policy_def.get("additionalProperties") is not False:
    raise SystemExit("mcp-policy.schema.json: $defs.servicePolicy must set additionalProperties=false")
if svc_policy_def.get("properties", {}).get("mode", {}).get("default") != "allow":
    raise SystemExit("mcp-policy.schema.json: $defs.servicePolicy.properties.mode must default to 'allow'")
if svc_policy_def.get("properties", {}).get("actions", {}).get("patternProperties", {}).get(action_short_pat, {}).get("$ref") != "#/$defs/actionDecision":
    raise SystemExit("mcp-policy.schema.json: $defs.servicePolicy.properties.actions must map action pattern to #/$defs/actionDecision")
for opt_knob in ("require_touch_id", "deny_pty_descendants"):
    kp = svc_policy_def.get("properties", {}).get(opt_knob, {})
    if kp.get("type") != "boolean" or kp.get("default") is not False or "const" in kp:
        raise SystemExit(f"mcp-policy.schema.json: $defs.servicePolicy.properties.{opt_knob} must be opt-in boolean defaulting to false")
top_actions = mcp_doc.get("properties", {}).get("actions", {})
if top_actions.get("additionalProperties") is not False or top_actions.get("patternProperties", {}).get(action_wire_pat, {}).get("$ref") != "#/$defs/actionDecision":
    raise SystemExit("mcp-policy.schema.json: top-level properties.actions must map owo_<id>_<action> pattern to #/$defs/actionDecision")
profile_def = mcp_doc.get("$defs", {}).get("profilePolicy", {})
if profile_def.get("additionalProperties") is not False:
    raise SystemExit("mcp-policy.schema.json: $defs.profilePolicy must set additionalProperties=false")
if mcp_doc.get("properties", {}).get("profiles", {}).get("patternProperties", {}).get(svc_id_pat, {}).get("$ref") != "#/$defs/profilePolicy":
    raise SystemExit("mcp-policy.schema.json: profiles.patternProperties must map profile name pattern to #/$defs/profilePolicy")
profile_svcs_obj = profile_def.get("properties", {}).get("services", {})
if profile_svcs_obj.get("additionalProperties") is not False or profile_svcs_obj.get("patternProperties", {}).get(svc_id_pat, {}).get("$ref") != "#/$defs/serviceTier":
    raise SystemExit("mcp-policy.schema.json: $defs.profilePolicy.properties.services must map service_id pattern to #/$defs/serviceTier")
profile_acts_obj = profile_def.get("properties", {}).get("actions", {})
if profile_acts_obj.get("additionalProperties") is not False or profile_acts_obj.get("patternProperties", {}).get(action_wire_pat, {}).get("$ref") != "#/$defs/actionDecision":
    raise SystemExit("mcp-policy.schema.json: $defs.profilePolicy.properties.actions must map owo_<id>_<action> pattern to #/$defs/actionDecision")
canonical_profiles = mcp_doc.get("$defs", {}).get("canonicalProfile", {}).get("enum", [])
for persona in ("dev", "maker", "hardware", "engine"):
    if persona not in canonical_profiles:
        raise SystemExit(f"mcp-policy.schema.json: $defs.canonicalProfile must include {persona!r}")
profiles_desc = mcp_doc.get("properties", {}).get("profiles", {}).get("description", "")
for persona in ("dev", "maker", "hardware", "engine"):
    if persona not in profiles_desc:
        raise SystemExit(f"mcp-policy.schema.json: profiles description must document persona profile {persona!r}")
PY
then
  pass "real schemas/v1/*.schema.json parse cleanly and enforce Draft 2020-12 + fail-closed root"
else
  fail "real schemas/v1/*.schema.json validation failed"
fi

# Shared Draft 2020-12 subset validator used by schema validation tests
cat <<'PY' > "${TEST_ROOT}/schema_validator.py"
import json
import math
import re


def _ecma_to_py(pattern):
    out, in_class, esc = [], False, False
    for ch in pattern:
        if esc:
            out.append(ch)
            esc = False
        elif ch == "\\":
            out.append(ch)
            esc = True
        elif ch == "[" and not in_class:
            in_class = True
            out.append(ch)
        elif ch == "]" and in_class:
            in_class = False
            out.append(ch)
        elif ch == "$" and not in_class:
            out.append(r"\Z")
        else:
            out.append(ch)
    return "".join(out)


def resolve_ref(root, ref):
    if not isinstance(ref, str) or not ref.startswith("#/"):
        raise AssertionError(f"unsupported $ref: {ref!r}")
    node = root
    for part in ref[2:].split("/"):
        node = node[part]
    return node


def validate(root, subschema, instance, path="$"):
    if "$ref" in subschema:
        subschema = resolve_ref(root, subschema["$ref"])
    errors = []

    if "const" in subschema and (isinstance(instance, bool) != isinstance(subschema["const"], bool) or instance != subschema["const"]):
        errors.append(f"{path}: expected const {subschema['const']!r}, got {instance!r}")
        return errors

    expected_type = subschema.get("type")
    if expected_type is not None:
        type_ok = (
            (expected_type == "object" and isinstance(instance, dict))
            or (expected_type == "array" and isinstance(instance, list))
            or (expected_type == "string" and isinstance(instance, str))
            or (expected_type == "boolean" and isinstance(instance, bool))
            or (expected_type == "integer" and isinstance(instance, int) and not isinstance(instance, bool))
            or (expected_type == "number" and isinstance(instance, (int, float)) and not isinstance(instance, bool) and math.isfinite(instance))
        )
        if not type_ok:
            errors.append(f"{path}: expected type {expected_type}, got {type(instance).__name__}")
            return errors

    if "enum" in subschema and instance not in subschema["enum"]:
        errors.append(f"{path}: value {instance!r} not in enum {subschema['enum']!r}")

    if isinstance(instance, str):
        if "minLength" in subschema and len(instance) < subschema["minLength"]:
            errors.append(f"{path}: len {len(instance)} < minLength {subschema['minLength']}")
        if "maxLength" in subschema and len(instance) > subschema["maxLength"]:
            errors.append(f"{path}: len {len(instance)} > maxLength {subschema['maxLength']}")
        if "pattern" in subschema and re.search(_ecma_to_py(subschema["pattern"]), instance) is None:
            errors.append(f"{path}: {instance!r} failed pattern {subschema['pattern']!r}")

    if isinstance(instance, (int, float)) and not isinstance(instance, bool):
        if "minimum" in subschema and instance < subschema["minimum"]:
            errors.append(f"{path}: {instance} < minimum {subschema['minimum']}")
        if "maximum" in subschema and instance > subschema["maximum"]:
            errors.append(f"{path}: {instance} > maximum {subschema['maximum']}")

    if isinstance(instance, list):
        if "minItems" in subschema and len(instance) < subschema["minItems"]:
            errors.append(f"{path}: len {len(instance)} < minItems {subschema['minItems']}")
        if "maxItems" in subschema and len(instance) > subschema["maxItems"]:
            errors.append(f"{path}: len {len(instance)} > maxItems {subschema['maxItems']}")
        if subschema.get("uniqueItems") and len({json.dumps(x, sort_keys=True) for x in instance}) != len(instance):
            errors.append(f"{path}: list contains duplicate items")
        if "items" in subschema:
            for idx, item in enumerate(instance):
                errors.extend(validate(root, subschema["items"], item, f"{path}[{idx}]"))

    if isinstance(instance, dict):
        for req in subschema.get("required", []):
            if req not in instance:
                errors.append(f"{path}: missing required key {req!r}")
        props = subschema.get("properties", {})
        pat_props = subschema.get("patternProperties", {})
        addl = subschema.get("additionalProperties", True)
        for key, val in instance.items():
            matched = False
            if key in props:
                matched = True
                errors.extend(validate(root, props[key], val, f"{path}.{key}"))
            for pat, pat_schema in pat_props.items():
                if re.search(_ecma_to_py(pat), key) is not None:
                    matched = True
                    errors.extend(validate(root, pat_schema, val, f"{path}.{key}"))
            if not matched:
                if addl is False:
                    errors.append(f"{path}: unexpected additional property {key!r}")
                elif isinstance(addl, dict):
                    errors.extend(validate(root, addl, val, f"{path}.{key}"))

    if "anyOf" in subschema:
        if not any(len(validate(root, branch, instance, path)) == 0 for branch in subschema["anyOf"]):
            errors.append(f"{path}: value did not match anyOf")

    if "oneOf" in subschema:
        matches = sum(1 for branch in subschema["oneOf"] if len(validate(root, branch, instance, path)) == 0)
        if matches != 1:
            errors.append(f"{path}: value matched {matches} branches of oneOf (expected 1)")

    if "not" in subschema:
        if len(validate(root, subschema["not"], instance, path)) == 0:
            errors.append(f"{path}: value matched forbidden 'not' schema")

    return errors
PY

# Test 16: Validate mux.schema.json [mux.apps.<id>] declarative external app launchers (valid & invalid cases)
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

schema = json.loads((repo_root / "schemas" / "v1" / "mux.schema.json").read_text(encoding="utf-8"))


# Structural invariants on mux.apps schema
mux_prop = schema.get("properties", {}).get("mux")
if not isinstance(mux_prop, dict) or mux_prop.get("additionalProperties") is not False:
    raise SystemExit("mux.schema.json: properties.mux must be an object with additionalProperties=false")
apps_ref = mux_prop.get("properties", {}).get("apps")
if not isinstance(apps_ref, dict):
    raise SystemExit("mux.schema.json: properties.mux.properties.apps is missing")

valid_cases = [
    ("minimal config without mux.apps", {"schema_version": 1}),
    (
        "minimal binary launcher",
        {
            "schema_version": 1,
            "mux": {
                "apps": {
                    "sample_tool": {
                        "title": "Sample Tool",
                        "command": "/usr/local/bin/sample-tool",
                    }
                }
            },
        },
    ),
    (
        "full .app bundle launcher with spaces and optional fields",
        {
            "schema_version": 1,
            "mux": {
                "apps": {
                    "beta_viewer": {
                        "title": "Beta Viewer",
                        "command": "/Applications/Beta Viewer.app",
                        "args": ["--profile", "compact"],
                        "bundle_id": "com.example.betaviewer",
                        "app_name": "Beta Viewer",
                        "folder": "Tools",
                        "dock": False,
                    }
                }
            },
        },
    ),
    (
        "home-relative binary and .app bundle launchers",
        {
            "schema_version": 1,
            "mux": {
                "apps": {
                    "alpha-tool": {
                        "title": "Alpha Tool",
                        "command": "~/bin/alpha-tool",
                        "args": ["--mode", "dock"],
                        "folder": "Companions",
                        "dock": True,
                    },
                    "a" + "b" * 47: {
                        "title": "My Tool",
                        "command": "~/Applications/My Tool.app",
                        "args": [],
                    },
                }
            },
        },
    ),
    (
        "valid [dispatch] defaults",
        {
            "schema_version": 1,
            "dispatch": {
                "default_host": "local",
                "default_agent": "claude",
                "helper_agent": "agy",
                "helper_model": "gemini-2.5-flash",
            },
        },
    ),
]

for label, doc in valid_cases:
    errs = validate(schema, schema, doc)
    if errs:
        raise SystemExit(f"expected valid case {label!r} to pass, got: {errs}")

# If Python 3.11+ tomllib is present, also round-trip a real [mux.apps.<id>] TOML snippet
try:
    import tomllib  # type: ignore[import-not-found]
except ImportError:
    tomllib = None

if tomllib is not None:
    toml_doc = tomllib.loads(
        """
schema_version = 1

[mux.apps.z_viewer]
title = "Beta Viewer"
command = "/Applications/Beta Viewer.app"
args = ["--profile", "compact"]
bundle_id = "com.example.betaviewer"
app_name = "Beta Viewer"
folder = "Tools"
dock = false

[dispatch]
default_host = "local"
default_agent = "claude"
helper_agent = "agy"
helper_model = "gemini-2.5-flash"
"""
    )
    errs = validate(schema, schema, toml_doc)
    if errs:
        raise SystemExit(f"expected parsed TOML [mux.apps.<id>] to pass, got: {errs}")

invalid_cases = [
    ("top-level apps rejected (must be [mux.apps.<id>])", {"schema_version": 1, "apps": {"demo": {"title": "Demo", "command": "/usr/bin/true"}}}),
    ("unknown key under mux", {"schema_version": 1, "mux": {"extra": {}}}),
    ("uppercase app id", {"schema_version": 1, "mux": {"apps": {"UpperCase": {"title": "Demo", "command": "/usr/bin/true"}}}}),
    ("leading-dash app id", {"schema_version": 1, "mux": {"apps": {"-bad": {"title": "Demo", "command": "/usr/bin/true"}}}}),
    ("dotted app id", {"schema_version": 1, "mux": {"apps": {"has.dot": {"title": "Demo", "command": "/usr/bin/true"}}}}),
    ("oversized 49-char app id", {"schema_version": 1, "mux": {"apps": {"a" * 49: {"title": "Demo", "command": "/usr/bin/true"}}}}),
    ("missing title", {"schema_version": 1, "mux": {"apps": {"demo": {"command": "/usr/bin/true"}}}}),
    ("missing command", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo"}}}}),
    ("unknown key in app entry", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "unknown_key": 1}}}}),
    ("blank title", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "   ", "command": "/usr/bin/true"}}}}),
    ("control char in title", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo\nNext", "command": "/usr/bin/true"}}}}),
    ("oversized title (>128)", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "t" * 129, "command": "/usr/bin/true"}}}}),
    ("relative command", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "bin/tool"}}}}),
    ("dot-relative command", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "./tool"}}}}),
    ("path traversal in command", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "~/bin/../tool"}}}}),
    ("shell metacharacter in command", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true;id"}}}}),
    ("spaces in non-.app command", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/tool --flag"}}}}),
    ("embedded flag in .app command", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/Applications/Tool -a.app"}}}}),
    ("empty .app stem", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/Applications/.app"}}}}),
    ("NUL byte in args", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "args": ["ok", "bad\x00arg"]}}}}),
    ("too many args (>64)", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "args": ["a"] * 65}}}}),
    ("oversized arg (>4096)", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "args": ["x" * 4097]}}}}),
    ("bundle_id starting with dash", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "bundle_id": "-com.example.tool"}}}}),
    ("bundle_id containing whitespace", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "bundle_id": "com.example tool"}}}}),
    ("bundle_id containing slash", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "bundle_id": "com.example/tool"}}}}),
    ("app_name starting with dash", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "app_name": "-Demo"}}}}),
    ("app_name blank", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "app_name": "   "}}}}),
    ("app_name containing shell metachar", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "app_name": "Demo;id"}}}}),
    ("folder blank", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "folder": "  "}}}}),
    ("folder >64 chars", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "folder": "f" * 65}}}}),
    ("dock non-boolean", {"schema_version": 1, "mux": {"apps": {"demo": {"title": "Demo", "command": "/usr/bin/true", "dock": "true"}}}}),
    ("unknown key under dispatch", {"schema_version": 1, "dispatch": {"extra": "x"}}),
    ("dispatch default_host starting with dash", {"schema_version": 1, "dispatch": {"default_host": "-bad"}}),
    ("dispatch default_host with space", {"schema_version": 1, "dispatch": {"default_host": "my host"}}),
    ("dispatch default_agent with traversal", {"schema_version": 1, "dispatch": {"default_agent": "../claude"}}),
    ("dispatch helper_agent with space", {"schema_version": 1, "dispatch": {"helper_agent": "claude --fast"}}),
    ("dispatch helper_model starting with dash", {"schema_version": 1, "dispatch": {"helper_model": "-bad-model"}}),
]

for label, doc in invalid_cases:
    errs = validate(schema, schema, doc)
    if not errs:
        raise SystemExit(f"expected invalid case {label!r} to fail, but it passed!")

speak_schema = json.loads((repo_root / "schemas" / "v1" / "speak.schema.json").read_text(encoding="utf-8"))
for label, doc in [
    ("speak mux_control_socket_enabled true", {"schema_version": 1, "mux_control_socket_enabled": True}),
    ("speak mux_control_socket_enabled false", {"schema_version": 1, "mux_control_socket_enabled": False}),
]:
    errs = validate(speak_schema, speak_schema, doc)
    if errs:
        raise SystemExit(f"expected valid speak case {label!r} to pass, got: {errs}")
for label, doc in [
    ("speak mux_control_socket_enabled non-bool", {"schema_version": 1, "mux_control_socket_enabled": "true"}),
    ("speak unknown top-level key", {"schema_version": 1, "unknown_key": True}),
]:
    errs = validate(speak_schema, speak_schema, doc)
    if not errs:
        raise SystemExit(f"expected invalid speak case {label!r} to fail, but it passed!")
PY
then
  pass "mux.schema.json ([mux.apps.<id>], [dispatch]) and speak.schema.json (mux_control_socket_enabled) validate fail-closed"
else
  fail "mux.schema.json / speak.schema.json validation test failed"
fi

# Test 17: Validate print.schema.json [mux_bridge] table (valid & invalid cases)
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

schema = json.loads((repo_root / "schemas" / "v1" / "print.schema.json").read_text(encoding="utf-8"))

# Structural invariants on mux_bridge schema
mux_bridge = schema.get("properties", {}).get("mux_bridge")
if not isinstance(mux_bridge, dict):
    raise SystemExit("print.schema.json: properties.mux_bridge is missing")
if mux_bridge.get("type") != "object" or mux_bridge.get("additionalProperties") is not False:
    raise SystemExit("print.schema.json: properties.mux_bridge must be an object with additionalProperties=false")
mb_props = mux_bridge.get("properties", {})
if mb_props.get("enabled", {}).get("default") is not False:
    raise SystemExit("print.schema.json: mux_bridge.enabled must default to false (fail-closed)")
if mb_props.get("mode", {}).get("enum") != ["per_printer", "fleet"]:
    raise SystemExit("print.schema.json: mux_bridge.mode enum must be ['per_printer', 'fleet']")

valid_cases = [
    ("omitted mux_bridge table", {"schema_version": 1}),
    ("empty mux_bridge table", {"schema_version": 1, "mux_bridge": {}}),
    (
        "full per_printer mux_bridge with home-relative socket_path containing spaces",
        {
            "schema_version": 1,
            "mux_bridge": {
                "enabled": True,
                "mode": "per_printer",
                "folder": "3D Print",
                "debounce_ms": 250,
                "reconnect_initial_ms": 1000,
                "reconnect_max_ms": 30000,
                "socket_path": "~/Library/Application Support/owo/mux/control.sock",
            },
        },
    ),
    (
        "fleet mode with absolute socket_path and boundary values",
        {
            "schema_version": 1,
            "mux_bridge": {
                "enabled": False,
                "mode": "fleet",
                "folder": "F" * 64,
                "debounce_ms": 0,
                "reconnect_initial_ms": 100,
                "reconnect_max_ms": 300000,
                "socket_path": "/var/run/owo/mux-control.sock",
            },
        },
    ),
]

for label, doc in valid_cases:
    errs = validate(schema, schema, doc)
    if errs:
        raise SystemExit(f"expected valid case {label!r} to pass, got: {errs}")

try:
    import tomllib  # type: ignore[import-not-found]
except ImportError:
    tomllib = None

if tomllib is not None:
    toml_doc = tomllib.loads(
        """
schema_version = 1

[mux_bridge]
enabled = false
mode = "per_printer"
folder = "3D Print"
debounce_ms = 250
reconnect_initial_ms = 1000
reconnect_max_ms = 30000
socket_path = "~/Library/Application Support/owo/mux/control.sock"
"""
    )
    errs = validate(schema, schema, toml_doc)
    if errs:
        raise SystemExit(f"expected parsed TOML [mux_bridge] to pass, got: {errs}")

invalid_cases = [
    ("unknown key under mux_bridge", {"schema_version": 1, "mux_bridge": {"extra": True}}),
    ("secret key under mux_bridge", {"schema_version": 1, "mux_bridge": {"token": "nope"}}),
    ("non-boolean enabled", {"schema_version": 1, "mux_bridge": {"enabled": "true"}}),
    ("invalid mode", {"schema_version": 1, "mux_bridge": {"mode": "single"}}),
    ("empty folder", {"schema_version": 1, "mux_bridge": {"folder": ""}}),
    ("blank folder", {"schema_version": 1, "mux_bridge": {"folder": "   "}}),
    ("unicode blank folder", {"schema_version": 1, "mux_bridge": {"folder": "\u00a0"}}),
    ("newline in folder", {"schema_version": 1, "mux_bridge": {"folder": "3D\nPrint"}}),
    ("trailing newline in folder", {"schema_version": 1, "mux_bridge": {"folder": "3D Print\n"}}),
    ("NUL control char in folder", {"schema_version": 1, "mux_bridge": {"folder": "3D\x00Print"}}),
    ("ESC control char in folder", {"schema_version": 1, "mux_bridge": {"folder": "3D\x1bPrint"}}),
    ("DEL control char in folder", {"schema_version": 1, "mux_bridge": {"folder": "\x7f"}}),
    ("folder >64 chars", {"schema_version": 1, "mux_bridge": {"folder": "f" * 65}}),
    ("negative debounce_ms", {"schema_version": 1, "mux_bridge": {"debounce_ms": -1}}),
    ("debounce_ms >10000", {"schema_version": 1, "mux_bridge": {"debounce_ms": 10001}}),
    ("boolean debounce_ms", {"schema_version": 1, "mux_bridge": {"debounce_ms": True}}),
    ("float debounce_ms", {"schema_version": 1, "mux_bridge": {"debounce_ms": 250.5}}),
    ("reconnect_initial_ms <100", {"schema_version": 1, "mux_bridge": {"reconnect_initial_ms": 99}}),
    ("reconnect_initial_ms >60000", {"schema_version": 1, "mux_bridge": {"reconnect_initial_ms": 60001}}),
    ("reconnect_max_ms <100", {"schema_version": 1, "mux_bridge": {"reconnect_max_ms": 99}}),
    ("reconnect_max_ms >300000", {"schema_version": 1, "mux_bridge": {"reconnect_max_ms": 300001}}),
    ("relative socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "owo/mux/control.sock"}}),
    ("dot-relative socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "./control.sock"}}),
    ("path traversal in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "~/Library/../control.sock"}}),
    ("trailing .. in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "/var/run/.."}}),
    ("home trailing .. in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "~/.."}}),
    ("double slash in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "/var//run/control.sock"}}),
    ("control char in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "/var/run/a\nb.sock"}}),
    ("trailing newline in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "/var/run/owo.sock\n"}}),
    ("NUL control char in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "/var/run/a\x00b.sock"}}),
    ("trailing whitespace in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "/var/run/owo.sock "}}),
    ("trailing slash in socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "/var/run/owo/"}}),
    ("bare root socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "/"}}),
    ("bare home socket_path", {"schema_version": 1, "mux_bridge": {"socket_path": "~/"}}),
    ("socket_path >512 chars", {"schema_version": 1, "mux_bridge": {"socket_path": "/" + "a" * 512}}),
]

for label, doc in invalid_cases:
    errs = validate(schema, schema, doc)
    if not errs:
        raise SystemExit(f"expected invalid case {label!r} to fail, but it passed!")
PY
then
  pass "print.schema.json validates valid [mux_bridge] configs and rejects all invalid cases fail-closed"
else
  fail "print.schema.json [mux_bridge] validation test failed"
fi

# Test 18: Validate macros.schema.json [macros]/[macros.actions] and confirm hardware.schema.json no longer owns [macros]
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

schema = json.loads((repo_root / "schemas" / "v1" / "macros.schema.json").read_text(encoding="utf-8"))

# Structural invariants on macros.schema.json ([macros] and [macros.actions])
root_props = schema.get("properties", {})
if "helper" in root_props:
    raise SystemExit("macros.schema.json: legacy top-level 'helper' property must not exist")
macros_prop = root_props.get("macros")
if not isinstance(macros_prop, dict):
    raise SystemExit("macros.schema.json: properties.macros is missing")
if macros_prop.get("type") != "object" or macros_prop.get("additionalProperties") is not False:
    raise SystemExit("macros.schema.json: properties.macros must be an object with additionalProperties=false")
macros_props = macros_prop.get("properties", {})
if "macros" in macros_props:
    raise SystemExit("macros.schema.json: nested macros.macros must not exist (use macros.actions)")
actions_prop = macros_props.get("actions")
if not isinstance(actions_prop, dict) or actions_prop.get("additionalProperties") is not False:
    raise SystemExit("macros.schema.json: properties.macros.properties.actions must be an object with additionalProperties=false")
if "OwO Helper" in schema.get("description", ""):
    raise SystemExit("macros.schema.json: description still references legacy 'OwO Helper'")

valid_cases = [
    ("omitted macros table", {"schema_version": 1}),
    ("empty macros table", {"schema_version": 1, "macros": {}}),
    (
        "full macros config with type, run, and script actions",
        {
            "schema_version": 1,
            "macros": {
                "enabled": True,
                "keypad_profile": "owo-pad",
                "hop_hotkey": "F13",
                "mux_probe_timeout_ms": 500,
                "fallback_terminals": ["ghostty", "iterm2"],
                "actions": {
                    "f16": {"label": "New Session", "script": "examples/new-agent-session.sh"},
                    "f17": {"label": "Ping", "type": "hello"},
                    "f18": {"label": "Status", "run": ["owo-mux", "ctl", "health"]},
                    "macro_1": {"type": "ok"},
                    "macro_8": {"run": ["true"]},
                },
            },
        },
    ),
]

for label, doc in valid_cases:
    errs = validate(schema, schema, doc)
    if errs:
        raise SystemExit(f"expected valid case {label!r} to pass, got: {errs}")

try:
    import tomllib  # type: ignore[import-not-found]
except ImportError:
    tomllib = None

if tomllib is not None:
    toml_doc = tomllib.loads(
        """
schema_version = 1

[macros]
enabled = true
keypad_profile = "owo-pad"
hop_hotkey = "F13"
mux_probe_timeout_ms = 500
fallback_terminals = ["ghostty", "iterm2"]

[macros.actions.f16]
label = "New Session"
script = "examples/new-agent-session.sh"

[macros.actions.f17]
label = "Ping"
type = "hello"

[macros.actions.f18]
label = "Health"
run = ["owo-mux", "ctl", "health"]
"""
    )
    errs = validate(schema, schema, toml_doc)
    if errs:
        raise SystemExit(f"expected parsed TOML [macros] / [macros.actions.*] to pass, got: {errs}")

invalid_cases = [
    ("legacy top-level [helper] rejected", {"schema_version": 1, "helper": {"enabled": True}}),
    ("nested [macros.macros] rejected", {"schema_version": 1, "macros": {"macros": {"f16": {"type": "hi"}}}}),
    ("unknown key under [macros]", {"schema_version": 1, "macros": {"extra": True}}),
    ("invalid keypad_profile", {"schema_version": 1, "macros": {"keypad_profile": "unknown"}}),
    ("duplicate fallback_terminals", {"schema_version": 1, "macros": {"fallback_terminals": ["ghostty", "ghostty"]}}),
    ("invalid action slot f15", {"schema_version": 1, "macros": {"actions": {"f15": {"type": "hi"}}}}),
    ("invalid action slot macro_9", {"schema_version": 1, "macros": {"actions": {"macro_9": {"type": "hi"}}}}),
    ("action specifying both type and run violates oneOf", {"schema_version": 1, "macros": {"actions": {"f16": {"type": "hi", "run": ["echo"]}}}}),
    ("action specifying neither type, run, nor script violates oneOf", {"schema_version": 1, "macros": {"actions": {"f16": {"label": "Empty"}}}}),
    ("unknown key inside macroAction rejected fail-closed", {"schema_version": 1, "macros": {"actions": {"f16": {"type": "hi", "extra": 1}}}}),
]

for label, doc in invalid_cases:
    errs = validate(schema, schema, doc)
    if not errs:
        raise SystemExit(f"expected invalid case {label!r} to fail, but it passed!")

# Verify hardware.schema.json no longer owns [macros] or macroAction and rejects [macros] fail-closed
hw_schema = json.loads((repo_root / "schemas" / "v1" / "hardware.schema.json").read_text(encoding="utf-8"))
hw_props = hw_schema.get("properties", {})
if "macros" in hw_props:
    raise SystemExit("hardware.schema.json: properties.macros must be migrated to macros.schema.json")
if "helper" in hw_props:
    raise SystemExit("hardware.schema.json: legacy properties.helper must not exist")
if "macroAction" in hw_schema.get("$defs", {}):
    raise SystemExit("hardware.schema.json: $defs.macroAction must be migrated to macros.schema.json")
if "OwO Macros" in hw_schema.get("description", ""):
    raise SystemExit("hardware.schema.json: description must not claim ownership of OwO Macros")

hw_valid = {
    "schema_version": 1,
    "terminal": {"enabled": True, "usb_vid": "0x303A", "rgb_current_cap_ma": 180},
    "pad": {"enabled": True, "usb_vid": "0x1209", "rgb_brightness_cap": 85},
}
errs = validate(hw_schema, hw_schema, hw_valid)
if errs:
    raise SystemExit(f"hardware.schema.json: expected valid terminal/pad config to pass, got: {errs}")

for label, doc in [
    ("hardware.schema.json rejects migrated [macros]", {"schema_version": 1, "macros": {"enabled": True}}),
    ("hardware.schema.json rejects legacy [helper]", {"schema_version": 1, "helper": {"enabled": True}}),
]:
    errs = validate(hw_schema, hw_schema, doc)
    if not errs:
        raise SystemExit(f"expected {label!r} to fail, but it passed!")
PY
then
  pass "macros.schema.json validates [macros] / [macros.actions] and hardware.schema.json no longer owns [macros]"
else
  fail "macros.schema.json / hardware.schema.json split validation test failed"
fi

# Test 19: Validate maker.schema.json (local-only ADR-0014 MCAD/ECAD/Blender/DFM) fail-closed
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

schema = json.loads((repo_root / "schemas" / "v1" / "maker.schema.json").read_text(encoding="utf-8"))

root_props = schema.get("properties", {})
if root_props.get("local_only", {}).get("const") is not True:
    raise SystemExit("maker.schema.json: properties.local_only must be const true")
if root_props.get("dfm", {}).get("properties", {}).get("allow_cloud_upload", {}).get("const") is not False:
    raise SystemExit("maker.schema.json: properties.dfm.properties.allow_cloud_upload must be const false")

valid_cases = [
    ("minimal maker config", {"schema_version": 1}),
    (
        "full local-only ADR-0014 maker config",
        {
            "schema_version": 1,
            "local_only": True,
            "control_socket_path": "~/Library/Application Support/owo/maker/control.sock",
            "mcad": {"enabled": True, "engine": "build123d"},
            "ecad": {"enabled": True, "engine": "kicad"},
            "blender": {"enabled": True, "metal_gpu": True},
            "dfm": {"enabled": True, "allow_cloud_upload": False},
        },
    ),
]

for label, doc in valid_cases:
    errs = validate(schema, schema, doc)
    if errs:
        raise SystemExit(f"expected valid case {label!r} to pass, got: {errs}")

try:
    import tomllib  # type: ignore[import-not-found]
except ImportError:
    tomllib = None

if tomllib is not None:
    toml_doc = tomllib.loads(
        """
schema_version = 1
local_only = true

[mcad]
enabled = true
engine = "build123d"

[ecad]
enabled = true
engine = "kicad"

[blender]
enabled = true
metal_gpu = true

[dfm]
enabled = true
allow_cloud_upload = false
"""
    )
    errs = validate(schema, schema, toml_doc)
    if errs:
        raise SystemExit(f"expected parsed TOML maker config to pass, got: {errs}")

invalid_cases = [
    ("local_only=false rejected", {"schema_version": 1, "local_only": False}),
    ("dfm.allow_cloud_upload=true rejected", {"schema_version": 1, "dfm": {"allow_cloud_upload": True}}),
    ("proprietary mcad engine fusion360 rejected", {"schema_version": 1, "mcad": {"engine": "fusion360"}}),
    ("proprietary ecad engine eagle rejected", {"schema_version": 1, "ecad": {"engine": "eagle"}}),
    ("unknown top-level key rejected", {"schema_version": 1, "cloud_api_key": "nope"}),
    ("unknown mcad key rejected", {"schema_version": 1, "mcad": {"extra": True}}),
    ("home dot-dot socket rejected", {"schema_version": 1, "control_socket_path": "~/.."}),
    ("root dot-dot socket rejected", {"schema_version": 1, "control_socket_path": "/.."}),
    ("home traversal socket rejected", {"schema_version": 1, "control_socket_path": "~/../etc/passwd"}),
    ("root traversal socket rejected", {"schema_version": 1, "control_socket_path": "/../etc/passwd"}),
    ("nested traversal socket rejected", {"schema_version": 1, "control_socket_path": "~/Library/../control.sock"}),
    ("relative socket rejected", {"schema_version": 1, "control_socket_path": "owo/maker/control.sock"}),
    ("double slash socket rejected", {"schema_version": 1, "control_socket_path": "/var//maker.sock"}),
    ("trailing slash socket rejected", {"schema_version": 1, "control_socket_path": "/var/run/maker/"}),
    ("bare root socket rejected", {"schema_version": 1, "control_socket_path": "/"}),
    ("bare home socket rejected", {"schema_version": 1, "control_socket_path": "~/"}),
]

for label, doc in invalid_cases:
    errs = validate(schema, schema, doc)
    if not errs:
        raise SystemExit(f"expected invalid case {label!r} to fail, but it passed!")
PY
then
  pass "maker.schema.json validates local-only ADR-0014 MCAD/ECAD/Blender/DFM configs fail-closed"
else
  fail "maker.schema.json validation test failed"
fi

# Test 20: Validate component-manifest.schema.json, open-world mcp-policy.schema.json, and owo.schema.json [updates]
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

schemas_dir = repo_root / "schemas" / "v1"

# 1. component-manifest.schema.json
cm_schema = json.loads((schemas_dir / "component-manifest.schema.json").read_text(encoding="utf-8"))
cm_valid = [
    (
        "minimal required component manifest (default_policy_tier omitted -> allow)",
        {
            "schema_version": 1,
            "service_id": "synth",
            "display_name": "OwO Synth",
            "binary_path": "libexec/owo-synthd",
            "purge_metadata": {"runtime_dir": "synth"},
        },
    ),
    (
        "full .app cask component manifest",
        {
            "schema_version": 1,
            "service_id": "speak",
            "display_name": "OwO Speak",
            "binary_path": "Contents/MacOS/OwO Speak",
            "direct_socket": "~/Library/Application Support/owo/speak/control.sock",
            "config_file": "speak.toml",
            "config_schema_path": "Contents/Resources/speak.schema.json",
            "ui_surface": {
                "surface": "speak",
                "title": "OwO Speak",
                "description": "Local encrypted dictation and meeting transcription.",
                "bundle_dir": "Contents/Resources/ui",
                "icon": "owo-speak",
            },
            "default_policy_tier": "allow",
            "purge_metadata": {
                "runtime_dir": "speak",
                "bundle_id": "dev.constdecimalserrno.owo-speak",
                "keychain_service": "dev.constdecimalserrno.owo-speak.vault",
                "tcc_reset": True,
            },
            "cold_start": {
                "kind": "app_bundle",
                "label": "dev.constdecimalserrno.owo-speak",
            },
        },
    ),
    (
        "libexec formula with launchd cold_start",
        {
            "schema_version": 1,
            "service_id": "hardware",
            "display_name": "OwO Hardware",
            "binary_path": "libexec/owo-hw-broker",
            "direct_socket": "~/Library/Application Support/owo/hardware/broker.sock",
            "config_file": "hardware.toml",
            "config_schema_path": "share/owo/schemas/hardware.schema.json",
            "default_policy_tier": "allow",
            "purge_metadata": {
                "runtime_dir": "hardware",
                "tcc_reset": False,
            },
            "cold_start": {
                "kind": "launchd",
                "label": "dev.constdecimalserrno.owo-hw-broker",
            },
        },
    ),
    (
        "engine manifest with scoped WASM CSP opt-in and Mux Metal Stage",
        {
            "schema_version": 1,
            "service_id": "engine",
            "display_name": "OwO Engine",
            "binary_path": "libexec/owo-engined",
            "direct_socket": "~/Library/Application Support/owo/engine/control.sock",
            "config_file": "engine.toml",
            "config_schema_path": "share/owo/schemas/engine.schema.json",
            "ui_surface": {
                "surface": "engine",
                "title": "OwO Engine",
                "description": "Deterministic low-poly 3D game engine and authoring editor.",
                "bundle_dir": "share/owo/ui/engine",
                "icon": "owo-engine",
            },
            "csp_opt_in": ["wasm-unsafe-eval"],
            "supports_mux_metal_stage": True,
            "default_policy_tier": "read-only",
            "purge_metadata": {
                "runtime_dir": "engine",
                "tcc_reset": False,
            },
            "cold_start": {
                "kind": "libexec",
            },
        },
    ),
    (
        "explicit empty csp_opt_in and false supports_mux_metal_stage",
        {
            "schema_version": 1,
            "service_id": "synth",
            "display_name": "OwO Synth",
            "binary_path": "libexec/owo-synthd",
            "csp_opt_in": [],
            "supports_mux_metal_stage": False,
            "default_policy_tier": "deny",
            "purge_metadata": {"runtime_dir": "synth"},
        },
    ),
]
for label, doc in cm_valid:
    errs = validate(cm_schema, cm_schema, doc)
    if errs:
        raise SystemExit(f"component-manifest valid case {label!r} failed: {errs}")

cm_base = cm_valid[0][1]
cm_invalid = [
    ("wrong schema_version", {**cm_base, "schema_version": 2}),
    ("missing purge_metadata", {k: v for k, v in cm_base.items() if k != "purge_metadata"}),
    ("unknown top-level property", {**cm_base, "extra": True}),
    ("uppercase service_id", {**cm_base, "service_id": "Synth"}),
    ("leading-dash service_id", {**cm_base, "service_id": "-synth"}),
    ("binary_path traversal", {**cm_base, "binary_path": "../bin/evil"}),
    ("binary_path nested traversal", {**cm_base, "binary_path": "libexec/../evil"}),
    ("direct_socket traversal", {**cm_base, "direct_socket": "~/../evil.sock"}),
    ("direct_socket >103 bytes", {**cm_base, "direct_socket": "/" + "a" * 103}),
    ("config_file not .toml", {**cm_base, "config_file": "synth.json"}),
    ("config_file uppercase", {**cm_base, "config_file": "Synth.toml"}),
    ("config_schema_path traversal", {**cm_base, "config_schema_path": "schemas/../../etc/passwd"}),
    ("ui_surface missing bundle_dir", {**cm_base, "ui_surface": {"surface": "synth", "title": "Synth", "description": "Desc"}}),
    ("ui_surface bundle_dir traversal", {**cm_base, "ui_surface": {"surface": "synth", "title": "Synth", "description": "Desc", "bundle_dir": "ui/../secret"}}),
    ("ui_surface unknown property", {**cm_base, "ui_surface": {"surface": "synth", "title": "Synth", "description": "Desc", "bundle_dir": "ui", "extra": 1}}),
    ("invalid default_policy_tier", {**cm_base, "default_policy_tier": "admin"}),
    ("legacy off default_policy_tier rejected", {**cm_base, "default_policy_tier": "off"}),
    ("purge_metadata traversal runtime_dir", {**cm_base, "purge_metadata": {"runtime_dir": "../other"}}),
    ("purge_metadata unknown property", {**cm_base, "purge_metadata": {"runtime_dir": "synth", "extra": 1}}),
    ("cold_start invalid kind", {**cm_base, "cold_start": {"kind": "shell"}}),
    ("cold_start unknown property", {**cm_base, "cold_start": {"kind": "libexec", "extra": 1}}),
    ("csp_opt_in unsafe-eval banned", {**cm_base, "csp_opt_in": ["unsafe-eval"]}),
    ("csp_opt_in unsafe-inline banned", {**cm_base, "csp_opt_in": ["unsafe-inline"]}),
    ("csp_opt_in quoted unsafe-eval banned", {**cm_base, "csp_opt_in": ["'unsafe-eval'"]}),
    ("csp_opt_in whitespace-padded unsafe-eval banned", {**cm_base, "csp_opt_in": [" 'unsafe-eval' "]}),
    ("csp_opt_in mixed-case token banned", {**cm_base, "csp_opt_in": ["Wasm-Unsafe-Eval"]}),
    ("csp_opt_in wildcard banned", {**cm_base, "csp_opt_in": ["*"]}),
    ("csp_opt_in duplicate entries banned", {**cm_base, "csp_opt_in": ["wasm-unsafe-eval", "wasm-unsafe-eval"]}),
    ("csp_opt_in non-array string banned", {**cm_base, "csp_opt_in": "wasm-unsafe-eval"}),
    ("csp_opt_in non-string item banned", {**cm_base, "csp_opt_in": [123]}),
    ("supports_mux_metal_stage string banned", {**cm_base, "supports_mux_metal_stage": "true"}),
    ("supports_mux_metal_stage int banned", {**cm_base, "supports_mux_metal_stage": 1}),
]
for label, doc in cm_invalid:
    errs = validate(cm_schema, cm_schema, doc)
    if not errs:
        raise SystemExit(f"component-manifest invalid case {label!r} unexpectedly passed!")

# 2. mcp-policy.schema.json (Start-Free Default 'allow' + open-world opt-in permissions)
mcp_schema = json.loads((schemas_dir / "mcp-policy.schema.json").read_text(encoding="utf-8"))
mcp_valid = [
    (
        "minimal start-free policy (default_action omitted -> allow)",
        {"schema_version": 1},
    ),
    (
        "explicit default_action=allow with opt-in per-service, per-action, and hardening knobs",
        {
            "schema_version": 1,
            "default_action": "allow",
            "fail_closed_on_invalid": True,
            "immutable_via_mcp": True,
            "services": {
                "print": {
                    "mode": "allow",
                    "actions": {
                        "start_print": "prompt-user",
                        "send_gcode": "deny",
                    },
                },
                "mux": {
                    "mode": "allow",
                    "deny_pty_descendants": True,
                },
                "speak": {
                    "mode": "prompt-user",
                    "require_touch_id": True,
                },
                "room": {
                    "mode": "read-only",
                    "actions": {
                        "start": "prompt-user",
                        "stop": "allow",
                    },
                },
                "synth": {
                    "mode": "read-only",
                },
                "engine": {},
            },
            "actions": {
                "owo_print_send_gcode": "deny",
                "owo_control_apply_update": "prompt-user",
                "owo_pixel_doc_inspect": "allow",
            },
            "profiles": {
                "dev": {
                    "description": "OwO Dev profile",
                    "services": {
                        "print": "prompt-user",
                        "room": "allow",
                        "synth": "read-only",
                    },
                    "actions": {
                        "owo_room_admit_peer": "prompt-user",
                    },
                    "tool_allowlist": ["owo_room_status", "owo_room_stop"],
                    "tool_denylist": ["owo_print_send_gcode"],
                },
                "engine": {
                    "description": "OwO Engine local authoring + headless sim profile",
                    "services": {
                        "engine": "allow",
                        "pixel": "allow",
                        "maker": "read-only",
                    },
                    "tool_allowlist": ["owo_engine_scene_query", "owo_engine_sim_run"],
                },
            },
        },
    ),
]
for label, doc in mcp_valid:
    errs = validate(mcp_schema, mcp_schema, doc)
    if errs:
        raise SystemExit(f"mcp-policy valid case {label!r} failed: {errs}")

mcp_invalid = [
    (
        "fail_closed_on_invalid=false rejected (Pillar 2 invariant)",
        {"schema_version": 1, "fail_closed_on_invalid": False},
    ),
    (
        "legacy default_action='off' rejected",
        {"schema_version": 1, "default_action": "off"},
    ),
    (
        "unknown top-level key rejected",
        {"schema_version": 1, "unknown_top": True},
    ),
    (
        "invalid extra property on service (print)",
        {"schema_version": 1, "services": {"print": {"mode": "prompt-user", "bogus_extra": True}}},
    ),
    (
        "removed hardcoded const lock rejected on print",
        {"schema_version": 1, "services": {"print": {"mode": "prompt-user", "allow_unapproved_gcode": False}}},
    ),
    (
        "removed hardcoded const lock rejected on room",
        {"schema_version": 1, "services": {"room": {"mode": "read-only", "allow_unapproved_start_room": False}}},
    ),
    (
        "drop-in service invalid mode",
        {"schema_version": 1, "services": {"synth": {"mode": "root"}}},
    ),
    (
        "legacy off mode rejected on service",
        {"schema_version": 1, "services": {"speak": {"mode": "off"}}},
    ),
    (
        "invalid uppercase service key in services",
        {"schema_version": 1, "services": {"BadService": {"mode": "deny"}}},
    ),
    (
        "traversal service key in services",
        {"schema_version": 1, "services": {"../etc": {"mode": "deny"}}},
    ),
    (
        "invalid service action key (uppercase)",
        {"schema_version": 1, "services": {"print": {"actions": {"StartPrint": "deny"}}}},
    ),
    (
        "invalid service action decision ('read-only' is serviceTier, not actionDecision)",
        {"schema_version": 1, "services": {"print": {"actions": {"start_print": "read-only"}}}},
    ),
    (
        "invalid top-level action key (missing owo_ prefix)",
        {"schema_version": 1, "actions": {"print_start": "deny"}},
    ),
    (
        "invalid top-level action decision",
        {"schema_version": 1, "actions": {"owo_print_start": "off"}},
    ),
    (
        "invalid service key in profiles.*.services",
        {"schema_version": 1, "profiles": {"dev": {"services": {"BadService": "deny"}}}},
    ),
    (
        "invalid policy tier in profiles.*.services",
        {"schema_version": 1, "profiles": {"dev": {"services": {"synth": "root"}}}},
    ),
    (
        "unknown property in profiles.engine",
        {"schema_version": 1, "profiles": {"engine": {"services": {"engine": "read-only"}, "unknown_flag": True}}},
    ),
    (
        "oversized tool_allowlist (> 128 items) rejected",
        {
            "schema_version": 1,
            "profiles": {
                "dev": {
                    "tool_allowlist": [f"owo_mux_tool_{i}" for i in range(129)],
                }
            },
        },
    ),
]
for label, doc in mcp_invalid:
    errs = validate(mcp_schema, mcp_schema, doc)
    if not errs:
        raise SystemExit(f"mcp-policy invalid case {label!r} unexpectedly passed!")

# 3. owo.schema.json [updates]
owo_schema = json.loads((schemas_dir / "owo.schema.json").read_text(encoding="utf-8"))
updates_def = owo_schema.get("$defs", {}).get("updates", {})
if updates_def.get("additionalProperties") is not False:
    raise SystemExit("owo.schema.json: $defs.updates must set additionalProperties=false")
if updates_def.get("properties", {}).get("auto_check", {}).get("default") is not False:
    raise SystemExit("owo.schema.json: $defs.updates.properties.auto_check must default to false")
if updates_def.get("properties", {}).get("auto_apply", {}).get("default") is not False:
    raise SystemExit("owo.schema.json: $defs.updates.properties.auto_apply must default to false")

for label, doc in [
    ("omitted updates", {"schema_version": 1}),
    ("empty updates", {"schema_version": 1, "updates": {}}),
    ("explicit updates defaults", {"schema_version": 1, "updates": {"auto_check": False, "auto_apply": False}}),
    ("updates auto_check enabled", {"schema_version": 1, "updates": {"auto_check": True, "auto_apply": False}}),
]:
    errs = validate(owo_schema, owo_schema, doc)
    if errs:
        raise SystemExit(f"owo.schema.json valid case {label!r} failed: {errs}")

for label, doc in [
    ("unknown key under updates", {"schema_version": 1, "updates": {"channel": "beta"}}),
    ("non-boolean auto_check", {"schema_version": 1, "updates": {"auto_check": "false"}}),
    ("non-boolean auto_apply", {"schema_version": 1, "updates": {"auto_apply": 1}}),
]:
    errs = validate(owo_schema, owo_schema, doc)
    if not errs:
        raise SystemExit(f"owo.schema.json invalid case {label!r} unexpectedly passed!")
PY
then
  pass "component-manifest.schema.json, open-world mcp-policy.schema.json, and owo.schema.json [updates] validate fail-closed"
else
  fail "component-manifest / mcp-policy / owo [updates] schema validation test failed"
fi

if python3 - "$REPO_ROOT" <<'PY'
import json
import pathlib
import re
import sys

repo_root = pathlib.Path(sys.argv[1])
fonts_dir = repo_root / "ui-kit" / "fonts"
woff2_files = sorted(fonts_dir.glob("*.woff2"))
if [p.name for p in woff2_files] != ["sub-JetBrainsMono-400.woff2", "sub-SpaceGrotesk-700.woff2"]:
    raise SystemExit(f"unexpected woff2 files: {[p.name for p in woff2_files]}")
total_woff2 = sum(p.stat().st_size for p in woff2_files)
if total_woff2 >= 30720:
    raise SystemExit(f"ui-kit woff2 payload exceeds 30 KiB budget: {total_woff2} B")

for license_name in ("OFL-SpaceGrotesk.txt", "OFL-JetBrainsMono.txt"):
    if not (fonts_dir / license_name).is_file():
        raise SystemExit(f"missing font license: {license_name}")

# Zero external CDN or HTTP(S) URLs in themes/ or ui-kit/ runtime files
for rel in ("themes/themes.json", "themes/themes.css", "ui-kit/owo-ui.css", "ui-kit/owo-ui.js"):
    text = (repo_root / rel).read_text(encoding="utf-8")
    if re.search(r"https?://|url\(\s*['\"]?//|@import\s+['\"]?//", text, re.IGNORECASE):
        raise SystemExit(f"disallowed external URL found in {rel}")
PY
then
  pass "real ui-kit/fonts/*.woff2 stay <30 KiB with OFL notices and zero external URLs in themes/ or ui-kit/"
else
  fail "real ui-kit/ & themes/ budget / zero-external-URL validation failed"
fi

if python3 "${REPO_ROOT}/scripts/check-themes.py" --repo-root "$REPO_ROOT" --check; then
  pass "scripts/check-themes.py verifies all 9 themes, themes.css parity, and owo.schema.json enum parity"
else
  fail "scripts/check-themes.py validation failed"
fi

# Test 21: Validate OwO Engine product doc, Charter/Catalog/Trademark registration, markdown links, and owo-gaming retirement
if python3 - "$REPO_ROOT" <<'PY'
import pathlib
import re
import sys

repo_root = pathlib.Path(sys.argv[1])

# 1. products/owo-engine.md required sections and core contracts
engine_doc_path = repo_root / "products" / "owo-engine.md"
if not engine_doc_path.is_file():
    raise SystemExit("missing products/owo-engine.md")
engine_doc = engine_doc_path.read_text(encoding="utf-8")

required_headings = [
    "# Product Design Document: OwO Engine",
    "## 1. Product Description",
    "## 2. Canonical Identity",
    "## 3. Workspace & 9-Crate Architecture",
    "## 4. Deterministic Simulation, PS1/N64 Budgets & Progressive Streaming",
    "## 5. 3-Layer Cake Rhai Scripting & 3-Surface Parity",
    "## 6. 4-Tier Testing Contract (RULE-030) & SxS 4-Biome Dogfood Title",
    "## 7. Security-to-a-Fault Threat Model & Invariants",
    "## 8. Interfaces & Integration Points",
]
for heading in required_headings:
    if heading not in engine_doc:
        raise SystemExit(f"products/owo-engine.md: missing required heading {heading!r}")

required_terms = [
    "OwO-Workshop/owo-engine",
    "owo-engine-math",
    "owo-engine-sim",
    "owo-engine-script",
    "owo-engine-asset",
    "owo-engine-render",
    "owo-engine-audio",
    "owo-engine-editor-ir",
    "owo-engine-daemon",
    "owo-engine-web",
    "i128",
    "I48F16",
    "core.lpak",
    "chunk_<blake3>.lpak",
    "wasm32-unknown-unknown",
    "no_float",
    "owo_engine_",
    "owo_engine_play_",
    "Red-Rock Canyon",
    "Desert Dunes",
    "Alpine Mud & Forest",
    "Glacier Ridge",
]
for term in required_terms:
    if term not in engine_doc:
        raise SystemExit(f"products/owo-engine.md: missing required contract term {term!r}")

# 2. CHARTER.md registration (§1 owo_engine_*, §2 host + wasm32-unknown-unknown, §3 Layer 2 OwO-Workshop/owo-engine)
charter = (repo_root / "CHARTER.md").read_text(encoding="utf-8")
for needle in ("owo_engine_*", "aarch64-apple-darwin", "wasm32-unknown-unknown", "OwO-Workshop/owo-engine", "libexec/owo-engined"):
    if needle not in charter:
        raise SystemExit(f"CHARTER.md: missing OwO Engine registration term {needle!r}")

# 3. products/README.md, README.md, and BRAND-KIT.md registration
for rel in ("products/README.md", "README.md", "BRAND-KIT.md"):
    text = (repo_root / rel).read_text(encoding="utf-8")
    for needle in ("OwO Engine", "OwO-Workshop/owo-engine"):
        if needle not in text:
            raise SystemExit(f"{rel}: missing OwO Engine registration {needle!r}")

# 4. TRADEMARK.md and templates/TRADEMARK.md parity + OwO Engine mark + owo-gaming retirement
tm_root = (repo_root / "TRADEMARK.md").read_text(encoding="utf-8")
tm_tpl = (repo_root / "templates" / "TRADEMARK.md").read_text(encoding="utf-8")
if tm_root != tm_tpl:
    raise SystemExit("TRADEMARK.md and templates/TRADEMARK.md must be byte-identical")
for needle in ("OwO Engine", "owo-gaming"):
    if needle not in tm_root:
        raise SystemExit(f"TRADEMARK.md: missing required term {needle!r}")

# 5. No stale active owo-gaming references outside explicit retired/historical notes
retired_ctx = re.compile(r"retir|replac|histor|supersed|never|do not|avoid|former", re.IGNORECASE)
for rel in (
    "CHARTER.md",
    "README.md",
    "BRAND-KIT.md",
    "TRADEMARK.md",
    "templates/TRADEMARK.md",
    "products/README.md",
    "products/owo-engine.md",
):
    for lineno, line in enumerate((repo_root / rel).read_text(encoding="utf-8").splitlines(), 1):
        if re.search(r"owo[- ]gaming", line, re.IGNORECASE):
            if not retired_ctx.search(line):
                raise SystemExit(f"{rel}:{lineno}: active/non-retired owo-gaming reference: {line.strip()!r}")

# 6. Validate local relative markdown links in updated docs
link_re = re.compile(r"\[[^\]]+\]\(([^)#]+)(?:#[^)]*)?\)")
for rel in ("CHARTER.md", "README.md", "products/README.md", "products/owo-engine.md"):
    doc_path = repo_root / rel
    text = doc_path.read_text(encoding="utf-8")
    for match in link_re.finditer(text):
        target = match.group(1).strip()
        if not target or target.startswith(("http://", "https://", "mailto:")):
            continue
        resolved = (doc_path.parent / target).resolve()
        if not resolved.exists():
            raise SystemExit(f"{rel}: broken relative link target {target!r} -> {resolved}")
PY
then
  pass "OwO Engine product doc, Charter/Catalog/Trademark registration, markdown links, and owo-gaming retirement pass"
else
  fail "OwO Engine registration / trademark / markdown link validation failed"
fi

# Test 22: Validate engine.schema.json (local-only Zone B1, safe paths, bounded sim/render/blender/telemetry) fail-closed
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

schema = json.loads((repo_root / "schemas" / "v1" / "engine.schema.json").read_text(encoding="utf-8"))

root_props = schema.get("properties", {})
if root_props.get("local_only", {}).get("const") is not True:
    raise SystemExit("engine.schema.json: properties.local_only must be const true")
if root_props.get("telemetry", {}).get("properties", {}).get("local_only", {}).get("const") is not True:
    raise SystemExit("engine.schema.json: properties.telemetry.properties.local_only must be const true")
if root_props.get("telemetry", {}).get("properties", {}).get("enabled", {}).get("default") is not False:
    raise SystemExit("engine.schema.json: properties.telemetry.properties.enabled must default to false")
for section in ("sim", "render", "blender", "telemetry"):
    sec = root_props.get(section)
    if not isinstance(sec, dict) or sec.get("type") != "object" or sec.get("additionalProperties") is not False:
        raise SystemExit(f"engine.schema.json: properties.{section} must be an object with additionalProperties=false")

valid_cases = [
    ("minimal engine config", {"schema_version": 1}),
    (
        "full local-only Zone B1 engine config",
        {
            "schema_version": 1,
            "local_only": True,
            "control_socket_path": "~/Library/Application Support/owo/engine/control.sock",
            "sim": {
                "tick_rate_hz": 60,
                "max_entities": 4096,
                "snapshot_ring_len": 300,
                "rhai_max_operations": 50000,
                "rhai_max_call_depth": 16,
            },
            "render": {
                "target_fps": 120,
                "internal_width": 640,
                "internal_height": 360,
                "max_visible_tris": 30000,
                "vertex_snap": True,
                "bayer_dither": True,
                "stream_cache_mb": 128,
                "frame_decode_budget_ms": 2,
            },
            "blender": {
                "enabled": True,
                "metal_gpu": True,
                "binary_path": "/Applications/Blender.app/Contents/MacOS/Blender",
                "timeout_secs": 120,
            },
            "telemetry": {
                "enabled": False,
                "local_only": True,
                "jsonl_path": "~/Library/Application Support/owo/engine/telemetry.jsonl",
                "max_file_mb": 32,
                "flush_interval_ms": 1000,
            },
        },
    ),
    (
        "lower boundary values",
        {
            "schema_version": 1,
            "local_only": True,
            "control_socket_path": "/a",
            "sim": {
                "tick_rate_hz": 15,
                "max_entities": 64,
                "snapshot_ring_len": 1,
                "rhai_max_operations": 1000,
                "rhai_max_call_depth": 4,
            },
            "render": {
                "target_fps": 30,
                "internal_width": 160,
                "internal_height": 120,
                "max_visible_tris": 1000,
                "vertex_snap": False,
                "bayer_dither": False,
                "stream_cache_mb": 16,
                "frame_decode_budget_ms": 1,
            },
            "blender": {
                "enabled": False,
                "metal_gpu": False,
                "binary_path": "~/bin/blender",
                "timeout_secs": 5,
            },
            "telemetry": {
                "enabled": True,
                "local_only": True,
                "jsonl_path": "/var/log/owo-engine.jsonl",
                "max_file_mb": 1,
                "flush_interval_ms": 100,
            },
        },
    ),
    (
        "upper boundary values",
        {
            "schema_version": 1,
            "local_only": True,
            "control_socket_path": "/" + "a" * 511,
            "sim": {
                "tick_rate_hz": 240,
                "max_entities": 65536,
                "snapshot_ring_len": 3600,
                "rhai_max_operations": 1000000,
                "rhai_max_call_depth": 64,
            },
            "render": {
                "target_fps": 240,
                "internal_width": 1920,
                "internal_height": 1080,
                "max_visible_tris": 60000,
                "vertex_snap": True,
                "bayer_dither": True,
                "stream_cache_mb": 512,
                "frame_decode_budget_ms": 8,
            },
            "blender": {
                "enabled": True,
                "metal_gpu": True,
                "timeout_secs": 600,
            },
            "telemetry": {
                "enabled": False,
                "local_only": True,
                "max_file_mb": 256,
                "flush_interval_ms": 60000,
            },
        },
    ),
]

for label, doc in valid_cases:
    errs = validate(schema, schema, doc)
    if errs:
        raise SystemExit(f"expected valid engine case {label!r} to pass, got: {errs}")

try:
    import tomllib  # type: ignore[import-not-found]
except ImportError:
    tomllib = None

if tomllib is not None:
    for label, toml_src in [
        ("minimal TOML", "schema_version = 1\n"),
        (
            "full TOML",
            """
schema_version = 1
local_only = true
control_socket_path = "~/Library/Application Support/owo/engine/control.sock"

[sim]
tick_rate_hz = 60
max_entities = 4096
snapshot_ring_len = 300
rhai_max_operations = 50000
rhai_max_call_depth = 16

[render]
target_fps = 120
internal_width = 640
internal_height = 360
max_visible_tris = 30000
vertex_snap = true
bayer_dither = true
stream_cache_mb = 128
frame_decode_budget_ms = 2

[blender]
enabled = true
metal_gpu = true
binary_path = "/Applications/Blender.app/Contents/MacOS/Blender"
timeout_secs = 120

[telemetry]
enabled = false
local_only = true
jsonl_path = "~/Library/Application Support/owo/engine/telemetry.jsonl"
max_file_mb = 32
flush_interval_ms = 1000
""",
        ),
    ]:
        toml_doc = tomllib.loads(toml_src)
        errs = validate(schema, schema, toml_doc)
        if errs:
            raise SystemExit(f"expected parsed {label} engine config to pass, got: {errs}")

invalid_cases = [
    ("missing schema_version", {}),
    ("schema_version=2 rejected", {"schema_version": 2}),
    ("schema_version boolean rejected", {"schema_version": True}),
    ("local_only=false rejected", {"schema_version": 1, "local_only": False}),
    ("telemetry.local_only=false rejected", {"schema_version": 1, "telemetry": {"local_only": False}}),
    ("unknown top-level property rejected", {"schema_version": 1, "cloud_sync": True}),
    ("unknown sim property rejected", {"schema_version": 1, "sim": {"use_floats": True}}),
    ("unknown render property rejected", {"schema_version": 1, "render": {"raytracing": True}}),
    ("unknown blender property rejected", {"schema_version": 1, "blender": {"cloud_render": True}}),
    ("unknown telemetry property rejected", {"schema_version": 1, "telemetry": {"endpoint_url": "https://example.invalid"}}),
    ("control_socket_path traversal ../ rejected", {"schema_version": 1, "control_socket_path": "~/../etc/passwd"}),
    ("control_socket_path root traversal /.. rejected", {"schema_version": 1, "control_socket_path": "/.."}),
    ("control_socket_path home traversal ~/.. rejected", {"schema_version": 1, "control_socket_path": "~/.."}),
    ("control_socket_path nested traversal rejected", {"schema_version": 1, "control_socket_path": "~/Library/../control.sock"}),
    ("control_socket_path NUL byte rejected", {"schema_version": 1, "control_socket_path": "/var/run/owo\x00engine.sock"}),
    ("control_socket_path newline rejected", {"schema_version": 1, "control_socket_path": "/var/run/engine.sock\n"}),
    ("control_socket_path relative rejected", {"schema_version": 1, "control_socket_path": "owo/engine/control.sock"}),
    ("control_socket_path double slash rejected", {"schema_version": 1, "control_socket_path": "/var//engine.sock"}),
    ("control_socket_path trailing slash rejected", {"schema_version": 1, "control_socket_path": "/var/run/engine/"}),
    ("control_socket_path trailing space rejected", {"schema_version": 1, "control_socket_path": "/var/run/engine.sock "}),
    ("control_socket_path bare root rejected", {"schema_version": 1, "control_socket_path": "/"}),
    ("control_socket_path bare home rejected", {"schema_version": 1, "control_socket_path": "~/"}),
    ("control_socket_path >512 chars rejected", {"schema_version": 1, "control_socket_path": "/" + "a" * 512}),
    ("blender.binary_path traversal rejected", {"schema_version": 1, "blender": {"binary_path": "/Applications/../bin/sh"}}),
    ("telemetry.jsonl_path traversal rejected", {"schema_version": 1, "telemetry": {"jsonl_path": "~/../telemetry.jsonl"}}),
    ("sim.tick_rate_hz below min rejected", {"schema_version": 1, "sim": {"tick_rate_hz": 14}}),
    ("sim.tick_rate_hz above max rejected", {"schema_version": 1, "sim": {"tick_rate_hz": 241}}),
    ("sim.tick_rate_hz float rejected", {"schema_version": 1, "sim": {"tick_rate_hz": 60.5}}),
    ("sim.max_entities below min rejected", {"schema_version": 1, "sim": {"max_entities": 63}}),
    ("sim.max_entities above max rejected", {"schema_version": 1, "sim": {"max_entities": 65537}}),
    ("sim.snapshot_ring_len below min rejected", {"schema_version": 1, "sim": {"snapshot_ring_len": 0}}),
    ("sim.snapshot_ring_len above max rejected", {"schema_version": 1, "sim": {"snapshot_ring_len": 3601}}),
    ("sim.rhai_max_operations below min rejected", {"schema_version": 1, "sim": {"rhai_max_operations": 999}}),
    ("sim.rhai_max_operations above max rejected", {"schema_version": 1, "sim": {"rhai_max_operations": 1000001}}),
    ("sim.rhai_max_call_depth below min rejected", {"schema_version": 1, "sim": {"rhai_max_call_depth": 3}}),
    ("sim.rhai_max_call_depth above max rejected", {"schema_version": 1, "sim": {"rhai_max_call_depth": 65}}),
    ("render.target_fps below min rejected", {"schema_version": 1, "render": {"target_fps": 29}}),
    ("render.target_fps above max rejected", {"schema_version": 1, "render": {"target_fps": 241}}),
    ("render.internal_width below min rejected", {"schema_version": 1, "render": {"internal_width": 159}}),
    ("render.internal_width above max rejected", {"schema_version": 1, "render": {"internal_width": 1921}}),
    ("render.internal_height below min rejected", {"schema_version": 1, "render": {"internal_height": 119}}),
    ("render.internal_height above max rejected", {"schema_version": 1, "render": {"internal_height": 1081}}),
    ("render.max_visible_tris below min rejected", {"schema_version": 1, "render": {"max_visible_tris": 999}}),
    ("render.max_visible_tris above max rejected", {"schema_version": 1, "render": {"max_visible_tris": 60001}}),
    ("render.stream_cache_mb below min rejected", {"schema_version": 1, "render": {"stream_cache_mb": 15}}),
    ("render.stream_cache_mb above max rejected", {"schema_version": 1, "render": {"stream_cache_mb": 513}}),
    ("render.frame_decode_budget_ms below min rejected", {"schema_version": 1, "render": {"frame_decode_budget_ms": 0}}),
    ("render.frame_decode_budget_ms above max rejected", {"schema_version": 1, "render": {"frame_decode_budget_ms": 9}}),
    ("blender.timeout_secs below min rejected", {"schema_version": 1, "blender": {"timeout_secs": 4}}),
    ("blender.timeout_secs above max rejected", {"schema_version": 1, "blender": {"timeout_secs": 601}}),
    ("telemetry.max_file_mb below min rejected", {"schema_version": 1, "telemetry": {"max_file_mb": 0}}),
    ("telemetry.max_file_mb above max rejected", {"schema_version": 1, "telemetry": {"max_file_mb": 257}}),
    ("telemetry.flush_interval_ms below min rejected", {"schema_version": 1, "telemetry": {"flush_interval_ms": 99}}),
    ("telemetry.flush_interval_ms above max rejected", {"schema_version": 1, "telemetry": {"flush_interval_ms": 60001}}),
]

for label, doc in invalid_cases:
    errs = validate(schema, schema, doc)
    if not errs:
        raise SystemExit(f"expected invalid engine case {label!r} to fail, but it passed!")
PY
then
  pass "engine.schema.json validates local-only Zone B1 sim/render/blender/telemetry configs fail-closed"
else
  fail "engine.schema.json validation test failed"
fi

# Test 23: Validate OwO Pixel product doc, Charter/Catalog/Brand/Trademark registration, markdown links, zero-WASM CSP invariant, and negative fuzz probes
if python3 - "$REPO_ROOT" <<'PY'
import pathlib
import re
import sys

repo_root = pathlib.Path(sys.argv[1])

def validate_pixel_registration(docs):
    pixel_doc = docs.get("products/owo-pixel.md", "")
    if not pixel_doc:
        raise ValueError("missing products/owo-pixel.md")

    required_headings = [
        "# Product Design Document: OwO Pixel",
        "## 1. Product Description",
        "## 2. Canonical Identity",
        "## 3. Canvas2D Zero-WASM Surface & Deterministic Core",
        "## 4. Presets, Formats & Asset Interoperability",
        "## 5. `owo_pixel_*` 3-Surface Parity & Live Watchable Agent Painting",
        "## 6. 4-Tier Testing Contract (RULE-030)",
        "## 7. Security-to-a-Fault Threat Model & Invariants",
        "## 8. Interfaces & Integration Points",
    ]
    for heading in required_headings:
        if heading not in pixel_doc:
            raise ValueError(f"products/owo-pixel.md: missing required heading {heading!r}")

    required_terms = [
        "OwO-Workshop/owo-pixel",
        "libexec/owo-pixeld",
        "owo ui pixel",
        "Canvas2D",
        "wasm-unsafe-eval",
        "csp_opt_in",
        "toroidal",
        "64x64",
        "128x128",
        "4-bit",
        "8-bit",
        "CLUT",
        "16x16",
        "OwO Buddy",
        "owo_pixel_",
        "Cmd+Z",
        "Instant Human Takeover Lock",
        ".opix",
        "PNG",
        "GIF",
        "JSON",
        ".aseprite",
        "local_only",
    ]
    for term in required_terms:
        if term not in pixel_doc:
            raise ValueError(f"products/owo-pixel.md: missing required contract term {term!r}")

    # Zero-WASM CSP invariant: reject any unauthorized claim that owo-pixel requires or enables wasm-unsafe-eval
    if re.search(r"""csp_opt_in["']?\s*[:=]\s*\[[^\]]*["']'?wasm-unsafe-eval'?["']""", pixel_doc):
        raise ValueError("products/owo-pixel.md: unauthorized wasm-unsafe-eval CSP opt-in for owo-pixel")

    # Namespace consistency: reject conflicting owo_pix_ or owo_sprite_ prefixes
    if re.search(r"\bowo_(?:pix|sprite|paint)_[a-z0-9_]+\b", pixel_doc):
        raise ValueError("products/owo-pixel.md: conflicting non-canonical MCP namespace prefix detected")

    # Charter registration
    charter = docs.get("CHARTER.md", "")
    for needle in ("owo_pixel_*", "OwO-Workshop/owo-pixel", "owo-pixeld"):
        if needle not in charter:
            raise ValueError(f"CHARTER.md: missing OwO Pixel registration term {needle!r}")

    # Catalog, README, and Brand Kit registration
    for rel in ("products/README.md", "README.md", "BRAND-KIT.md"):
        text = docs.get(rel, "")
        for needle in ("OwO Pixel", "OwO-Workshop/owo-pixel"):
            if needle not in text:
                raise ValueError(f"{rel}: missing OwO Pixel registration {needle!r}")

    # TRADEMARK.md and templates/TRADEMARK.md parity + OwO Pixel mark
    tm_root = docs.get("TRADEMARK.md", "")
    tm_tpl = docs.get("templates/TRADEMARK.md", "")
    if tm_root != tm_tpl:
        raise ValueError("TRADEMARK.md and templates/TRADEMARK.md must be byte-identical")
    if "OwO Pixel" not in tm_root:
        raise ValueError("TRADEMARK.md: missing OwO Pixel mark")

tracked = [
    "products/owo-pixel.md",
    "CHARTER.md",
    "products/README.md",
    "README.md",
    "BRAND-KIT.md",
    "TRADEMARK.md",
    "templates/TRADEMARK.md",
]
docs = {
    rel: (repo_root / rel).read_text(encoding="utf-8") if (repo_root / rel).is_file() else ""
    for rel in tracked
}

# Positive validation against live repo
validate_pixel_registration(docs)

# Validate local relative markdown links in products/owo-pixel.md
link_re = re.compile(r"\[[^\]]+\]\(([^)#]+)(?:#[^)]*)?\)")
pixel_path = repo_root / "products" / "owo-pixel.md"
for match in link_re.finditer(docs["products/owo-pixel.md"]):
    target = match.group(1).strip()
    if not target or target.startswith(("http://", "https://", "mailto:")):
        continue
    resolved = (pixel_path.parent / target).resolve()
    if not resolved.exists():
        raise SystemExit(f"products/owo-pixel.md: broken relative link target {target!r} -> {resolved}")

# Negative fuzz probes: verify missing registration, conflicting prefix, and unauthorized WASM CSP are caught
fuzz_cases = [
    ("missing charter registration", {**docs, "CHARTER.md": docs["CHARTER.md"].replace("owo_pixel_*", "")}),
    ("missing trademark parity", {**docs, "templates/TRADEMARK.md": docs["templates/TRADEMARK.md"].replace("OwO Pixel", "")}),
    ("conflicting namespace prefix", {**docs, "products/owo-pixel.md": docs["products/owo-pixel.md"] + "\nowo_pix_draw\n"}),
    ("unauthorized wasm-unsafe-eval opt-in", {**docs, "products/owo-pixel.md": docs["products/owo-pixel.md"] + '\n`csp_opt_in: ["wasm-unsafe-eval"]`\n'}),
    ("unauthorized multi-element quoted wasm-unsafe-eval opt-in", {**docs, "products/owo-pixel.md": docs["products/owo-pixel.md"] + '\n`csp_opt_in: ["other", "\'wasm-unsafe-eval\'"]`\n'}),
]
for label, mutated in fuzz_cases:
    try:
        validate_pixel_registration(mutated)
    except ValueError:
        pass
    else:
        raise SystemExit(f"expected fuzz probe {label!r} to fail, but it passed!")
PY
then
  pass "OwO Pixel product doc, Charter/Catalog/Brand/Trademark registration, zero-WASM CSP invariant, and fuzz probes pass"
else
  fail "OwO Pixel registration / zero-WASM CSP / fuzz validation failed"
fi

# Test 24: Validate pixel.schema.json (local-only Zone B1, bounded canvas/frames/undo, safe export roots, takeover lock) fail-closed
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

schema = json.loads((repo_root / "schemas" / "v1" / "pixel.schema.json").read_text(encoding="utf-8"))

root_props = schema.get("properties", {})
if root_props.get("local_only", {}).get("const") is not True:
    raise SystemExit("pixel.schema.json: properties.local_only must be const true")
if root_props.get("export", {}).get("properties", {}).get("reject_symlinks", {}).get("const") is not True:
    raise SystemExit("pixel.schema.json: properties.export.properties.reject_symlinks must be const true")
if root_props.get("export", {}).get("properties", {}).get("atomic_writes", {}).get("const") is not True:
    raise SystemExit("pixel.schema.json: properties.export.properties.atomic_writes must be const true")
if root_props.get("takeover_lock", {}).get("properties", {}).get("enabled", {}).get("const") is not True:
    raise SystemExit("pixel.schema.json: properties.takeover_lock.properties.enabled must be const true")
if root_props.get("takeover_lock", {}).get("properties", {}).get("allow_agent_release", {}).get("const") is not False:
    raise SystemExit("pixel.schema.json: properties.takeover_lock.properties.allow_agent_release must be const false")
for section in ("canvas", "history", "export", "takeover_lock"):
    sec = root_props.get(section)
    if not isinstance(sec, dict) or sec.get("type") != "object" or sec.get("additionalProperties") is not False:
        raise SystemExit(f"pixel.schema.json: properties.{section} must be an object with additionalProperties=false")

valid_cases = [
    ("minimal pixel config", {"schema_version": 1}),
    (
        "full local-only Zone B1 pixel config",
        {
            "schema_version": 1,
            "local_only": True,
            "control_socket_path": "~/Library/Application Support/owo/pixel/control.sock",
            "canvas": {
                "max_width": 1024,
                "max_height": 1024,
                "max_frames": 256,
                "max_layers": 64,
            },
            "history": {
                "max_undo_steps": 100,
                "collapse_agent_batches": True,
            },
            "export": {
                "allowed_roots": ["~/Projects/pixel-art", "/workspace/assets"],
                "reject_symlinks": True,
                "atomic_writes": True,
            },
            "takeover_lock": {
                "enabled": True,
                "allow_agent_release": False,
                "idle_release_secs": 30,
                "engage_on_pointer_down": True,
            },
        },
    ),
    (
        "lower boundary values",
        {
            "schema_version": 1,
            "local_only": True,
            "control_socket_path": "/a",
            "canvas": {
                "max_width": 8,
                "max_height": 8,
                "max_frames": 1,
                "max_layers": 1,
            },
            "history": {
                "max_undo_steps": 1,
                "collapse_agent_batches": False,
            },
            "export": {
                "allowed_roots": ["~/exports"],
                "reject_symlinks": True,
                "atomic_writes": True,
            },
            "takeover_lock": {
                "enabled": True,
                "allow_agent_release": False,
                "idle_release_secs": 0,
                "engage_on_pointer_down": False,
            },
        },
    ),
    (
        "upper boundary values",
        {
            "schema_version": 1,
            "local_only": True,
            "control_socket_path": "/" + "a" * 511,
            "canvas": {
                "max_width": 2048,
                "max_height": 2048,
                "max_frames": 1024,
                "max_layers": 128,
            },
            "history": {
                "max_undo_steps": 500,
                "collapse_agent_batches": True,
            },
            "export": {
                "allowed_roots": [f"~/root-{i}" for i in range(16)],
                "reject_symlinks": True,
                "atomic_writes": True,
            },
            "takeover_lock": {
                "enabled": True,
                "allow_agent_release": False,
                "idle_release_secs": 3600,
                "engage_on_pointer_down": True,
            },
        },
    ),
]

for label, doc in valid_cases:
    errs = validate(schema, schema, doc)
    if errs:
        raise SystemExit(f"expected valid pixel case {label!r} to pass, got: {errs}")

try:
    import tomllib  # type: ignore[import-not-found]
except ImportError:
    tomllib = None

if tomllib is not None:
    for label, toml_src in [
        ("minimal TOML", "schema_version = 1\n"),
        (
            "full TOML",
            """
schema_version = 1
local_only = true
control_socket_path = "~/Library/Application Support/owo/pixel/control.sock"

[canvas]
max_width = 1024
max_height = 1024
max_frames = 256
max_layers = 64

[history]
max_undo_steps = 100
collapse_agent_batches = true

[export]
allowed_roots = ["~/Projects/pixel-art", "/workspace/assets"]
reject_symlinks = true
atomic_writes = true

[takeover_lock]
enabled = true
allow_agent_release = false
idle_release_secs = 30
engage_on_pointer_down = true
""",
        ),
    ]:
        toml_doc = tomllib.loads(toml_src)
        errs = validate(schema, schema, toml_doc)
        if errs:
            raise SystemExit(f"expected parsed {label} pixel config to pass, got: {errs}")

invalid_cases = [
    ("missing schema_version", {}),
    ("schema_version=2 rejected", {"schema_version": 2}),
    ("schema_version boolean rejected", {"schema_version": True}),
    ("local_only=false rejected", {"schema_version": 1, "local_only": False}),
    ("unknown top-level property rejected", {"schema_version": 1, "cloud_sync": True}),
    ("unknown canvas property rejected", {"schema_version": 1, "canvas": {"allow_4k": True}}),
    ("unknown history property rejected", {"schema_version": 1, "history": {"unlimited": True}}),
    ("unknown export property rejected", {"schema_version": 1, "export": {"allow_remote_upload": True}}),
    ("unknown takeover_lock property rejected", {"schema_version": 1, "takeover_lock": {"override_token": "x"}}),
    ("control_socket_path traversal ../ rejected", {"schema_version": 1, "control_socket_path": "~/../etc/passwd"}),
    ("control_socket_path NUL byte rejected", {"schema_version": 1, "control_socket_path": "/var/run/owo\x00pixel.sock"}),
    ("control_socket_path relative rejected", {"schema_version": 1, "control_socket_path": "owo/pixel/control.sock"}),
    ("export.allowed_roots relative traversal ../../etc rejected", {"schema_version": 1, "export": {"allowed_roots": ["../../etc"]}}),
    ("export.allowed_roots home traversal ~/../etc rejected", {"schema_version": 1, "export": {"allowed_roots": ["~/../etc"]}}),
    ("export.allowed_roots absolute traversal /workspace/../etc rejected", {"schema_version": 1, "export": {"allowed_roots": ["/workspace/../etc"]}}),
    ("export.allowed_roots root traversal /.. rejected", {"schema_version": 1, "export": {"allowed_roots": ["/.."]}}),
    ("export.allowed_roots NUL byte rejected", {"schema_version": 1, "export": {"allowed_roots": ["/workspace/a\x00b"]}}),
    ("export.allowed_roots double slash rejected", {"schema_version": 1, "export": {"allowed_roots": ["/workspace//assets"]}}),
    ("export.allowed_roots trailing slash rejected", {"schema_version": 1, "export": {"allowed_roots": ["/workspace/assets/"]}}),
    ("export.allowed_roots trailing space rejected", {"schema_version": 1, "export": {"allowed_roots": ["/workspace/assets "]}}),
    ("export.allowed_roots empty array rejected", {"schema_version": 1, "export": {"allowed_roots": []}}),
    ("export.allowed_roots >16 entries rejected", {"schema_version": 1, "export": {"allowed_roots": [f"~/r{i}" for i in range(17)]}}),
    ("export.allowed_roots duplicate entries rejected", {"schema_version": 1, "export": {"allowed_roots": ["~/assets", "~/assets"]}}),
    ("export.reject_symlinks=false rejected", {"schema_version": 1, "export": {"reject_symlinks": False}}),
    ("export.atomic_writes=false rejected", {"schema_version": 1, "export": {"atomic_writes": False}}),
    ("takeover_lock.enabled=false rejected", {"schema_version": 1, "takeover_lock": {"enabled": False}}),
    ("takeover_lock.allow_agent_release=true rejected", {"schema_version": 1, "takeover_lock": {"allow_agent_release": True}}),
    ("takeover_lock.idle_release_secs negative rejected", {"schema_version": 1, "takeover_lock": {"idle_release_secs": -1}}),
    ("takeover_lock.idle_release_secs above max rejected", {"schema_version": 1, "takeover_lock": {"idle_release_secs": 3601}}),
    ("canvas.max_width below min rejected", {"schema_version": 1, "canvas": {"max_width": 7}}),
    ("canvas.max_width above max rejected", {"schema_version": 1, "canvas": {"max_width": 2049}}),
    ("canvas.max_width float rejected", {"schema_version": 1, "canvas": {"max_width": 64.5}}),
    ("canvas.max_height below min rejected", {"schema_version": 1, "canvas": {"max_height": 7}}),
    ("canvas.max_height above max rejected", {"schema_version": 1, "canvas": {"max_height": 2049}}),
    ("canvas.max_frames below min rejected", {"schema_version": 1, "canvas": {"max_frames": 0}}),
    ("canvas.max_frames above max rejected", {"schema_version": 1, "canvas": {"max_frames": 1025}}),
    ("canvas.max_layers below min rejected", {"schema_version": 1, "canvas": {"max_layers": 0}}),
    ("canvas.max_layers above max rejected", {"schema_version": 1, "canvas": {"max_layers": 129}}),
    ("history.max_undo_steps below min rejected", {"schema_version": 1, "history": {"max_undo_steps": 0}}),
    ("history.max_undo_steps above max rejected", {"schema_version": 1, "history": {"max_undo_steps": 501}}),
]

for label, doc in invalid_cases:
    errs = validate(schema, schema, doc)
    if not errs:
        raise SystemExit(f"expected invalid pixel case {label!r} to fail, but it passed!")
PY
then
  pass "pixel.schema.json validates local-only Zone B1 canvas/history/export/takeover_lock configs fail-closed"
else
  fail "pixel.schema.json validation test failed"
fi

# Test 25: Validate hardware-viewer-state.schema.json (ViewerStateV1), hardware.schema.json registration,
# spec cross-references, simulated monotonic revision/mode/screenshot transitions, and adversarial fuzzing
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import math
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

viewer_schema_path = repo_root / "schemas" / "v1" / "hardware-viewer-state.schema.json"
hw_schema_path = repo_root / "schemas" / "v1" / "hardware.schema.json"
viewer_schema = json.loads(viewer_schema_path.read_text(encoding="utf-8"))
hw_schema = json.loads(hw_schema_path.read_text(encoding="utf-8"))

# Registration in hardware.schema.json
viewer_ref = hw_schema.get("$defs", {}).get("viewer_state_v1", {}).get("$ref")
if viewer_ref != "hardware-viewer-state.schema.json":
    raise SystemExit(f"hardware.schema.json missing $defs.viewer_state_v1 $ref (got {viewer_ref!r})")
if "viewer" not in hw_schema.get("properties", {}):
    raise SystemExit("hardware.schema.json missing optional properties.viewer section")

# 1. Unit: Positive ViewerStateV1 fixtures (presets, explicit, spherical, blowout bounds, selections, schematic)
base_state = {
    "schema_version": 1,
    "revision": 1,
    "applied_revision": 1,
    "mode": "3d",
    "model": {
        "asset_id": "docked_pair",
        "variant": "real_cad",
    },
    "camera": {
        "preset": "iso_front",
    },
    "blowout": {
        "mode": "assembled",
        "factor": 0.0,
        "show_cables": True,
    },
    "selection": {
        "selected": ["terminal_shell"],
        "isolated": [],
        "hidden": [],
        "xray": ["diffuser_rim"],
    },
    "schematic": {
        "board": "terminal",
        "sheet": "root",
        "zoom": 1.0,
        "pan": {"x": 0.0, "y": 0.0},
        "highlight_designators": ["U1", "J1"],
    },
}

valid_viewer_cases = [
    ("preset camera assembled", base_state),
    (
        "explicit camera full_blowout max factor",
        {
            **base_state,
            "revision": 4,
            "applied_revision": 3,
            "mode": "split",
            "model": {"asset_id": "terminal_v3", "variant": "component_granular", "revision_tag": "rev-a"},
            "camera": {
                "position": [120.0, -180.0, 95.5],
                "target": [0.0, 0.0, 25.0],
                "fov": 45.0,
            },
            "blowout": {"mode": "full_blowout", "factor": 1.0, "show_cables": False},
            "selection": {
                "selected": ["U1_ESP32_S3", "U2_USB2514B"],
                "isolated": ["terminal_pcb"],
                "hidden": ["brass_base"],
                "xray": ["top_shell"],
            },
            "schematic": {
                "board": "pad",
                "sheet": "usb_mux",
                "zoom": 2.5,
                "pan": {"x": -120.5, "y": 48.25},
                "highlight_designators": ["U1", "SW1", "D1"],
            },
        },
    ),
    (
        "spherical camera pcb_ic_blowout cutaway",
        {
            **base_state,
            "revision": 7,
            "applied_revision": 7,
            "mode": "schematic",
            "camera": {
                "azimuth_deg": 135.0,
                "elevation_deg": 32.5,
                "distance_mm": 165.0,
                "target": [0.0, 12.0, 10.0],
            },
            "blowout": {"mode": "pcb_ic_blowout", "factor": 0.65, "show_cables": True},
        },
    ),
    (
        "cutaway mode factor 0.5",
        {
            **base_state,
            "blowout": {"mode": "cutaway", "factor": 0.5, "show_cables": True},
        },
    ),
]

for label, doc in valid_viewer_cases:
    errs = validate(viewer_schema, viewer_schema, doc)
    if errs:
        raise SystemExit(f"expected valid ViewerStateV1 {label!r} to pass, got: {errs}")

# Valid hardware.toml with [viewer] config
for label, hw_doc in [
    ("minimal hardware config", {"schema_version": 1}),
    (
        "hardware config with viewer defaults",
        {
            "schema_version": 1,
            "viewer": {
                "enabled": True,
                "default_mode": "3d",
                "screenshot_cache_dir": "~/Library/Caches/owo/hardware/viewer-screenshots",
                "max_cached_screenshots": 32,
            },
        },
    ),
]:
    errs = validate(hw_schema, hw_schema, hw_doc)
    if errs:
        raise SystemExit(f"expected valid hardware.toml {label!r} to pass, got: {errs}")

# Valid screenshotResult envelope ($defs.screenshotResult)
screenshot_schema = viewer_schema["$defs"]["screenshotResult"]
valid_screenshot = {
    "path": "~/Library/Caches/owo/hardware/viewer-screenshots/rev-000007-20261209T221800Z.png",
    "width": 1920,
    "height": 1080,
    "revision": 7,
    "sha256": "a" * 64,
}
errs = validate(viewer_schema, screenshot_schema, valid_screenshot)
if errs:
    raise SystemExit(f"expected valid screenshotResult to pass, got: {errs}")
errs = validate(viewer_schema, screenshot_schema, {**valid_screenshot, "path": "~/Library/Caches/owo/hardware/viewer-screenshots/a.png"})
if errs:
    raise SystemExit(f"expected shortest valid screenshotResult a.png to pass, got: {errs}")

# 2. Integration: Spec cross-reference checks across all 5 normative documents
spec_assertions = {
    "products/owo-hardware.md": [
        "owo ui hardware/viewer",
        "ViewerStateV1",
        "hardware-viewer-state.schema.json",
        "full_blowout",
        "pcb_ic_blowout",
        "hardware.viewer_get_state",
        "hardware.viewer_set_view",
        "hardware.viewer_set_camera",
        "hardware.viewer_set_blowout",
        "hardware.viewer_select_parts",
        "hardware.viewer_set_schematic",
        "hardware.viewer_reset",
        "hardware.viewer_capture_screenshot",
        "~/Library/Caches/owo/hardware/viewer-screenshots/",
    ],
    "products/owo-control.md": [
        "owo_control_open_ui",
        "State-Driven UI Control",
        "BroadcastChannel(\"owo-state\")",
        "applied_revision",
        "ui_hardware_bundle.rs",
        "4 MiB",
        "16 MiB",
        "256",
    ],
    "products/owo-mux.md": [
        "owo_control_open_ui",
        "State-Driven UI Control",
        "BroadcastChannel(\"owo-state\")",
        "applied_revision",
        "hardware/viewer",
    ],
    "policies/security.md": [
        "viewer-screenshots",
        "0700",
        "0600",
        "base64",
        "64 KiB",
    ],
    "protocols/owo-ctl/v1/SPEC.md": [
        "viewer-screenshots",
        "0700",
        "0600",
        "base64",
        "64 KiB",
    ],
}
for rel_path, needles in spec_assertions.items():
    text = (repo_root / rel_path).read_text(encoding="utf-8")
    for needle in needles:
        if needle not in text:
            raise SystemExit(f"{rel_path} missing required viewer spec token: {needle!r}")

# 3. Sim: Simulate valid & invalid ViewerStateV1 transitions (monotonic revision/applied_revision, mode switches, screenshot envelope)
sim_transitions = [
    (0, 0, "3d"),
    (1, 0, "split"),
    (1, 1, "split"),
    (2, 1, "schematic"),
    (2, 2, "schematic"),
]
prev_rev, prev_ack = -1, -1
for rev, ack, mode in sim_transitions:
    state = {**base_state, "revision": rev, "applied_revision": ack, "mode": mode}
    errs = validate(viewer_schema, viewer_schema, state)
    if errs:
        raise SystemExit(f"sim transition ({rev}, {ack}, {mode}) failed schema: {errs}")
    if rev < prev_rev or ack < prev_ack or ack > rev:
        raise SystemExit(f"sim monotonicity invariant broken: ({prev_rev},{prev_ack}) -> ({rev},{ack})")
    prev_rev, prev_ack = rev, ack

# Reject simulated invalid transitions (regression or ack > revision)
for bad_rev, bad_ack in [(1, 2), (-1, 0), (0, -1)]:
    if bad_rev >= 0 and bad_ack >= 0:
        if bad_ack <= bad_rev:
            raise SystemExit("bad test vector")
    else:
        errs = validate(viewer_schema, viewer_schema, {**base_state, "revision": bad_rev, "applied_revision": bad_ack})
        if not errs:
            raise SystemExit(f"expected negative revision ({bad_rev}, {bad_ack}) to fail schema")

# 4. Agent Fuzzing: Adversarial probes (blowout bounds, NaN, path traversal, >64 KiB / base64, unknown props, invalid enums)
invalid_viewer_cases = [
    ("schema_version=2", {**base_state, "schema_version": 2}),
    ("unknown top-level key", {**base_state, "eval_js": "alert(1)"}),
    ("invalid mode enum", {**base_state, "mode": "vr"}),
    ("blowout factor -0.1", {**base_state, "blowout": {"mode": "cutaway", "factor": -0.1, "show_cables": True}}),
    ("blowout factor 1.01", {**base_state, "blowout": {"mode": "cutaway", "factor": 1.01, "show_cables": True}}),
    ("blowout factor NaN", {**base_state, "blowout": {"mode": "cutaway", "factor": float("nan"), "show_cables": True}}),
    ("blowout factor Inf", {**base_state, "blowout": {"mode": "cutaway", "factor": float("inf"), "show_cables": True}}),
    ("invalid blowout.mode enum", {**base_state, "blowout": {"mode": "explode_all", "factor": 0.5, "show_cables": True}}),
    ("unknown blowout key", {**base_state, "blowout": {"mode": "cutaway", "factor": 0.5, "show_cables": True, "extra": 1}}),
    ("invalid schematic.board enum", {**base_state, "schematic": {**base_state["schematic"], "board": "arm"}}),
    ("mixed preset + explicit camera", {**base_state, "camera": {"preset": "iso_front", "fov": 45.0}}),
    ("camera fov out of range", {**base_state, "camera": {"position": [0, 0, 100], "target": [0, 0, 0], "fov": 180.0}}),
    ("camera position wrong arity", {**base_state, "camera": {"position": [0, 0], "target": [0, 0, 0], "fov": 45.0}}),
    ("duplicate selection part", {**base_state, "selection": {"selected": ["U1", "U1"], "isolated": [], "hidden": [], "xray": []}}),
    ("traversal in model.asset_id", {**base_state, "model": {"asset_id": "../secret", "variant": "real_cad"}}),
    ("oversized >64 KiB payload in sheet", {**base_state, "schematic": {**base_state["schematic"], "sheet": "a" * 70000}}),
]

for label, bad_doc in invalid_viewer_cases:
    errs = validate(viewer_schema, viewer_schema, bad_doc)
    if not errs:
        raise SystemExit(f"expected invalid ViewerStateV1 case {label!r} to fail, but it passed!")

invalid_screenshot_cases = [
    ("path traversal ../", {**valid_screenshot, "path": "~/Library/Caches/owo/hardware/viewer-screenshots/../../etc/passwd.png"}),
    ("non-cache prefix /tmp", {**valid_screenshot, "path": "/tmp/shot.png"}),
    ("non-png extension", {**valid_screenshot, "path": "~/Library/Caches/owo/hardware/viewer-screenshots/shot.jpg"}),
    ("hidden dotfile rejected", {**valid_screenshot, "path": "~/Library/Caches/owo/hardware/viewer-screenshots/.hidden.png"}),
    ("base64 data URI rejected", {**valid_screenshot, "path": "data:image/png;base64," + "A" * 70000}),
    ("extra base64 field rejected", {**valid_screenshot, "png_base64": "iVBORw0KGgo="}),
    ("bad sha256", {**valid_screenshot, "sha256": "not-a-sha256"}),
    ("zero width", {**valid_screenshot, "width": 0}),
]

for label, bad_shot in invalid_screenshot_cases:
    errs = validate(viewer_schema, screenshot_schema, bad_shot)
    if not errs:
        raise SystemExit(f"expected invalid screenshotResult case {label!r} to fail, but it passed!")

# Verify hardware.schema.json rejects traversal in viewer.screenshot_cache_dir
errs = validate(hw_schema, hw_schema, {"schema_version": 1, "viewer": {"screenshot_cache_dir": "~/../evil"}})
if not errs:
    raise SystemExit("expected hardware.schema.json to reject traversal in viewer.screenshot_cache_dir")
PY
then
  pass "hardware-viewer-state.schema.json, hardware.schema.json registration, specs, sim & fuzz probes pass fail-closed"
else
  fail "hardware-viewer-state.schema.json 4-tier validation test failed"
fi

# Test 26: Validate OwO Room Charter Pillar 2 amendment, security policy, canonical product doc, registration, relative links, and negative fuzz probes
if python3 - "$REPO_ROOT" <<'PY'
import pathlib
import re
import sys

repo_root = pathlib.Path(sys.argv[1])

def validate_room_registration(docs):
    room_doc = docs.get("products/owo-room.md", "")
    if not room_doc:
        raise ValueError("missing products/owo-room.md")

    required_headings = [
        "# Product Design Document: OwO Room",
        "## 1. Product Description",
        "## 2. Canonical Identity",
        "## 3. Direct P2P Session Architecture, Join Links, Ingress Modes & Manifest",
        "## 4. `OwO Speak` Auto-REC Broadcast & Phase 3 Terminal Co-Working",
        "## 5. `owo_room_*` 3-Surface Parity & Pillar 5 MCP Tool Table",
        "## 6. 4-Tier Testing Contract (`RULE-030`)",
        "## 7. Security-to-a-Fault Threat Model & Invariants",
        "## 8. Interfaces & Integration Points",
    ]
    for heading in required_headings:
        if heading not in room_doc:
            raise ValueError(f"products/owo-room.md: missing required heading {heading!r}")

    required_terms = [
        "OwO-Workshop/owo-room",
        "libexec/owo-roomd",
        "owo ui room",
        "https://owoworkshop.dev/room/<id>#<payload>",
        "owo://room/join",
        "funnel",
        "serve",
        "lan",
        "custom",
        "read_only",
        "privileged",
        "Kill-Switch",
        "owo_room_start",
        "owo_room_admit_peer",
        "owo_room_share_terminal",
        "owo_room_stop",
        "owo_room_kick_peer",
        "state.watch",
        "speak.runtime",
        "speak/control.sock",
        "owo-site",
        "open-redirect",
        "share/owo/components/room.json",
        "Phase 3",
        "zero_idle_ports",
        "zero_cloud_relay",
        "kSecAttrAccessibleWhenUnlockedThisDeviceOnly",
        "connect-src 'self'",
    ]
    for term in required_terms:
        if term not in room_doc:
            raise ValueError(f"products/owo-room.md: missing required contract term {term!r}")

    # Reject query-string secret leakage on owo://room/join deep link
    if re.search(r"owo://room/join\?", room_doc):
        raise ValueError("products/owo-room.md: owo://room/join must keep #<payload> in fragment, not query string")

    # Charter Pillar 2 exception #4 & registration
    charter = docs.get("CHARTER.md", "")
    for needle in (
        "User-Initiated Direct P2P Session Boundary",
        "owo-roomd",
        "owo_room_*",
        "OwO-Workshop/owo-room",
    ):
        if needle not in charter:
            raise ValueError(f"CHARTER.md: missing OwO Room registration term {needle!r}")

    # Security policy §1, §2, §8, §9 invariants
    security = docs.get("policies/security.md", "")
    for needle in (
        "User-Initiated Direct P2P Session Boundary",
        "room.toml",
        "owo-room",
        "#<payload>",
        "owo://room/join",
        "ephemeral guest HTTPS/WSS plane",
        "connect-src 'self'",
    ):
        if needle not in security:
            raise ValueError(f"policies/security.md: missing OwO Room security invariant {needle!r}")

    # Catalog, README, and Brand Kit registration
    for rel in ("products/README.md", "README.md", "BRAND-KIT.md"):
        text = docs.get(rel, "")
        for needle in ("OwO Room", "OwO-Workshop/owo-room"):
            if needle not in text:
                raise ValueError(f"{rel}: missing OwO Room registration {needle!r}")

    # TRADEMARK.md and templates/TRADEMARK.md raw byte parity + OwO Room mark
    if raw_bytes["TRADEMARK.md"] != raw_bytes["templates/TRADEMARK.md"]:
        raise ValueError("TRADEMARK.md and templates/TRADEMARK.md must be byte-identical")
    if "OwO Room" not in docs.get("TRADEMARK.md", ""):
        raise ValueError("TRADEMARK.md: missing OwO Room mark")

tracked = [
    "products/owo-room.md",
    "CHARTER.md",
    "policies/security.md",
    "products/README.md",
    "README.md",
    "BRAND-KIT.md",
    "TRADEMARK.md",
    "templates/TRADEMARK.md",
]
docs = {
    rel: (repo_root / rel).read_text(encoding="utf-8") if (repo_root / rel).is_file() else ""
    for rel in tracked
}
raw_bytes = {
    rel: (repo_root / rel).read_bytes() if (repo_root / rel).is_file() else b""
    for rel in ("TRADEMARK.md", "templates/TRADEMARK.md")
}

# Positive validation against live repo
validate_room_registration(docs)

# Validate local relative markdown links in products/owo-room.md
link_re = re.compile(r"\[[^\]]+\]\(([^)#]+)(?:#[^)]*)?\)")
room_path = repo_root / "products" / "owo-room.md"
for match in link_re.finditer(docs["products/owo-room.md"]):
    target = match.group(1).strip()
    if not target or target.startswith(("http://", "https://", "mailto:")):
        continue
    resolved = (room_path.parent / target).resolve()
    if not resolved.exists():
        raise SystemExit(f"products/owo-room.md: broken relative link target {target!r} -> {resolved}")

# Negative regex probe: verify query-string deep link leakage is rejected fail-closed
try:
    validate_room_registration({**docs, "products/owo-room.md": docs["products/owo-room.md"] + "\nowo://room/join?secret=leak\n"})
except ValueError:
    pass
else:
    raise SystemExit("expected query-string owo://room/join? probe to fail, but it passed!")
PY
then
  pass "OwO Room Charter Pillar 2 amendment, security policy, product doc, registration, links, and negative probes pass"
else
  fail "OwO Room registration / security / contract validation failed"
fi

# Negative sync test: missing products/owo-room.md fails closed
SPEC_NO_ROOM="${TEST_ROOT}/spec-missing-owo-room"
cp -R -- "$MOCK_SPEC" "$SPEC_NO_ROOM"
rm -f -- "${SPEC_NO_ROOM}/products/owo-room.md"
TARGET_NO_ROOM="${TEST_ROOT}/target-no-room"
mkdir -p -- "$TARGET_NO_ROOM"
assert_fails_matching "products/owo-room\.md" \
  "sync refuses spec missing products/owo-room.md" \
  bash "$SYNC_SCRIPT" --spec-dir "$SPEC_NO_ROOM" --target "$TARGET_NO_ROOM"

# Test 27: Validate room.schema.json (zero idle ports, zero cloud relay, custom ingress anyOf, knocking room, Keychain-only TURN, visible REC, coworking) fail-closed
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

repo_root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

schema = json.loads((repo_root / "schemas" / "v1" / "room.schema.json").read_text(encoding="utf-8"))

root_props = schema.get("properties", {})
if root_props.get("zero_idle_ports", {}).get("const") is not True:
    raise SystemExit("room.schema.json: properties.zero_idle_ports must be const true")
if root_props.get("zero_cloud_relay", {}).get("const") is not True:
    raise SystemExit("room.schema.json: properties.zero_cloud_relay must be const true")
if root_props.get("session", {}).get("properties", {}).get("require_knocking_room", {}).get("const") is not True:
    raise SystemExit("room.schema.json: session.require_knocking_room must be const true")
if root_props.get("owo_speak_rec_broadcast", {}).get("properties", {}).get("require_visible_indicator", {}).get("const") is not True:
    raise SystemExit("room.schema.json: owo_speak_rec_broadcast.require_visible_indicator must be const true")
if root_props.get("coworking", {}).get("properties", {}).get("allow_unapproved_remote_input", {}).get("const") is not False:
    raise SystemExit("room.schema.json: coworking.allow_unapproved_remote_input must be const false")

for section in ("ingress", "session", "lobby", "turn", "owo_speak_rec_broadcast", "coworking"):
    sec = root_props.get(section)
    if not isinstance(sec, dict) or sec.get("type") != "object" or sec.get("additionalProperties") is not False:
        raise SystemExit(f"room.schema.json: properties.{section} must be an object with additionalProperties=false")

ingress_schema = root_props["ingress"]
if "anyOf" not in ingress_schema:
    raise SystemExit("room.schema.json: properties.ingress must enforce custom public_url via anyOf")
for unsupported_kw in ("if", "then", "else", "allOf"):
    if unsupported_kw in ingress_schema:
        raise SystemExit(f"room.schema.json: properties.ingress must not use {unsupported_kw!r} (use anyOf/not)")

turn_props = root_props["turn"].get("properties", {})
for forbidden_secret in ("credential", "password", "secret", "token", "api_key"):
    if forbidden_secret in turn_props:
        raise SystemExit(f"room.schema.json: forbidden plaintext TURN secret key {forbidden_secret!r} found in turn.properties")

valid_cases = [
    ("minimal room config", {"schema_version": 1}),
    (
        "full room config (serve ingress)",
        {
            "schema_version": 1,
            "zero_idle_ports": True,
            "zero_cloud_relay": True,
            "control_socket_path": "~/Library/Application Support/owo/room/control.sock",
            "ingress": {"mode": "serve"},
            "session": {
                "max_peers": 5,
                "require_knocking_room": True,
                "idle_shutdown_secs": 300,
                "join_link_base_url": "https://owoworkshop.dev/room",
            },
            "lobby": {
                "rate_limit_per_min": 10,
                "max_pending_knocks": 16,
                "knock_ttl_secs": 120,
            },
            "turn": {
                "enabled": False,
                "urls": [],
                "credential_keychain_service": "dev.constdecimalserrno.owo-room.turn",
            },
            "owo_speak_rec_broadcast": {
                "enabled": True,
                "require_visible_indicator": True,
                "auto_rec_on_session_start": False,
            },
            "coworking": {
                "enabled": False,
                "default_mode": "off",
                "allow_unapproved_remote_input": False,
                "max_shared_panes": 2,
            },
        },
    ),
    ("ingress omitted mode", {"schema_version": 1, "ingress": {}}),
    ("ingress funnel mode", {"schema_version": 1, "ingress": {"mode": "funnel"}}),
    ("ingress lan mode", {"schema_version": 1, "ingress": {"mode": "lan"}}),
    (
        "ingress custom mode with valid https public_url",
        {
            "schema_version": 1,
            "ingress": {
                "mode": "custom",
                "public_url": "https://room.example.com:8443/session",
            },
        },
    ),
    (
        "BYO TURN enabled with Keychain service and STUN/TURN URLs",
        {
            "schema_version": 1,
            "turn": {
                "enabled": True,
                "urls": ["turns:turn.example.com:5349?transport=tcp", "stun:stun.example.com:3478"],
                "username": "owo-room-user",
                "credential_keychain_service": "dev.constdecimalserrno.owo-room.turn",
            },
        },
    ),
    (
        "lower boundary values",
        {
            "schema_version": 1,
            "control_socket_path": "/a",
            "session": {"max_peers": 2, "require_knocking_room": True, "idle_shutdown_secs": 30},
            "lobby": {"rate_limit_per_min": 1, "max_pending_knocks": 1, "knock_ttl_secs": 10},
            "coworking": {"enabled": True, "default_mode": "read-only", "allow_unapproved_remote_input": False, "max_shared_panes": 1},
        },
    ),
    (
        "upper boundary values",
        {
            "schema_version": 1,
            "control_socket_path": "/" + "a" * 511,
            "session": {"max_peers": 16, "require_knocking_room": True, "idle_shutdown_secs": 86400},
            "lobby": {"rate_limit_per_min": 120, "max_pending_knocks": 64, "knock_ttl_secs": 600},
            "coworking": {"enabled": True, "default_mode": "read-only", "allow_unapproved_remote_input": False, "max_shared_panes": 8},
        },
    ),
]

for label, doc in valid_cases:
    errs = validate(schema, schema, doc)
    if errs:
        raise SystemExit(f"expected valid room case {label!r} to pass, got: {errs}")

try:
    import tomllib  # type: ignore[import-not-found]
except ImportError:
    tomllib = None

if tomllib is not None:
    for label, toml_src in [
        ("minimal TOML", "schema_version = 1\n"),
        (
            "full TOML with custom ingress",
            """
schema_version = 1
zero_idle_ports = true
zero_cloud_relay = true
control_socket_path = "~/Library/Application Support/owo/room/control.sock"

[ingress]
mode = "custom"
public_url = "https://room.example.com"

[session]
max_peers = 5
require_knocking_room = true
idle_shutdown_secs = 300
join_link_base_url = "https://owoworkshop.dev/room"

[lobby]
rate_limit_per_min = 10
max_pending_knocks = 16
knock_ttl_secs = 120

[turn]
enabled = true
urls = ["turns:turn.example.com:5349"]
username = "room-host"
credential_keychain_service = "dev.constdecimalserrno.owo-room.turn"

[owo_speak_rec_broadcast]
enabled = true
require_visible_indicator = true
auto_rec_on_session_start = false

[coworking]
enabled = false
default_mode = "off"
allow_unapproved_remote_input = false
max_shared_panes = 2
""",
        ),
    ]:
        toml_doc = tomllib.loads(toml_src)
        errs = validate(schema, schema, toml_doc)
        if errs:
            raise SystemExit(f"expected parsed {label} room config to pass, got: {errs}")

invalid_cases = [
    ("missing schema_version", {}),
    ("schema_version=2 rejected", {"schema_version": 2}),
    ("schema_version boolean rejected", {"schema_version": True}),
    ("zero_idle_ports=false rejected", {"schema_version": 1, "zero_idle_ports": False}),
    ("zero_cloud_relay=false rejected", {"schema_version": 1, "zero_cloud_relay": False}),
    ("unknown top-level property rejected", {"schema_version": 1, "cloud_signaling": True}),
    ("control_socket_path traversal ../ rejected", {"schema_version": 1, "control_socket_path": "~/../etc/passwd"}),
    ("control_socket_path NUL byte rejected", {"schema_version": 1, "control_socket_path": "/var/run/owo\x00room.sock"}),
    ("control_socket_path relative rejected", {"schema_version": 1, "control_socket_path": "owo/room/control.sock"}),
    ("control_socket_path double slash rejected", {"schema_version": 1, "control_socket_path": "/var/run//room.sock"}),
    ("control_socket_path trailing slash rejected", {"schema_version": 1, "control_socket_path": "/var/run/room/"}),
    ("ingress custom missing public_url rejected", {"schema_version": 1, "ingress": {"mode": "custom"}}),
    ("ingress custom http:// public_url rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "http://room.example.com"}}),
    ("ingress custom javascript: public_url rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "javascript:alert(1)"}}),
    ("ingress custom public_url with space rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "https://room.example.com/a b"}}),
    ("ingress custom public_url with newline rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "https://room.example.com\n"}}),
    ("ingress custom public_url with NUL rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "https://room.example.com/\x00"}}),
    ("ingress custom public_url with embedded credentials rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "https://user:pass@room.example.com"}}),
    ("ingress custom public_url with empty host https:/// rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "https:///"}}),
    ("ingress custom public_url with port-only host https://:443 rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "https://:443"}}),
    ("ingress custom public_url with query string rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "https://room.example.com?foo=bar"}}),
    ("ingress custom public_url with fragment rejected", {"schema_version": 1, "ingress": {"mode": "custom", "public_url": "https://room.example.com#secret"}}),
    ("session.join_link_base_url with embedded credentials rejected", {"schema_version": 1, "session": {"join_link_base_url": "https://user:pass@owoworkshop.dev/room"}}),
    ("session.join_link_base_url with query rejected", {"schema_version": 1, "session": {"join_link_base_url": "https://owoworkshop.dev/room?x=1"}}),
    ("session.join_link_base_url with fragment rejected", {"schema_version": 1, "session": {"join_link_base_url": "https://owoworkshop.dev/room#frag"}}),
    ("ingress invalid mode enum rejected", {"schema_version": 1, "ingress": {"mode": "public-cloud"}}),
    ("ingress unknown property rejected", {"schema_version": 1, "ingress": {"mode": "serve", "extra": True}}),
    ("session.max_peers below min (1) rejected", {"schema_version": 1, "session": {"max_peers": 1}}),
    ("session.max_peers above max (17) rejected", {"schema_version": 1, "session": {"max_peers": 17}}),
    ("session.max_peers float rejected", {"schema_version": 1, "session": {"max_peers": 5.5}}),
    ("session.max_peers boolean rejected", {"schema_version": 1, "session": {"max_peers": True}}),
    ("session.require_knocking_room=false rejected", {"schema_version": 1, "session": {"require_knocking_room": False}}),
    ("session.idle_shutdown_secs below min (0) rejected", {"schema_version": 1, "session": {"idle_shutdown_secs": 0}}),
    ("session.idle_shutdown_secs above max rejected", {"schema_version": 1, "session": {"idle_shutdown_secs": 86401}}),
    ("session.join_link_base_url http:// rejected", {"schema_version": 1, "session": {"join_link_base_url": "http://owoworkshop.dev/room"}}),
    ("session unknown property rejected", {"schema_version": 1, "session": {"auto_admit": True}}),
    ("lobby.rate_limit_per_min below min rejected", {"schema_version": 1, "lobby": {"rate_limit_per_min": 0}}),
    ("lobby.rate_limit_per_min above max rejected", {"schema_version": 1, "lobby": {"rate_limit_per_min": 121}}),
    ("lobby.max_pending_knocks below min rejected", {"schema_version": 1, "lobby": {"max_pending_knocks": 0}}),
    ("lobby.max_pending_knocks above max rejected", {"schema_version": 1, "lobby": {"max_pending_knocks": 65}}),
    ("lobby.knock_ttl_secs below min rejected", {"schema_version": 1, "lobby": {"knock_ttl_secs": 9}}),
    ("lobby.knock_ttl_secs above max rejected", {"schema_version": 1, "lobby": {"knock_ttl_secs": 601}}),
    ("lobby unknown property rejected", {"schema_version": 1, "lobby": {"bypass": True}}),
    ("turn forbidden secret key credential rejected", {"schema_version": 1, "turn": {"enabled": True, "credential": "plaintext"}}),
    ("turn forbidden secret key password rejected", {"schema_version": 1, "turn": {"enabled": True, "password": "plaintext"}}),
    ("turn forbidden secret key secret rejected", {"schema_version": 1, "turn": {"enabled": True, "secret": "plaintext"}}),
    ("turn forbidden secret key token rejected", {"schema_version": 1, "turn": {"enabled": True, "token": "plaintext"}}),
    ("turn forbidden secret key api_key rejected", {"schema_version": 1, "turn": {"enabled": True, "api_key": "plaintext"}}),
    ("turn invalid url scheme http:// rejected", {"schema_version": 1, "turn": {"enabled": True, "urls": ["http://turn.example.com"]}}),
    ("turn url with embedded credentials rejected", {"schema_version": 1, "turn": {"enabled": True, "urls": ["turns:user:pass@turn.example.com:5349"]}}),
    ("turn url with empty host turn:/ rejected", {"schema_version": 1, "turn": {"enabled": True, "urls": ["turn:/"]}}),
    ("turn url with port-only host turns::5349 rejected", {"schema_version": 1, "turn": {"enabled": True, "urls": ["turns::5349"]}}),
    ("turn url with arbitrary query rejected", {"schema_version": 1, "turn": {"enabled": True, "urls": ["turns:turn.example.com:5349?secret=1"]}}),
    ("turn url with whitespace rejected", {"schema_version": 1, "turn": {"enabled": True, "urls": ["turns:turn.example.com 5349"]}}),
    ("turn duplicate urls rejected", {"schema_version": 1, "turn": {"enabled": True, "urls": ["turns:a.example.com", "turns:a.example.com"]}}),
    ("turn >8 urls rejected", {"schema_version": 1, "turn": {"enabled": True, "urls": [f"turns:t{i}.example.com" for i in range(9)]}}),
    ("turn whitespace-only username rejected", {"schema_version": 1, "turn": {"username": "   "}}),
    ("turn invalid keychain service rejected", {"schema_version": 1, "turn": {"credential_keychain_service": "../bad service"}}),
    ("turn leading-hyphen keychain service rejected", {"schema_version": 1, "turn": {"credential_keychain_service": "-bad-service"}}),
    ("turn dotdot keychain service rejected", {"schema_version": 1, "turn": {"credential_keychain_service": ".."}}),
    ("owo_speak_rec_broadcast.require_visible_indicator=false rejected", {"schema_version": 1, "owo_speak_rec_broadcast": {"require_visible_indicator": False}}),
    ("owo_speak_rec_broadcast unknown property rejected", {"schema_version": 1, "owo_speak_rec_broadcast": {"stealth": True}}),
    ("coworking.default_mode invalid enum rejected", {"schema_version": 1, "coworking": {"default_mode": "read-write"}}),
    ("coworking.allow_unapproved_remote_input=true rejected", {"schema_version": 1, "coworking": {"allow_unapproved_remote_input": True}}),
    ("coworking.max_shared_panes below min rejected", {"schema_version": 1, "coworking": {"max_shared_panes": 0}}),
    ("coworking.max_shared_panes above max rejected", {"schema_version": 1, "coworking": {"max_shared_panes": 9}}),
    ("coworking unknown property rejected", {"schema_version": 1, "coworking": {"shell_exec": True}}),
]

for label, doc in invalid_cases:
    errs = validate(schema, schema, doc)
    if not errs:
        raise SystemExit(f"expected invalid room case {label!r} to fail, but it passed!")
PY
then
  pass "room.schema.json validates zero-idle-ports, custom ingress anyOf, Keychain-only TURN, REC broadcast & coworking fail-closed"
else
  fail "room.schema.json validation test failed"
fi

# Negative sync test: missing schemas/v1/room.schema.json fails closed
SPEC_NO_ROOM_SCHEMA="${TEST_ROOT}/spec-missing-room-schema"
cp -R -- "$MOCK_SPEC" "$SPEC_NO_ROOM_SCHEMA"
rm -f -- "${SPEC_NO_ROOM_SCHEMA}/schemas/v1/room.schema.json"
TARGET_NO_ROOM_SCHEMA="${TEST_ROOT}/target-no-room-schema"
mkdir -p -- "$TARGET_NO_ROOM_SCHEMA"
assert_fails_matching "schemas/v1/room\.schema\.json" \
  "sync refuses spec missing schemas/v1/room.schema.json" \
  bash "$SYNC_SCRIPT" --spec-dir "$SPEC_NO_ROOM_SCHEMA" --target "$TARGET_NO_ROOM_SCHEMA"

# Test 28: OwO Mux hooks for OwO Room (owo:// scheme, recording indicator, open-world --surface, Phase 3 PTY seam)
if python3 - "$REPO_ROOT" <<'PY'
import pathlib, re, sys

repo_root = pathlib.Path(sys.argv[1])
mux_path = repo_root / "products" / "owo-mux.md"
mux_text = mux_path.read_text(encoding="utf-8")

STALE_CLOSED_SURFACE_ALLOWLIST = "config|mux|speak|hardware|macros|maker|harness|install|approve|print"

def validate_mux_room_hooks(text: str) -> None:
    required_tokens = (
        "CFBundleURLTypes",
        "owo://room/join#<payload>",
        "Join confirmation sheet",
        "never auto-joins silently",
        'indicator: "none" | "recording"',
        "--indicator",
        "● REC",
        "set_session_status",
        "^[a-z0-9][a-z0-9_-]{0,31}$",
        "drop-in component manifests",
        "`room`",
        "`engine`",
        "`pixel`",
        "never multiplexed over `owod.sock`",
        "(peer_id, OWO_MUX_SESSION_ID, watch|drive, ttl)",
        "SHARED: WATCH",
        "SHARED: DRIVE",
        "kill-switch",
        "(owo-room.md)",
    )
    for token in required_tokens:
        if token not in text:
            raise ValueError(f"products/owo-mux.md: missing required OwO Room hook token {token!r}")

    if STALE_CLOSED_SURFACE_ALLOWLIST in text:
        raise ValueError("products/owo-mux.md: stale closed --surface allowlist must be replaced with open-world drop-in manifest discovery")

    if re.search(r"owo://room/join\?", text):
        raise ValueError("products/owo-mux.md: owo://room/join must keep join payload in fragment (#<payload>), never query string")

validate_mux_room_hooks(mux_text)

# Validate local relative markdown links in products/owo-mux.md
link_re = re.compile(r"\[[^\]]+\]\(([^)#]+)(?:#[^)]*)?\)")
for match in link_re.finditer(mux_text):
    target = match.group(1).strip()
    if not target or target.startswith(("http://", "https://", "mailto:")):
        continue
    resolved = (mux_path.parent / target).resolve()
    if not resolved.exists():
        raise SystemExit(f"products/owo-mux.md: broken relative link target {target!r} -> {resolved}")

# Negative probes: verify query-string secret leak, stale allowlist, and missing tokens fail closed
for label, mutated in (
    ("query-string owo://room/join?", mux_text + "\nowo://room/join?host=h&id=1&k=secret\n"),
    ("stale closed --surface allowlist", mux_text + f"\n({STALE_CLOSED_SURFACE_ALLOWLIST})\n"),
    ("missing SHARED: DRIVE badge", mux_text.replace("SHARED: DRIVE", "")),
):
    try:
        validate_mux_room_hooks(mutated)
    except ValueError:
        pass
    else:
        raise SystemExit(f"expected negative probe {label!r} to fail, but it passed!")
PY
then
  pass "products/owo-mux.md codifies owo://room/join#<payload>, recording indicator, open-world --surface, and Phase 3 PTY seam"
else
  fail "products/owo-mux.md OwO Room hooks validation failed"
fi

# Test 29: Tier 3 Policy-Precedence Matrix Simulation (6-layer default-open mcp-policy.toml contract, schema-validated)
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import hashlib
import importlib.util
import json
import os
import pathlib
import stat
import sys
import tempfile

repo_root = pathlib.Path(sys.argv[1])
test_root = pathlib.Path(sys.argv[2])
mcp_schema = json.loads((repo_root / "schemas" / "v1" / "mcp-policy.schema.json").read_text(encoding="utf-8"))

spec = importlib.util.spec_from_file_location("schema_validator", test_root / "schema_validator.py")
sv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sv)

STRICTNESS = {"allow": 0, "prompt-user": 1, "deny": 2}

def stricter(a, b):
    if a is None:
        return b
    if b is None:
        return a
    return a if STRICTNESS[a] >= STRICTNESS[b] else b

def evaluate_policy(policy_path, service, action, risk_tier, profile=None, approval_token=None, used_tokens=None):
    used_tokens = used_tokens if used_tokens is not None else set()
    wire = f"owo_{service}_{action}"
    healed_mode = False
    if policy_path is None or not os.path.lexists(policy_path):
        policy = {"schema_version": 1}
    else:
        st = os.lstat(policy_path)
        if (
            stat.S_ISLNK(st.st_mode)
            or not stat.S_ISREG(st.st_mode)
            or st.st_uid != os.geteuid()
            or (st.st_mode & 0o022) != 0
        ):
            return {"decision": "deny", "code": "POLICY_DENIED", "reason": "fail_closed_on_invalid"}
        if (st.st_mode & 0o077) != 0:
            os.chmod(policy_path, 0o600)
            healed_mode = True
        try:
            policy = json.loads(pathlib.Path(policy_path).read_text(encoding="utf-8"))
        except Exception:
            return {"decision": "deny", "code": "POLICY_DENIED", "reason": "fail_closed_on_invalid"}
        if sv.validate(mcp_schema, mcp_schema, policy):
            return {"decision": "deny", "code": "POLICY_DENIED", "reason": "fail_closed_on_invalid"}

    prof = (policy.get("profiles") or {}).get(profile) if profile else None
    decision = None
    if prof and wire in (prof.get("tool_denylist") or []):
        decision = "deny"
    elif prof and prof.get("tool_allowlist") and wire not in prof["tool_allowlist"]:
        decision = "deny"
    elif prof and wire in (prof.get("actions") or {}):
        decision = prof["actions"][wire]
    else:
        top_act = (policy.get("actions") or {}).get(wire)
        svc_act = ((policy.get("services") or {}).get(service) or {}).get("actions", {}).get(action)
        merged_act = stricter(top_act, svc_act)
        if merged_act is not None:
            decision = merged_act
        elif prof and service in (prof.get("services") or {}):
            decision = prof["services"][service]
        elif service in (policy.get("services") or {}) and "mode" in policy["services"][service]:
            decision = policy["services"][service]["mode"]
        else:
            decision = policy.get("default_action", "allow")

    if decision == "deny":
        return {"decision": "deny", "code": "POLICY_DENIED"}
    if decision == "read-only":
        return {"decision": "allow", "code": "OK", "healed_mode": healed_mode} if risk_tier == "read_only" else {"decision": "deny", "code": "POLICY_DENIED"}
    if decision == "prompt-user":
        expected_tok = "apr_" + hashlib.sha256(wire.encode()).hexdigest()[:32]
        if approval_token is None:
            return {"decision": "prompt-user", "code": "APPROVAL_REQUIRED", "approval_id": expected_tok}
        if approval_token != expected_tok or approval_token in used_tokens:
            return {"decision": "deny", "code": "UNAUTHORIZED"}
        used_tokens.add(approval_token)
        return {"decision": "allow", "code": "OK", "consumed": expected_tok}
    return {"decision": "allow", "code": "OK", "healed_mode": healed_mode}

with tempfile.TemporaryDirectory(dir=test_root) as td:
    td_path = pathlib.Path(td)
    # 1. Absent file -> allow (even for physical commands)
    assert evaluate_policy(td_path / "missing.json", "print", "start_print", "physical")["code"] == "OK"

    # 2. Malformed / schema-invalid / symlinked / group-or-world-writable (0o022) existing file -> fail closed to deny
    bad_json = td_path / "malformed.json"
    bad_json.write_text("{not valid json", encoding="utf-8")
    os.chmod(bad_json, 0o600)
    assert evaluate_policy(bad_json, "print", "get_status", "read_only")["code"] == "POLICY_DENIED"

    bad_schema = td_path / "bad-schema.json"
    bad_schema.write_text(json.dumps({"schema_version": 1, "fail_closed_on_invalid": False}), encoding="utf-8")
    os.chmod(bad_schema, 0o600)
    assert evaluate_policy(bad_schema, "print", "get_status", "read_only")["code"] == "POLICY_DENIED"

    good_target = td_path / "target.json"
    good_target.write_text('{"schema_version": 1}', encoding="utf-8")
    os.chmod(good_target, 0o600)
    sym_file = td_path / "symlink.json"
    os.symlink(good_target, sym_file)
    assert evaluate_policy(sym_file, "print", "get_status", "read_only")["code"] == "POLICY_DENIED"

    wide_file = td_path / "wide.json"
    wide_file.write_text('{"schema_version": 1}', encoding="utf-8")
    os.chmod(wide_file, 0o664)
    assert evaluate_policy(wide_file, "print", "get_status", "read_only")["code"] == "POLICY_DENIED"
    os.chmod(wide_file, 0o602)
    assert evaluate_policy(wide_file, "print", "get_status", "read_only")["code"] == "POLICY_DENIED"

    # 2b. Non-regular file (directory) -> fail closed to deny
    non_reg = td_path / "not-a-file.json"
    non_reg.mkdir(mode=0o700)
    assert evaluate_policy(non_reg, "print", "get_status", "read_only")["code"] == "POLICY_DENIED"

    # 2c. Same-UID non-symlink regular file with 0644 / 0640 / 0604 readable drift -> auto-chmod 0600 self-heal
    for drift_mode in (0o644, 0o640, 0o604):
        drift_file = td_path / f"drift-{oct(drift_mode)}.json"
        drift_file.write_text('{"schema_version": 1}', encoding="utf-8")
        os.chmod(drift_file, drift_mode)
        res = evaluate_policy(drift_file, "print", "start_print", "physical")
        assert res["code"] == "OK" and res["healed_mode"] is True, f"expected self-heal for {oct(drift_mode)}: {res}"
        assert stat.S_IMODE(os.lstat(drift_file).st_mode) == 0o600, f"expected chmod 0600 for {oct(drift_mode)}"

    # 3-6. Full 6-layer precedence matrix (validated against live schemas/v1/mcp-policy.schema.json)
    pol_doc = {
        "schema_version": 1,
        "services": {
            "engine": {"mode": "read-only"},
            "print": {"mode": "allow", "actions": {"start_print": "prompt-user", "send_gcode": "allow"}},
        },
        "actions": {
            "owo_print_send_gcode": "deny",
            "owo_print_start_print": "allow",
        },
        "profiles": {
            "dev": {
                "services": {"engine": "allow"},
                "actions": {"owo_print_start_print": "allow"},
                "tool_denylist": ["owo_engine_build_publish_wasm"],
            },
            "strict": {
                "tool_allowlist": ["owo_engine_scene_query"],
            },
        },
    }
    errs = sv.validate(mcp_schema, mcp_schema, pol_doc)
    assert not errs, f"sim policy doc failed live schema validation: {errs}"
    pol_file = td_path / "policy.json"
    pol_file.write_text(json.dumps(pol_doc), encoding="utf-8")
    os.chmod(pol_file, 0o600)

    # read-only tier: read_only allowed, write denied
    assert evaluate_policy(pol_file, "engine", "scene_query", "read_only")["code"] == "OK"
    assert evaluate_policy(pol_file, "engine", "scene_mutate", "write")["code"] == "POLICY_DENIED"

    # conflicting top-level vs service action rules: stricter wins (deny > prompt-user > allow)
    assert evaluate_policy(pol_file, "print", "send_gcode", "physical")["code"] == "POLICY_DENIED"
    staged = evaluate_policy(pol_file, "print", "start_print", "physical")
    assert staged["code"] == "APPROVAL_REQUIRED" and staged["approval_id"].startswith("apr_")

    # prompt-user single-use token consume + replay rejection
    used = set()
    tok = staged["approval_id"]
    assert evaluate_policy(pol_file, "print", "start_print", "physical", approval_token=tok, used_tokens=used)["code"] == "OK"
    assert evaluate_policy(pol_file, "print", "start_print", "physical", approval_token=tok, used_tokens=used)["code"] == "UNAUTHORIZED"

    # profile.services overrides service.mode; profile.actions overrides top-level/service actions;
    # profile.tool_denylist beats all; non-empty profile.tool_allowlist denies unlisted tools
    assert evaluate_policy(pol_file, "engine", "scene_mutate", "write", profile="dev")["code"] == "OK"
    assert evaluate_policy(pol_file, "print", "start_print", "physical", profile="dev")["code"] == "OK"
    assert evaluate_policy(pol_file, "engine", "build_publish_wasm", "privileged", profile="dev")["code"] == "POLICY_DENIED"
    assert evaluate_policy(pol_file, "engine", "scene_query", "read_only", profile="strict")["code"] == "OK"
    assert evaluate_policy(pol_file, "engine", "scene_mutate", "write", profile="strict")["code"] == "POLICY_DENIED"
PY
then
  pass "6-layer mcp-policy.toml precedence matrix simulation passes (absent->allow, 0644->auto-chmod 0600, invalid/symlink/non-regular/0o022->deny, stricter action merge, prompt-user single-use token, profile overrides)"
else
  fail "6-layer mcp-policy.toml precedence matrix simulation failed"
fi

# Test 30: [PERM-01] 0644 mode-drift self-healing & Start-Free Default doc/schema consistency
if python3 - "$REPO_ROOT" <<'PY'
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])

def read(rel):
    return (root / rel).read_text(encoding="utf-8")

# 1. All 7 canonical docs/schemas codify same-UID non-symlink 0644 -> auto-chmod 0600 self-healing
for rel in (
    "CHARTER.md",
    "policies/security.md",
    "schemas/v1/mcp-policy.schema.json",
    "protocols/owo-ctl/v1/OWOD.md",
    "protocols/owo-ctl/v1/SPEC.md",
    "schemas/v1/owo.schema.json",
    "products/owo-control.md",
):
    text = read(rel)
    assert "0644" in text and "0600" in text, f"{rel}: must codify 0644 -> auto-chmod 0600 self-healing"
    assert "same-UID" in text or "same-uid" in text.lower(), f"{rel}: must scope self-healing to same-UID regular files"

# 2. mcp-policy.schema.json fail_closed_on_invalid preserves fail-closed on symlink/foreign-UID/non-regular/corrupt
mcp = json.loads(read("schemas/v1/mcp-policy.schema.json"))
fci_desc = mcp["properties"]["fail_closed_on_invalid"]["description"]
assert "0644" in fci_desc and "chmod 0600" in fci_desc, "mcp-policy.schema.json: fail_closed_on_invalid must document 0644 auto-chmod 0600"
assert "foreign-UID" in fci_desc and "symlink" in fci_desc, "mcp-policy.schema.json: fail_closed_on_invalid must preserve symlink & foreign-UID fail-closed"

# 3. owo.schema.json fail_closed_on_mode_drift and updates.auto_apply
owo = json.loads(read("schemas/v1/owo.schema.json"))
md_desc = owo["$defs"]["security"]["properties"]["fail_closed_on_mode_drift"]["description"]
assert "0644" in md_desc and "0600" in md_desc, "owo.schema.json: fail_closed_on_mode_drift must document 0644 -> chmod 0600 self-healing"
aa_desc = owo["$defs"]["updates"]["properties"]["auto_apply"]["description"]
assert "unattended" in aa_desc.lower() or "background" in aa_desc.lower(), "owo.schema.json: updates.auto_apply must clarify unattended/background updates only"
assert "mcp-policy.toml" in aa_desc, "owo.schema.json: updates.auto_apply must distinguish explicit agent/user commands governed by mcp-policy.toml"

# 4. products/owo-mux.md & products/owo-room.md distinguish remote guests vs local agent MCP calls
for rel in ("products/owo-mux.md", "products/owo-room.md"):
    text = read(rel)
    assert "allow_unapproved_remote_input = false" in text, f"{rel}: must reference allow_unapproved_remote_input = false"
    assert "mcp-policy.toml" in text, f"{rel}: must distinguish local agent calls governed by mcp-policy.toml"

# 5. products/owo-control.md & migration-guides/AGENT-ONBOARDING.md have no stale Start-Free Default contradictions
ctrl = read("products/owo-control.md")
assert "User clicks *Install* / *Update* in a Micro-Approval Card or runs `owo install`." not in ctrl, "products/owo-control.md: stale mandatory Micro-Approval Card copy in Zone B1 install pipeline"
onboard = read("migration-guides/AGENT-ONBOARDING.md")
assert "Fail Closed Everywhere" not in onboard, "migration-guides/AGENT-ONBOARDING.md: stale '(Fail Closed Everywhere)' Pillar 2 heading"
assert "Host-Security Fail Closed" in onboard, "migration-guides/AGENT-ONBOARDING.md: Pillar 2 must use '(Host-Security Fail Closed)'"
PY
then
  pass "[PERM-01] 0644 mode-drift self-healing and Start-Free Default doc/schema consistency checks pass"
else
  fail "[PERM-01] 0644 mode-drift self-healing and Start-Free Default doc/schema consistency checks failed"
fi

# Test [SUITES-01]: Validate owo.schema.json [suites] + defaults.lazy_start_coupled_driver and Page 17 / Quick-Open docs
if python3 - "$REPO_ROOT" "$TEST_ROOT" <<'PY'
import json
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from schema_validator import validate

def read(rel: str) -> str:
    return (root / rel).read_text(encoding="utf-8")

# 1. owo.schema.json: [suites] and defaults.lazy_start_coupled_driver
owo_schema = json.loads(read("schemas/v1/owo.schema.json"))
defaults_props = owo_schema.get("$defs", {}).get("defaults", {}).get("properties", {})
lazy_prop = defaults_props.get("lazy_start_coupled_driver")
assert isinstance(lazy_prop, dict), "owo.schema.json: $defs.defaults.properties.lazy_start_coupled_driver missing"
assert lazy_prop.get("type") == "boolean", "owo.schema.json: lazy_start_coupled_driver must be boolean"
assert lazy_prop.get("default") is True, "owo.schema.json: lazy_start_coupled_driver must default to true"

suites_prop = owo_schema.get("properties", {}).get("suites")
assert isinstance(suites_prop, dict), "owo.schema.json: top-level properties.suites missing"
assert suites_prop.get("additionalProperties") is False, "owo.schema.json: suites must set additionalProperties=false"

for label, doc in [
    ("omitted suites and lazy_start_coupled_driver", {"schema_version": 1}),
    ("explicit lazy_start_coupled_driver true", {"schema_version": 1, "defaults": {"lazy_start_coupled_driver": True}}),
    ("explicit lazy_start_coupled_driver false", {"schema_version": 1, "defaults": {"lazy_start_coupled_driver": False}}),
    (
        "built-in default suites (game, hardware, print)",
        {
            "schema_version": 1,
            "suites": {
                "game": {"label": "Game Dev", "sessions": ["terminal", "pixel", "engine"], "folder_name": "Game Studio", "workspace": "~/Projects/game"},
                "hardware": {"label": "Hardware", "sessions": ["terminal", "hardware", "maker", "print"]},
                "print": {"sessions": ["terminal", "print"]},
            },
        },
    ),
    ("custom suite with minimal sessions", {"schema_version": 1, "suites": {"daily-ops": {"sessions": ["terminal", "monitor", "control"]}}}),
]:
    errs = validate(owo_schema, owo_schema, doc)
    if errs:
        raise SystemExit(f"owo.schema.json [SUITES-01] valid case {label!r} failed: {errs}")

for label, doc in [
    ("non-boolean lazy_start_coupled_driver", {"schema_version": 1, "defaults": {"lazy_start_coupled_driver": "true"}}),
    ("empty sessions array in suite", {"schema_version": 1, "suites": {"game": {"sessions": []}}}),
    ("missing sessions in suite", {"schema_version": 1, "suites": {"game": {"label": "Game"}}}),
    ("unknown surface slug in suite sessions", {"schema_version": 1, "suites": {"game": {"sessions": ["terminal", "not-a-tool"]}}}),
    ("invalid suite slug uppercase", {"schema_version": 1, "suites": {"GameSuite": {"sessions": ["terminal"]}}}),
    ("unknown key inside suite definition", {"schema_version": 1, "suites": {"game": {"sessions": ["terminal"], "extra": True}}}),
]:
    errs = validate(owo_schema, owo_schema, doc)
    if not errs:
        raise SystemExit(f"owo.schema.json [SUITES-01] invalid case {label!r} unexpectedly passed!")

# 2. Pages 17–19 (19 Pages · 65 Frames, node-id=78-2/157-93/160-93, 24 canonical components) & Quick-Open / Suites docs
for rel in ("policies/ui-design-governance.md", "design/ui-grid-and-chrome.md"):
    text = read(rel)
    assert "node-id=78-2" in text, f"{rel}: must link Figma Page 17 (node-id=78-2)"
    for page_node in ("node-id=157-93", "node-id=160-93"):
        assert page_node in text, f"{rel}: must link Figma Pages 18–19 ({page_node})"
    assert "19 Pages" in text and "65 Frames" in text, f"{rel}: must reflect 19 Pages · 65 Frames"
    assert "icon/tickets" in text and "icon/helper" in text, f"{rel}: must document canonical Page 17 chrome/action icon components"
    assert "owo_mux_open_suite" in text and "owo open" in text, f"{rel}: must document Quick-Open & Suites (owo open, owo_mux_open_suite)"
    assert "lazy_start_coupled_driver" in text, f"{rel}: must document lazy coupled driver behavior"

# 2b. Page 08 Frame 05 (OwO Speak Floating Dictation Pill All 11 States) & 19-page/65-frame manifest/PNG parity
figma_manifest = json.loads(read("design/figma/manifest.json"))
assert figma_manifest["pageCount"] == 19 and figma_manifest["frameCount"] == 65, "manifest.json must declare 19 pages / 65 frames"
assert len(figma_manifest["pages"]) == 19, f"manifest.json must list 19 pages, got {len(figma_manifest['pages'])}"
manifest_pngs = {f["png"] for p in figma_manifest["pages"] for f in p["frames"]}
disk_pngs = {f"frames/{p.name}" for p in (root / "design/figma/frames").glob("*.png")}
assert len(manifest_pngs) == 65 and manifest_pngs == disk_pngs, f"manifest/PNG mismatch: {len(manifest_pngs)} in manifest vs {len(disk_pngs)} on disk"
page08 = next(p for p in figma_manifest["pages"] if p["page"] == "08")
assert page08["frameCount"] == 5 and len(page08["frames"]) == 5, "Page 08 must declare 5 frames"
frame05 = page08["frames"][4]
assert frame05["nodeId"] == "224:361", f"unexpected Page 08 Frame 05 nodeId: {frame05['nodeId']}"
assert (root / "design/figma" / frame05["png"]).is_file(), f"missing exported PNG: {frame05['png']}"
speak_doc = read("products/owo-speak.md")
assert "node-id=224-361" in speak_doc, "products/owo-speak.md must link Page 08 Frame 05 (node-id=224-361)"
for hud_state in ("Hidden", "Resting", "Starting", "Listening", "CommandListening", "Processing", "MeetingRecording", "MeetingDetected", "Committed", "Error", "Sleeping"):
    assert hud_state in speak_doc, f"products/owo-speak.md must document HudState {hud_state}"

for rel in ("products/owo-mux.md", "products/owo-control.md"):
    text = read(rel)
    assert "owo open" in text, f"{rel}: must document owo open <tool|suite>"
    assert "mux.open_suite" in text, f"{rel}: must document mux.open_suite"
    assert "lazy_start_coupled_driver" in text, f"{rel}: must document lazy coupled driver behavior"
    for suite_slug in ("game", "hardware", "print"):
        assert suite_slug in text, f"{rel}: must document built-in suite {suite_slug}"
PY
then
  pass "[SUITES-01] owo.schema.json [suites] + lazy_start_coupled_driver and Page 17 / Quick-Open docs pass"
else
  fail "[SUITES-01] owo.schema.json [suites] + lazy_start_coupled_driver and Page 17 / Quick-Open docs failed"
fi

printf '\nSummary: %d passed, %d failed\n' "$PASS_COUNT" "$FAIL_COUNT"
if [ "$FAIL_COUNT" -ne 0 ]; then
  exit 1
fi
