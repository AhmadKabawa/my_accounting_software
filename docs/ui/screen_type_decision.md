# Screen type decision — mandatory preflight

**What kind of screen is this?** Classify the route and each independently usable sub-screen before writing a widget. Complete a Screen Design Brief for each using the selected recipe and [AGENTS.md](../../AGENTS.md#preflight); study the capabilities relevant to the type and enable only useful ones. Open the capability matrix only when its trigger applies. Complete the [screen data contract](screen_data_contract.md) and advisory UX review for the selected type. Use the [V1 template cards](templates/README.md) for composition, state and acceptance planning. The source is authoritative for available APIs; a proposed component is not an implemented one.

## Decision tree

1. Is it a flat paged list of entities with create/edit/read/manage operations? → **CRUD list**.
2. Is it an append-only history/audit list or a read-only searchable dataset? → **Read-only list**.
3. Does it show one entity's identity, properties, relations and permitted actions? → **Entity detail**.
4. Is it one transaction/document with header, lines, totals, balances and lifecycle? → **Composite document** (its index remains type 1/2).
5. Does the user navigate parent-child records and child-level scope inline? → **Hierarchy** (a flat list at any level remains type 1/2).
6. Does it explain and change system/user/branch policy, rather than maintain records? → **Settings**.
7. Is the purpose aggregation, analysis or metrics? → **Report/dashboard**.
8. Is this a module-root landing page whose only purpose is navigating to existing child routes? → **Module overview**.
9. Does completion require ordered dependent steps with progress and validation? → **Wizard**.
10. Is it a short scoped operation with a single form and fixed submit footer? → **Transaction dialog** (classify separately from its parent).

If two types fit, classify the route by its purpose and its embedded sections separately. Add a distinct Core template only when the route purpose is genuinely different and the existing Core foundation has a documented gap; do not duplicate an existing template.

| Type / recipe | Existing Core foundation | Required sections | Optional: add only if useful | Prohibited |
|---|---|---|---|---|
| [CRUD list](new_crud_feature_recipe.md) | CrudListScreen + CrudListConfig + CrudDataSection | Header, summary, search, ordering, results, state, access, query contract | Views, bulk, duplicate, filters, detail links per Brief | AppDataView-only or feature-owned list engine |
| [Read-only list](recipes/read_only_list.md) | Same engine with CrudCapabilities | Header, summary, search, ordering, data, states, access | Date/actor filters, export, navigation | Mutation/duplicate of audit events |
| [Entity detail](recipes/detail.md) | DetailPageTemplate + AppPageSection; AppDetailsPanel when inline | Identity, scoped load, sections, allowed actions | Tabs, related counts, linked records | Fake data; repeated CRUD editor lifecycle |
| [Composite document](recipes/composite_document.md) | AppPageBody + AppPageHeader, AppCard, AppDataTable; `PosLayout` for the cashier workspace only | Header, status, lines, totals (when financial), guarded operations | AllocationTable, summary/status components if contract fits, print | Generic CRUD mutations on posted records |
| [Hierarchy](recipes/hierarchy.md) | Existing AppPageBody/FormPageTemplate + AppCard, AppRowActions | Parent/child context, scoped child load, states | Expand/search, deep links, counts | Treating unauthorized children as empty; flat CRUD workaround |
| [Settings](recipes/settings.md) | SettingsPageTemplate + AppPageSection, AppTextField/AppSwitch | Scope, effective value, explanation, access, change state | Sections, overrides, confirmation, audit link | Editable unknown policy; uncontrolled switches |
| [Report/dashboard](recipes/report_dashboard.md) | DashboardTemplate for metrics; AppPageBody for reports | Scope, metric definitions, states, permission | Period/filter, totals, drill-down/export | Invented calculations/charts/data |
| Module overview | AppModuleOverviewTemplate + AppModuleOverviewCard | Real child routes, localized group/title/description, access visibility | Search, collapsible Sidebar groups, route cards | Fake KPIs, CRUD actions, duplicated navigation trees |
| [Wizard](recipes/wizard.md) | WizardScaffold + AppStepper, form fields/UnsavedChangesGuard | Step state, validation, back/next, finish/guard | Optional steps, summary, resume if supported | Multiple side-effecting submits; bypass validation |
| [Transaction dialog](recipes/transaction_dialog.md) | showTransactionDialog + EntityEditor | Single scroll, guarded close, fixed summary and actions | Secondary submit if supported | Independent editor lifecycle |

## Exception policy — do not bypass

- A traditional list must use CrudListScreen even if it has no add, edit, bulk or status. Pass typed query/data adapters under the [mandatory screen standard](screen_standard.md). Do not instantiate ListPageTemplate independently in a CRUD page.
- AppDataView renders records, pagination and views; alone it does not compose the standard header/toolbar/permissions, state projection, mutation/selection lifecycle, stats refresh or stored view mode. The absence of a test failure is not permission to bypass the engine.
- Only a genuinely hierarchical or composite-document section whose layout cannot fit the engine may use AppDataView or a lower-level frame directly. A read-only flat history is not an exception. Prefer the engine for its flat sublists.
- In the Brief record: route/file, classification, reason the engine cannot fit, Core APIs reused, equivalent states/permissions/query/responsive behavior, reviewer and follow-up issue/gap if shared. Do not add an exception silently.
- Existing standalone screens are migration debt, not new examples to copy. See [enforcement](enforcement.md) and [confirmed gaps](core_gaps.md).

## Reference code (current integration branch)

- CRUD: [Brands](../../lib/app/features/catalog/brands/presentation/pages/brands_screen.dart), [Colors](../../lib/app/features/catalog/colors/presentation/pages/colors_screen.dart).
- Read-only: [PurchaseInvoicesScreen](../../lib/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart) and [CostsHistoryScreen](../../lib/app/features/costs/presentation/costs_history_screen.dart) use the engine.
- Detail: [ProductDetailsPage](../../lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart), [PartyDetailPage](../../lib/app/features/parties/presentation/pages/party_detail_page.dart).
- Document: [PurchaseInvoiceDetailsScreen](../../lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart).
- Hierarchy: [hierarchy recipe](recipes/hierarchy.md). [OrgScreen](../../lib/app/features/org/presentation/org_screen.dart) is now a CRUD index with separately scoped details and warehouse lists.
- Settings: [SystemSettingsScreen](../../lib/app/features/system_settings/presentation/pages/system_settings_screen.dart) (existing composition, not a complete layout model).
- Dashboard: [HomeScreen](../../lib/app/features/home/presentation/pages/home_screen.dart).
- Wizard: [ProductWizardPage](../../lib/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart).

Use the conditional reading table in [AGENTS.md](../../AGENTS.md#preflight) for additional references; do not read all recipes.
