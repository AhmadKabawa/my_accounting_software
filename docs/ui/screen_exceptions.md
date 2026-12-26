# Screen and editor exceptions

The [typed exception file](../../test/architecture/crud_exceptions.dart) records the existing engine, editor and spacing exceptions. Follow [enforcement](enforcement.md) for the review and retirement policy; classify each route in the [screen registry](screen_registry.md). Do not add new debt or reproduce the records here.


## Temporary screen standard debt

The records below freeze existing violations from the integration baseline. Count is the exact number of occurrences for the file and rule. Remove or reduce the entry when the underlying violation is fixed. Any new deviation needs owner approval, an explicit scope and a dated review record. The architecture guard rejects missing, stale and expanded exceptions.

| Source | Rule | Count | Reason and retirement condition |
|---|---|---:|---|
| `lib/app/features/costs/presentation/costs_history_list_config.dart` | empty-sort | 1 | Fixed-order RPC. Retire when the [server sorting request](../backend/pending_migrations/list_sorting_request.md) supports two keys before paging. |
| `lib/app/features/pricing/price_rules/presentation/price_rules_list_config.dart` | empty-sort | 1 | Fixed-order RPC. Retire when the [server sorting request](../backend/pending_migrations/list_sorting_request.md) supports two keys before paging. |

- 2026-12-26 — B7 count document route and editor: owner brief requires a composite count snapshot with pinned scanner, summary and grouped variant lines, not an independently paged index. [Brief](../briefs/inventory-adjustments-b7.md). Index uses CrudListScreen; no flat-list exception. Review after B7 owner verification.
