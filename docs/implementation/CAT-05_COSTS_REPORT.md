# CAT-05 — Costs implementation report

## Scope completed in this branch

- Added the CAT-05 feature specification at `docs/design/specs/CAT-05_costs.md`.
- Added costs domain entities for variant cost rows, immutable cost adjustments, and server-calculated cost previews.
- Added a constrained server-list query model with the three permitted sort fields.
- Added costs REST/RPC endpoint declarations and a remote data source.
- Implemented read access through `variant_costs` and `cost_adjustments`; all cost changes are routed through `set_variant_cost` and `set_model_cost` RPCs. The client does not write either table directly.
- Added a repository contract/implementation and decimal/reason input validation.
- Added focused validator tests, numeric parsing tests, costs query constraint tests, and form-cubit lifecycle tests (currency/model variant loading, preview failure, model RPC, and duplicate-submit suppression).
- Added a paged costs list cubit, read-only history cubit, and cost form cubit.
- Added active currency lookup and selection, variant/model RPC editor, base-currency-only impact preview, and model variant impact count.
- Added server-side search/currency filters to the costs list and target/date filters to history.
- Added currency-aware audit history display.
- Added Arabic/English costs keys and registered them in the localization key registry.
- Registered costs dependencies in the application composition root.
- Added costs and history screens and mounted both destinations in the pricing shell.

## Files added

- `docs/design/specs/CAT-05_costs.md`
- `lib/app/features/costs/data/costs_endpoints.dart`
- `lib/app/features/costs/data/costs_remote_data_source.dart`
- `lib/app/features/costs/data/costs_repository_impl.dart`
- `lib/app/features/costs/domain/cost_adjustment.dart`
- `lib/app/features/costs/domain/cost_change_preview.dart`
- `lib/app/features/costs/domain/cost_entry.dart`
- `lib/app/features/costs/domain/costs_history_query.dart`
- `lib/app/features/costs/domain/cost_input_validator.dart`
- `lib/app/features/costs/domain/costs_query.dart`
- `lib/app/features/costs/domain/costs_repository.dart`
- `lib/app/features/costs/di/costs_di.dart`
- `lib/app/features/costs/presentation/cubit/costs_list_cubit.dart`
- `lib/app/features/costs/presentation/cubit/costs_list_effect.dart`
- `lib/app/features/costs/presentation/cubit/costs_history_cubit.dart`
- `lib/app/features/costs/presentation/cubit/costs_form_cubit.dart`
- `lib/app/features/costs/presentation/cost_editor_dialog.dart`
- `lib/app/features/costs/presentation/localization/costs_keys.dart`
- `lib/app/features/costs/presentation/routing/costs_routes.dart`
- `lib/app/features/costs/presentation/routing/costs_go_routes.dart`
- `lib/app/features/costs/presentation/costs_screen.dart`
- `lib/app/features/costs/presentation/costs_history_screen.dart`
- `test/features/costs/domain/cost_input_validator_test.dart`
- `test/features/costs/domain/cost_entry_test.dart`
- `test/features/costs/domain/costs_query_test.dart`
- `test/features/costs/domain/costs_history_query_test.dart`
- `test/features/costs/domain/cost_adjustment_currency_test.dart`
- Updated `lib/app/app_di.dart`, `lib/app/localization/key_registry.dart`, `lib/app/shell/destinations.dart`, pricing route declarations, and `test/features/pricing/pricing_routes_and_sidebar_test.dart`.

## Remaining work / gaps

The main feature flows are now present: costs list and history, server filters, active currency selection, variant/model cost RPC editor, base-currency preview, model affected-variant count, manage-permission gating, and dirty-form protection. Remaining work is comprehensive fake-client data-source/repository tests, form/list/history cubit and widget tests, breakpoint/RTL/light-dark checks, final successful CI, and live backend contract verification.

The list/history PostgREST relationship projections and filters have not been verified against a live backend. The preview RPC response shape also needs confirmation with backend fixtures. No migrations or database permissions were changed.

## Validation

- No local Flutter/Dart toolchain or checkout is available in this execution environment.
- GitHub Actions did run against earlier intermediate commits. The initial Analyze job identified an unused Dio import, which was removed in commit `3f46809e4a0b4b79a5454842c1592ce3f9929420`.
- Subsequent workflow runs were cancelled as newer commits superseded the previous branch head; the latest branch head has a queued Actions run; no final green Analyze/test run is recorded yet.
- No local formatter, Chrome/runtime, or live backend verification was performed.

## Security note

The authenticated-role TRUNCATE grants on cost-related tables documented in the task remain unchanged. They require owner-side remediation because TRUNCATE bypasses row-level security; this branch intentionally does not alter database grants.


## Current branch checkpoint

- Branch: `feat/cat05-costs`
- Draft PR: https://github.com/AhmadKabawa/my_accounting_software/pull/247
- Shell destinations and route/sidebar tests now include both costs and cost history.
- CI run history: https://github.com/AhmadKabawa/my_accounting_software/actions?query=branch%3Afeat%2Fcat05-costs


## Follow-up corrections

- Typed the active-currency JSON list conversion explicitly to satisfy the API client's list factory contract.
- Replaced concatenated affected-variant label/count text with separate localized and numeric widgets.
- Preserved explicit all-zero decimal string scale while continuing to normalize non-zero values through Money.
- Added form-cubit tests for currency and model-variant lookup, non-blocking preview failures, model save dispatch, and duplicate-submit protection.
- Changed model variant enumeration to query product_variants rather than variant_costs, avoiding omission of variants that have not yet had a cost row.

## Latest checkpoint

- Latest branch head: `c4765a4c66ad37a9baf9c3fbbbb6d47ac85abce4`
- Draft PR #247 remains open against `vscode`: https://github.com/AhmadKabawa/my_accounting_software/pull/247
- The latest observed workflow attempt was cancelled during a newer push; this is not a passing validation. Re-run and inspect Analyze plus all five test shards before declaring completion.
