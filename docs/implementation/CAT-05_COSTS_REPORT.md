# CAT-05 — Costs implementation report

## Implemented scope

- Added the CAT-05 feature specification and layered costs feature (data/domain/presentation/DI).
- Added cost-entry, currency, audit-adjustment, preview, list-query, history-query and input-validation domain contracts.
- Added server-paged costs and read-only audit history screens with sorting, search, currency, target-type and date filters.
- Added active-currency selection, variant/model cost editor, required reason validation, dirty-form guard, duplicate-submit protection, base-currency-only preview and model affected-variant count.
- Model variant enumeration queries `product_variants`, so variants without a pre-existing cost row are not silently omitted.
- All cost writes use the documented `set_variant_cost` and `set_model_cost` RPCs. Preview uses `preview_cost_change`. The client does not write `variant_costs` or `cost_adjustments` directly.
- Amount parsing and display use Money/AmountFormatter and currency rounding metadata; null last-purchase cost is represented as the common no-value state.
- Added view/manage permission gates, Arabic/English localization keys, DI registration, costs route declarations, pricing shell destinations and route/sidebar tests.
- Pricing imports the costs route barrel (`costs_routes.dart`) rather than the costs Go-route implementation directly, preserving the feature boundary rule.

## Files added

- `docs/design/specs/CAT-05_costs.md`
- `lib/app/features/costs/data/costs_endpoints.dart`
- `lib/app/features/costs/data/costs_remote_data_source.dart`
- `lib/app/features/costs/data/costs_repository_impl.dart`
- `lib/app/features/costs/domain/cost_adjustment.dart`
- `lib/app/features/costs/domain/cost_change_preview.dart`
- `lib/app/features/costs/domain/cost_currency.dart`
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
- `lib/app/features/costs/presentation/routing/costs_route_items.dart`
- `lib/app/features/costs/presentation/routing/costs_go_routes.dart`
- `lib/app/features/costs/presentation/costs_screen.dart`
- `lib/app/features/costs/presentation/costs_history_screen.dart`
- `test/features/costs/domain/cost_input_validator_test.dart`
- `test/features/costs/domain/cost_entry_test.dart`
- `test/features/costs/domain/costs_query_test.dart`
- `test/features/costs/domain/costs_history_query_test.dart`
- `test/features/costs/domain/cost_adjustment_currency_test.dart`
- `test/features/costs/data/costs_remote_data_source_test.dart`
- `test/features/costs/data/costs_repository_impl_test.dart`
- `test/features/costs/presentation/costs_form_cubit_test.dart`
- `test/features/costs/presentation/costs_list_history_cubit_test.dart`

Shared integration changes are limited to `lib/app/app_di.dart`, `lib/app/localization/key_registry.dart`, `lib/app/shell/destinations.dart`, the pricing Go-route composition, and the pricing route/sidebar test.

## CI findings and corrections

The completed run on head `05685e8f0102cd7864a9413ab577d83ca8834ae5` found and prompted these CAT-05 fixes:

- Explicitly typed active-currency JSON list conversion and removed unnecessary casts.
- Removed an unused import in the form cubit.
- Replaced localized string concatenation in the model affected-variant count.
- Corrected the cross-feature route import to go through `costs_routes.dart`.
- Corrected explicit zero-decimal preservation in CostEntry parsing.
- Added remote data-source tests for currency filtering, paged list query projection, preview RPC body, variant/model RPC bodies and model variant enumeration.
- Added repository tests for paged-result conversion and permission failure mapping.
- Added list/history cubit tests for server filters, pagination reset, allowed sort fields and retry; added form-cubit lifecycle tests for preview failure, model save and duplicate submit.
- Fixed the history end-date filter to use the next local calendar day as an exclusive upper bound (including daylight-saving transitions), and added a remote data-source regression test.

## Known CI baseline failures outside this feature

The base branch `vscode` at `fc8f2d9ba450d849842f5a1b58160ef0b8be990f` already had a failed Actions run (`50404327865`). Its failures match the unrelated failures seen during CAT-05 verification:

- Existing presentation/list-config line-limit violations in exchange-rates and currency/pricing files.
- Existing catalog lookup consistency test failure.
- These are outside CAT-05 and outside the authorized change scope. No architecture tests were weakened and no unrelated files were changed to mask them.

## Remaining verification limits

- The latest full CI run (`50426198380`) completed with Analyze successful, shards 0/2/4 successful, and shards 1/3 failing on existing Finance/Catalog architecture checks; the CI gate consequently failed. The CAT-05 route registry test passed after its discovery-pattern correction. A fresh run for the current head is pending and must be inspected before merge.
- Full widget-level coverage for the specified 360/600/900/1200 breakpoints, RTL/LTR and light/dark themes is not complete; current new tests cover domain validation/parsing, remote data source, repository mapping and cubit behavior.
- Live backend verification of PostgREST relation projections, pagination count semantics, date filter syntax, and RPC response shape remains outstanding.
- No local Flutter/Dart toolchain or checkout is available in this environment; no local `dart format`, Flutter test, Chrome/runtime, or live backend run is claimed.

## Security note

The authenticated-role TRUNCATE grants on cost-related tables documented in the task remain unchanged. TRUNCATE bypasses row-level security; the owner must revoke the grant. This branch intentionally does not alter database grants or migrations.

## Integration

- Integrated the picker consolidation branch into `integration/picker-finance-costs-combined` at merge commit `80632989fe072fa5ce441ab728d021809b2c0042`.
- Removed only the three orphan finance part files: `currency_editor_dialog_form.dart`, `exchange_rate_editor_dialog_form.dart`, and `exchange_rates_data_section.dart`. The retained currency/exchange-rate dialogs and `exchange_rates_list_data_section.dart` remain untouched.
- Corrected the cost-list projection to use `product_variants.variant_name` and the documented `product_variants → products` relationship; removed the unsupported color/size joins. The audit projection now requests currency rounding metadata.
- Updated the cost-entry model and its parsing test to use `variantName`. The two-stage server search, audit target-name enrichment, base-currency rounding in history, and requested widget matrix remain pending implementation/verification.
- No SQL, migration, revoke, database write, PR #140, or `docs/single-use-component-audit` changes were made.
- Security note: TRUNCATE remains granted to `authenticated` on `cost_adjustments`, `product_colors`, and `product_color_components`; no revoke was executed.

## Remaining verification limits

- Live PostgREST query verification has not been performed.
- Chrome application/runtime verification has not been performed.
- No local Flutter/Dart execution or formatting is claimed. CI must be rerun on the final SHA.

## Current checkpoint

- Branch: `integration/picker-finance-costs-combined`
- Base target: `vscode`
- Current head: `c0005b4335afdc8a163830e66d8b067b49546753`
- Previous green integration run before this merge: https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50432428174 (SHA `64d12dab20ba7bfd1d0f702951e554983a3ab11e`).
- Current branch run on merge SHA `80632989fe072fa5ce441ab728d021809b2c0042`: https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50433081995 (Analyze failed; all five test shards passed; CI gate failed).
- A new run on the updated head is required; no green run is yet recorded for the current head.
- Keep any PR as Draft; do not merge.
