#!/usr/bin/env bash
set -euo pipefail

: "${SUPABASE_URL:?Set SUPABASE_URL in the Pages build environment}"
: "${SUPABASE_ANON_KEY:?Set SUPABASE_ANON_KEY to the public anon key}"
: "${GOOGLE_CLIENT_ID:?Set GOOGLE_CLIENT_ID to the Google Web OAuth client ID}"

# Catch accidental use of the legacy service_role key before bundling the app.
node <<'NODE'
const parts = process.env.SUPABASE_ANON_KEY.split('.');
try {
  const claims = JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8'));
  if (parts.length === 3 && claims.role === 'anon') process.exit(0);
} catch {
  // Report only the variable name and expected key type.
}
console.error('SUPABASE_ANON_KEY must be the public Supabase anon key.');
process.exit(1);
NODE

# Match the Flutter version in .github/workflows/flutter-ci.yml.
flutter_version=3.38.1
if [[ "${CF_PAGES:-}" == 1 ]]; then
  flutter_checkout="$(mktemp -d)"
  git clone --quiet --depth 1 --branch "$flutter_version" \
    https://github.com/flutter/flutter.git "$flutter_checkout"
  export PATH="$flutter_checkout/bin:$PATH"
fi

flutter --suppress-analytics pub get --enforce-lockfile

product_feature_default=false
if [[ "${CF_PAGES_BRANCH:-main}" != main ]]; then
  product_feature_default=true
fi

flutter --suppress-analytics build web --release --no-pub \
  --dart-define=PRINT_WEB_SERIAL=true \
  --dart-define="SUPABASE_URL=$SUPABASE_URL" \
  --dart-define="SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY" \
  --dart-define="GOOGLE_CLIENT_ID=$GOOGLE_CLIENT_ID" \
  --dart-define="LOGIN_EMAIL_DOMAIN=${LOGIN_EMAIL_DOMAIN:-store.local}" \
  --dart-define="PRODUCT_WORK_PANEL=${PRODUCT_WORK_PANEL-$product_feature_default}" \
  --dart-define="PRODUCT_WORK_PANEL_ALL_ROLES=${PRODUCT_WORK_PANEL_ALL_ROLES-$product_feature_default}" \
  --dart-define="PRODUCT_ROLLUPS=${PRODUCT_ROLLUPS-$product_feature_default}" \
  --dart-define="PRODUCT_ACTIVITY=${PRODUCT_ACTIVITY-$product_feature_default}"
