# Screen and editor exceptions

The [typed exception file](../../test/architecture/crud_exceptions.dart) records the existing engine, editor and spacing exceptions. Follow [enforcement](enforcement.md) for the review and retirement policy; classify each route in the [screen registry](screen_registry.md). Do not add new debt or reproduce the records here.


## Temporary screen standard debt

The records below freeze existing violations from the integration baseline. Count is the exact number of occurrences for the file and rule. Remove or reduce the entry when the underlying violation is fixed. Any new deviation needs owner approval, an explicit scope and a dated review record. The architecture guard rejects missing, stale and expanded exceptions.

| Source | Rule | Count | Reason and retirement condition |
|---|---|---:|---|
| `lib/app/features/costs/presentation/costs_history_list_config.dart` | empty-sort | 1 | Fixed-order RPC. Retire when the [server sorting request](../backend/pending_migrations/list_sorting_request.md) supports two keys before paging. |
| `lib/app/features/pricing/price_rules/presentation/price_rules_list_config.dart` | empty-sort | 1 | Fixed-order RPC. Retire when the [server sorting request](../backend/pending_migrations/list_sorting_request.md) supports two keys before paging. |
| `lib/app/features/catalog/product_types/presentation/pages/product_type_details_screen.dart` | missing-operational-template | 1 | Existing tabbed entity detail uses AppPageBody and custom states. Retire when DetailPageTemplate retains all relation tabs and editor actions. |
| `lib/app/features/catalog/shared/presentation/tasks/product_task_screen.dart` | missing-operational-template | 1 | Existing shared product tasks use task-specific panels. Retire when the route has a shared detail template for all task types. |
| `lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart` | missing-operational-template | 1 | Existing product workspace delegates to its coordinated page builder. Retire when the detail template supports its anchor and preview workflows. |
| `lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart` | missing-operational-template | 1 | Existing alerts keep their approval workflow and source filters. Retire when the alert query supports the standard engine, exact counts and two orders. |
| `lib/app/features/costs/presentation/product_cost_list_config.dart` | insufficient-sort-keys | 1 | Server exposes updated-date ordering. Retire when the requested server name order is available. |

- 2026-12-26 — B7 count document route and editor: owner brief requires a composite count snapshot with pinned scanner, summary and grouped variant lines, not an independently paged index. [Brief](../briefs/inventory-adjustments-b7.md). Index uses CrudListScreen; no flat-list exception. Review after B7 owner verification.

- 2026-12-26 — B9 bulk fill/copy use Core transaction dialogs because they stage multiple variants without persistence; list uses CrudListScreen and the existing pinned table. [Brief](../briefs/inventory-reorder-levels-b9.md).


- 2026-12-27 — ACC-01 owner-approved hierarchy exception, exact scope `accounting_screen.dart` (/accounting/chart, /accounting/mapping). AppPageBody, AppPageHeader, AppTabs, AppRowActions and EntityEditor replace the flat CRUD engine only for this coupled hierarchy and mapping screen. Review after owner acceptance. [Brief](../briefs/ACC-01-chart.md).

- 2026-12-27 — INV-02 transfer document route and draft editor are composite documents (one scoped document, header and variant lines, atomic draft lifecycle, `FormPageTemplate` and `DetailPageTemplate`). [Editor brief](../briefs/inventory-transfers-editor-b6.md). The independently paged index uses `CrudListScreen`; no flat-list or temporary-debt exception. Review after owner verification.

- 2026-12-28 — PUR-04 uses FormPageTemplate for one document with an invoice reference, variant lines, a fixed preview and a guarded settlement. [Brief](../briefs/purchase_return_document.md). Both new flat lists use CrudListScreen.
