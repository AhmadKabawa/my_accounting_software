# FX migrations applied on 2026-12-26

Project: Supabase `mgtkjmkaydqrugvhplci`.

| Migration | Recorded version | Name | Status |
|---|---|---|---|
| FX-71 | `20261226000932` | `fx_rate_field` | Applied |

## Migration file integrity

`migrations/71_fx_rate_field.sql` was compared byte-for-byte with the `statements` value recorded for version `20261226000932` in `supabase_migrations.schema_migrations`. The contents match exactly (29,889 UTF-8 characters); no SQL was changed while archiving it. The recorded migration was not reapplied during this task.

## SQL acceptance test

`tests/71_fx_rate_field_tests.sql` was executed after the migration on the project above, in its own transaction. The complete script reached its final `ROLLBACK` and the SQL execution tool returned `[]` without an SQL error. The DO block emits no result rows, so `[]` is the recorded tool output. The fixtures and test-side writes were rolled back.

This is SQL-level evidence only. No PostgREST/REST request, application JWT flow, or end-to-end client test was performed.

## Rollback policy

`rollbacks/71_fx_rate_field_rollback.sql` is retained as a guarded recovery artifact, not a routine cleanup script. Run it only with an explicit owner decision, after stopping dependent client writes and confirming there are no draft purchase invoices relying on `fx_selection` and no manual-cost audit rows (`cost_adjustments.fx_manual_by`) that would be discarded. Its opening guard aborts when it detects incompatible saved draft or manual audit data. Back up the database and review the current deployed function definitions and dependent objects before any rollback. Never use this file to replay or reverse the migration as part of ordinary deployment.

## Archived files

- `migrations/71_fx_rate_field.sql` — exact applied migration source.
- `rollbacks/71_fx_rate_field_rollback.sql` — guarded rollback source.
- `tests/71_fx_rate_field_tests.sql` — rollback-only SQL acceptance test.
