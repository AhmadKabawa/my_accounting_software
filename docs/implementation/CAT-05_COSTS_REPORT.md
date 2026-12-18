# CAT-05 — Costs implementation report

## Scope completed in this branch

- Added the CAT-05 feature specification at `docs/design/specs/CAT-05_costs.md`.
- Added costs domain entities for variant cost rows, immutable cost adjustments, and server-calculated cost previews.
- Added a constrained server-list query model with the three permitted sort fields.
- Added costs REST/RPC endpoint declarations and a remote data source.
- Implemented read access through `variant_costs` and `cost_adjustments`; all cost changes are routed through `set_variant_cost` and `set_model_cost` RPCs. The client does not write either table directly.
- Added a repository contract/implementation and decimal/reason input validation.
- Added focused validator tests.

## Files added

- `docs/design/specs/CAT-05_costs.md`
- `lib/app/features/costs/data/costs_endpoints.dart`
- `lib/app/features/costs/data/costs_remote_data_source.dart`
- `lib/app/features/costs/data/costs_repository_impl.dart`
- `lib/app/features/costs/domain/cost_adjustment.dart`
- `lib/app/features/costs/domain/cost_change_preview.dart`
- `lib/app/features/costs/domain/cost_entry.dart`
- `lib/app/features/costs/domain/cost_input_validator.dart`
- `lib/app/features/costs/domain/costs_query.dart`
- `lib/app/features/costs/domain/costs_repository.dart`
- `test/features/costs/domain/cost_input_validator_test.dart`

## Remaining work / gaps

The feature is not complete. Presentation screens and cubits, DI registration, pricing routes and route registry integration, shell navigation, localization registration, permissions-based UI gating, data-source/repository/cubit/widget tests, responsive/RTL verification, and the final implementation checklist remain to be done.

The list/history PostgREST relationship projections and filters have not been verified against a live backend. The preview RPC response shape also needs confirmation with backend fixtures. No migrations or database permissions were changed.

## Validation

- No local Flutter/Dart toolchain or checkout is available in this execution environment.
- Flutter tests, analyzer, formatter, Chrome/runtime checks, and live backend verification have not been run.
- GitHub Actions has not yet been used to validate this implementation.

## Security note

The authenticated-role TRUNCATE grants on cost-related tables documented in the task remain unchanged. They require owner-side remediation because TRUNCATE bypasses row-level security; this branch intentionally does not alter database grants.
