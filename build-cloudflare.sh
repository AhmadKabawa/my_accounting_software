#!/usr/bin/env bash
set -euo pipefail

: "${SUPABASE_URL:?Set SUPABASE_URL in Cloudflare build variables}"
: "${SUPABASE_ANON_KEY:?Set SUPABASE_ANON_KEY in Cloudflare build variables}"

if [[ ! -d assets/images ]]; then
  echo "Missing assets/images: add the project images to the repository before building." >&2
  exit 1
fi

flutter_dir="$(mktemp -d)/flutter"
git clone --depth 1 --branch 3.38.1 https://github.com/flutter/flutter.git "$flutter_dir"
export PATH="$flutter_dir/bin:$PATH"
flutter --version
flutter pub get --enforce-lockfile
flutter build web --release \
  --dart-define="SUPABASE_URL=$SUPABASE_URL" \
  --dart-define="SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY"
