# Screen and editor exceptions

The [typed exception file](../../test/architecture/crud_exceptions.dart) records the existing engine, editor and spacing exceptions. Follow [enforcement](enforcement.md) for the review and retirement policy; classify each route in the [screen registry](screen_registry.md). Do not add new debt or reproduce the records here.


## Temporary screen standard debt

The records below freeze existing violations from the integration baseline. Count is the exact number of occurrences for the file and rule. Remove or reduce the entry when the underlying violation is fixed. Any new deviation needs owner approval, an explicit scope and a dated review record. The architecture guard rejects missing, stale and expanded exceptions.

| Source | Rule | Count | Reason and retirement condition |
|---|---|---:|---|
| `lib/app/features/catalog/age_groups/presentation/age_groups_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/catalog/care_instructions/presentation/care_instructions_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/catalog/collections/presentation/collections_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/catalog/countries/presentation/countries_list_config.dart` | empty-sort | 1 | Pre-existing integration debt. Replace the empty handler with two real query sort keys. |
| `lib/app/features/catalog/countries/presentation/countries_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/catalog/fabric_types/presentation/fabric_types_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/catalog/materials/presentation/materials_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/catalog/seasons/presentation/seasons_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/costs/presentation/costs_history_list_config.dart` | empty-sort | 1 | Pre-existing integration debt. Replace the empty handler with two real query sort keys. |
| `lib/app/features/costs/presentation/costs_history_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/costs/presentation/costs_history_list_config.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/costs/presentation/product_cost_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/costs/presentation/product_cost_list_config.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/costs/presentation/widgets/cost_record_cells.dart` | unbatched-list-money | 1 | Pre-existing integration debt. Render list money through the batch and saved snapshots as applicable. |
| `lib/app/features/finance/balances/presentation/balances_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/finance/balances/presentation/balances_list_config.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart` | empty-sort | 1 | Pre-existing integration debt. Replace the empty handler with two real query sort keys. |
| `lib/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart` | search-disabled | 1 | Pre-existing integration debt. Enable search after defining supported scoped search fields. |
| `lib/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/finance/currencies/presentation/pages/currencies/currencies_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/finance/expenses/presentation/expense_review_page.dart` | empty-sort | 1 | Pre-existing integration debt. Replace the empty handler with two real query sort keys. |
| `lib/app/features/finance/expenses/presentation/expense_review_page.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/finance/expenses/presentation/expense_review_page.dart` | search-disabled | 1 | Pre-existing integration debt. Enable search after defining supported scoped search fields. |
| `lib/app/features/finance/expenses/presentation/expense_review_page.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/finance/expenses/presentation/expense_review_page.dart` | unbatched-list-money | 1 | Pre-existing integration debt. Render list money through the batch and saved snapshots as applicable. |
| `lib/app/features/finance/expenses/presentation/expenses_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/finance/expenses/presentation/expenses_list_config.dart` | search-disabled | 1 | Pre-existing integration debt. Enable search after defining supported scoped search fields. |
| `lib/app/features/finance/expenses/presentation/expenses_list_config.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/finance/expenses/presentation/expenses_list_config.dart` | unbatched-list-money | 1 | Pre-existing integration debt. Render list money through the batch and saved snapshots as applicable. |
| `lib/app/features/finance/financial_accounts/presentation/widgets/financial_account_row_view.dart` | plain-money-text | 1 | Pre-existing integration debt. Replace direct decimal text with the shared monetary display. |
| `lib/app/features/finance/payments/presentation/pages/payment_editor_lines.dart` | plain-money-text | 2 | Pre-existing integration debt. Replace direct decimal text with the shared monetary display. |
| `lib/app/features/finance/payments/presentation/pages/payment_editor_screen.dart` | plain-money-text | 2 | Pre-existing integration debt. Replace direct decimal text with the shared monetary display. |
| `lib/app/features/finance/payments/presentation/pages/payment_summary.dart` | plain-money-text | 2 | Pre-existing integration debt. Replace direct decimal text with the shared monetary display. |
| `lib/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart` | empty-sort | 1 | Pre-existing integration debt. Replace the empty handler with two real query sort keys. |
| `lib/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart` | plain-money-text | 1 | Pre-existing integration debt. Replace direct decimal text with the shared monetary display. |
| `lib/app/features/inventory/presentation/inventory_list_config.dart` | empty-sort | 1 | Pre-existing integration debt. Replace the empty handler with two real query sort keys. |
| `lib/app/features/inventory/presentation/inventory_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/inventory/presentation/inventory_list_config.dart` | search-disabled | 1 | Pre-existing integration debt. Enable search after defining supported scoped search fields. |
| `lib/app/features/inventory/presentation/inventory_list_config.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/org/employees/presentation/employees_list_config.dart` | empty-sort | 1 | Pre-existing integration debt. Replace the empty handler with two real query sort keys. |
| `lib/app/features/org/employees/presentation/employees_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/org/employees/presentation/employees_list_config.dart` | search-disabled | 1 | Pre-existing integration debt. Enable search after defining supported scoped search fields. |
| `lib/app/features/org/employees/presentation/employees_list_config.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/org/presentation/branches_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/org/presentation/branches_list_config.dart` | summary-disabled | 1 | Pre-existing integration debt. Enable summary cards after wiring the authorized count source. |
| `lib/app/features/parties/presentation/widgets/party_balance_view.dart` | plain-money-text | 2 | Pre-existing integration debt. Replace direct decimal text with the shared monetary display. |
| `lib/app/features/pricing/price_lists/presentation/price_lists_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/pricing/price_rules/presentation/price_rules_list_config.dart` | empty-sort | 1 | Pre-existing integration debt. Replace the empty handler with two real query sort keys. |
| `lib/app/features/pricing/price_rules/presentation/price_rules_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/print_templates/presentation/print_templates_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
| `lib/app/features/purchasing/invoices/presentation/purchase_invoices_list_config.dart` | missing-summary | 1 | Pre-existing integration debt. Wire two to four authoritative count/summary cards through statsBuilder. |
