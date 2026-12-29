#!/usr/bin/env bash
# Writes migrations 116/117 exactly as recorded in the target database.
# Usage: bash tool/export_cat10_116_117.sh /path/to/temporary/output
# Set DB_URL in your environment before calling the exporter.
set -euo pipefail
: "${DB_URL:?set DB_URL}"
output_dir=${1:?provide an existing output directory}
for m in 116_sales_return_customer 117_product_reorder_policy; do
  n=${m%%_*}; rest=${m#*_}
  out="$output_dir/${n}_cat10_${rest}.sql"
  case "$n" in
    116) version=20261229192126 ;;
    117) version=20261229192227 ;;
  esac
  [ ! -e "$out" ] || { echo "refusing to overwrite: $out" >&2; exit 1; }
  body=$(PGOPTIONS="-c default_transaction_read_only=on" psql -d "$DB_URL" -X -At -v ON_ERROR_STOP=1 -c "select array_to_string(statements,E';\n') from supabase_migrations.schema_migrations where name='cat10_${m}' and version='$version' and cardinality(statements)=1")
  [ -n "$body" ] || { echo "missing: cat10_${m}" >&2; exit 1; }
  printf 'begin;\n%s;\ncommit;\n' "${body%;}" > "$out"
  echo "wrote $out"
done
