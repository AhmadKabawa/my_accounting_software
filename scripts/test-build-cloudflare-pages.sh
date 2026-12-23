#!/usr/bin/env bash
set -euo pipefail

build_script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/build-cloudflare-pages.sh"
temp_dir="$(mktemp -d)"
trap 'rm -f -- "$temp_dir/flutter" "$temp_dir/args"; rmdir -- "$temp_dir"' EXIT

cat > "$temp_dir/flutter" <<'STUB'
#!/usr/bin/env bash
set -eu
if [[ "$2" == build ]]; then
  printf '%s\n' "$@" > "$BUILD_ARGS"
fi
STUB
chmod +x "$temp_dir/flutter"

export PATH="$temp_dir:$PATH"
export BUILD_ARGS="$temp_dir/args"
export SUPABASE_URL=https://example.invalid
export SUPABASE_ANON_KEY=header.eyJyb2xlIjoiYW5vbiJ9.signature
export GOOGLE_CLIENT_ID=test
unset CF_PAGES CF_PAGES_BRANCH
unset PRODUCT_WORK_PANEL PRODUCT_WORK_PANEL_ALL_ROLES PRODUCT_ROLLUPS PRODUCT_ACTIVITY

assert_flags() {
  local expected
  for expected in "$@"; do
    if ! grep -Fxq -- "--dart-define=$expected" "$BUILD_ARGS"; then
      printf 'Missing build argument %s\n' "$expected" >&2
      return 1
    fi
  done
}

assert_defaults() {
  assert_flags "PRODUCT_WORK_PANEL=$1" "PRODUCT_WORK_PANEL_ALL_ROLES=$1" \
    "PRODUCT_ROLLUPS=$1" "PRODUCT_ACTIVITY=$1"
}

CF_PAGES_BRANCH=feat/example bash "$build_script"
assert_defaults true

CF_PAGES_BRANCH=main bash "$build_script"
assert_defaults false

bash "$build_script"
assert_defaults false

CF_PAGES_BRANCH=feat/example PRODUCT_WORK_PANEL=false PRODUCT_ROLLUPS=false \
  bash "$build_script"
assert_flags PRODUCT_WORK_PANEL=false PRODUCT_WORK_PANEL_ALL_ROLES=true \
  PRODUCT_ROLLUPS=false PRODUCT_ACTIVITY=true

CF_PAGES_BRANCH=main PRODUCT_WORK_PANEL_ALL_ROLES=true PRODUCT_ACTIVITY=true \
  bash "$build_script"
assert_flags PRODUCT_WORK_PANEL=false PRODUCT_WORK_PANEL_ALL_ROLES=true \
  PRODUCT_ROLLUPS=false PRODUCT_ACTIVITY=true
