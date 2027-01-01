# Screen standard audit
Source review of the finance/inventory integration branch and its shared Core before per-screen adoption. This inventory records visible wiring and confirmed guard findings; it does not certify screen rendering, server aggregates or rule compliance. Each row represents the source registered in the [screen registry](../ui/screen_registry.md). Shared files keep one row for their routes.

- **Wired** means source wiring exists. Verify actual server scope and behavior in feature tests. **Gap** means missing/disabled wiring or an existing deviation. **Review** means the available wiring does not prove the full contract, including two working sort keys and default precedence. **Editor** indicates a separate owning editor. **N/A** indicates the control is outside the audited screen type or no relevant display is present. Exact guard findings and retirement conditions are recorded in [temporary debt](../ui/screen_exceptions.md#temporary-screen-standard-debt).

| Screen | Cards | Search | Sort | Currency | Fields | Defaults |
|---|---|---|---|---|---|---|
| `lib/app/features/admin/audit/presentation/audit_list_page.dart` | Action counts | Entity ID | Time or ID | N/A | User, action, entity and date range | Newest first |
| `lib/app/features/finance/cash_counts/presentation/cash_list_page.dart` | Status counts | Cash account | Date or ID | Account currency | CASH picker and date range | Selected branch, outside shifts |
| `lib/app/features/admin/presentation/admin_list_page.dart` | Exact status counts | User or role text | Username and creation time; role code and name | N/A | Core CRUD filters and row links | Server order with stable ID |
| `lib/app/features/admin/presentation/admin_user_detail_page.dart` | N/A | N/A | N/A | N/A | Core identity, sections and scoped actions | Read before account mutation |
| `lib/app/features/admin/presentation/admin_provision_page.dart` | N/A | Lookup controls | N/A | N/A | Core wizard and guarded result | Existing party only from a validated link |
| `lib/app/features/admin/presentation/admin_role_page.dart` | N/A | Permissions by module and text | Permission module and code | N/A | Core settings fields and guarded save | Effective grants from role read |
| `lib/app/features/purchasing/returns/presentation/pages/return_list_page.dart` | Exact server counts with branch scope | Return number | Date and number | Posted native amount behind costs.view | Core filters and row links | Date descending |
| `lib/app/features/purchasing/returns/presentation/pages/return_document_page.dart` | Fixed refund estimate | Scoped posted invoice picker | N/A | Invoice currency | Core fields, confirmation and guarded footer | Invoice, warehouse and variant from link |
| `lib/app/features/purchasing/returns/presentation/pages/return_detail_page.dart` | N/A | N/A | N/A | Posted native amount behind costs.view | Detail fields and related links | Read-only |
| `lib/app/features/inventory/damaged/presentation/damaged_page.dart` | Exact stock counts | Product, SKU or variant | Product and available quantity | N/A | Warehouse and branch filters, scoped row actions | Damaged warehouses with available units |
| `lib/app/features/org/pos_terminals/presentation/pages/org_pos_terminals_page.dart` | Server counts by branch or selected terminal | Engine | Name and code; employee and username | N/A | Core pickers, editor and row actions | Selected operable branch |
| `lib/app/features/org/pos_terminals/presentation/pages/org_pos_wizard_page.dart` | N/A | Core entity pickers | N/A | N/A | WizardScaffold and shared terminal fields | Selected branch and optional initial assignment |
| `lib/app/features/accounting/presentation/accounting_screen.dart` | Server counts and mapping coverage | Full authorized hierarchy | Code/name | Base currency, own-account only | Core entity editor and pickers | Inherited type; no guessed balance |
| `lib/app/features/accounting/presentation/ledger/ledger_list_page.dart` | Exact server counts | Engine | Date and number/name | N/A | Core filters and transaction editor | Date descending, stable id |
| `lib/app/features/accounting/presentation/ledger/journal_detail_page.dart` | Base totals | N/A | N/A | Decimal totals of all lines | Detail fields, reversal editor | Read-only until eligible |
| `lib/app/features/sales/presentation/pages/sales_history_page.dart` | Server counts | Engine | Date and amount | Saved native amount | Core filters and pickers | Date descending |
| `lib/app/features/sales/presentation/pages/sales_detail_page.dart` | N/A | N/A | N/A | Saved native amount | Read-only Core sections | Posted records |
| `lib/app/features/sales/presentation/pages/sales_return_page.dart` | Fixed refund summary | Core scan field | N/A | Invoice currency | Core fields in line cards | Eligible warehouse and own shift |
| `lib/app/features/pos/presentation/pos_floor_orders.dart` | Matched total and branch awaiting claim | Server order number | Number or sent time, stable UUID | Seen and POS native | Cashier claim review and return editor | Open cashier session |
| `lib/app/features/pos/presentation/pos_workspace_page.dart` | Transaction | Server search; review | Held newest; review | Batch/native + server settlement; review | Core inputs + touch keypad; verify | Assigned default terminal/list; review |
| `lib/app/features/pos/presentation/pos_shift_expenses_page.dart` | Scoped server total and unreviewed counts | Server reference and category | Date and reference with stable ID | Saved native expense amount | Core read-only list | Own shift, newest first |
| `lib/app/features/pos/presentation/pos_shift_history_page.dart` | Scoped server total and open counts | Server terminal and cashier | Opening and closing date with stable ID | N/A | Core history list and scoped filters | Most recently opened first |
| `lib/app/features/pos/presentation/pos_shift_history_detail_page.dart` | N/A | N/A | N/A | Native server projection and stored reconciliation amounts | Read-only Core detail fields and document links | Open cashier view remains blind |
| `lib/app/features/access/presentation/pages/access_denied_screen.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/auth/presentation/pages/change_password/force_password_change_screen.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/auth/presentation/pages/forgot_password/forgot_password_screen.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/auth/presentation/pages/forgot_password/reset_password_screen.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/auth/presentation/pages/login/login_screen.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/auth/presentation/pages/select_branch/select_branch_screen.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/auth/presentation/pages/signup/signup_screen.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/age_groups/presentation/pages/age_groups_screen.dart` | Server counts by active status | Engine | Wired; verify two keys | N/A | Editor | Review |
| `lib/app/features/catalog/attributes/presentation/pages/attributes_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/brands/presentation/pages/brands_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/care_instructions/presentation/pages/care_instructions_screen.dart` | Server counts by active status | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/categories/presentation/categories_list_page.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/collections/presentation/pages/collections_screen.dart` | Server counts by schedule | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/colors/presentation/pages/colors_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/countries/presentation/countries_screen.dart` | Server counts by active status | Name or code | Name and code | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/fabric_types/presentation/pages/fabric_types_screen.dart` | Server counts by active status | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/genders/presentation/pages/genders_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/materials/presentation/pages/materials_screen.dart` | Server counts by active status | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/option_sets/presentation/pages/option_sets_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/presentation/pages/catalog_hub_screen.dart` | Navigation | Navigation | N/A | N/A | N/A | N/A |
| `lib/app/features/catalog/product_types/presentation/pages/product_type_details_screen.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/product_types/presentation/pages/product_types_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_impact_preview.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section_content.part.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_management_body.part.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab_content.part.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/catalog/shared/presentation/tasks/product_task_screen.dart` | N/A | N/A | N/A | N/A | Review layout | Review |
| `lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart` | N/A | N/A | N/A | N/A | Review layout | Review |
| `lib/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/products/details/wizard/presentation/pages/product_quick_setup_page.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/products/presentation/pages/products_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | Review money wiring | Core inputs; review | Review |
| `lib/app/features/catalog/seasons/presentation/pages/seasons_screen.dart` | Server counts by active status | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/size_systems/groups/presentation/pages/size_groups_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/size_systems/sizes/presentation/pages/sizes_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/size_systems/systems/presentation/pages/size_systems_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Editor | Review |
| `lib/app/features/catalog/sports/presentation/pages/sports_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/tags/presentation/pages/tags_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/catalog/units/presentation/pages/units_screen.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/costs/presentation/costs_history_screen.dart` | Server current and previous month counts | Product ID | Batch cursor; [date and product sort requested](../backend/pending_migrations/list_sorting_request.md) | Saved costs through batch | Core inputs; review | N/A |
| `lib/app/features/costs/presentation/costs_screen.dart` | Server product counts for all and base currency | Name, variant and SKU | Updated date; [name sort requested](../backend/pending_migrations/list_sorting_request.md) | Batch for current costs | Core inputs; review | Review |
| `lib/app/features/finance/opening_balances/presentation/opening_page.dart` | Global and branch readiness RPC | Core entity pickers | N/A | Native currency | Core wizard and matrix | Selected branch, explicit date, posting locked |
| `lib/app/features/finance/balances/presentation/balances_page.dart` | Scoped counts; branch party counts need backend | Name | Name and currency | Batch wired | Core inputs; review | N/A |
| `lib/app/features/finance/statements/presentation/statement_page.dart` | Ledger totals, complete keyset read | Document | Date and amount | Native batch | Period/type | Advance dialog |
| `lib/app/features/finance/balance_adjustments/presentation/adjustments_page.dart` | Exact server counts by status | Number and party | Date, number, amount in currency, status | Batch; posted native | Party, currency, side, period | Transaction dialog |
| `lib/app/features/finance/balance_adjustments/presentation/adjustment_detail_page.dart` | N/A | N/A | N/A | Native posted batch | Detail header and fields | Mandatory reversal reason |
| `lib/app/features/finance/banks/presentation/pages/banks_page.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/finance/banks/presentation/pages/bank_accounts_page.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/finance/cashboxes/presentation/pages/cashbox_currencies_page.dart` | Server count by currency link status | Currency name and code | Currency name and code | N/A | Core inputs; review | Review |
| `lib/app/features/finance/categories_reasons/presentation/finance_master.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/finance/currencies/presentation/pages/currencies/currencies_screen.dart` | Server count by active status | Engine | Code, name and creation date | N/A | Core inputs; review | Review |
| `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_screen.dart` | Server count by approval status | Engine | Date and rate | N/A | Core inputs; review | Review |
| `lib/app/features/finance/expenses/presentation/expenses_page.dart` | Server draft, posted and unreviewed counts | Server document and note search | Date, reference, amount within currency, status | Batch; historical native fallback | Core inputs; review | Review |
| `lib/app/features/finance/expenses/presentation/expense_review_page.dart` | Server counts by review state | Server reference, notes and cashier | Date, reference and amount within currency | Batch; historical native fallback | Core inputs; review | N/A |
| `lib/app/features/finance/expenses/presentation/expense_detail_page.dart` | N/A | N/A | N/A | Batch; saved quote and native amount | Detail header, field grid and aside | Review |
| `lib/app/features/finance/deferred_expenses/presentation/deferred_expense_page.dart` | Open and settled counts via pending RPC | Document ID, notes and category | Date, ID and status | Historical amounts and remaining in the stored currency | Two Core transaction dialogs | Editable business date; no amount default |
| `lib/app/features/finance/revaluation/presentation/revaluation_page.dart` | Draft, posted and reversed counts via pending RPC | Period name and ID | End date, name and status with new RPC | Batch with stored native and base amounts | Detail fields and position table | Period from context only |
| `lib/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart` | Server counts | Server voucher ID, reference and party name | Date, reference, type and status | Batch; historical native fallback | Core inputs; review | N/A |
| `lib/app/features/finance/payments/presentation/pages/payment_editor_screen.dart` | N/A | N/A | N/A | Batch for summary and posted details; saved rate shown | Transaction dialog and detail fields | Scoped editable defaults and remembered cash account and reason |
| `lib/app/features/finance/payments/presentation/pages/payment_voucher_detail.dart` | N/A | N/A | N/A | Saved line snapshots and native fallback | Detail header, fields and allocations table | N/A |
| `lib/app/features/finance/payroll/presentation/payroll_page.dart` | Server counts and totals after payroll read migration | Employee name and ID | Name, due date and status | Batch; historical native fallback | Core detail and editor fields | Editable business date, cash account and scoped outstanding amount |
| `lib/app/features/finance/shared/presentation/finance_access_page.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/finance/financial_accounts/presentation/pages/financial_accounts_page.dart` | Wired; verify scope | Engine | Name and type | Batch for authorized balances and totals | Core inputs; review | Review |
| `lib/app/features/home/presentation/pages/home_screen.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/on_boarding/presentation/pages/on_boarding_screen.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/on_boarding/presentation/pages/widgets/on_boarding_page.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/inventory/transfers/presentation/transfer_list_page.dart` | Server status counts | Number | Request date, number | N/A | Core filters, cards and table | URL query |
| `lib/app/features/inventory/transfers/presentation/transfer_document_page.dart` | N/A | N/A | N/A | N/A | Scope and route state | Source/variant context |
| `lib/app/features/inventory/transfers/presentation/transfer_editor_page.dart` | Fixed quantity summary | Barcode and product | N/A | N/A | Core fields, scan, matrix | Context |
| `lib/app/features/inventory/transfers/presentation/transfer_detail_page.dart` | N/A | N/A | N/A | Currency not established; withheld | Status and scoped operations | Shipping and receipt defaults |
| `lib/app/features/inventory/adjustments/presentation/count_list_page.dart` | Exact warehouse-scoped server counts | Number and notes | Date, number, status | N/A | Warehouse, reason, status, type, period | N/A |
| `lib/app/features/inventory/reorder_levels/presentation/reorder_page.dart` | Exact four server counts | Product, SKU, barcode | Product, available, shortage | No costs | Core warehouse, category/color/size/status, inline cells and staged copy | Context, user/branch preference, stable eligible warehouse |
| `lib/app/features/inventory/reorder_levels/presentation/product_reorder_policy_screen.dart` | N/A | Scoped Core warehouse and variant selectors | N/A | N/A | WorkPanel, exact decimal fields, effective sources and guarded confirmation | Authorized inventory warehouse; explicit choice otherwise |
| `lib/app/features/inventory/adjustments/presentation/count_document_page.dart` | N/A | N/A | N/A | Permission scoped | Routes to editor/detail | Opening context, stored user/branch, stable eligible warehouse |
| `lib/app/features/inventory/adjustments/presentation/count_editor_page.dart` | Quantity summary by sales unit | Product and variant | Difference, product, recent | Cost only after authorized missing-cost rejection | Core picker, date, scan, matrix, count | Valid context, stored preference, eligible warehouse, today |
| `lib/app/features/inventory/adjustments/presentation/count_detail_page.dart` | Quantity summary by sales unit | Product and variant | Difference, product, recent | Authorized persisted movement costs | Detail header, fields, grouped lines and movements | N/A |
| `lib/app/features/inventory/presentation/stock_dashboard_screen.dart` | Scoped product, shortage and transfer counts | N/A | Relative shortage and recent movement order | N/A | Warehouse scope, drill-down and movement period | Shell branch, permitted local sites and seven days of activity |
| `lib/app/features/inventory/presentation/inventory_page.dart` | Scoped counts by stock view or movement direction | Product, SKU and transfer or movement references | Product/date and quantity | Authorized history unit costs batched | Core inputs | N/A |
| `lib/app/features/org/employees/presentation/employees_page.dart` | Scoped active and inactive counts | Name and employee code | Name and code | N/A | Core inputs | Editable operating branch and today |
| `lib/app/features/org/presentation/org_screen.dart` | Server counts by branch status | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/org/presentation/pages/branch_details_page.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/org/presentation/pages/branch_warehouses_page.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/org/presentation/pages/central_warehouses_page.dart` | Wired; verify scope | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/parties/presentation/pages/party_detail_page.dart` | N/A | N/A | N/A | Batch credit and authorized ledger fields | Detail header and field grid | Launch uses operating branch and actual party role |
| `lib/app/features/parties/presentation/pages/party_list_page.dart` | Scoped counts | Role search | Name and role code | Batch credit limit; net balance unavailable per contract | Core fields | Launch uses operating branch and actual party role |
| `lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart` | Gap | Review custom | Review custom | N/A | Core inputs; review | N/A |
| `lib/app/features/pricing/price_lists/presentation/price_lists_screen.dart` | Server counts by active status | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/pricing/price_rules/presentation/price_rules_screen.dart` | Server counts by rule status | Engine | Fixed priority; [priority and name sort requested](../backend/pending_migrations/list_sorting_request.md) | N/A | Core inputs; review | Review |
| `lib/app/features/print_templates/presentation/print_settings_screen.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/print_templates/presentation/print_templates_management_screen.dart` | Server counts of custom active and archived templates | Engine | Wired; verify two keys | N/A | Core inputs; review | Review |
| `lib/app/features/print_templates/presentation/print_template_editor_screen.dart` | N/A | N/A | N/A | N/A | Core inputs; review | Review |
| `lib/app/features/profile/presentation/pages/profile_screen.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart` | N/A | N/A | N/A | Batch wired; review | Core inputs; review | Review |
| `lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_form_screen.dart` | N/A | N/A | N/A | Batch wired; review | Core inputs; review | Review |
| `lib/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart` | Scoped draft, posted and cancelled counts | Engine | Wired; verify two keys | Batch wired; review | Core inputs; review | N/A |
| `lib/app/features/splash/presentation/pages/splash_screen.dart` | N/A | N/A | N/A | N/A | N/A | N/A |
| `lib/app/features/system_settings/presentation/pages/system_settings_screen.dart` | N/A | N/A | N/A | N/A | Review layout | Review |
| `lib/app/features/finance/presentation/finance_overview_screen.dart` | Navigation | Navigation | N/A | Gap | Core inputs; review | N/A |
| `lib/app/features/pricing/presentation/pricing_overview_screen.dart` | Navigation | Navigation | N/A | N/A | N/A | N/A |
| `lib/app/features/parties/presentation/parties_overview_screen.dart` | Navigation | Navigation | N/A | N/A | N/A | N/A |
| `lib/app/features/purchasing/invoices/presentation/purchasing_overview_screen.dart` | Navigation | Navigation | N/A | N/A | N/A | N/A |
| `lib/app/features/org/presentation/organization_overview_screen.dart` | Navigation | Navigation | N/A | N/A | N/A | N/A |
| `lib/app/features/system_settings/presentation/administration_overview_screen.dart` | Navigation | Navigation | N/A | N/A | N/A | N/A |
| `lib/app/features/finance/revaluation/presentation/revaluation_positions.dart` | N/A | N/A | N/A | Native, carrying and difference use saved balances | Embedded position table within DetailPageTemplate | N/A |
| `lib/app/features/reports/presentation/reports_page.dart` | Exact filtered group / incomplete counts (pending) | Server dimension and cashier | Dimension and currency | Native decimal strings; no conversions | Core period, branch, warehouse and cashier filters | Selected branch, 30 days |
| `lib/app/features/parties/owners/presentation/owner_list_page.dart` | Exact role counts; active share pending server aggregate 93, missing explicitly | Server party name and phone | Party name, percentage; stable id | N/A | Core CRUD, existing party editor, status and detail | Name ascending |
| `lib/app/features/parties/owners/presentation/owner_detail_page.dart` | N/A | N/A | History by date/id, server pagination | Native line currency; no mixed total | Detail header, party and history sections, scoped actions | Read-only without role access |
| `lib/app/features/parties/owners/presentation/owner_payment_screen.dart` | N/A | Server reason and bank pickers | N/A | Native selected bank currency | Transaction dialog and EntityEditor, explicit post confirmation | Active owner and operable branch; no cash |
| `lib/app/features/parties/owners/presentation/owner_reversal_screen.dart` | N/A | N/A | N/A | Server reversal, no client amount | Transaction dialog and required reason | Posted movement; branch and cancel permission |
| `lib/app/features/finance/transfers/presentation/transfer_list_page.dart` | Exact filtered status counts | Server ID/notes | Date and sent amount, stable id | Both native currencies; no combined total | Core CRUD, account/date/status filters and detail links | Date descending |
| `lib/app/features/finance/transfers/presentation/transfer_detail_page.dart` | N/A | N/A | N/A | Both native sums; saved rate and server FX receipt | Detail template, links, draft actions | Posted read-only; reverse/cancel contract pending |
| `lib/app/features/finance/transfers/presentation/transfer_editor_screen.dart` | N/A | Server account/party pickers | N/A | Separate native amounts; read-only rate preview | Transaction dialog, EntityEditor, confirmation | DRAFT explicit; same currency single amount |
| `lib/app/features/sales_portal/presentation/pages/settings_page.dart` | N/A | N/A | N/A | N/A | Seven branch policies | Effective server values |
| `lib/app/features/sales_portal/presentation/pages/catalog_page.dart` | Scoped counts | Query | Catalog | Price range | Facets | Name |
| `lib/app/features/sales_portal/presentation/pages/product_details_page.dart` | N/A | N/A | N/A | Variant | Color and size | Scan selection |
| `lib/app/features/sales_portal/presentation/pages/cart_page.dart` | Server estimate | Customer only | N/A | Order currency | Quantity, customer and note | Scoped draft or UUID |
| `lib/app/features/sales_portal/presentation/pages/my_orders_page.dart` | All and returned | Order number | Number and sent time | Order currency | Status | Today in branch |
