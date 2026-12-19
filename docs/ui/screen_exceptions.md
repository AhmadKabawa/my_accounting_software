# Screen and editor exceptions — verified 2026-12-19

These are exact-file baseline deviations or legitimate non-list sections, not blanket exclusions. Remove debt when migrated; do not add new debt. An exception must provide its classification, reason and review date. See [registry](screen_registry.md) and [editor plan](editors.md). New hierarchy/document exceptions require a linked Brief and explicit review; do not use embedded detail to disguise an independent list.

| File | Kind | Date | Reason |
|---|---|---|---|
| lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section_content.part.dart | embedded | 2026-12-19 | Pricing overview rows share parent product scope, selection and detail state; no independent paged route. |
| lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_management_body.part.dart | embedded | 2026-12-19 | Assigned pricing rules share parent product scope, selection and detail state; no independent paged route. |
| lib/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab_content.part.dart | embedded | 2026-12-19 | Quantity rows share parent product scope, selection and detail state; no independent paged route. |
| lib/app/features/catalog/products/details/variants/presentation/sections/variant_sku_preview_sales_units_table.part.dart | embedded | 2026-12-19 | Variant draft/saved rows share parent product scope, selection and detail state; no independent paged route. |
| lib/app/features/costs/presentation/costs_history_screen.dart | list-debt | 2026-12-19 | Flat audit list bypasses engine; migrate to read-only CrudListScreen. |
| lib/app/features/costs/presentation/costs_screen.dart | list-debt | 2026-12-19 | Flat cost list bypasses engine; migrate to shared CRUD/read-only policy. |
| lib/app/features/org/presentation/org_screen.dart | hierarchy | 2026-12-19 | Existing parent/child composition; branch-scoped warehouses, not independent flat list. |
| lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart | list-debt | 2026-12-19 | Existing flat alerts list owns fetch, pagination and retry; migrate to read-only engine. |
| lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart | document | 2026-12-19 | One composite purchase document; index is registered read-only list. |
| lib/app/features/catalog/products/details/barcodes/presentation/sections/barcode_factory_dialog.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_form_content.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_dialog.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_form.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_history_dialog.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_impact_preview.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/catalog/products/details/variants/presentation/sections/variant_matrix_panel_state.part.dart | editor-debt | 2026-12-19 | Existing product-dependent editor/preview with local lifecycle; retain detail context, review shared editor fit. |
| lib/app/features/costs/presentation/cost_editor_dialog.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/finance/banks/presentation/dialogs/bank_account_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/finance/banks/presentation/dialogs/bank_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/finance/cashboxes/presentation/dialogs/cashbox_currency_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/finance/cashboxes/presentation/dialogs/cashbox_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/finance/categories_reasons/presentation/finance_master.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/finance/financial_accounts/presentation/dialogs/financial_account_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/org/presentation/dialogs/branch_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/org/presentation/dialogs/warehouse_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/parties/presentation/dialogs/address_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/parties/presentation/dialogs/supplier_note_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/parties/presentation/widgets/party_role_editor.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/pricing/price_lists/presentation/price_list_editor_loader.dart | editor-debt | 2026-12-19 | Existing initial load/error dialog wrapper; preserve load context, then delegate editor lifecycle. |
| lib/app/features/pricing/price_rules/presentation/price_rule_editor_loader.dart | editor-debt | 2026-12-19 | Existing initial load/error dialog wrapper; preserve load context, then delegate editor lifecycle. |
| lib/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |
| lib/app/features/print_templates/presentation/print_template_editor_dialog.dart | editor-debt | 2026-12-19 | Existing independent editor; migrate lifecycle retaining fields, permission and domain save result. |

## Existing literal spacing findings (new-spacing gate only)

The global no_magic_numbers_test remains unchanged. These exact findings are frozen for new-screen spacing enforcement; remove each after token migration. No new findings may be added.

| File | Argument | Count |
|---|---|---|
| lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart | spacing:6 | 1 |
| lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart | runSpacing:4 | 1 |
| lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart | spacing:8 | 1 |
| lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart | runSpacing:2 | 1 |
| lib/app/features/finance/categories_reasons/presentation/finance_master.dart | spacing:8 | 1 |
