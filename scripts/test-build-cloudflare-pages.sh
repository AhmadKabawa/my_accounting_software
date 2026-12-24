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

assert_build() {
  assert_flags PRINT_WEB_SERIAL=true "SUPABASE_URL=$SUPABASE_URL"
  if grep -Eq '^--dart-define=(PRODUCT_WORK_PANEL(_ALL_ROLES)?|PRODUCT_ROLLUPS|PRODUCT_ACTIVITY)=' "$BUILD_ARGS"; then
    printf 'Retired product visibility flags were forwarded\n' >&2
    return 1
  fi
}

CF_PAGES_BRANCH=feat/example bash "$build_script"
assert_build

CF_PAGES_BRANCH=main PRODUCT_WORK_PANEL=false PRODUCT_ROLLUPS=false \
  bash "$build_script"
assert_build
