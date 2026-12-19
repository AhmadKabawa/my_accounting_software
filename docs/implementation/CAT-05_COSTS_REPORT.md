## Latest verification checkpoint — 2026-12-19 (follow-up)

- PR run [#50444145743](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50444145743) on SHA `1ee2cd6cc3a5d55632a514cd2d9725cf68cfd29d`: Analyze passed; shards 0, 1, 3 and 4 passed; shard 2 failed only in the cost-editor validation widget test. The uploaded test event confirms the invalid-cost message assertion failed at test line 95; no other test failure was reported.
- Source review confirms the editor calls `CostInputValidator.validateCost` and sets the translated inline error when Save invokes `_save`. The earlier test used a broad text finder for the Save action and did not assert that the entered text reached the field or that the action was enabled. The test now asserts the exact controller value, locates the footer action by `AppButton.labelKey == CommonKeys.save`, and asserts the action is enabled before tapping it. This is a test-observability correction; validation rules and expected error remain unchanged.
- Follow-up commit: `32e32069a6bae25eba29932015ee77c0f862b424`. CI must be evaluated on this exact new head; the prior run is not proof of success.
- PR #253 remains open as Draft against `vscode`; no merge was performed.

# CAT-05 — Costs implementation report

## Latest verification checkpoint — 2026-12-19

- Latest completed PR run before the current head: [Run #50443255776](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50443255776), SHA `ff387ab8550fe33b984501cfe4fcfd169ebaf001`. Analyze and four of five test shards passed; shard 2/5 failed only in `cost editor requires a reason and rejects more than four decimals`. The captured test event identifies the assertion at `cost_editor_dialog_test.dart:86`: the expected invalid-cost message was absent. The test had been locating an input by positional/type assumptions rather than the editor's semantic field identity.
- Follow-up commits: `c68168d` attempted a positional selector; subsequent inspection showed positional selection was not a reliable contract. `abf265d78ed897b014f74d005074d63e562d6c75` now locates the `AppTextField` by `CostsKeys.averageCost` and enters text into its descendant `TextFormField`, with uniqueness assertions. No validation logic or test expectation was weakened.
- Current PR head: `abf265d78ed897b014f74d005074d63e562d6c75`. A fresh PR/Push CI run for this exact SHA has not yet appeared at the time of this checkpoint; the immediately preceding run on `c68168d` is not evidence for the current head. Do not mark this task complete until Analyze, all five full-test shards and CI gate succeed on the same final SHA.
- PR #253 remains open as Draft against `vscode`; no merge was performed.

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

- Integrated picker consolidation into `integration/picker-finance-costs-combined` at merge commit `80632989fe072fa5ce441ab728d021809b2c0042`.
- Deleted exactly the three approved orphan files: `currency_editor_dialog_form.dart`, `exchange_rate_editor_dialog_form.dart`, and `exchange_rates_data_section.dart`. Retained the primary currency/exchange-rate dialogs and `exchange_rates_list_data_section.dart`.
- Costs list projection now selects `product_variants(sku,variant_name,products(id,name))`; no unsupported `colors` or `sizes` joins remain. `CostEntry` and the list display use `variantName`.
- Cost search is two-stage: sanitized/truncated query, variant SKU/name search, product-name search, product-to-variant lookup, deduplicated IDs, then `variant_id=in.(...)`. Empty sanitized input falls back to unfiltered listing; empty ID sets avoid the costs query; over-500 ID sets are capped and display the translated `حدّد البحث أكثر` hint.
- Audit history selects currency rounding metadata, resolves visible VARIANT and PRODUCT names in batched lookups, falls back to `#id` without failing the page, translates known/unknown target types, and formats entered/base amounts with `Money` and `AmountFormatter`.
- Added data-source search/history tests and widget coverage for costs list, history and editor validation. The list/history widget tests exercise 360/600/900/1200 widths, RTL/LTR and light/dark themes. Existing form-cubit coverage continues to test duplicate-submit protection.
- No SQL, migration, revoke, database write, PR #140, or `docs/single-use-component-audit` changes were made. TRUNCATE remains granted to `authenticated` on `cost_adjustments`, `product_colors`, and `product_color_components`; no revoke was executed.

## Original Analyze diagnostics (80632989f)

The failing Analyze job emitted 182 diagnostics, all from the two orphan `*_editor_dialog_form.dart` files. The exact analyzer diagnostic text is preserved below (including the two `unused_element` warnings):

```text
error • Undefined class '_CurrencyEditorDialogState' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:3:40 • undefined_class
error • Undefined class 'Widget' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:4:3 • undefined_class
warning • The declaration '_buildForm' isn't referenced • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:4:10 • unused_element
error • Undefined class 'BuildContext' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:5:5 • undefined_class
error • Undefined class 'VoidCallback' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:6:19 • undefined_class
error • The name 'CurrencyFormCubit' isn't a type, so it can't be used as a type argument • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:9:9 • non_type_as_type_argument
error • The name 'CurrencyFormStatus' isn't a type, so it can't be used as a type argument • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:10:9 • non_type_as_type_argument
error • The name 'CurrencyFormEffect' isn't a type, so it can't be used as a type argument • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:11:9 • non_type_as_type_argument
error • The name 'CurrencyFormCubit' isn't a type, so it can't be used as a type argument • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:13:29 • non_type_as_type_argument
error • Undefined name '_fields' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:14:17 • undefined_identifier
error • Undefined name 'widget' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:15:15 • undefined_identifier
error • Undefined name 'CrudEditorMode' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:16:15 • undefined_identifier
error • Undefined name 'CrudEditorMode' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:17:15 • undefined_identifier
error • The name 'CrudEditorLabels' isn't a class • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:18:23 • creation_with_non_type
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:19:21 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:20:22 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:21:27 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:22:21 • undefined_identifier
error • Undefined name 'CommonKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:23:17 • undefined_identifier
error • Undefined name 'CommonKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:24:19 • undefined_identifier
error • Undefined name 'CurrencyFormStatus' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:26:31 • undefined_identifier
error • Undefined class 'CurrencySavedEffect' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:28:11 • undefined_class
error • Undefined class 'CurrencySaveFailedEffect' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:29:11 • undefined_class
error • Undefined name '_save' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:32:17 • undefined_identifier
error • Undefined name '_extraDirty' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:33:21 • undefined_identifier
error • Undefined name '_countryId' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:36:13 • undefined_identifier
error • Undefined name '_initialCountry' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:36:26 • undefined_identifier
error • Undefined name '_active' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:37:13 • undefined_identifier
error • Undefined name '_initialActive' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:37:23 • undefined_identifier
error • Undefined name '_method' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:38:13 • undefined_identifier
error • Undefined name '_initialMethod' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:38:23 • undefined_identifier
error • Undefined name '_initialCountry' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:40:15 • undefined_identifier
error • The name 'CountryPickerCubit' isn't a type, so it can't be used as a type argument • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:41:26 • non_type_as_type_argument
error • Undefined name '_initialCountry' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:41:57 • undefined_identifier
error • Undefined name '_countryId' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:45:13 • undefined_identifier
error • Undefined name '_active' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:46:13 • undefined_identifier
error • Undefined name '_method' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:47:13 • undefined_identifier
error • Undefined name 'MoneyRoundingMethod' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:47:23 • undefined_identifier
error • Undefined name 'CrossAxisAlignment' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:52:31 • undefined_identifier
error • Undefined name '_code' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:55:27 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:56:25 • undefined_identifier
error • Undefined name 'widget' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:57:25 • undefined_identifier
error • Undefined name 'TextDirection' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:58:30 • undefined_identifier
error • Undefined name 'TextCapitalization' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:59:35 • undefined_identifier
error • Undefined name 'TextInputFormatter' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:62:17 • undefined_identifier
error • Undefined name 'AppValidator' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:70:34 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:72:20 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:72:45 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:73:28 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:75:21 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:75:46 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:76:21 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:76:47 • undefined_identifier
error • Undefined name 'CurrencyDraftValidator' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:80:21 • undefined_identifier
error • Undefined name 'CurrencyValidationIssue' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:81:21 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:82:26 • undefined_identifier
error • Undefined name '_name' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:88:27 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:89:25 • undefined_identifier
error • Undefined name 'AppValidator' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:90:33 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:92:18 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:92:43 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:93:26 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:95:19 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:95:44 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:96:19 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:96:45 • undefined_identifier
error • Undefined name '_symbol' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:102:27 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:103:25 • undefined_identifier
error • Undefined name 'AppValidator' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:104:33 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:106:18 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:107:26 • undefined_identifier
error • Undefined name 'ValidationRule' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:109:19 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:109:45 • undefined_identifier
error • Undefined name '_countryId' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:115:22 • undefined_identifier
error • Undefined name '_countryId' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:119:51 • undefined_identifier
error • Undefined name '_places' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:123:27 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:124:25 • undefined_identifier
error • Undefined name 'TextInputType' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:125:29 • undefined_identifier
error • Undefined name 'FilteringTextInputFormatter' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:127:17 • undefined_identifier
error • Undefined name '_placesError' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:130:26 • undefined_identifier
error • Undefined name '_increment' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:134:27 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:135:25 • undefined_identifier
error • Undefined name 'TextInputType' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:136:35 • undefined_identifier
error • Undefined name 'TextDirection' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:139:30 • undefined_identifier
error • Undefined name '_incrementError' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:140:26 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:143:21 • undefined_identifier
error • The name 'MoneyRoundingMethod' isn't a type, so it can't be used as a type argument • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:144:35 • non_type_as_type_argument
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:145:22 • undefined_identifier
error • Undefined name 'MoneyRoundingMethod' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:148:26 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:149:26 • undefined_identifier
error • Undefined name 'MoneyRoundingMethod' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:152:26 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:153:26 • undefined_identifier
error • Undefined name 'MoneyRoundingMethod' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:156:26 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:157:26 • undefined_identifier
error • Undefined name '_method' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:160:26 • undefined_identifier
error • Undefined name '_method' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:162:35 • undefined_identifier
error • Undefined name 'widget' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:166:17 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:166:58 • undefined_identifier
error • Undefined name '_active' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:168:22 • undefined_identifier
error • Undefined name '_active' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:169:25 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:170:21 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:171:21 • undefined_identifier
error • Undefined name 'widget' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:172:26 • undefined_identifier
error • Undefined name '_active' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:175:41 • undefined_identifier
error • Undefined class 'Widget' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:183:3 • undefined_class
error • Undefined name '_places' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:185:27 • undefined_identifier
error • Undefined name 'Decimal' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:186:17 • undefined_identifier
error • Undefined name '_increment' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:186:31 • undefined_identifier
error • Undefined name '_method' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:190:17 • undefined_identifier
error • Undefined name 'Money' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:192:23 • undefined_identifier
error • Undefined name 'widget' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:194:9 • undefined_identifier
error • Undefined name 'CrossAxisAlignment' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:197:29 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:199:19 • undefined_identifier
error • Undefined name 'AppText' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:200:11 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:201:16 • undefined_identifier
error • Undefined name 'context' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:201:57 • undefined_identifier
error • Undefined name 'widget' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:201:80 • undefined_identifier
error • Undefined name '_code' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:201:107 • undefined_identifier
error • Undefined name 'CurrenciesKeys' • lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_form.dart:206:22 • undefined_identifier
error • Undefined class '_ExchangeRateEditorDialogState' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:3:44 • undefined_class
error • Undefined class 'Widget' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:4:3 • undefined_class
warning • The declaration '_buildForm' isn't referenced • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:4:10 • unused_element
error • Undefined class 'BuildContext' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:5:5 • undefined_class
error • Undefined class 'VoidCallback' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:6:19 • undefined_class
error • The name 'CurrencyOptionsCubit' isn't a type, so it can't be used as a type argument • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:7:20 • non_type_as_type_argument
error • The name 'CurrencyOptionsState' isn't a type, so it can't be used as a type argument • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:7:42 • non_type_as_type_argument
error • The name 'ExchangeRateFormCubit' isn't a type, so it can't be used as a type argument • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:10:11 • non_type_as_type_argument
error • The name 'ExchangeRateFormStatus' isn't a type, so it can't be used as a type argument • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:11:11 • non_type_as_type_argument
error • The name 'ExchangeRateFormEffect' isn't a type, so it can't be used as a type argument • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:12:11 • non_type_as_type_argument
error • The name 'ExchangeRateFormCubit' isn't a type, so it can't be used as a type argument • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:14:31 • non_type_as_type_argument
error • Undefined name '_fields' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:15:19 • undefined_identifier
error • Undefined name 'widget' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:16:17 • undefined_identifier
error • Undefined name 'CrudEditorMode' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:17:17 • undefined_identifier
error • Undefined name 'CrudEditorMode' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:18:17 • undefined_identifier
error • The name 'CrudEditorLabels' isn't a class • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:19:25 • creation_with_non_type
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:20:23 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:21:24 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:22:29 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:23:23 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:24:19 • undefined_identifier
error • Undefined name 'CommonKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:25:21 • undefined_identifier
error • Undefined name 'ExchangeRateFormStatus' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:27:33 • undefined_identifier
error • Undefined class 'ExchangeRateSavedEffect' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:29:13 • undefined_class
error • Undefined class 'ExchangeRateSaveFailedEffect' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:30:13 • undefined_class
error • Undefined name '_save' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:36:19 • undefined_identifier
error • Undefined name '_extraDirty' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:37:23 • undefined_identifier
error • Undefined name '_resetFeature' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:38:20 • undefined_identifier
error • Undefined name '_clearFeature' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:39:23 • undefined_identifier
error • Undefined name 'CrossAxisAlignment' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:42:35 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:45:29 • undefined_identifier
error • Undefined name '_from' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:46:26 • undefined_identifier
error • Undefined name '_fromError' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:48:23 • undefined_identifier
error • Undefined name '_from' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:53:39 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:58:29 • undefined_identifier
error • Undefined name '_to' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:59:26 • undefined_identifier
error • Undefined name '_toError' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:61:23 • undefined_identifier
error • Undefined name '_to' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:66:39 • undefined_identifier
error • Undefined name '_rate' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:71:31 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:72:29 • undefined_identifier
error • Undefined name 'TextInputType' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:73:39 • undefined_identifier
error • Undefined name 'TextDirection' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:76:34 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:83:26 • undefined_identifier
error • Undefined name '_date' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:84:26 • undefined_identifier
error • Undefined name '_date' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:86:39 • undefined_identifier
error • Undefined name '_dateError' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:90:23 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:93:25 • undefined_identifier
error • The name 'ExchangeRateSource' isn't a type, so it can't be used as a type argument • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:96:39 • non_type_as_type_argument
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:97:26 • undefined_identifier
error • Undefined name '_source' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:99:30 • undefined_identifier
error • Undefined name '_source' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:102:41 • undefined_identifier
error • Undefined name '_note' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:108:31 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:109:29 • undefined_identifier
error • Undefined name '_noteError' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:111:30 • undefined_identifier
error • Undefined name '_permissionError' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:114:21 • undefined_identifier
error • Undefined name 'AppText' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:114:47 • undefined_identifier
error • Undefined name '_permissionError' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:114:59 • undefined_identifier
error • Undefined name '_approved' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:116:26 • undefined_identifier
error • Undefined name '_approved' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:117:29 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:118:25 • undefined_identifier
error • Undefined name 'ExchangeRatesKeys' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:119:25 • undefined_identifier
error • Undefined name '_canManage' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:120:30 • undefined_identifier
error • Undefined name '_approved' • lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_form.dart:122:45 • undefined_identifier
```

## Remaining verification limits

- Live PostgREST query verification has not been performed; schema/query code was aligned to the verified schema facts in the task.
- Running the application on Chrome has not been performed.
- No local Flutter/Dart execution or local `dart format` is claimed. GitHub Actions is the only execution/verification source.

## Current checkpoint

- Branch: `integration/picker-finance-costs-combined`
- Draft PR target: `vscode`; do not merge.
- Code SHA before this report-only checkpoint update: `cc6f8534b88f5d7a576812a2472e12ae8c966d3c`.
- Previous green integration run before the picker merge: https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50432428174 (SHA `64d12dab20ba7bfd1d0f702951e554983a3ab11e`).
- CI for the current integration head is pending; record the final green run URL here after all Analyze, five test shards, and CI gate jobs succeed.
- No claim of final completion until the final SHA has a fully green Flutter CI run.
