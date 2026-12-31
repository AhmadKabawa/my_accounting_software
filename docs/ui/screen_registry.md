# Screen registry — foundation baseline
Register every presentation `*_screen.dart` or `*_page.dart` and any other file constructing CrudListScreen/ListPageTemplate/AppDataView/AppDataTable/DataTable. Classify before implementation; link a new Brief in the reason. A file shared by multiple destinations names them in the reason. See [exceptions](screen_exceptions.md) for reviewed existing deviations; no new debt entries.

| File | Type | Purpose / scope |
|---|---|---|
| lib/app/features/sales_portal/presentation/pages/settings_page.dart | settings | Sales portal branch policy. [S9](../briefs/sales-portal-S9.md) |
| lib/app/features/sales_portal/presentation/pages/catalog_page.dart | read-only | Sales portal branch catalog and scan. [S1](../briefs/sales-portal-S1.md) |
| lib/app/features/sales_portal/presentation/pages/product_details_page.dart | detail | Published product selection. [S2](../briefs/sales-portal-S2.md) |
| lib/app/features/sales_portal/presentation/pages/cart_page.dart | document | Staff sales cart and customer picker. [S4](../briefs/sales-portal-S4.md) · [S5](../briefs/sales-portal-S5.md) |
| lib/app/features/sales_portal/presentation/pages/my_orders_page.dart | read-only | Current employee orders by day. [S6](../briefs/sales-portal-S6.md) |
| lib/app/features/admin/presentation/admin_list_page.dart | crud | ADM-01 users and ADM-03 roles; permission-scoped lists and exact server counts; [Brief](../briefs/admin-ui.md) |
| lib/app/features/admin/presentation/admin_user_detail_page.dart | detail | ADM-01 account identity, grants and guarded operations; [Brief](../briefs/admin-ui.md) |
| lib/app/features/admin/presentation/admin_provision_page.dart | wizard | ADM-02 account provisioning; [Brief](../briefs/admin-ui.md) |
| lib/app/features/admin/presentation/admin_role_page.dart | settings | ADM-03 one role and its permission groups; [Brief](../briefs/admin-ui.md) |
| lib/app/features/parties/owners/presentation/owner_payment_screen.dart | transaction | O4 owner withdrawal/contribution. [Brief](../briefs/owners-transaction-o4.md) |
| lib/app/features/parties/owners/presentation/owner_reversal_screen.dart | transaction | O4 reversal reason dialog. [Brief](../briefs/owners-transaction-o4.md) |
| lib/app/features/finance/transfers/presentation/transfer_list_page.dart | crud | T1 money transfer list via CRUD engine. [Brief](../briefs/transfers-list-t1.md) |
| lib/app/features/finance/transfers/presentation/transfer_detail_page.dart | detail | T3 transfer detail with a [reversal dialog](https://github.com/AhmadKabawa/my_accounting_software/pull/399). [Brief](../briefs/transfers-detail-t3.md) |
| lib/app/features/finance/transfers/presentation/transfer_editor_screen.dart | transaction | T2 create/post transfer via shared transaction dialog. [Brief](../briefs/transfers-editor-t2.md) |
| lib/app/features/parties/owners/presentation/owner_list_page.dart | crud | O1 owner list and O2 shared entity-editor entry; route access. [O1 brief](../briefs/owners-list-o1.md), [O2 brief](../briefs/owners-editor-o2.md) |
| lib/app/features/parties/owners/presentation/owner_detail_page.dart | detail | O3 owner details, O2 edit entry, and embedded paginated movements. [Brief](../briefs/owners-detail-o3.md) |
| lib/app/features/purchasing/returns/presentation/pages/return_list_page.dart | crud | PUR-04 /purchasing/returns. [Brief](../briefs/purchase_returns_list.md) |
| lib/app/features/purchasing/returns/presentation/pages/return_document_page.dart | document | PUR-04 /purchasing/returns/new and /:id. [Brief](../briefs/purchase_return_document.md) |
| lib/app/features/purchasing/returns/presentation/pages/return_detail_page.dart | detail | PUR-04 posted or read-only scoped detail. [Brief](../briefs/purchase_return_document.md) |
| lib/app/features/inventory/damaged/presentation/damaged_page.dart | read-only | INV-04 /inventory/damaged. [Brief](../briefs/damaged_inventory.md) |
| lib/app/features/org/pos_terminals/presentation/pages/org_pos_terminals_page.dart | crud | ORG-02 branch terminals and cashier roster through the engine. [Brief](../briefs/org-pos-terminals.md) |
| lib/app/features/org/pos_terminals/presentation/pages/org_pos_wizard_page.dart | wizard | ORG-02 atomic setup. [Brief](../briefs/org-pos-terminals.md) |
| lib/app/features/accounting/presentation/accounting_screen.dart | hierarchy | ACC-01 /accounting/chart and /accounting/mapping; [chart brief](../briefs/ACC-01-chart.md), [mapping brief](../briefs/ACC-01-mapping.md) |
| lib/app/features/accounting/presentation/ledger/ledger_list_page.dart | crud | ACC-02 read-only journal and ACC-03 fiscal periods via CrudListScreen; [journal](../briefs/ACC-02-journal.md), [periods](../briefs/ACC-03-periods.md) |
| lib/app/features/accounting/presentation/ledger/journal_detail_page.dart | detail | ACC-02 /accounting/journal/:id; [detail](../briefs/ACC-02-journal-detail.md) |
| lib/app/features/sales/presentation/pages/sales_history_page.dart | read-only | POS-08 posted invoice and return tabs; [Brief](../design/specs/SALES_HISTORY_RETURNS.md#history) |
| lib/app/features/sales/presentation/pages/sales_detail_page.dart | detail | POS-08 invoice and POS-06 return details. [CAT-10 brief](../briefs/product-first-overhaul.md) |
| lib/app/features/sales/presentation/pages/sales_return_page.dart | document | POS-06 atomic return editor and confirmation. [CAT-10 brief](../briefs/product-first-overhaul.md) |
| lib/app/features/pos/presentation/pos_workspace_page.dart | document | POS [cashier workspace](../briefs/pos-cashier-workspace.md) and [redesign](../briefs/pos-cashier-redesign.md), shift selection and blind count; C2 scoped [collection transaction dialog](../implementation/TRACK_C2_POS_COLLECTIONS_HANDOFF.md) is a child operation; [cashier brief](../briefs/pos-cashier.md), [shift selection](../briefs/pos-shift-selection-ux.md), [drawer count](../briefs/pos-drawer-financial-movements.md) |
| lib/app/features/pos/presentation/pos_floor_orders.dart | read-only | Cashier floor orders with [return dialog](../../lib/app/features/pos/presentation/pos_floor_return.dart). [S8](../briefs/sales-portal-S8.md) |
| lib/app/features/pos/presentation/pos_shift_expenses_page.dart | read-only | Own shift expenses and review status. [Brief](../briefs/pos-cashier-actions-shift-history.md) |
| lib/app/features/pos/presentation/pos_shift_history_page.dart | read-only | Authorized shift history. [Brief](../briefs/pos-cashier-actions-shift-history.md) |
| lib/app/features/pos/presentation/pos_shift_history_detail_page.dart | detail | Shift metadata and authorized drawer details. [Brief](../briefs/pos-cashier-actions-shift-history.md) |
| lib/app/features/access/presentation/pages/access_denied_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/auth/presentation/pages/change_password/force_password_change_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/auth/presentation/pages/forgot_password/forgot_password_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/auth/presentation/pages/forgot_password/reset_password_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/auth/presentation/pages/login/login_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/auth/presentation/pages/select_branch/select_branch_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/auth/presentation/pages/signup/signup_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/catalog/age_groups/presentation/pages/age_groups_screen.dart | crud | Conventional engine list with filters, bulk status actions and JSON import |
| lib/app/features/catalog/attributes/presentation/pages/attributes_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/brands/presentation/pages/brands_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/care_instructions/presentation/pages/care_instructions_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/categories/presentation/categories_list_page.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/collections/presentation/pages/collections_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/colors/presentation/pages/colors_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/countries/presentation/countries_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/fabric_types/presentation/pages/fabric_types_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/genders/presentation/pages/genders_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/materials/presentation/pages/materials_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/option_sets/presentation/pages/option_sets_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/presentation/pages/catalog_hub_screen.dart | module-overview | `/catalog`; shared module overview template, search, grouped destinations and retained Catalog statistics; [Brief](../briefs/module-overview.md) |
| lib/app/features/catalog/product_types/presentation/pages/product_type_details_screen.dart | detail | One scoped entity and four searchable link tabs. [CAT-10 brief](../briefs/product-first-overhaul.md) |
| lib/app/features/catalog/product_types/presentation/pages/product_types_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart | embedded | Local parent-scoped relationship table, not a route |
| lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_impact_preview.dart | embedded | Read-only impact preview within the product cost dialog |
| lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section_content.part.dart | embedded | Pricing overview rows within product details, not route |
| lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_management_body.part.dart | embedded | Assigned pricing rules within product details, not route |
| lib/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab_content.part.dart | embedded | Quantity rows within product details, not route |
| lib/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart | embedded | Shared sales-units table scoped to the product detail tabs and selection controller; not a route |
| lib/app/features/catalog/shared/presentation/tasks/product_task_screen.dart | detail | Lightweight module task; [Brief](../briefs/product-task-screen.md) |
| lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart | detail | One scoped entity, dependent sections |
| lib/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart | wizard | Ordered product draft workflow |
| lib/app/features/catalog/products/details/wizard/presentation/pages/product_quick_setup_page.dart | wizard | Resumable workflow’s final step, presented as a single Core form. [Brief](../briefs/product-quick-setup.md) |
| lib/app/features/catalog/products/presentation/pages/products_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/seasons/presentation/pages/seasons_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/size_systems/groups/presentation/pages/size_groups_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/size_systems/sizes/presentation/pages/sizes_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/size_systems/systems/presentation/pages/size_systems_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/sports/presentation/pages/sports_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/tags/presentation/pages/tags_screen.dart | crud | Conventional registered engine list |
| lib/app/features/catalog/units/presentation/pages/units_screen.dart | crud | Conventional registered engine list |
| lib/app/features/costs/presentation/costs_history_screen.dart | read-only | Shared CRUD engine with target and date filters |
| lib/app/features/costs/presentation/costs_screen.dart | crud | Shared CRUD engine with variant and model cost adjustments |
| lib/app/features/finance/cash_counts/presentation/cash_list_page.dart | crud | CashCount list. [Brief](../briefs/frontend-gaps.md) |
| lib/app/features/admin/audit/presentation/audit_list_page.dart | crud | Audit list. [Brief](../briefs/frontend-gaps.md) |
| lib/app/features/finance/opening_balances/presentation/opening_page.dart | wizard | FIN-09 `/finance/opening-balances`; معالج بخمس خطوات. [Brief](../briefs/finance-opening-balances-b10.md) |
| lib/app/features/finance/balances/presentation/balances_page.dart | read-only | `/finance/balances`; A6 scoped balances, in-place tabs; [Brief](../briefs/finance-balances-a6.md) |
| lib/app/features/finance/statements/presentation/statement_page.dart | read-only | `/finance/statements/:partyId`; ledger and advance dialog; [Brief](../briefs/finance-statements-a7.md) |
| lib/app/features/finance/balance_adjustments/presentation/adjustments_page.dart | crud | `/finance/balance-adjustments`; draft/post dialog over list or statement; [Brief](../briefs/finance-adjustments-a8.md) |
| lib/app/features/finance/balance_adjustments/presentation/adjustment_detail_page.dart | detail | `/finance/balance-adjustments/:id`; original and reversal links; [Brief](../briefs/finance-adjustments-a8.md) |
| lib/app/features/finance/banks/presentation/pages/banks_page.dart | crud | `/finance/banks`; server-count status cards, permission-aware actions and nested accounts; [Brief](../briefs/finance-banks.md) |
| lib/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart | crud | `/finance/cashboxes`; Cashboxes; [Brief](../briefs/finance-cashboxes.md) |
| lib/app/features/finance/banks/presentation/pages/bank_accounts_page.dart | crud | `/finance/banks/:id/accounts`; parent-scoped accounts, currency picker and local finance › banks › bank breadcrumb; [Brief](../briefs/finance-bank-accounts.md) |
| lib/app/features/finance/cashboxes/presentation/pages/cashbox_currencies_page.dart | crud | `/finance/cashboxes/:id/currencies`; Cashbox currencies; [Brief](../briefs/finance-cashbox-currencies.md) |
| lib/app/features/finance/categories_reasons/presentation/finance_master.dart | crud | `/finance/categories-reasons?kind=payment_reason`; query-driven categories/reasons with server-count cards and per-kind columns; [Brief](../briefs/finance-categories-reasons.md) |
| lib/app/features/finance/currencies/presentation/pages/currencies/currencies_screen.dart | crud | Conventional registered engine list |
| lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_screen.dart | crud | Conventional registered engine list |
| lib/app/features/finance/expenses/presentation/expenses_page.dart | crud | `/finance/expenses`; scoped draft, post and receipt flow |
| lib/app/features/finance/expenses/presentation/expense_review_page.dart | read-only | `/finance/expenses/review`; cashier expense review RPC and scoped mark action |
| lib/app/features/finance/expenses/presentation/expense_detail_page.dart | detail | `/finance/expenses/:id`; scoped amount, receipt and reversal |
| lib/app/features/finance/deferred_expenses/presentation/deferred_expense_page.dart | crud | Existing accrual index with scoped creation and settlement dialogs. [Brief](../briefs/finance-accrual-revaluation-lists.md) |
| lib/app/features/finance/revaluation/presentation/revaluation_page.dart | read-only | Fiscal period index and linked lifecycle detail. [Brief](../briefs/finance-accrual-revaluation-lists.md) |
| lib/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart | read-only | CrudListScreen with split create and detail routes |
| lib/app/features/finance/payments/presentation/pages/payment_editor_screen.dart | document | Direct voucher routes open the shared transaction dialog for drafts and the detail template for posted documents |
| lib/app/features/finance/payments/presentation/pages/payment_voucher_detail.dart | embedded | Posted voucher fields and its fixed allocations table under the voucher route |
| lib/app/features/finance/payroll/presentation/payroll_page.dart | crud | `/finance/payroll`; monthly payroll list and linked employee detail with scoped operations. [Brief](../briefs/finance-payroll-month.md) |
| lib/app/features/finance/shared/presentation/finance_access_page.dart | utility | Shared finance pending, denied and lookup error states |
| lib/app/features/finance/financial_accounts/presentation/pages/financial_accounts_page.dart | crud | `/finance/accounts`; Financial accounts; [Brief](../briefs/finance-accounts.md) |
| lib/app/features/home/presentation/pages/home_screen.dart | report | [Finance summary](../briefs/branch-finance-insights.md) and S81 activity ([brief](../briefs/home-dashboard.md)) |
| lib/app/features/on_boarding/presentation/pages/on_boarding_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/on_boarding/presentation/pages/widgets/on_boarding_page.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/inventory/transfers/presentation/transfer_list_page.dart | crud | `/inventory/transfers`; [B6 list](../briefs/inventory-transfers-list-b6.md) |
| lib/app/features/inventory/transfers/presentation/transfer_document_page.dart | document | `/inventory/transfers/new`, `/:id`; [B6 document](../briefs/inventory-transfers-editor-b6.md) |
| lib/app/features/inventory/transfers/presentation/transfer_editor_page.dart | document | [B6 editor](../briefs/inventory-transfers-editor-b6.md) |
| lib/app/features/inventory/transfers/presentation/transfer_detail_page.dart | detail | [B6 detail and operations](../briefs/inventory-transfers-detail-b6.md) |
| lib/app/features/inventory/adjustments/presentation/count_list_page.dart | crud | `/inventory/adjustments`; [B7 brief](../briefs/inventory-adjustments-b7.md) |
| lib/app/features/inventory/reorder_levels/presentation/reorder_page.dart | crud | `/inventory/reorder-levels`; [B9 brief](../briefs/inventory-reorder-levels-b9.md) |
| lib/app/features/inventory/reorder_levels/presentation/product_reorder_policy_screen.dart | settings | Inventory product disclosure or scoped actions menu. [CAT-10 brief](../briefs/cat10-return-customer-and-reorder.md) |
| lib/app/features/inventory/adjustments/presentation/count_document_page.dart | document | `/inventory/adjustments/new` and `/:id`; access and document lifecycle |
| lib/app/features/inventory/adjustments/presentation/count_editor_page.dart | document | B7 composite editor of one stock count; shared controls and atomic snapshot |
| lib/app/features/inventory/adjustments/presentation/count_detail_page.dart | detail | B7 posted/restricted document detail with related movements |
| lib/app/features/inventory/presentation/stock_dashboard_screen.dart | report | /inventory · [Operational warehouse dashboard](../briefs/inventory-dashboard.md) |
| lib/app/features/inventory/presentation/inventory_page.dart | read-only | `/inventory/balances` and `/inventory/variants/:variantId`; warehouse-scoped stock views and movements |
| lib/app/features/org/employees/presentation/employees_page.dart | crud | `/org/employees`; employee role and party editor, deactivate only |
| lib/app/features/org/presentation/org_screen.dart | crud | Branch index and setup offer in [ORG redesign](../design/specs/V2_ORG_REDESIGN.md) |
| lib/app/features/org/presentation/pages/branch_details_page.dart | detail | Scoped branch identity, actions and warehouse navigation in [ORG redesign](../design/specs/V2_ORG_REDESIGN.md) |
| lib/app/features/org/presentation/pages/branch_warehouses_page.dart | crud | Branch-scoped warehouse list in [ORG redesign](../design/specs/V2_ORG_REDESIGN.md) |
| lib/app/features/org/presentation/pages/central_warehouses_page.dart | crud | Permission-gated unassigned warehouse list in [ORG redesign](../design/specs/V2_ORG_REDESIGN.md) |
| lib/app/features/parties/presentation/pages/party_detail_page.dart | detail | One scoped entity, dependent sections |
| lib/app/features/parties/presentation/pages/party_list_page.dart | crud | Conventional registered engine list |
| lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart | read-only | Product-paged pricing alerts (RPC 52); feature-owned list |
| lib/app/features/pricing/price_lists/presentation/price_lists_screen.dart | crud | Conventional registered engine list |
| lib/app/features/pricing/price_rules/presentation/price_rules_screen.dart | crud | Conventional registered engine list |
| lib/app/features/print_templates/presentation/print_settings_screen.dart | settings | Local printer role settings, device discovery and test print |
| lib/app/features/print_templates/presentation/print_templates_management_screen.dart | crud | Conventional registered engine list |
| lib/app/features/print_templates/presentation/print_template_editor_screen.dart | utility | Full-page visual designer with renderer preview and guarded template save; see PRINT_P4_2_EDITOR.md |
| lib/app/features/profile/presentation/pages/profile_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart | document | Invoice header, dedicated lines section, totals and guarded document operations |
| lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_form_screen.dart | document | Purchase [catalog and variant entry](../briefs/purchase-catalog-workspace.md) with one atomic draft save. [CAT-10 brief](../briefs/product-first-overhaul.md) |
| lib/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart | read-only | Conventional registered engine list |
| lib/app/features/splash/presentation/pages/splash_screen.dart | utility | Non-CRUD access/authentication/navigation workflow |
| lib/app/features/system_settings/presentation/pages/system_settings_screen.dart | settings | Policy/settings scoped page |
| lib/app/features/finance/presentation/finance_overview_screen.dart | report | `/finance` [report](../briefs/branch-finance-insights.md) and [directory](../briefs/module-overview.md) |
| lib/app/features/pricing/presentation/pricing_overview_screen.dart | module-overview | `/pricing`; price lists/rules, costs and alerts navigation; [Brief](../briefs/module-overview.md) |
| lib/app/features/parties/presentation/parties_overview_screen.dart | module-overview | `/parties`; role-filtered customer/supplier navigation; [Brief](../briefs/module-overview.md) |
| lib/app/features/purchasing/invoices/presentation/purchasing_overview_screen.dart | module-overview | `/purchasing`; purchase-invoice navigation; [Brief](../briefs/module-overview.md) |
| lib/app/features/org/presentation/organization_overview_screen.dart | module-overview | `/organization`; permission-aware branch/currency navigation; [Brief](../briefs/module-overview.md) |
| lib/app/features/system_settings/presentation/administration_overview_screen.dart | module-overview | `/settings`; system and permission-aware printing navigation; [Brief](../briefs/module-overview.md) |
| lib/app/features/finance/revaluation/presentation/revaluation_positions.dart | embedded | Account and party positions within a single period detail. |
| lib/app/features/reports/presentation/reports_page.dart | report | `/reports`; server aggregates with read-only Core engine, permission-filtered tabs; [Brief](../briefs/reports-d1.md) |

Purchase invoice index and document details share the [reading brief](../briefs/purchase-invoice-reading.md).
